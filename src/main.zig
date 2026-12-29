const std = @import("std");
const sdl = @import("sdl.zig");
const c = sdl.c;
const models = @import("models.zig");
const ui = @import("ui.zig");
const spdsx_io = @import("spdsx_io.zig");
const audio = @import("audio.zig");
const user_config = @import("config.zig");

const Config = struct {
    window_width: i32 = ui.Layout.design_width,
    window_height: i32 = ui.Layout.design_height,
    title: [*:0]const u8 = "SpeedSX",
};

/// Cap the main loop when VSync does not block SDL_RenderPresent (common on Linux).
const TARGET_FPS: u64 = 60;
const TARGET_FRAME_MS: u64 = 1000 / TARGET_FPS;

fn refreshLogicalPresentation(renderer: *c.SDL_Renderer) void {
    _ = c.SDL_SetRenderLogicalPresentation(
        renderer,
        ui.Layout.design_width,
        ui.Layout.design_height,
        c.SDL_LOGICAL_PRESENTATION_STRETCH,
    );
}

const App = struct {
    window: *c.SDL_Window,
    project: models.Project,
    editor_ui: ui.EditorUI,
    config: Config,
    renderer: ui.Renderer,
    running: bool,
    last_time: u64,
    allocator: std.mem.Allocator,
    io: std.Io,
    audio_player: audio.AudioPlayer,
    current_sample: audio.AudioSample,
    import_batch_success_msg: [128]u8 = @splat(0),
    import_batch_success_msg_len: usize = 0,
    sdl_text_input_active: bool = false,

    pub fn init(window: *c.SDL_Window, sdl_renderer: *c.SDL_Renderer, allocator: std.mem.Allocator, io: std.Io) App {
        return App{
            .window = window,
            .project = models.Project.init(),
            .editor_ui = ui.EditorUI.init(),
            .config = Config{},
            .renderer = ui.Renderer.init(sdl_renderer),
            .running = true,
            .last_time = c.SDL_GetTicks(),
            .allocator = allocator,
            .io = io,
            .audio_player = audio.AudioPlayer.init(allocator),
            .current_sample = audio.AudioSample{},
            .import_batch_success_msg = @splat(0),
            .import_batch_success_msg_len = 0,
            .sdl_text_input_active = false,
        };
    }

    pub fn deinit(self: *App) void {
        if (self.sdl_text_input_active) {
            _ = c.SDL_StopTextInput(self.window);
            self.sdl_text_input_active = false;
        }
        self.audio_player.deinit();
        self.current_sample.deinit();
        self.renderer.deinit();
    }
};

const version = "0.5.0";

fn printHelp() void {
    std.debug.print(
        \\SpeedSX {s} — Roland SPD-SX configuration editor
        \\
        \\Usage: speedsx [options]
        \\
        \\Options:
        \\  -h, --help       Show this help and exit
        \\  -V, --version    Show version and exit
        \\
        \\Release archives include SDL3 libraries; run ./speedsx from the extracted folder.
        \\
    , .{version});
}

