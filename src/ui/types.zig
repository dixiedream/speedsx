/// UI type definitions and constants
const std = @import("std");
const sdl = @import("../sdl.zig");
const c = sdl.c;
const models = @import("../models.zig");

/// Layout constants for consistent UI sizing
pub const Layout = struct {
    /// Logical render / layout coordinate system (SDL logical presentation).
    pub const design_width: i32 = 1100;
    pub const design_height: i32 = 720;

    /// Matches bitmap font tiers in [`renderer.zig`](renderer.zig).
    pub const font_char_height: i32 = 6;
    pub const font_scale_small: i32 = 1;
    pub const font_line_small: i32 = font_char_height * font_scale_small;
    pub const font_scale_normal: i32 = 2;
    pub const font_scale_large: i32 = 3;
    pub const font_line_normal: i32 = font_char_height * font_scale_normal;
    pub const font_line_large: i32 = font_char_height * font_scale_large;
    pub const label_gap: i32 = 4;
    /// Distance from control top edge to where the label is drawn (label sits above).
    pub const label_above: i32 = font_line_small + label_gap;
    pub const control_height: i32 = font_line_small + 8;
    pub const slider_height: i32 = 10;
    /// Width reserved to the right of a slider track for numeric labels.
    pub const slider_value_width: i32 = 44;
    pub const row_gap: i32 = 10;
    pub const labeled_row_height: i32 = label_above + control_height + row_gap;
    pub const labeled_slider_row_height: i32 = label_above + slider_height + row_gap + 6;
    pub const labeled_field_row_height: i32 = label_above + control_height + row_gap;
    pub const section_title_height: i32 = font_line_small + 8;
    pub const inline_field_row_height: i32 = font_line_small + 6 + control_height + row_gap;
    pub const inline_slider_row_height: i32 = font_line_small + 4 + slider_height + row_gap;
    pub const dropdown_item_height: i32 = control_height + 4;

    // Window and content
    pub const toolbar_height: i32 = 44;
    pub const status_bar_height: i32 = 26;
    pub const file_bar_height: i32 = 50;
    pub const content_y: i32 = 50;

    // Main pad grid
    pub const pad_size: i32 = 90;
    pub const pad_gap: i32 = 8;
    pub const pad_grid_width: i32 = pad_size * 3 + pad_gap * 2; // 286
    pub const pad_grid_height: i32 = pad_size * 3 + pad_gap * 2; // 286
    pub const grid_offset_x: i32 = 30; // Gap between left panel and grid
    pub const grid_offset_y: i32 = 45; // Gap from content_y to grid

    // Auxiliary pads (triggers & footswitches)
    pub const aux_pad_width: i32 = 72;
    pub const aux_pad_height: i32 = control_height;
    pub const aux_pad_gap: i32 = 6;

    // Panels
    pub const left_panel_x: i32 = 15;
    pub const left_panel_width: i32 = 200;
    pub const wave_list_width: i32 = 140;
    pub const kit_list_width: i32 = 150;
    pub const right_panel_gap: i32 = 34; // Gap between grid and right panels
    pub const right_margin: i32 = 8;
    pub const wave_kit_column_gap: i32 = 6;

    // Buttons
    pub const button_height: i32 = control_height;
    pub const action_button_height: i32 = control_height + 6;
    pub const button_gap: i32 = 4;

    /// Vertical space reserved above the status bar for main tab content.
    pub const main_view_bottom_inset: i32 = 16;
    pub const global_viewport_bottom_reserve: i32 = 4;

    pub fn mainViewHeight(window_height: i32) i32 {
        return window_height - content_y - status_bar_height - file_bar_height - main_view_bottom_inset;
    }

    /// Vertical space used by the kit editor action button grid.
    pub fn kitActionButtonsBlockHeight() i32 {
        const rows: i32 = 6;
        return rows * (action_button_height + button_gap) + row_gap;
    }

    // List items
    pub const list_item_height: i32 = font_line_small + 8;
    pub const list_header_height: i32 = font_line_small + 10;
    pub const list_padding: i32 = 8;

    pub const wave_list_panel_height: i32 = 360;
    pub const kit_list_panel_height: i32 = 260;
    pub const wave_list_panel_width: i32 = wave_list_width;
    pub const kit_list_panel_width: i32 = kit_list_width;

    // Modals
    pub const modal_padding: i32 = 12;
    pub const modal_close_size: i32 = control_height;

    pub const action_button_min_width: i32 = 74;

    /// Space reserved on the right of a scroll viewport for the scrollbar thumb.
    pub const scrollbar_gutter: i32 = 12;
    pub const scrollbar_width: i32 = 4;

    // Global settings panel header layout
    pub const global_settings_padding: i32 = 10;
    pub const global_settings_title_tab_gap: i32 = 14;
    pub const global_settings_tab_content_gap: i32 = 12;
    pub const global_settings_field_max_width: i32 = 200;
};

