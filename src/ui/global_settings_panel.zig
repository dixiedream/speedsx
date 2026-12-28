const std = @import("std");
const models = @import("../models.zig");
const types = @import("types.zig");
const renderer = @import("renderer.zig");
const state = @import("state.zig");
const widgets = @import("widgets.zig");
const cli_sysparam = @import("../cli/sysparam.zig");

const Colors = types.Colors;
const Renderer = renderer.Renderer;
const EditorUI = state.EditorUI;
const GlobalSettingsCategory = types.GlobalSettingsCategory;
const drawButton = widgets.drawButton;
const drawSlider = widgets.drawSlider;
const drawToggle = widgets.drawToggle;
const drawScrollbar = widgets.drawScrollbar;

const row_h: i32 = 30;
const slider_w: i32 = 200;

fn categoryContentHeight(cat: GlobalSettingsCategory) i32 {
    return switch (cat) {
        .system => row_h * 10,
        .display => row_h * 6,
        .midi => row_h * 10,
        .click => row_h * 7,
        .audio => row_h * 4,
        .trigger => 52 + row_h * 14,
        .control => row_h * 18,
        .master_fx => row_h * 7 + (14 + row_h * (1 + cli_sysparam.FX_BLOCK_PRM_COUNT)) * 4,
    };
}

fn drawCategoryTabs(r: *Renderer, ui: *EditorUI, x: i32, y: i32, width: i32) void {
    const cat_count = GlobalSettingsCategory.count();
    const tab_w: i32 = @min(72, @divFloor(width, @as(i32, @intCast(cat_count))) - 4);
    var tab_x = x;
    var i: usize = 0;
    while (i < cat_count) : (i += 1) {
        const cat: GlobalSettingsCategory = @enumFromInt(i);
        const active = ui.global_category == cat;
        if (drawButton(r, ui, tab_x, y, tab_w, 22, cat.label(), true)) {
            if (ui.global_category != cat) {
                ui.scroll.global_settings_scroll = 0;
            }
            ui.global_category = cat;
        }
        if (active) {
            r.fillRect(tab_x, y + 20, tab_w, 2, Colors.accent);
        }
        tab_x += tab_w + 4;
    }
}

fn drawU8Slider(r: *Renderer, ui: *EditorUI, x: i32, y: i32, label: []const u8, value: *u8, min: u8, max: u8) i32 {
    drawSlider(r, ui, x, y + 14, slider_w, 8, value, min, max, label);
    return row_h;
}

fn drawBoolToggle(r: *Renderer, ui: *EditorUI, x: i32, y: i32, label: []const u8, value: *bool) i32 {
    drawToggle(r, ui, x, y + 8, value, label);
    return row_h;
}

fn drawSignedByteSlider(r: *Renderer, ui: *EditorUI, x: i32, y: i32, label: []const u8, value: *i8, min: i8, max: i8) i32 {
    const range: i16 = max - min;
    var uval: u8 = @intCast(@max(0, @min(255, @as(i16, value.*) - min)));
    drawSlider(r, ui, x, y + 14, slider_w, 8, &uval, 0, @intCast(@min(255, range)), label);
    value.* = @intCast(@as(i16, min) + uval);
    return row_h;
}

fn isVisible(elem_y: i32, elem_h: i32, view_y: i32, view_h: i32) bool {
    return elem_y + elem_h > view_y and elem_y < view_y + view_h;
}