pub fn main(init: std.process.Init) !void {
    const allocator = init.gpa;
    const io = init.io;

    var args = try std.process.Args.Iterator.initAllocator(init.minimal.args, allocator);
    defer args.deinit();
    _ = args.skip();
    while (args.next()) |arg| {
        if (std.mem.eql(u8, arg, "--help") or std.mem.eql(u8, arg, "-h")) {
            printHelp();
            return;
        }
        if (std.mem.eql(u8, arg, "--version") or std.mem.eql(u8, arg, "-V")) {
            std.debug.print("speedsx {s}\n", .{version});
            return;
        }
        std.debug.print("Unknown option: {s} (try --help)\n", .{arg});
        return error.InvalidArgument;
    }

    // Initialize SDL3 with video, events, and audio
    if (!c.SDL_Init(c.SDL_INIT_VIDEO | c.SDL_INIT_EVENTS | c.SDL_INIT_AUDIO)) {
        std.debug.print("SDL_Init failed: {s}\n", .{c.SDL_GetError()});
        return error.SDLInitFailed;
    }
    defer c.SDL_Quit();

    const config = Config{};

    const window = c.SDL_CreateWindow(
        config.title,
        config.window_width,
        config.window_height,
        c.SDL_WINDOW_RESIZABLE | c.SDL_WINDOW_HIGH_PIXEL_DENSITY,
    ) orelse {
        std.debug.print("SDL_CreateWindow failed: {s}\n", .{c.SDL_GetError()});
        return error.WindowCreationFailed;
    };
    defer c.SDL_DestroyWindow(window);
    _ = c.SDL_SetWindowPosition(window, c.SDL_WINDOWPOS_CENTERED, c.SDL_WINDOWPOS_CENTERED);

    const sdl_renderer = c.SDL_CreateRenderer(window, null) orelse {
        std.debug.print("SDL_CreateRenderer failed: {s}\n", .{c.SDL_GetError()});
        return error.RendererCreationFailed;
    };
    defer c.SDL_DestroyRenderer(sdl_renderer);

    _ = c.SDL_SetRenderVSync(sdl_renderer, 1);
    _ = c.SDL_SetRenderDrawBlendMode(sdl_renderer, c.SDL_BLENDMODE_BLEND);
    refreshLogicalPresentation(sdl_renderer);

    var app = App.init(window, sdl_renderer, allocator, io);
    defer app.deinit();

    // Load last used path from config, or use default
    const saved_config = user_config.load(io);
    const last_path = saved_config.getLastPath();
    if (last_path.len > 0) {
        app.editor_ui.setStartupPath(last_path);
    } else {
        app.editor_ui.setStartupPath("/Volumes/SPD-SX_/Roland");
    }

    // Main loop
    var event: c.SDL_Event = undefined;
    while (app.running) {
        const frame_start: u64 = c.SDL_GetTicks();
        const delta: f32 = @as(f32, @floatFromInt(frame_start - app.last_time)) / 1000.0;
        app.last_time = frame_start;

        // Reset per-frame state
        app.editor_ui.input.mouse_clicked = false;
        app.editor_ui.input.mouse_double_clicked = false;
        app.editor_ui.input.mouse_right_clicked = false;
        app.editor_ui.input.key_mod = @intCast(c.SDL_GetModState() & 0xFFFF);
        app.editor_ui.beginFrame();

        // Handle events
        while (c.SDL_PollEvent(&event)) {
            _ = c.SDL_ConvertEventToRenderCoordinates(sdl_renderer, &event);
            switch (event.type) {
                c.SDL_EVENT_QUIT => {
                    app.running = false;
                },
                c.SDL_EVENT_WINDOW_DISPLAY_SCALE_CHANGED, c.SDL_EVENT_WINDOW_PIXEL_SIZE_CHANGED => {
                    refreshLogicalPresentation(sdl_renderer);
                },
                c.SDL_EVENT_MOUSE_MOTION => {
                    app.editor_ui.input.mouse_x = @intFromFloat(event.motion.x);
                    app.editor_ui.input.mouse_y = @intFromFloat(event.motion.y);
                    app.editor_ui.input.key_mod = @intCast(c.SDL_GetModState() & 0xFFFF);
                    app.editor_ui.updateDrag();
                },
                c.SDL_EVENT_MOUSE_BUTTON_DOWN => {
                    if (event.button.button == c.SDL_BUTTON_LEFT and event.button.down) {
                        app.editor_ui.input.mouse_down = true;
                        app.editor_ui.input.mouse_clicked = true;
                        if (event.button.clicks >= 2) {
                            app.editor_ui.input.mouse_double_clicked = true;
                        }
                        app.editor_ui.input.key_mod = @intCast(c.SDL_GetModState() & 0xFFFF);

                        if (app.editor_ui.context_menu.open) {}

                        if (app.editor_ui.isEditingText()) {}
                    } else if (event.button.button == c.SDL_BUTTON_RIGHT and event.button.down) {
                        app.editor_ui.input.mouse_right_clicked = true;
                    }
                },
                c.SDL_EVENT_MOUSE_BUTTON_UP => {
                    if (event.button.button == c.SDL_BUTTON_LEFT) {
                        app.editor_ui.input.mouse_down = false;

                        if (app.editor_ui.isDragging()) {
                            _ = ui.applyDropFromLibrary(&app.editor_ui, app.project.currentKit(), &app.project.sample_library);
                        } else if (app.editor_ui.drag.drag_type != .none) {
                            app.editor_ui.cancelDrag();
                        }
                    }
                },
                c.SDL_EVENT_KEY_DOWN => {
                    if (!event.key.down) continue;
                    app.editor_ui.input.key_mod = @intCast(event.key.mod & 0xFFFF);
                    handleKeyDown(&app, event.key.key, event.key.mod);
                },
                c.SDL_EVENT_TEXT_INPUT => {
                    handleTextInput(&app, event.text.text);
                },
                c.SDL_EVENT_MOUSE_WHEEL => {
                    app.editor_ui.handleMouseWheel(@intFromFloat(event.wheel.y));
                },
                c.SDL_EVENT_DROP_FILE => {
                    if (event.drop.data) |file_ptr| {
                        const file_path = std.mem.span(file_ptr);
                        app.editor_ui.file_drop.recordDrop(
                            file_path,
                            app.editor_ui.input.mouse_x,
                            app.editor_ui.input.mouse_y,
                        );
                        c.SDL_free(@constCast(file_ptr));
                    }
                },
                else => {},
            }
        }

        // Process file drops
        if (app.editor_ui.file_drop.has_drop) {
            handleFileDrop(&app);
        }

        // Update
        update(&app, delta);

        // Draw in logical design coordinates (SDL stretches to the physical window).
        draw(&app, ui.Layout.design_width, ui.Layout.design_height);

        applyTextFieldUnfocusIfNeeded(&app);
        syncSdlTextInput(&app);

        const frame_end: u64 = c.SDL_GetTicks();
        if (frame_end - frame_start < TARGET_FRAME_MS) {
            const delay_ms: u32 = @intCast(TARGET_FRAME_MS - (frame_end - frame_start));
            c.SDL_Delay(delay_ms);
        }
    }
}

/// Handle file drop from host OS
fn handleFileDrop(app: *App) void {
    defer app.editor_ui.file_drop.clear();

    const file_drop = &app.editor_ui.file_drop;
    const dropped_path = file_drop.getPath();

    if (dropped_path.len == 0) return;

    // Different behavior based on application state
    if (app.editor_ui.isInStartup()) {
        // On startup screen: set configuration path
        handleStartupFileDrop(app, dropped_path);
    } else {
        // In editor: import audio file or set path
        handleEditorFileDrop(app, dropped_path);
    }
}

/// Handle file drop on startup screen
fn handleStartupFileDrop(app: *App, dropped_path: []const u8) void {
    // Check if it's a directory
    var dir = std.Io.Dir.openDirAbsolute(app.io, dropped_path, .{}) catch {
        // Not a directory - might be a file, try to get parent
        if (std.mem.lastIndexOfScalar(u8, dropped_path, '/')) |idx| {
            const parent_path = dropped_path[0..idx];
            app.editor_ui.setStartupPath(parent_path);
            app.editor_ui.showStatus("Path set from dropped file's directory", false);
        } else {
            app.editor_ui.setStartupError("Invalid path dropped");
        }
        return;
    };
    dir.close(app.io);

    // It's a directory - set it as the startup path
    app.editor_ui.setStartupPath(dropped_path);
    app.editor_ui.clearStartupError();
    app.editor_ui.showStatus("Configuration path set", false);
}

/// Handle file drop in editor
fn handleEditorFileDrop(app: *App, dropped_path: []const u8) void {
    const file_drop = &app.editor_ui.file_drop;

    // Check if it's an audio file
    if (file_drop.isAudioFile()) {
        handleAudioFileDrop(app, dropped_path);
        // Close sample browser if it's open (file was imported directly)
        if (app.editor_ui.show_sample_browser) {
            app.editor_ui.closeSampleBrowser();
        }
        return;
    }

    // Check if it's a directory
    var dir = std.Io.Dir.openDirAbsolute(app.io, dropped_path, .{}) catch {
        app.editor_ui.showError("Unsupported file type (use WAV/AIFF)");
        return;
    };
    dir.close(app.io);

    // If sample browser is open, set as sample browser path
    if (app.editor_ui.show_sample_browser) {
        app.editor_ui.setSampleBrowserPath(dropped_path);
        app.editor_ui.showStatus("Sample folder path set - click Scan", false);
    } else {
        // Directory dropped - show a message
        app.editor_ui.showStatus("Drop audio files (WAV/AIFF) to import", false);
    }
}