// Color scheme (dark theme)
pub const Colors = struct {
    pub const background: u32 = 0xFF1A1A1E; // Dark background
    pub const panel: u32 = 0xFF252528; // Dark panel
    pub const panel_light: u32 = 0xFF303035; // Slightly lighter panel
    pub const accent: u32 = 0xFF5090E0; // Blue accent
    pub const accent_hover: u32 = 0xFF70B0FF;
    pub const accent_dark: u32 = 0xFF3070C0;
    pub const text: u32 = 0xFFE8E8EC; // Light text
    pub const text_dim: u32 = 0xFF808088; // Dimmed text
    pub const pad_empty: u32 = 0xFF2A2A30; // Empty pad
    pub const pad_loaded: u32 = 0xFFA02828; // Loaded pad (dark red)
    pub const pad_playing: u32 = 0xFF28A028; // Playing flash (green)
    pub const pad_selected: u32 = 0xFFE04040; // Selected pad border (red)
    pub const border: u32 = 0xFF404048; // Dark border
    pub const slider_bg: u32 = 0xFF1E1E22; // Slider background
    pub const slider_fill: u32 = 0xFF4080D0; // Slider fill (blue)
    pub const button_green: u32 = 0xFF2A8A2A; // Green button (Open)

    pub fn setRenderColor(renderer: *c.SDL_Renderer, col: u32) void {
        _ = c.SDL_SetRenderDrawColor(
            renderer,
            @truncate((col >> 16) & 0xFF),
            @truncate((col >> 8) & 0xFF),
            @truncate(col & 0xFF),
            @truncate((col >> 24) & 0xFF),
        );
    }
};

/// Text field identifiers
pub const TextFieldId = enum {
    none,
    kit_name,
    kit_sub_name,
    kit_tempo,
    startup_path,
    sample_browser_path,
    kit_chain_name,
};

/// Drag and drop types
pub const DragType = enum {
    none,
    wave, // Dragging a wave/sample
};

/// Drop target type
pub const DropTarget = enum {
    none,
    pad_main, // Drop as main wave
    pad_sub, // Drop as sub wave
    /// Left panel Main "Wave" field — uses `EditorUI.selected_pad`
    kit_settings_main_wave,
    /// Left panel "SubWave" field — uses `EditorUI.selected_pad`
    kit_settings_sub_wave,
};

/// Screen rects for Wave / SubWave drop zones in kit settings (updated each frame while visible)
pub const KitSettingsWaveDropZones = struct {
    main_valid: bool = false,
    main_x: i32 = 0,
    main_y: i32 = 0,
    main_w: i32 = 0,
    main_h: i32 = 0,
    sub_valid: bool = false,
    sub_x: i32 = 0,
    sub_y: i32 = 0,
    sub_w: i32 = 0,
    sub_h: i32 = 0,

    pub fn reset(self: *KitSettingsWaveDropZones) void {
        self.main_valid = false;
        self.sub_valid = false;
    }
};