fn drawPrmBlock(r: *Renderer, ui: *EditorUI, x: i32, y: *i32, label: []const u8, typ: *u8, prms: *[cli_sysparam.FX_BLOCK_PRM_COUNT]u8, view_y: i32, view_h: i32) void {
    const block_y = y.*;
    if (isVisible(block_y, 14, view_y, view_h)) {
        r.drawTextSmall(label, x, block_y, Colors.text);
    }
    y.* += 14;
    if (isVisible(y.*, row_h, view_y, view_h)) {
        _ = drawU8Slider(r, ui, x, y.*, "Type", typ, 0, 127);
    }
    y.* += row_h;
    var i: usize = 0;
    while (i < cli_sysparam.FX_BLOCK_PRM_COUNT) : (i += 1) {
        if (isVisible(y.*, row_h, view_y, view_h)) {
            var buf: [24]u8 = undefined;
            const prm_label = std.fmt.bufPrint(&buf, "Prm {d}", .{i}) catch "Prm";
            _ = drawU8Slider(r, ui, x, y.*, prm_label, &prms[i], 0, 127);
        }
        y.* += row_h;
    }
}

fn drawCategoryContent(
    r: *Renderer,
    ui: *EditorUI,
    x: i32,
    y: *i32,
    global: *models.GlobalSettings,
    view_y: i32,
    view_h: i32,
) void {
    const setup = &global.setup;
    const sys = &global.sys;
    const me = &global.master_effect;

    switch (ui.global_category) {
        .system => {
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Startup Kit", &setup.startup_kit, 0, 99);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) {
                var apo: bool = setup.auto_power_off != 0;
                _ = drawBoolToggle(r, ui, x, y.*, "Auto Power Off", &apo);
                setup.auto_power_off = if (apo) 1 else 0;
            }
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "USB Dev Mode", &setup.usb_dev_mode, 0, 2);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Pad Lock", &setup.pad_lock, 0, 1);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "System Gain", &sys.system_gain, 0, 4);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Sub Out Level", &sys.sub_out_level, 0, 127);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "FS1 Polarity", &setup.fs1_porality, 0, 1);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "FS2 Polarity", &setup.fs2_porality, 0, 1);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Kit Chain SW", &sys.kit_chain_sw, 0, 1);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Kit Chain Bank", &sys.kit_chain_bank, 0, 7);
            y.* += row_h;
        },
        .display => {
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "LCD Contrast", &setup.lcd_contrast, 0, 7);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "LCD Bright", &setup.lcd_bright, 0, 7);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Pad Illumination", &setup.pad_illumi, 0, 1);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Tempo Indicator", &setup.tempo_indi, 0, 1);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Display Mode", &setup.disp_mode, 0, 2);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Multi View", &setup.multi_view, 0, 1);
            y.* += row_h;
        },
        .midi => {
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "MIDI Ch (0=Ch1)", &setup.midi_ch, 0, 15);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "MIDI Sync", &setup.midi_sync, 0, 2);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) {
                var loc: bool = setup.local_ctrl != 0;
                _ = drawBoolToggle(r, ui, x, y.*, "Local Control", &loc);
                setup.local_ctrl = if (loc) 1 else 0;
            }
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) {
                var st: bool = setup.soft_thru != 0;
                _ = drawBoolToggle(r, ui, x, y.*, "Soft Thru", &st);
                setup.soft_thru = if (st) 1 else 0;
            }
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "MIDI PC Ctrl", &setup.midi_pc_ctrl, 0, 1);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "MIDI CC Ctrl", &setup.midi_cc_ctrl, 0, 1);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "USB MIDI Thru", &setup.usb_midi_thru, 0, 1);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "MEfct CC Sel", &setup.mefct_cc_sel, 0, 127);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "MEfct CC Knob 1", &setup.mefct_cc_knob1, 0, 127);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "MEfct CC Knob 2", &setup.mefct_cc_knob2, 0, 127);
            y.* += row_h;
        },
        .click => {
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Click Snd Grp", &sys.click_snd_grp, 0, 9);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Click Snd", &sys.click_snd, 0, 127);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Click Wave", &sys.click_wv, 0, 127);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Click Interval", &sys.click_interval, 0, 127);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Click Pan", &sys.click_pan, 0, 30);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Click Assign", &sys.click_asgn, 0, 2);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Click Level", &sys.click_level, 0, 127);
            y.* += row_h;
        },
        .audio => {
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Audio In Level", &sys.aud_in_level, 0, 127);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Audio In Assign", &sys.aud_in_asgn, 0, 2);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Global FX2 Assign", &sys.fx2_asgn, 0, 2);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "USB Audio In Level", &sys.usbd_aud_in_level, 0, 127);
            y.* += row_h;
        },
        .trigger => {
            if (isVisible(y.*, 16, view_y, view_h)) {
                r.drawTextSmall("Select pad:", x, y.*, Colors.text_dim);
            }
            y.* += 16;
            var pi: u8 = 0;
            while (pi < 13) : (pi += 1) {
                const bx = x + @as(i32, pi % 7) * 52;
                const by = y.* + @as(i32, pi / 7) * 24;
                if (isVisible(by, 20, view_y, view_h)) {
                    var lbl: [8]u8 = undefined;
                    const name = if (pi < 9)
                        std.fmt.bufPrint(&lbl, "Pad {d}", .{pi + 1}) catch "?"
                    else
                        std.fmt.bufPrint(&lbl, "Ext {d}", .{pi - 8}) catch "?";
                    if (drawButton(r, ui, bx, by, 48, 20, name, true)) {
                        ui.global_trigger_pad = pi;
                    }
                    if (ui.global_trigger_pad == pi) {
                        r.drawRect(bx, by, 48, 20, Colors.accent);
                    }
                }
            }
            y.* += 52;

            if (ui.global_trigger_pad < cli_sysparam.NUM_INT_PADS) {
                const pad = &setup.int_pads[ui.global_trigger_pad];
                if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Sensitivity", &pad.sens, 0, 15);
                y.* += row_h;
                if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Threshold", &pad.threshold, 0, 31);
                y.* += row_h;
                if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Curve", &pad.curve, 0, 4);
                y.* += row_h;
            } else {
                const ext_idx = ui.global_trigger_pad - cli_sysparam.NUM_INT_PADS;
                if (ext_idx < cli_sysparam.NUM_EXT_PADS) {
                    const pad = &setup.ext_pads[ext_idx];
                    if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Input Mode", &pad.input_mode, 0, 2);
                    y.* += row_h;
                    if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Pad Type", &pad.pad_type, 0, 15);
                    y.* += row_h;
                    if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Sensitivity", &pad.sens, 0, 15);
                    y.* += row_h;
                    if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Threshold", &pad.threshold, 0, 31);
                    y.* += row_h;
                    if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Curve", &pad.curve, 0, 4);
                    y.* += row_h;
                    if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Scan Time", &pad.scan_time, 0, 31);
                    y.* += row_h;
                    if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Retrig Cancel", &pad.retrig_cxl, 0, 16);
                    y.* += row_h;
                    if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Mask Time", &pad.mask_time, 0, 16);
                    y.* += row_h;
                    if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Crosstalk Cxl", &pad.xtalk_cxl, 0, 64);
                    y.* += row_h;
                    if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Rim Adjust", &pad.rim_adjust, 0, 20);
                    y.* += row_h;
                    if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Rim Gain", &pad.rim_gain, 0, 15);
                    y.* += row_h;
                    if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Noise Cancel", &pad.noise_cxl, 0, 1);
                    y.* += row_h;
                }
            }
        },
        .control => {
            var pad_ci: u8 = 0;
            while (pad_ci < 9) : (pad_ci += 1) {
                if (isVisible(y.*, row_h, view_y, view_h)) {
                    var buf: [20]u8 = undefined;
                    const lbl = std.fmt.bufPrint(&buf, "Pad {d} Ctrl", .{pad_ci + 1}) catch "Pad";
                    _ = drawU8Slider(r, ui, x, y.*, lbl, &sys.pad_ctrl_pad[pad_ci], 0, 15);
                }
                y.* += row_h;
            }
            var ext_ci: u8 = 0;
            while (ext_ci < 4) : (ext_ci += 1) {
                if (isVisible(y.*, row_h, view_y, view_h)) {
                    var buf: [20]u8 = undefined;
                    const lbl = std.fmt.bufPrint(&buf, "Ext {d} Ctrl", .{ext_ci + 1}) catch "Ext";
                    _ = drawU8Slider(r, ui, x, y.*, lbl, &sys.pad_ctrl_ext[ext_ci], 0, 15);
                }
                y.* += row_h;
            }
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "FS1 Ctrl", &sys.pad_ctrl_fs1, 0, 15);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "FS2 Ctrl", &sys.pad_ctrl_fs2, 0, 15);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "V-Link Mode", &sys.vlink_mode, 0, 2);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawSignedByteSlider(r, ui, x, y.*, "V-Link Bank", &sys.vlink_bank, -1, 7);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "V-Link Ch", &sys.vlink_ch, 0, 15);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "V-Link Knob1 CC", &sys.vlink_knob1_cc, 0, 127);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "V-Link Knob2 CC", &sys.vlink_knob2_cc, 0, 127);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "V-Link Ctrl Only", &sys.vlink_ctrl_only, 0, 1);
            y.* += row_h;
        },
        .master_fx => {
            if (isVisible(y.*, 14, view_y, view_h)) r.drawTextSmall("Master EQ", x, y.*, Colors.text);
            y.* += 14;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Low Gain", &me.meq_lo_gain, 0, 24);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Mid Freq", &me.meq_mid_freq, 0, 32);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Mid Gain", &me.meq_mid_gain, 0, 24);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "High Gain", &me.meq_hi_gain, 0, 24);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Filter Preset", &me.fltr_preset, 0, 8);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "Delay Preset", &me.dly_preset, 0, 8);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) _ = drawU8Slider(r, ui, x, y.*, "SLoop Preset", &me.sloop_preset, 0, 8);
            y.* += row_h;
            drawPrmBlock(r, ui, x, y, "Filter", &me.fltr_type, &me.fltr_prm, view_y, view_h);
            drawPrmBlock(r, ui, x, y, "Delay", &me.dr_type, &me.dr_prm, view_y, view_h);
            drawPrmBlock(r, ui, x, y, "Spatial", &me.sp_type, &me.sp_prm, view_y, view_h);
            drawPrmBlock(r, ui, x, y, "Main FX", &me.fx_type, &me.fx_prm, view_y, view_h);
        },
    }
}