/// Handle audio file drop - import to sample library or directly to pad
fn handleAudioFileDrop(app: *App, dropped_path: []const u8) void {
    const file_drop = &app.editor_ui.file_drop;
    const drop_x = file_drop.drop_x;
    const drop_y = file_drop.drop_y;

    // Get the base path for the SPD-SX configuration
    const base_path = app.project.getFilePath();
    if (base_path.len == 0) {
        app.editor_ui.showError("No project path set - save project first");
        return;
    }

    // Import the audio file (converts to 44.1kHz 16-bit and copies to WAVE/DATA)
    const import_result = spdsx_io.importAudioFile(
        app.allocator,
        app.io,
        dropped_path,
        base_path,
        &app.project.sample_library,
    );

    if (!import_result.success) {
        if (import_result.error_message) |msg| {
            app.editor_ui.showError(msg);
        } else {
            app.editor_ui.showError("Failed to import audio file");
        }
        return;
    }

    // Get the sample that was just added
    const sample_idx = import_result.sample_index orelse {
        app.editor_ui.showError("Failed to add to library");
        return;
    };

    const sample = &app.project.sample_library.samples[sample_idx];
    const sample_name = sample.getName();
    const sample_path = sample.getPath();

    // Check if drop is over a pad
    const pad_drop_result = getPadAtPosition(&app.editor_ui, drop_x, drop_y);

    if (pad_drop_result.on_pad) {
        // Dropped directly on a pad - assign to that pad
        const pad = app.project.currentKit().getPad(pad_drop_result.pad_index);

        // Assign to pad (main or sub based on zone)
        if (pad_drop_result.is_sub_zone) {
            pad.loadSubSample(sample_name, sample_path);
            app.editor_ui.showSuccess("Sample imported and assigned to sub");
        } else {
            pad.loadSample(sample_name, sample_path);
            app.editor_ui.showSuccess("Sample imported and assigned to pad");
        }

        app.editor_ui.selected_pad = pad_drop_result.pad_index;
    } else {
        // Not on a pad - just imported to sample library
        app.editor_ui.selected_wave = sample_idx;
        app.editor_ui.showSuccess("Sample imported to library");
    }

    app.editor_ui.invalidateSampleUsageCache();
}

/// Result of checking if mouse is over a pad
const PadDropResult = struct {
    on_pad: bool = false,
    pad_index: u8 = 0,
    is_sub_zone: bool = false,
};

/// Check if a position is over a pad and return pad info
fn getPadAtPosition(editor_ui: *const ui.EditorUI, mouse_x: i32, mouse_y: i32) PadDropResult {
    _ = editor_ui;
    var result = PadDropResult{};

    const L = ui.Layout;
    const content_y = L.content_y;
    const grid_x = L.left_panel_width + L.grid_offset_x;
    const grid_y = content_y + L.grid_offset_y;
    const pad_size = L.pad_size;
    const gap = L.pad_gap;

    // Check main pad grid (3x3)
    for (0..3) |row| {
        for (0..3) |col| {
            const pad_index: u8 = @intCast(row * 3 + col);
            const pad_x = grid_x + @as(i32, @intCast(col)) * (pad_size + gap);
            const pad_y = grid_y + @as(i32, @intCast(row)) * (pad_size + gap);

            if (mouse_x >= pad_x and mouse_x < pad_x + pad_size and
                mouse_y >= pad_y and mouse_y < pad_y + pad_size)
            {
                result.on_pad = true;
                result.pad_index = pad_index;
                // Check if in sub zone (lower half of pad)
                result.is_sub_zone = mouse_y >= pad_y + @divFloor(pad_size, 2);
                return result;
            }
        }
    }

    // Check auxiliary pads (triggers and footswitches)
    const aux_section_y = grid_y + L.pad_grid_height;
    const aux_pad_w = L.aux_pad_width;
    const aux_pad_h = L.aux_pad_height;
    const aux_gap = L.aux_pad_gap;

    // Triggers (4 pads)
    var trig_y = aux_section_y + 14;
    var trig_x = grid_x;
    for (0..4) |i| {
        const pad_index: u8 = @intCast(models.Kit.NUM_MAIN_PADS + i);
        if (mouse_x >= trig_x and mouse_x < trig_x + aux_pad_w and
            mouse_y >= trig_y and mouse_y < trig_y + aux_pad_h)
        {
            result.on_pad = true;
            result.pad_index = pad_index;
            result.is_sub_zone = false; // Aux pads don't have sub zones
            return result;
        }
        trig_x += aux_pad_w + aux_gap;
    }

    // Footswitches (2 pads)
    trig_y += aux_pad_h + aux_gap;
    var fs_x = grid_x;
    for (0..2) |i| {
        const pad_index: u8 = @intCast(models.Kit.NUM_MAIN_PADS + models.Kit.NUM_TRIGGERS + i);
        if (mouse_x >= fs_x and mouse_x < fs_x + aux_pad_w and
            mouse_y >= trig_y and mouse_y < trig_y + aux_pad_h)
        {
            result.on_pad = true;
            result.pad_index = pad_index;
            result.is_sub_zone = false;
            return result;
        }
        fs_x += aux_pad_w + aux_gap;
    }

    return result;
}

fn copyTextInputToClipboard(app: *App) void {
    const text = app.editor_ui.getTextInputCopyRange();
    if (text.len == 0) return;

    var buf: [64:0]u8 = undefined;
    const len = @min(text.len, 63);
    @memcpy(buf[0..len], text[0..len]);
    buf[len] = 0;
    _ = c.SDL_SetClipboardText(&buf);
}

fn pasteTextInputFromClipboard(app: *App) void {
    const cb = c.SDL_GetClipboardText();
    if (cb == null) return;
    defer c.SDL_free(cb);
    app.editor_ui.pasteTextInput(std.mem.span(cb));
}