/// Application state enum
pub const AppState = enum {
    startup, // Startup screen - choose configuration path
    editor, // Main editor view
};

/// Mouse and input state
pub const InputState = struct {
    mouse_x: i32 = 0,
    mouse_y: i32 = 0,
    mouse_down: bool = false,
    mouse_clicked: bool = false,
    mouse_double_clicked: bool = false,
    mouse_right_clicked: bool = false,
    /// SDL key modifier mask (e.g. KMOD_SHIFT) from SDL_GetModState, updated each frame
    key_mod: u16 = 0,
};

/// Text input/editing state
pub const TextInputState = struct {
    focused_field: TextFieldId = .none,
    input_buffer: [64]u8 = @splat(0),
    input_len: u8 = 0,
    cursor_pos: u8 = 0,
    selection_start: u8 = 0,
    selection_end: u8 = 0,
    selection_anchor: u8 = 0,
    has_selection: bool = false,
    cursor_blink: f32 = 0,
    text_field_clicked_this_frame: bool = false,
};

/// Drag and drop state
pub const DragDropState = struct {
    drag_type: DragType = .none,
    drag_wave_index: u16 = 0,
    drag_wave_name: [64]u8 = @splat(0),
    drag_wave_name_len: u8 = 0,
    drag_start_x: i32 = 0,
    drag_start_y: i32 = 0,
    is_dragging: bool = false,
    drop_target: DropTarget = .none,
    drop_target_pad: u8 = 0,
};

/// Primary editor view (toolbar)
pub const EditorMainTab = enum {
    kit_editor,
    global_settings,
    kit_chains,
};

/// Global settings sub-tab (SPD-SX menu groups)
pub const GlobalSettingsCategory = enum {
    system,
    display,
    midi,
    click,
    audio,
    trigger,
    control,
    master_fx,

    pub fn label(self: GlobalSettingsCategory) []const u8 {
        return switch (self) {
            .system => "System",
            .display => "Display",
            .midi => "MIDI",
            .click => "Click",
            .audio => "Audio",
            .trigger => "Trigger",
            .control => "Control",
            .master_fx => "Master FX",
        };
    }

    pub const tab_count: usize = 8;

    pub fn count() usize {
        return tab_count;
    }
};

/// Scroll state for lists
pub const ScrollState = struct {
    wave_list_scroll: i32 = 0,
    kit_list_scroll: i32 = 0,
    kit_chains_chain_scroll: i32 = 0,
    kit_chains_steps_scroll: i32 = 0,
    kit_chains_kits_scroll: i32 = 0,
    left_panel_scroll: i32 = 0,
    global_settings_scroll: i32 = 0,
    wave_list_bounds: ScrollBounds = .{},
    kit_list_bounds: ScrollBounds = .{},
    left_panel_bounds: ScrollBounds = .{},
    global_settings_bounds: ScrollBounds = .{},
    kit_chains_chain_bounds: ScrollBounds = .{},
    kit_chains_steps_bounds: ScrollBounds = .{},
    kit_chains_kits_bounds: ScrollBounds = .{},
    wave_list_max_scroll: i32 = 0,
    kit_list_max_scroll: i32 = 0,
    left_panel_max_scroll: i32 = 0,
    global_settings_max_scroll: i32 = 0,
    kit_chains_chain_max_scroll: i32 = 0,
    kit_chains_steps_max_scroll: i32 = 0,
    kit_chains_kits_max_scroll: i32 = 0,
};

/// Scroll bounds rectangle
pub const ScrollBounds = struct {
    x: i32 = 0,
    y: i32 = 0,
    w: i32 = 0,
    h: i32 = 0,
};