pub fn drawGlobalSettingsPanel(r: *Renderer, ui: *EditorUI, x: i32, y: i32, width: i32, height: i32, project: *models.Project) void {
    r.fillRect(x, y, width, height, Colors.panel);
    r.drawRect(x, y, width, height, Colors.border);

    r.drawTextLarge("GLOBAL SETTINGS", x + 12, y + 8, Colors.text);

    const tabs_y = y + 32;
    drawCategoryTabs(r, ui, x + 8, tabs_y, width - 16);

    const content_x = x + 12;
    const content_y = tabs_y + 30;
    const content_w = width - 24;
    const content_h = height - (content_y - y) - 8;

    ui.scroll.global_settings_bounds = .{ .x = content_x, .y = content_y, .w = content_w, .h = content_h };

    const total_h = categoryContentHeight(ui.global_category);
    ui.scroll.global_settings_max_scroll = @max(0, total_h - content_h);
    ui.scroll.global_settings_scroll = std.math.clamp(ui.scroll.global_settings_scroll, 0, ui.scroll.global_settings_max_scroll);

    r.fillRect(content_x, content_y, content_w, content_h, Colors.slider_bg);
    r.drawRect(content_x, content_y, content_w, content_h, Colors.border);

    if (ui.scroll.global_settings_max_scroll > 0) {
        drawScrollbar(r, content_x + content_w - 8, content_y + 4, 4, content_h - 8, ui.scroll.global_settings_scroll, ui.scroll.global_settings_max_scroll);
    }

    var draw_y: i32 = content_y + 8 - ui.scroll.global_settings_scroll;
    drawCategoryContent(r, ui, content_x + 8, &draw_y, &project.global_settings, content_y, content_h);
}