fn handleKeyDown(app: *App, key: c.SDL_Keycode, mod: c.SDL_Keymod) void {
    const ctrl = (mod & c.SDL_KMOD_CTRL) != 0;
    const primary_mod = ctrl or (mod & c.SDL_KMOD_GUI) != 0;

    if (app.editor_ui.isInStartup()) {
        handleStartupKeyDown(app, key, mod);
        return;
    }

    if (app.editor_ui.isEditingText()) {
        switch (key) {
            c.SDLK_ESCAPE => {
                app.editor_ui.cancelTextInput();
            },
            c.SDLK_RETURN, c.SDLK_KP_ENTER => {
                // Apply the text input to the appropriate field
                if (app.editor_ui.text_input.focused_field == .sample_browser_path) {
                    ui.applySampleBrowserPathInput(&app.editor_ui);
                    scanSampleDirectory(app);
                } else if (app.editor_ui.text_input.focused_field == .kit_chain_name) {
                    ui.applyKitChainNameInput(&app.editor_ui, &app.project);
                } else {
                    ui.applyTextInputToKit(&app.editor_ui, app.project.currentKit());
                }
            },
            c.SDLK_A => {
                if (primary_mod) app.editor_ui.selectAllTextInput();
            },
            c.SDLK_C => {
                if (primary_mod) copyTextInputToClipboard(app);
            },
            c.SDLK_X => {
                if (primary_mod) {
                    copyTextInputToClipboard(app);
                    app.editor_ui.cutTextInput();
                }
            },
            c.SDLK_V => {
                if (primary_mod) pasteTextInputFromClipboard(app);
            },
            c.SDLK_BACKSPACE => {
                app.editor_ui.handleBackspace();
            },
            c.SDLK_DELETE => {
                app.editor_ui.handleDelete();
            },
            c.SDLK_LEFT => {
                const extend = (mod & c.SDL_KMOD_SHIFT) != 0;
                app.editor_ui.moveCursorLeft(extend);
            },
            c.SDLK_RIGHT => {
                const extend = (mod & c.SDL_KMOD_SHIFT) != 0;
                app.editor_ui.moveCursorRight(extend);
            },
            c.SDLK_HOME => {
                const extend = (mod & c.SDL_KMOD_SHIFT) != 0;
                app.editor_ui.moveCursorHome(extend);
            },
            c.SDLK_END => {
                const extend = (mod & c.SDL_KMOD_SHIFT) != 0;
                app.editor_ui.moveCursorEnd(extend);
            },
            else => {},
        }
        return;
    }

    // Handle sample browser keyboard shortcuts
    if (app.editor_ui.show_sample_browser) {
        const sb = &app.editor_ui.sample_browser;
        switch (key) {
            c.SDLK_ESCAPE => {
                app.editor_ui.closeSampleBrowser();
                app.audio_player.stop();
            },
            c.SDLK_UP => {
                if (sb.file_count > 0) {
                    if (sb.shift_anchor > 0) {
                        sb.shift_anchor -= 1;
                    }
                    sb.sel_start = sb.shift_anchor;
                    sb.sel_end = sb.shift_anchor;
                    app.editor_ui.ensureSampleBrowserRowVisible(sb.shift_anchor);
                }
            },
            c.SDLK_DOWN => {
                if (sb.file_count > 0) {
                    const max_i = sb.file_count - 1;
                    if (sb.shift_anchor < max_i) {
                        sb.shift_anchor += 1;
                    }
                    sb.sel_start = sb.shift_anchor;
                    sb.sel_end = sb.shift_anchor;
                    app.editor_ui.ensureSampleBrowserRowVisible(sb.shift_anchor);
                }
            },
            c.SDLK_RETURN, c.SDLK_KP_ENTER => {
                // Play selected sample
                playSelectedSample(app);
            },
            c.SDLK_SPACE => {
                // Toggle play/stop
                if (app.audio_player.isPlaying()) {
                    app.audio_player.stop();
                } else {
                    playSelectedSample(app);
                }
            },
            else => {},
        }
        return;
    }

    switch (key) {
        c.SDLK_ESCAPE => {
            if (app.editor_ui.dropdown_popup.open) {
                app.editor_ui.closeDropdown();
            } else if (app.editor_ui.context_menu.open) {
                app.editor_ui.closeContextMenu();
            } else if (app.editor_ui.show_sample_browser) {
                app.editor_ui.closeSampleBrowser();
            } else if (app.editor_ui.main_tab == .kit_chains) {
                app.editor_ui.main_tab = .kit_editor;
            }
        },
        c.SDLK_S => {
            if (ctrl) saveProject(app);
        },
        c.SDLK_O => {
            if (ctrl) loadProject(app);
        },
        c.SDLK_C => {
            if (ctrl) {
                // Copy selected pad
                const pad = app.project.currentKit().getPad(app.editor_ui.selected_pad);
                app.editor_ui.copyPad(pad);
            }
        },
        c.SDLK_V => {
            if (ctrl) {
                // Paste to selected pad
                const pad = app.project.currentKit().getPad(app.editor_ui.selected_pad);
                app.editor_ui.pastePad(pad);
                app.editor_ui.invalidateSampleUsageCache();
            }
        },
        c.SDLK_N => {
            if (ctrl) {
                _ = app.project.addKit();
                app.project.selectKit(app.project.kit_count - 1);
            }
        },
        c.SDLK_TAB => {
            // Cycle through all 15 pads (9 main + 4 triggers + 2 footswitches)
            if ((mod & c.SDL_KMOD_SHIFT) != 0) {
                if (app.editor_ui.selected_pad == 0) {
                    app.editor_ui.selected_pad = models.Kit.NUM_PADS - 1;
                } else {
                    app.editor_ui.selected_pad -= 1;
                }
            } else {
                app.editor_ui.selected_pad = (app.editor_ui.selected_pad + 1) % models.Kit.NUM_PADS;
            }
        },
        c.SDLK_PAGEUP => {
            if (app.project.current_kit_index > 0) {
                app.project.selectKit(app.project.current_kit_index - 1);
            }
        },
        c.SDLK_PAGEDOWN => {
            if (app.project.current_kit_index < app.project.kit_count - 1) {
                app.project.selectKit(app.project.current_kit_index + 1);
            }
        },
        c.SDLK_F1 => {
            app.editor_ui.main_tab = if (app.editor_ui.main_tab == .kit_editor)
                .global_settings
            else
                .kit_editor;
        },
        c.SDLK_F3 => {
            if (app.editor_ui.show_sample_browser) {
                app.editor_ui.closeSampleBrowser();
            } else {
                app.editor_ui.openSampleBrowser();
            }
        },
        c.SDLK_F4 => {
            app.editor_ui.main_tab = .kit_chains;
        },
        // Number keys for pad triggers (play sample + visual flash)
        c.SDLK_1, c.SDLK_KP_1 => playPadSample(app, 0),
        c.SDLK_2, c.SDLK_KP_2 => playPadSample(app, 1),
        c.SDLK_3, c.SDLK_KP_3 => playPadSample(app, 2),
        c.SDLK_4, c.SDLK_KP_4 => playPadSample(app, 3),
        c.SDLK_5, c.SDLK_KP_5 => playPadSample(app, 4),
        c.SDLK_6, c.SDLK_KP_6 => playPadSample(app, 5),
        c.SDLK_7, c.SDLK_KP_7 => playPadSample(app, 6),
        c.SDLK_8, c.SDLK_KP_8 => playPadSample(app, 7),
        c.SDLK_9, c.SDLK_KP_9 => playPadSample(app, 8),
        else => {},
    }
}