/// Identifies which enum/bool field has its option list open
pub const DropdownFieldId = enum {
    none,
    pad_link,
    pad_link_target,
    mute_group,
    tempo_sync,
    loop_mode,
    trigger_mode,
    dynamics,
    poly_mono,
    output_assign,
    reverse,
    midi_channel,
    midi_ext_ctrl,
    fx1_switch,
    fx1_type,
    fx2_switch,
    fx2_type,
    /// Global settings (and other) u8 fields with a scrollable option list
    u8_value,
};

/// How to label each option in a u8_value dropdown popup
pub const U8DropdownLabelMode = enum {
    table,
    level,
    midi_cc,
    midi_channel,
    eq_gain_db,
    lcd_scale,
    sensitivity,
    click_pan,
    startup_kit,
    wave_index,
    preset_index,
    xtalk_percent,
};

/// Open select-style dropdown popup (one at a time)
pub const DropdownPopupState = struct {
    open: bool = false,
    field_id: DropdownFieldId = .none,
    anchor_x: i32 = 0,
    anchor_y: i32 = 0,
    anchor_w: i32 = 0,
    anchor_h: i32 = 0,
    x: i32 = 0,
    y: i32 = 0,
    w: i32 = 0,
    item_count: u8 = 0,
    scroll: i32 = 0,
    max_scroll: i32 = 0,
    u8_target: ?*u8 = null,
    u8_min: u8 = 0,
    u8_max: u8 = 0,
    u8_label_mode: U8DropdownLabelMode = .table,
    u8_option_labels: []const []const u8 = &.{},
};

/// Context menu type
pub const ContextMenuType = enum {
    none,
    pad,
    wave,
};

/// Context menu state
pub const ContextMenuState = struct {
    open: bool = false,
    menu_type: ContextMenuType = .none,
    x: i32 = 0,
    y: i32 = 0,
    pad: u8 = 0,
    wave: u16 = 0,
};

/// Clipboard state for copy/paste
pub const ClipboardState = struct {
    pad: ?models.Pad = null,
};

/// Sample file entry for browser
pub const SampleFileEntry = struct {
    name: models.BoundedString(64) = .{},
    path: models.BoundedString(256) = .{},

    pub fn getName(self: *const SampleFileEntry) []const u8 {
        return self.name.get();
    }

    pub fn getPath(self: *const SampleFileEntry) []const u8 {
        return self.path.get();
    }

    pub fn setName(self: *SampleFileEntry, new_name: []const u8) void {
        self.name.set(new_name);
    }

    pub fn setPath(self: *SampleFileEntry, new_path: []const u8) void {
        self.path.set(new_path);
    }
};

/// Sample browser modal state
pub const SampleBrowserState = struct {
    path: models.BoundedString(256) = .{},
    files: [128]SampleFileEntry = undefined,
    file_count: u16 = 0,
    /// Inclusive range [sel_start, sel_end]; shift+click extends from shift_anchor
    sel_start: u16 = 0,
    sel_end: u16 = 0,
    shift_anchor: u16 = 0,
    scroll: i32 = 0,
    max_scroll: i32 = 0,
    scanning: bool = false,
    error_msg: models.BoundedString(64) = .{},
    path_initialized: bool = false,

    pub fn getPath(self: *const SampleBrowserState) []const u8 {
        return self.path.get();
    }

    pub fn setPath(self: *SampleBrowserState, new_path: []const u8) void {
        self.path.set(new_path);
        self.path_initialized = true;
    }

    pub fn getError(self: *const SampleBrowserState) []const u8 {
        return self.error_msg.get();
    }

    pub fn setError(self: *SampleBrowserState, msg: []const u8) void {
        self.error_msg.set(msg);
    }

    pub fn clearError(self: *SampleBrowserState) void {
        self.error_msg.clear();
    }

    pub fn addFile(self: *SampleBrowserState, name: []const u8, file_path: []const u8) bool {
        if (self.file_count >= 128) return false;

        var entry = &self.files[self.file_count];
        entry.setName(name);
        entry.setPath(file_path);

        self.file_count += 1;
        return true;
    }

    pub fn getSelectedFile(self: *const SampleBrowserState) ?*const SampleFileEntry {
        if (self.file_count == 0 or self.sel_start >= self.file_count) return null;
        return &self.files[self.sel_start];
    }

    /// Initialize path with home directory if not already set
    pub fn initializeDefaultPath(self: *SampleBrowserState) void {
        if (self.path_initialized) return;

        // Try to get home directory from environment
        // Linux/macOS: HOME, Windows: USERPROFILE
        const home = if (std.c.getenv("HOME")) |h| std.mem.span(h) else if (std.c.getenv("USERPROFILE")) |h| std.mem.span(h) else "/";

        self.path.set(home);
        self.path_initialized = true;
    }
};