fn handleTextInput(app: *App, text: [*c]const u8) void {
    if (!app.editor_ui.isEditingText()) return;
    if (text == null) return;

    var iter = std.unicode.Utf8Iterator{ .bytes = std.mem.span(text), .i = 0 };
    while (iter.nextCodepoint()) |cp| {
        if (cp >= 32 and cp < 127) {
            app.editor_ui.handleCharInput(@intCast(cp));
        }
    }
}

fn syncSdlTextInput(app: *App) void {
    const editing = app.editor_ui.isEditingText();
    if (editing and !app.sdl_text_input_active) {
        _ = c.SDL_StartTextInput(app.window);
        app.sdl_text_input_active = true;
    } else if (!editing and app.sdl_text_input_active) {
        _ = c.SDL_StopTextInput(app.window);
        app.sdl_text_input_active = false;
    }
}

fn applyTextFieldUnfocusIfNeeded(app: *App) void {
    if (!app.editor_ui.shouldUnfocusTextField()) return;

    if (app.editor_ui.isInStartup()) {
        ui.applyStartupPathInput(&app.editor_ui);
    } else if (app.editor_ui.text_input.focused_field == .sample_browser_path) {
        ui.applySampleBrowserPathInput(&app.editor_ui);
    } else if (app.editor_ui.text_input.focused_field == .kit_chain_name) {
        ui.applyKitChainNameInput(&app.editor_ui, &app.project);
    } else {
        ui.applyTextInputToKit(&app.editor_ui, app.project.currentKit());
    }
}

fn handleStartupKeyDown(app: *App, key: c.SDL_Keycode, mod: c.SDL_Keymod) void {
    const primary_mod = (mod & c.SDL_KMOD_CTRL) != 0 or (mod & c.SDL_KMOD_GUI) != 0;

    if (app.editor_ui.isEditingText()) {
        switch (key) {
            c.SDLK_ESCAPE => {
                app.editor_ui.cancelTextInput();
            },
            c.SDLK_RETURN, c.SDLK_KP_ENTER => {
                // Apply path input and try to open
                ui.applyStartupPathInput(&app.editor_ui);
                tryOpenProject(app);
            },
            c.SDLK_A => {
                if (primary_mod) app.editor_ui.selectAllTextInput();
            },
            c.SDLK_C => {
                if (primary_mod) copyTextInputToClipboard(app);
            },
            c.SDLK_X => {
                if (primary_mod) {
                    copyTextInputToClipboard(app);
                    app.editor_ui.cutTextInput();
                }
            },
            c.SDLK_V => {
                if (primary_mod) pasteTextInputFromClipboard(app);
            },
            c.SDLK_BACKSPACE => {
                app.editor_ui.handleBackspace();
            },
            c.SDLK_DELETE => {
                app.editor_ui.handleDelete();
            },
            c.SDLK_LEFT => {
                const extend = (mod & c.SDL_KMOD_SHIFT) != 0;
                app.editor_ui.moveCursorLeft(extend);
            },
            c.SDLK_RIGHT => {
                const extend = (mod & c.SDL_KMOD_SHIFT) != 0;
                app.editor_ui.moveCursorRight(extend);
            },
            c.SDLK_HOME => {
                const extend = (mod & c.SDL_KMOD_SHIFT) != 0;
                app.editor_ui.moveCursorHome(extend);
            },
            c.SDLK_END => {
                const extend = (mod & c.SDL_KMOD_SHIFT) != 0;
                app.editor_ui.moveCursorEnd(extend);
            },
            else => {},
        }
        return;
    }

    // Global startup screen keys
    switch (key) {
        c.SDLK_RETURN, c.SDLK_KP_ENTER => {
            tryOpenProject(app);
        },
        c.SDLK_ESCAPE => {
            // Start with new project
            startNewProject(app);
        },
        else => {},
    }
}

fn tryOpenProject(app: *App) void {
    const path = app.editor_ui.getStartupPath();
    if (path.len == 0) {
        app.editor_ui.setStartupError("Please enter a path");
        return;
    }

    if (!spdsx_io.isValidSpdSxPath(app.io, path)) {
        app.editor_ui.setStartupError("Directory not found");
        return;
    }

    if (spdsx_io.loadConfiguration(app.allocator, app.io, path, &app.project)) |_| {
        app.editor_ui.invalidateSampleUsageCache();
        app.editor_ui.enterEditor();
        user_config.saveLastPath(app.io, path);
    } else |err| {
        switch (err) {
            spdsx_io.SpdSxError.FileNotFound => {
                app.editor_ui.setStartupError("SPD-SX configuration not found");
            },
            spdsx_io.SpdSxError.InvalidPath => {
                app.editor_ui.setStartupError("Invalid path");
            },
            spdsx_io.SpdSxError.ReadError => {
                app.editor_ui.setStartupError("Error reading configuration");
            },
            spdsx_io.SpdSxError.AccessDenied => {
                app.editor_ui.setStartupError("Access denied - check permissions");
            },
            else => {
                app.editor_ui.setStartupError("Error loading SPD-SX configuration");
            },
        }
    }
}