/// Action result types
pub const SampleBrowserAction = struct {
    scan_path: bool = false,
    play_selected: bool = false,
    load_selected: bool = false,
    load_all: bool = false,
    close: bool = false,
};

pub const KitChainAction = struct {
    close: bool = false,
};

pub const ActionButtonsResult = struct {
    play_sample: bool = false,
    stop_sample: bool = false,
    import_sample: bool = false,
    delete_wave: bool = false,
    wave_to_delete: u16 = 0,
};

pub const FileBarAction = struct {
    needs_open: bool = false, // Open a different folder (go to startup)
    needs_reload: bool = false, // Reload current configuration
    needs_save: bool = false,
};

pub const StartupAction = enum {
    none,
    open_project, // User clicked Open - load from path
    new_project, // User clicked New Project - start fresh
};

/// Wave editor modal state
pub const WaveEditorState = struct {
    wave_index: u16 = 0, // Index in sample library
    waveform_data: [512]i16 = @splat(0), // Downsampled waveform for display
    waveform_loaded: bool = false,
    total_samples: u32 = 0, // Total samples in the file
    sample_rate: u32 = 44100,
    channels: u8 = 2,

    // Editable parameters
    start_point: u32 = 0, // Start point in samples
    end_point: u32 = 0, // End point in samples
    tempo: u16 = 0, // BPM * 10 (0 = not set)
    beat: u8 = 0,
    measure: u8 = 0,
    tag: u8 = 1, // Tag category (1-12)

    // UI state
    dragging_start: bool = false,
    dragging_end: bool = false,
    zoom_level: u8 = 1, // 1 = full view, higher = zoomed in
    scroll_offset: u32 = 0, // For zoomed view

    pub fn reset(self: *WaveEditorState) void {
        self.wave_index = 0;
        self.waveform_loaded = false;
        self.total_samples = 0;
        self.start_point = 0;
        self.end_point = 0;
        self.tempo = 0;
        self.beat = 0;
        self.measure = 0;
        self.tag = 1;
        self.dragging_start = false;
        self.dragging_end = false;
        self.zoom_level = 1;
        self.scroll_offset = 0;
        @memset(&self.waveform_data, 0);
    }

    /// Get start point as a normalized position (0.0 to 1.0)
    pub fn getStartNormalized(self: *const WaveEditorState) f32 {
        if (self.total_samples == 0) return 0.0;
        return @as(f32, @floatFromInt(self.start_point)) / @as(f32, @floatFromInt(self.total_samples));
    }

    /// Get end point as a normalized position (0.0 to 1.0)
    pub fn getEndNormalized(self: *const WaveEditorState) f32 {
        if (self.total_samples == 0) return 1.0;
        return @as(f32, @floatFromInt(self.end_point)) / @as(f32, @floatFromInt(self.total_samples));
    }

    /// Set start point from normalized position
    pub fn setStartFromNormalized(self: *WaveEditorState, norm: f32) void {
        const clamped = std.math.clamp(norm, 0.0, 1.0);
        self.start_point = @intFromFloat(clamped * @as(f32, @floatFromInt(self.total_samples)));
        // Ensure start < end
        if (self.start_point >= self.end_point and self.end_point > 0) {
            self.start_point = self.end_point - 1;
        }
    }

    /// Set end point from normalized position
    pub fn setEndFromNormalized(self: *WaveEditorState, norm: f32) void {
        const clamped = std.math.clamp(norm, 0.0, 1.0);
        self.end_point = @intFromFloat(clamped * @as(f32, @floatFromInt(self.total_samples)));
        // Ensure end > start
        if (self.end_point <= self.start_point) {
            self.end_point = self.start_point + 1;
        }
    }

    /// Get duration in milliseconds
    pub fn getDurationMs(self: *const WaveEditorState) u32 {
        if (self.sample_rate == 0 or self.total_samples == 0) return 0;
        const samples = if (self.end_point > self.start_point)
            self.end_point - self.start_point
        else
            self.total_samples;
        return @intCast((@as(u64, samples) * 1000) / self.sample_rate);
    }
};