fn startNewProject(app: *App) void {
    app.project = models.Project.init();
    app.editor_ui.enterEditor();
}

fn saveProject(app: *App) void {
    const path = app.project.getFilePath();

    // If we have a valid path that looks like SPD-SX, save in SPD-SX format
    if (path.len > 0 and spdsx_io.isValidSpdSxPath(app.io, path)) {
        spdsx_io.saveConfiguration(app.allocator, app.io, &app.project, path) catch {
            app.editor_ui.showError("Failed to save SPD-SX configuration");
            return;
        };
        user_config.saveLastPath(app.io, path);
        app.editor_ui.showSuccess("Project saved");
        return;
    }

    if (path.len > 0) {
        // Save to SPD-SX format at the specified path (creating structure if needed)
        spdsx_io.createSpdSxStructure(app.io, path) catch {};
        spdsx_io.saveConfiguration(app.allocator, app.io, &app.project, path) catch {
            app.editor_ui.showError("Failed to save project");
            return;
        };
        user_config.saveLastPath(app.io, path);
        app.editor_ui.showSuccess("Project saved");
        return;
    }

    app.editor_ui.showError("No project path set");
}

fn loadProject(app: *App) void {
    const path = app.project.getFilePath();

    if (path.len == 0) {
        app.editor_ui.showError("No project path set");
        return;
    }

    // If we have a valid SPD-SX path, load from that
    if (spdsx_io.isValidSpdSxPath(app.io, path)) {
        if (spdsx_io.loadConfiguration(app.allocator, app.io, path, &app.project)) |_| {
            app.editor_ui.invalidateSampleUsageCache();
            app.editor_ui.showSuccess("Project reloaded");
        } else |_| {
            app.editor_ui.showError("Failed to reload SPD-SX configuration");
        }
        return;
    }

    app.editor_ui.showError("Invalid SPD-SX path");
}

/// Scan a directory for audio files and populate the sample browser
fn scanSampleDirectory(app: *App) void {
    const path = app.editor_ui.getSampleBrowserPath();
    if (path.len == 0) {
        app.editor_ui.setSampleBrowserError("Please enter a path");
        return;
    }

    app.editor_ui.clearSampleBrowserError();
    app.editor_ui.clearSampleBrowserFiles();
    app.editor_ui.sample_browser.scanning = true;

    // Try to open and scan the directory
    var path_buf: [512]u8 = undefined;
    var dir = std.Io.Dir.openDirAbsolute(app.io, path, .{ .iterate = true, .access_sub_paths = true }) catch |err| {
        switch (err) {
            error.FileNotFound => app.editor_ui.setSampleBrowserError("Directory not found"),
            error.AccessDenied => app.editor_ui.setSampleBrowserError("Access denied"),
            error.NotDir => app.editor_ui.setSampleBrowserError("Path is not a directory"),
            else => app.editor_ui.setSampleBrowserError("Error opening directory"),
        }
        app.editor_ui.sample_browser.scanning = false;
        return;
    };
    defer dir.close(app.io);

    var iter = dir.iterate();
    while (iter.next(app.io) catch null) |entry| {
        if (entry.kind != .file) continue;

        // Check if it's a supported audio file
        if (audio.isSupportedAudioFile(entry.name)) {
            // Build full path
            const full_path = std.fmt.bufPrint(&path_buf, "{s}/{s}", .{ path, entry.name }) catch continue;
            _ = app.editor_ui.sample_browser.addFile(entry.name, full_path);
        }
    }

    app.editor_ui.sample_browser.scanning = false;

    if (app.editor_ui.sample_browser.file_count == 0) {
        app.editor_ui.setSampleBrowserError("No audio files found (WAV, AIFF)");
    } else {
        const sb = &app.editor_ui.sample_browser;
        sb.shift_anchor = 0;
        sb.sel_start = 0;
        sb.sel_end = 0;
        app.editor_ui.ensureSampleBrowserRowVisible(0);
    }
}

/// Import a contiguous range of entries from the sample browser (inclusive indices)
fn importSampleBrowserFilesInRange(app: *App, start: u16, end: u16) void {
    const sb = &app.editor_ui.sample_browser;
    if (sb.file_count == 0) return;

    const lo = @min(start, end);
    const hi = @max(start, end);
    const hi_clamped = @min(hi, sb.file_count - 1);
    if (lo >= sb.file_count) return;

    const base_path = app.project.getFilePath();
    if (base_path.len == 0) {
        app.editor_ui.showError("No project path set - save project first");
        return;
    }

    var imported_count: usize = 0;
    var last_sample_idx: ?u16 = null;

    var i: u16 = lo;
    while (i <= hi_clamped) : (i += 1) {
        const file_path = sb.files[i].getPath();
        if (file_path.len == 0) continue;

        const import_result = spdsx_io.importAudioFile(
            app.allocator,
            app.io,
            file_path,
            base_path,
            &app.project.sample_library,
        );

        if (!import_result.success) {
            if (import_result.error_message) |msg| {
                app.editor_ui.showError(msg);
            } else {
                app.editor_ui.showError("Failed to import audio file");
            }
            return;
        }

        imported_count += 1;
        last_sample_idx = import_result.sample_index;
    }

    if (imported_count == 0) return;

    app.editor_ui.invalidateSampleUsageCache();
    if (last_sample_idx) |idx| {
        app.editor_ui.selected_wave = idx;
    }

    if (imported_count == 1) {
        app.editor_ui.showSuccess("Sample imported to library");
    } else {
        if (std.fmt.bufPrint(
            app.import_batch_success_msg[0..],
            "Imported {d} samples",
            .{imported_count},
        )) |printed| {
            app.import_batch_success_msg_len = printed.len;
        } else |_| {
            const fallback = "Imported samples";
            @memcpy(app.import_batch_success_msg[0..fallback.len], fallback);
            app.import_batch_success_msg_len = fallback.len;
        }
    }

    app.editor_ui.closeSampleBrowser();
    app.audio_player.stop();
}

fn loadAllSamplesFromBrowser(app: *App) void {
    const n = app.editor_ui.sample_browser.file_count;
    if (n == 0) return;
    importSampleBrowserFilesInRange(app, 0, n - 1);
}