/// Wave editor action results
pub const WaveEditorAction = struct {
    close: bool = false,
    save: bool = false, // Apply changes to the sample
    play_preview: bool = false, // Play the sample with current start/end
};

/// Wave context menu action result
pub const WaveContextMenuAction = struct {
    play_wave: bool = false,
    open_editor: bool = false,
    delete_wave: bool = false,
    wave_to_delete: u16 = 0,
};

/// Wave list panel action (e.g. double-click play)
pub const WaveListPanelAction = struct {
    play_wave: bool = false,
    wave_index: u16 = 0,
};

/// File drop from host OS state
pub const FileDropState = struct {
    /// Whether a file was just dropped this frame
    has_drop: bool = false,
    /// The path of the dropped file
    path: models.BoundedString(512) = .{},
    /// Mouse position when drop occurred
    drop_x: i32 = 0,
    drop_y: i32 = 0,

    /// Record a file drop event
    pub fn recordDrop(self: *FileDropState, file_path: []const u8, mouse_x: i32, mouse_y: i32) void {
        self.has_drop = true;
        self.path.set(file_path);
        self.drop_x = mouse_x;
        self.drop_y = mouse_y;
    }

    /// Get the dropped file path
    pub fn getPath(self: *const FileDropState) []const u8 {
        return self.path.get();
    }

    /// Clear the drop state (call after handling)
    pub fn clear(self: *FileDropState) void {
        self.has_drop = false;
        self.path.clear();
    }

    /// Check if the dropped file is a directory (for configuration path)
    pub fn isDirectory(self: *const FileDropState, io: std.Io) bool {
        const path = self.getPath();
        if (path.len == 0) return false;

        var dir = std.Io.Dir.openDirAbsolute(io, path, .{}) catch return false;
        dir.close(io);
        return true;
    }

    /// Check if the dropped file is an audio file
    pub fn isAudioFile(self: *const FileDropState) bool {
        const path = self.getPath();
        if (path.len == 0) return false;

        // Check file extension
        const lower_check = struct {
            fn check(p: []const u8, ext: []const u8) bool {
                if (p.len < ext.len) return false;
                const suffix = p[p.len - ext.len ..];
                for (suffix, ext) |c1, c2| {
                    const lower1 = if (c1 >= 'A' and c1 <= 'Z') c1 + 32 else c1;
                    if (lower1 != c2) return false;
                }
                return true;
            }
        }.check;

        return lower_check(path, ".wav") or
            lower_check(path, ".aiff") or
            lower_check(path, ".aif");
    }

    /// Get the filename from the path
    pub fn getFilename(self: *const FileDropState) []const u8 {
        const path = self.getPath();
        if (path.len == 0) return "";

        // Find last separator
        var last_sep: usize = 0;
        for (path, 0..) |ch, i| {
            if (ch == '/' or ch == '\\') {
                last_sep = i + 1;
            }
        }

        if (last_sep >= path.len) return "";
        return path[last_sep..];
    }
};