/// Play the currently selected sample in the browser
fn playSelectedSample(app: *App) void {
    const file = app.editor_ui.getSelectedSampleFile() orelse return;
    const file_path = file.getPath();

    if (file_path.len == 0) return;

    // Stop any current playback
    app.audio_player.stop();

    // Load and play the sample
    app.audio_player.playFile(file_path, &app.current_sample) catch |err| {
        switch (err) {
            audio.AudioError.FileLoadFailed => app.editor_ui.setSampleBrowserError("Failed to load audio file"),
            audio.AudioError.FileNotFound => app.editor_ui.setSampleBrowserError("File not found"),
            else => app.editor_ui.setSampleBrowserError("Error playing audio"),
        }
    };
}

/// Load the selected range of samples into the project's sample library (wave list)
/// Pad assignment is done separately via drag & drop from the wave list
fn loadSelectedSample(app: *App) void {
    const sb = &app.editor_ui.sample_browser;
    if (sb.file_count == 0) return;
    if (sb.sel_start >= sb.file_count or sb.sel_end >= sb.file_count) return;

    importSampleBrowserFilesInRange(app, sb.sel_start, sb.sel_end);
}

/// Play the sample from a specific pad
fn playPadSample(app: *App, pad_index: u8) void {
    const pad = app.project.currentKit().getPad(pad_index);

    if (!pad.has_sample) return;

    const sample_path = pad.sample.getPath();
    if (sample_path.len == 0) return;

    // Stop any current playback
    app.audio_player.stop();

    // Load and play the sample
    app.audio_player.playFile(sample_path, &app.current_sample) catch {
        app.editor_ui.showError("Failed to play sample");
        return;
    };

    // Trigger visual flash
    app.editor_ui.triggerPadFlash(pad_index);
}

/// Play the sample from the currently selected pad
fn playCurrentPadSample(app: *App) void {
    playPadSample(app, app.editor_ui.selected_pad);
}

/// Play a sample from the project wave list by index
fn playWaveSample(app: *App, wave_index: u16) void {
    if (wave_index >= app.project.sample_library.count) return;

    const sample = &app.project.sample_library.samples[wave_index];
    const sample_path = sample.getPath();
    if (sample_path.len == 0) return;

    app.audio_player.stop();
    app.audio_player.playFile(sample_path, &app.current_sample) catch {
        app.editor_ui.showError("Failed to play sample");
    };
}

/// Delete a wave from the sample library and its physical files
fn deleteWave(app: *App, wave_index: u16) void {
    if (wave_index >= app.project.sample_library.count) return;

    // Get the sample path before removing
    const sample = &app.project.sample_library.samples[wave_index];
    const sample_path = sample.getPath();
    const base_path = app.project.getFilePath();

    // Delete physical files (WAV and .spd parameter file)
    if (base_path.len > 0) {
        spdsx_io.deleteWaveFiles(app.io, base_path, wave_index, sample_path);
    }

    // Remove from the in-memory sample library
    _ = app.project.sample_library.removeSample(wave_index);

    // Adjust selected wave if it's now out of bounds
    if (app.editor_ui.selected_wave >= app.project.sample_library.count and app.project.sample_library.count > 0) {
        app.editor_ui.selected_wave = app.project.sample_library.count - 1;
    }

    app.editor_ui.showSuccess("Wave deleted");
}

fn update(app: *App, delta: f32) void {
    app.editor_ui.update(delta);

    if (app.import_batch_success_msg_len > 0) {
        app.editor_ui.showSuccess(app.import_batch_success_msg[0..app.import_batch_success_msg_len]);
        app.import_batch_success_msg_len = 0;
    }
}

fn draw(app: *App, width: c_int, height: c_int) void {
    const r = &app.renderer;

    r.clear();

    // Handle startup screen
    if (app.editor_ui.isInStartup()) {
        const action = ui.drawStartupScreen(r, &app.editor_ui, width, height);
        switch (action) {
            .open_project => {
                ui.applyStartupPathInput(&app.editor_ui);
                tryOpenProject(app);
            },
            .new_project => {
                startNewProject(app);
            },
            .none => {},
        }
        r.present();
        return;
    }

    // Draw toolbar
    ui.drawToolbar(r, &app.editor_ui, 0, width);

    // Main content area - using Layout constants
    const L = ui.Layout;
    const content_y = L.content_y;

    const main_view_h = L.mainViewHeight(height);

    if (app.editor_ui.main_tab == .global_settings) {
        ui.processU8ValueDropdownInput(&app.editor_ui);
        ui.drawGlobalSettingsPanel(r, &app.editor_ui, 8, content_y, width - 16, main_view_h, &app.project);
    } else if (app.editor_ui.main_tab == .kit_chains) {
        ui.drawKitChainsPanel(r, &app.editor_ui, 8, content_y, width - 16, main_view_h, &app.project);
    } else {
        const kit = app.project.currentKit();
        const pad = kit.getPad(app.editor_ui.selected_pad);
        ui.processDropdownPopupInput(&app.editor_ui, kit, pad);

        const left_panel_height = main_view_h - 8;
        ui.drawKitSettingsPanel(r, &app.editor_ui, L.left_panel_x, content_y + 8, left_panel_height, app.project.currentKit(), app.project.currentKit().getPad(app.editor_ui.selected_pad));

        const grid_x = L.left_panel_width + L.grid_offset_x;
        const grid_y = content_y + L.grid_offset_y;
        ui.drawPadGrid(r, &app.editor_ui, grid_x, grid_y, app.project.currentKit());

        const aux_section_y = grid_y + L.pad_grid_height;
        ui.drawAuxPadSection(r, &app.editor_ui, grid_x, aux_section_y, app.project.currentKit());

        const kit_list_x = width - L.right_margin - L.kit_list_width;
        const wave_list_x = kit_list_x - L.wave_kit_column_gap - L.wave_list_width;
        const action_block_x = wave_list_x;
        const action_block_w = L.wave_list_width + L.wave_kit_column_gap + L.kit_list_width;

        const panels_top = content_y + 8;
        const list_panel_h = main_view_h - 8 - L.kitActionButtonsBlockHeight();

        if (app.editor_ui.show_wave_list) {
            const wave_action = ui.drawWaveListPanel(r, &app.editor_ui, wave_list_x, panels_top, list_panel_h, &app.project);
            if (wave_action.play_wave) {
                playWaveSample(app, wave_action.wave_index);
            }
        }

        if (app.editor_ui.show_kit_list) {
            ui.drawKitListPanel(r, &app.editor_ui, kit_list_x, panels_top, list_panel_h, &app.project);
        }

        const action_y = panels_top + list_panel_h + L.row_gap;
        const action_result = ui.drawActionButtons(r, &app.editor_ui, action_block_x, action_y, action_block_w, &app.project);
        if (action_result.play_sample) {
            playCurrentPadSample(app);
        }
        if (action_result.stop_sample) {
            app.audio_player.stop();
        }
        if (action_result.delete_wave) {
            deleteWave(app, action_result.wave_to_delete);
        }
    }

    // File bar at bottom; status bar stacked directly above it (not overlapping).
    const file_bar_y = height - L.file_bar_height;
    const status_bar_y = file_bar_y - L.status_bar_height;
    const file_action = ui.drawFileBar(r, &app.editor_ui, 0, file_bar_y, width, &app.project);
    if (file_action.needs_open) {
        // Return to startup screen to select a different folder
        app.editor_ui.enterStartup();
    }
    if (file_action.needs_reload) {
        loadProject(app);
    }
    if (file_action.needs_save) {
        saveProject(app);
    }

    ui.drawStatusBar(r, status_bar_y, width, &app.project, &app.editor_ui);

    // Modals
    const center_x = @divFloor(width, 2);
    const center_y = @divFloor(height, 2);

    if (app.editor_ui.show_sample_browser) {
        const sample_action = ui.drawSampleBrowser(r, &app.editor_ui, center_x, center_y);
        if (sample_action.scan_path) {
            ui.applySampleBrowserPathInput(&app.editor_ui);
            scanSampleDirectory(app);
        }
        if (sample_action.play_selected) {
            playSelectedSample(app);
        }
        if (sample_action.load_selected) {
            loadSelectedSample(app);
        }
        if (sample_action.load_all) {
            loadAllSamplesFromBrowser(app);
        }
        if (sample_action.close) {
            app.editor_ui.closeSampleBrowser();
            app.audio_player.stop();
        }
    }

    // Wave editor modal
    if (app.editor_ui.show_wave_editor) {
        const wave_idx = app.editor_ui.wave_editor.wave_index;
        if (wave_idx < app.project.sample_library.count) {
            const sample = &app.project.sample_library.samples[wave_idx];
            const wave_action = ui.drawWaveEditor(r, &app.editor_ui, center_x, center_y, sample);

            if (wave_action.play_preview) {
                // Play the sample with current start/end (for now just play the whole sample)
                const sample_path = sample.getPath();
                if (sample_path.len > 0) {
                    app.audio_player.playFile(sample_path, &app.current_sample) catch {};
                }
            }
            if (wave_action.save) {
                // Apply wave editor changes to the sample
                app.editor_ui.applyWaveEditorChanges(sample);
            }
            if (wave_action.close) {
                app.editor_ui.closeWaveEditor();
            }
        } else {
            app.editor_ui.closeWaveEditor();
        }
    }

    if (app.editor_ui.main_tab == .global_settings) {
        var global_dropdown_buf: [48]u8 = undefined;
        ui.drawU8ValueDropdownPopup(r, &app.editor_ui, &global_dropdown_buf);
    } else if (app.editor_ui.main_tab == .kit_editor) {
        const kit = app.project.currentKit();
        const pad = kit.getPad(app.editor_ui.selected_pad);
        // Value picker popups (pad/kit enum fields)
        ui.drawDropdownPopup(r, &app.editor_ui, kit, pad);

        // Draw context menus (on top of most elements)
        _ = ui.drawPadContextMenu(r, &app.editor_ui, kit);
    }

    // Wave context menu
    const wave_menu_action = ui.drawWaveContextMenu(r, &app.editor_ui, &app.project);
    if (wave_menu_action.play_wave) {
        playWaveSample(app, app.editor_ui.context_menu.wave);
    }
    if (wave_menu_action.open_editor) {
        const wave_idx = app.editor_ui.context_menu.wave;
        if (wave_idx < app.project.sample_library.count) {
            const sample = &app.project.sample_library.samples[wave_idx];
            app.editor_ui.openWaveEditor(wave_idx, sample);

            // Load waveform data
            const sample_path = sample.getPath();
            if (sample_path.len > 0) {
                app.audio_player.loadWaveformData(
                    sample_path,
                    &app.editor_ui.wave_editor.waveform_data,
                    &app.editor_ui.wave_editor.total_samples,
                    &app.editor_ui.wave_editor.sample_rate,
                    &app.editor_ui.wave_editor.channels,
                ) catch {};
                app.editor_ui.wave_editor.waveform_loaded = true;

                // Set end point to total samples if not set
                if (app.editor_ui.wave_editor.end_point == 0) {
                    app.editor_ui.wave_editor.end_point = app.editor_ui.wave_editor.total_samples;
                }
            }
        }
    }
    if (wave_menu_action.delete_wave) {
        deleteWave(app, wave_menu_action.wave_to_delete);
    }

    // Draw drag indicator last (on top of everything)
    ui.drawDragIndicator(r, &app.editor_ui);

    r.present();
}

test "project initialization" {
    var project = models.Project.init();
    try std.testing.expect(project.kit_count == 1);
    try std.testing.expectEqualStrings("Untitled Project", project.getName());
}

test "kit operations" {
    var project = models.Project.init();
    try std.testing.expect(project.addKit());
    try std.testing.expect(project.kit_count == 2);
    try std.testing.expect(project.deleteKit(1));
    try std.testing.expect(project.kit_count == 1);
    try std.testing.expect(!project.deleteKit(0));
}

test "pad sample loading" {
    var pad = models.Pad.init();
    try std.testing.expect(!pad.has_sample);
    pad.loadSample("Test Sample", "/path/to/sample.wav");
    try std.testing.expect(pad.has_sample);
    try std.testing.expectEqualStrings("Test Sample", pad.sample.getName());
    pad.clearSample();
    try std.testing.expect(!pad.has_sample);
}
