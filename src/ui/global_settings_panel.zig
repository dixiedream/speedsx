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
const labels = @import("global_setting_labels.zig");
const U8DropdownLabelMode = types.U8DropdownLabelMode;
const drawButton = widgets.drawButton;
const drawU8ValueDropdown = widgets.drawU8ValueDropdown;
const drawU8StepperSlider = widgets.drawU8StepperSlider;
const drawI8StepperSlider = widgets.drawI8StepperSlider;
const formatU8DropdownOption = widgets.formatU8DropdownOption;
const drawScrollbar = widgets.drawScrollbar;

const row_h: i32 = types.Layout.labeled_row_height;
const Layout = types.Layout;
const dropdown_h: i32 = Layout.control_height;
const control_y: i32 = types.Layout.label_above;
const empty_table: []const []const u8 = &.{};

fn drawTableDropdown(r: *Renderer, ui: *EditorUI, x: i32, y: i32, field_w: i32, label: []const u8, value: *u8, table: []const []const u8) void {
    if (table.len == 0) return;
    const max_v: u8 = @intCast(table.len - 1);
    const current = if (value.* <= max_v) table[value.*] else "?";
    drawU8ValueDropdown(r, ui, x, y + control_y, field_w, dropdown_h, value, label, current, 0, max_v, .table, table);
}

fn drawRangeDropdown(r: *Renderer, ui: *EditorUI, x: i32, y: i32, field_w: i32, label: []const u8, value: *u8, min: u8, max: u8, mode: U8DropdownLabelMode, val_buf: *[32]u8) void {
    const current = formatU8DropdownOption(val_buf, mode, value.*, empty_table);
    drawU8ValueDropdown(r, ui, x, y + control_y, field_w, dropdown_h, value, label, current, min, max, mode, empty_table);
}

fn drawStepperField(r: *Renderer, ui: *EditorUI, x: i32, y: i32, field_w: i32, label: []const u8, value: *u8, min: u8, max: u8, mode: U8DropdownLabelMode, val_buf: *[32]u8) void {
    const current = formatU8DropdownOption(val_buf, mode, value.*, empty_table);
    drawU8StepperSlider(r, ui, x, y + control_y, field_w, Layout.slider_height, value, min, max, label, current);
}

fn categoryContentHeight(cat: GlobalSettingsCategory) i32 {
    return switch (cat) {
        .system => row_h * 10,
        .display => row_h * 6,
        .midi => row_h * 10,
        .click => row_h * 7,
        .audio => row_h * 4,
        .trigger => 16 + 52 + row_h * 12,
        .control => row_h * 20,
        .master_fx => row_h * 7 + (14 + row_h * (1 + cli_sysparam.FX_BLOCK_PRM_COUNT)) * 4,
    };
}

fn drawCategoryTabs(r: *Renderer, ui: *EditorUI, x: i32, y: i32, width: i32) void {
    const cat_count = GlobalSettingsCategory.count();
    const tab_gap: i32 = 4;
    const equal_tab_w = @divFloor(width - tab_gap * (@as(i32, @intCast(cat_count)) - 1), @as(i32, @intCast(cat_count)));
    const tab_w: i32 = @max(72, equal_tab_w);
    var tab_x = x;
    var i: usize = 0;
    while (i < cat_count) : (i += 1) {
        const cat: GlobalSettingsCategory = @enumFromInt(i);
        const active = ui.global_category == cat;
        if (drawButton(r, ui, tab_x, y, tab_w, types.Layout.control_height, cat.label(), true)) {
            if (ui.global_category != cat) {
                ui.scroll.global_settings_scroll = 0;
            }
            ui.global_category = cat;
        }
        if (active) {
            r.fillRect(tab_x, y + types.Layout.control_height - 2, tab_w, 2, Colors.accent);
        }
        tab_x += tab_w + tab_gap;
    }
}

fn isVisible(elem_y: i32, elem_h: i32, view_y: i32, view_h: i32) bool {
    return elem_y + elem_h > view_y and elem_y < view_y + view_h;
}

fn drawPrmBlock(r: *Renderer, ui: *EditorUI, x: i32, y: *i32, field_w: i32, label: []const u8, typ: *u8, prms: *[cli_sysparam.FX_BLOCK_PRM_COUNT]u8, view_y: i32, view_h: i32, val_buf: *[32]u8, type_table: ?[]const []const u8) void {
    const block_y = y.*;
    const block_title_h = types.Layout.font_line_small + 4;
    if (isVisible(block_y, block_title_h, view_y, view_h)) {
        r.drawTextSmall(label, x, block_y, Colors.text);
    }
    y.* += block_title_h;
    if (isVisible(y.*, row_h, view_y, view_h)) {
        if (type_table) |table| {
            drawTableDropdown(r, ui, x, y.*, field_w, "Type", typ, table);
        } else {
            drawStepperField(r, ui, x, y.*, field_w, "Type", typ, 0, 127, .level, val_buf);
        }
    }
    y.* += row_h;
    var i: usize = 0;
    while (i < cli_sysparam.FX_BLOCK_PRM_COUNT) : (i += 1) {
        if (isVisible(y.*, row_h, view_y, view_h)) {
            var buf: [24]u8 = undefined;
            const prm_label = std.fmt.bufPrint(&buf, "Prm {d}", .{i}) catch "Prm";
            drawStepperField(r, ui, x, y.*, field_w, prm_label, &prms[i], 0, 127, .level, val_buf);
        }
        y.* += row_h;
    }
}

fn drawCategoryContent(
    r: *Renderer,
    ui: *EditorUI,
    x: i32,
    y: *i32,
    field_w: i32,
    global: *models.GlobalSettings,
    view_y: i32,
    view_h: i32,
) void {
    const setup = &global.setup;
    const sys = &global.sys;
    const me = &global.master_effect;
    var val_buf: [32]u8 = undefined;

    switch (ui.global_category) {
        .system => {
            if (isVisible(y.*, row_h, view_y, view_h)) drawRangeDropdown(r, ui, x, y.*, field_w, "Startup Kit", &setup.startup_kit, 0, 99, .startup_kit, &val_buf);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawTableDropdown(r, ui, x, y.*, field_w, "Auto Power Off", &setup.auto_power_off, labels.auto_power_off);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawTableDropdown(r, ui, x, y.*, field_w, "USB Mode", &setup.usb_dev_mode, labels.usb_dev_mode);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawTableDropdown(r, ui, x, y.*, field_w, "Pad Lock", &setup.pad_lock, labels.on_off);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawTableDropdown(r, ui, x, y.*, field_w, "System Gain", &sys.system_gain, labels.system_gain);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawRangeDropdown(r, ui, x, y.*, field_w, "Sub Out Level", &sys.sub_out_level, 0, 127, .level, &val_buf);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawTableDropdown(r, ui, x, y.*, field_w, "FS1 Polarity", &setup.fs1_porality, labels.fs_polarity);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawTableDropdown(r, ui, x, y.*, field_w, "FS2 Polarity", &setup.fs2_porality, labels.fs_polarity);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawTableDropdown(r, ui, x, y.*, field_w, "Kit Chain ON/OFF", &sys.kit_chain_sw, labels.on_off);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawTableDropdown(r, ui, x, y.*, field_w, "Kit Chain Bank", &sys.kit_chain_bank, labels.kit_chain_bank);
            y.* += row_h;
        },
        .display => {
            if (isVisible(y.*, row_h, view_y, view_h)) drawRangeDropdown(r, ui, x, y.*, field_w, "LCD Contrast", &setup.lcd_contrast, 0, 9, .lcd_scale, &val_buf);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawRangeDropdown(r, ui, x, y.*, field_w, "LCD Brightness", &setup.lcd_bright, 0, 9, .lcd_scale, &val_buf);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawTableDropdown(r, ui, x, y.*, field_w, "Pad Illumination", &setup.pad_illumi, labels.pad_illumi);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawTableDropdown(r, ui, x, y.*, field_w, "Tempo Indicator", &setup.tempo_indi, labels.tempo_indi);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawTableDropdown(r, ui, x, y.*, field_w, "Display Mode", &setup.disp_mode, labels.disp_mode);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawTableDropdown(r, ui, x, y.*, field_w, "Multi View", &setup.multi_view, labels.on_off);
            y.* += row_h;
        },
        .midi => {
            if (isVisible(y.*, row_h, view_y, view_h)) drawRangeDropdown(r, ui, x, y.*, field_w, "MIDI Channel", &setup.midi_ch, 0, 15, .midi_channel, &val_buf);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawTableDropdown(r, ui, x, y.*, field_w, "MIDI Sync", &setup.midi_sync, labels.midi_sync);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawTableDropdown(r, ui, x, y.*, field_w, "Local Control", &setup.local_ctrl, labels.on_off);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawTableDropdown(r, ui, x, y.*, field_w, "Soft Thru", &setup.soft_thru, labels.on_off);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawTableDropdown(r, ui, x, y.*, field_w, "MIDI PC Ctrl", &setup.midi_pc_ctrl, labels.on_off);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawTableDropdown(r, ui, x, y.*, field_w, "MIDI CC Ctrl", &setup.midi_cc_ctrl, labels.on_off);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawTableDropdown(r, ui, x, y.*, field_w, "USB MIDI Thru", &setup.usb_midi_thru, labels.on_off);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawRangeDropdown(r, ui, x, y.*, field_w, "Master effect CC Sel", &setup.mefct_cc_sel, 0, 127, .midi_cc, &val_buf);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawRangeDropdown(r, ui, x, y.*, field_w, "Master effect CC Knob 1", &setup.mefct_cc_knob1, 0, 127, .midi_cc, &val_buf);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawRangeDropdown(r, ui, x, y.*, field_w, "Master effect CC Knob 2", &setup.mefct_cc_knob2, 0, 127, .midi_cc, &val_buf);
            y.* += row_h;
        },
        .click => {
            if (isVisible(y.*, row_h, view_y, view_h)) drawTableDropdown(r, ui, x, y.*, field_w, "Click Sound Group", &sys.click_snd_grp, labels.click_sound_group);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) {
                if (sys.click_snd_grp == 0) {
                    drawTableDropdown(r, ui, x, y.*, field_w, "Click Snd", &sys.click_snd, labels.click_preset_sound);
                } else {
                    drawRangeDropdown(r, ui, x, y.*, field_w, "Click Snd", &sys.click_snd, 0, 127, .wave_index, &val_buf);
                }
            }
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawRangeDropdown(r, ui, x, y.*, field_w, "Click Wave", &sys.click_wv, 0, 127, .wave_index, &val_buf);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawTableDropdown(r, ui, x, y.*, field_w, "Click Interval", &sys.click_interval, labels.click_interval);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawRangeDropdown(r, ui, x, y.*, field_w, "Click Pan", &sys.click_pan, 0, 30, .click_pan, &val_buf);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawTableDropdown(r, ui, x, y.*, field_w, "Click Assign", &sys.click_asgn, labels.click_output);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawRangeDropdown(r, ui, x, y.*, field_w, "Click Level", &sys.click_level, 0, 127, .level, &val_buf);
            y.* += row_h;
        },
        .audio => {
            if (isVisible(y.*, row_h, view_y, view_h)) drawRangeDropdown(r, ui, x, y.*, field_w, "Audio In Level", &sys.aud_in_level, 0, 127, .level, &val_buf);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawTableDropdown(r, ui, x, y.*, field_w, "Audio In Assign", &sys.aud_in_asgn, labels.audio_assign);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawTableDropdown(r, ui, x, y.*, field_w, "Global FX2 Assign", &sys.fx2_asgn, labels.fx2_assign);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawRangeDropdown(r, ui, x, y.*, field_w, "USB Audio In Level", &sys.usbd_aud_in_level, 0, 127, .level, &val_buf);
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
                if (isVisible(y.*, row_h, view_y, view_h)) drawRangeDropdown(r, ui, x, y.*, field_w, "Sensitivity", &pad.sens, 0, 15, .sensitivity, &val_buf);
                y.* += row_h;
                if (isVisible(y.*, row_h, view_y, view_h)) drawRangeDropdown(r, ui, x, y.*, field_w, "Threshold", &pad.threshold, 0, 15, .level, &val_buf);
                y.* += row_h;
                if (isVisible(y.*, row_h, view_y, view_h)) drawTableDropdown(r, ui, x, y.*, field_w, "Curve", &pad.curve, labels.velocity_curve);
                y.* += row_h;
            } else {
                const ext_idx = ui.global_trigger_pad - cli_sysparam.NUM_INT_PADS;
                if (ext_idx < cli_sysparam.NUM_EXT_PADS) {
                    const pad = &setup.ext_pads[ext_idx];
                    if (isVisible(y.*, row_h, view_y, view_h)) drawRangeDropdown(r, ui, x, y.*, field_w, "Input Mode", &pad.input_mode, 0, 2, .level, &val_buf);
                    y.* += row_h;
                    if (isVisible(y.*, row_h, view_y, view_h)) drawRangeDropdown(r, ui, x, y.*, field_w, "Pad Type", &pad.pad_type, 0, 15, .level, &val_buf);
                    y.* += row_h;
                    if (isVisible(y.*, row_h, view_y, view_h)) drawRangeDropdown(r, ui, x, y.*, field_w, "Sensitivity", &pad.sens, 0, 31, .sensitivity, &val_buf);
                    y.* += row_h;
                    if (isVisible(y.*, row_h, view_y, view_h)) drawRangeDropdown(r, ui, x, y.*, field_w, "Threshold", &pad.threshold, 0, 31, .level, &val_buf);
                    y.* += row_h;
                    if (isVisible(y.*, row_h, view_y, view_h)) drawTableDropdown(r, ui, x, y.*, field_w, "Curve", &pad.curve, labels.velocity_curve);
                    y.* += row_h;
                    if (isVisible(y.*, row_h, view_y, view_h)) drawStepperField(r, ui, x, y.*, field_w, "Scan Time", &pad.scan_time, 0, 31, .level, &val_buf);
                    y.* += row_h;
                    if (isVisible(y.*, row_h, view_y, view_h)) drawStepperField(r, ui, x, y.*, field_w, "Retrig Cancel", &pad.retrig_cxl, 0, 16, .level, &val_buf);
                    y.* += row_h;
                    if (isVisible(y.*, row_h, view_y, view_h)) drawStepperField(r, ui, x, y.*, field_w, "Mask Time", &pad.mask_time, 0, 16, .level, &val_buf);
                    y.* += row_h;
                    if (isVisible(y.*, row_h, view_y, view_h)) drawStepperField(r, ui, x, y.*, field_w, "Crosstalk Cxl", &pad.xtalk_cxl, 0, 64, .xtalk_percent, &val_buf);
                    y.* += row_h;
                    if (isVisible(y.*, row_h, view_y, view_h)) drawStepperField(r, ui, x, y.*, field_w, "Rim Adjust", &pad.rim_adjust, 0, 20, .level, &val_buf);
                    y.* += row_h;
                    if (isVisible(y.*, row_h, view_y, view_h)) drawStepperField(r, ui, x, y.*, field_w, "Rim Gain", &pad.rim_gain, 0, 15, .level, &val_buf);
                    y.* += row_h;
                    if (isVisible(y.*, row_h, view_y, view_h)) drawTableDropdown(r, ui, x, y.*, field_w, "Noise Cancel", &pad.noise_cxl, labels.on_off);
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
                    drawTableDropdown(r, ui, x, y.*, field_w, lbl, &sys.pad_ctrl_pad[pad_ci], labels.pad_ctrl);
                }
                y.* += row_h;
            }
            var ext_ci: u8 = 0;
            while (ext_ci < 4) : (ext_ci += 1) {
                if (isVisible(y.*, row_h, view_y, view_h)) {
                    var buf: [20]u8 = undefined;
                    const lbl = std.fmt.bufPrint(&buf, "Ext {d} Ctrl", .{ext_ci + 1}) catch "Ext";
                    drawTableDropdown(r, ui, x, y.*, field_w, lbl, &sys.pad_ctrl_ext[ext_ci], labels.pad_ctrl);
                }
                y.* += row_h;
            }
            if (isVisible(y.*, row_h, view_y, view_h)) drawTableDropdown(r, ui, x, y.*, field_w, "FS1 Ctrl", &sys.pad_ctrl_fs1, labels.pad_ctrl);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawTableDropdown(r, ui, x, y.*, field_w, "FS2 Ctrl", &sys.pad_ctrl_fs2, labels.pad_ctrl);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawRangeDropdown(r, ui, x, y.*, field_w, "V-Link Mode", &sys.vlink_mode, 0, 2, .level, &val_buf);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) {
                const vb_disp = labels.formatVlinkBank(&val_buf, sys.vlink_bank);
                drawI8StepperSlider(r, ui, x, y.* + control_y, field_w, Layout.slider_height, &sys.vlink_bank, -1, 7, "V-Link Bank", vb_disp);
            }
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawRangeDropdown(r, ui, x, y.*, field_w, "V-Link Ch", &sys.vlink_ch, 0, 15, .midi_channel, &val_buf);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawRangeDropdown(r, ui, x, y.*, field_w, "V-Link Knob1 CC", &sys.vlink_knob1_cc, 0, 127, .midi_cc, &val_buf);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawRangeDropdown(r, ui, x, y.*, field_w, "V-Link Knob2 CC", &sys.vlink_knob2_cc, 0, 127, .midi_cc, &val_buf);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawTableDropdown(r, ui, x, y.*, field_w, "V-Link Ctrl Only", &sys.vlink_ctrl_only, labels.on_off);
            y.* += row_h;
        },
        .master_fx => {
            if (isVisible(y.*, 14, view_y, view_h)) r.drawTextSmall("Master EQ", x, y.*, Colors.text);
            y.* += 14;
            if (isVisible(y.*, row_h, view_y, view_h)) drawRangeDropdown(r, ui, x, y.*, field_w, "Low Gain", &me.meq_lo_gain, 0, 24, .eq_gain_db, &val_buf);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawTableDropdown(r, ui, x, y.*, field_w, "Mid Freq", &me.meq_mid_freq, labels.meq_mid_freq);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawRangeDropdown(r, ui, x, y.*, field_w, "Mid Gain", &me.meq_mid_gain, 0, 24, .eq_gain_db, &val_buf);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawRangeDropdown(r, ui, x, y.*, field_w, "High Gain", &me.meq_hi_gain, 0, 24, .eq_gain_db, &val_buf);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawTableDropdown(r, ui, x, y.*, field_w, "Filter Preset", &me.fltr_preset, labels.me_fltr_preset);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawTableDropdown(r, ui, x, y.*, field_w, "Delay Preset", &me.dly_preset, labels.me_dly_preset);
            y.* += row_h;
            if (isVisible(y.*, row_h, view_y, view_h)) drawTableDropdown(r, ui, x, y.*, field_w, "SLoop Preset", &me.sloop_preset, labels.me_sloop_preset);
            y.* += row_h;
            drawPrmBlock(r, ui, x, y, field_w, "Filter", &me.fltr_type, &me.fltr_prm, view_y, view_h, &val_buf, labels.me_fltr_preset);
            drawPrmBlock(r, ui, x, y, field_w, "Delay", &me.dr_type, &me.dr_prm, view_y, view_h, &val_buf, labels.me_dly_preset);
            drawPrmBlock(r, ui, x, y, field_w, "Spatial", &me.sp_type, &me.sp_prm, view_y, view_h, &val_buf, null);
            drawPrmBlock(r, ui, x, y, field_w, "Main FX", &me.fx_type, &me.fx_prm, view_y, view_h, &val_buf, labels.me_fx_type);
        },
    }
}

pub fn drawGlobalSettingsPanel(r: *Renderer, ui: *EditorUI, x: i32, y: i32, width: i32, height: i32, project: *models.Project) void {
    r.fillRect(x, y, width, height, Colors.panel);
    r.drawRect(x, y, width, height, Colors.border);

    const title_y = y + Layout.global_settings_padding;
    r.drawTextLarge("GLOBAL SETTINGS", x + 12, title_y, Colors.text);

    const tabs_y = title_y + Layout.font_line_large + Layout.global_settings_title_tab_gap;
    drawCategoryTabs(r, ui, x + 8, tabs_y, width - 16);

    const content_x = x + 12;
    const content_y = tabs_y + Layout.control_height + Layout.global_settings_tab_content_gap;
    const content_w = width - 24;
    const inner_pad: i32 = 8;
    const content_h = (y + height) - content_y - inner_pad - Layout.global_viewport_bottom_reserve;

    ui.scroll.global_settings_bounds = .{ .x = content_x, .y = content_y, .w = content_w, .h = content_h };

    const total_h = categoryContentHeight(ui.global_category);
    ui.scroll.global_settings_max_scroll = @max(0, total_h - (content_h - inner_pad * 2));
    const gutter: i32 = if (ui.scroll.global_settings_max_scroll > 0) Layout.scrollbar_gutter else 0;
    const field_w = @max(80, @min(Layout.global_settings_field_max_width, content_w - gutter - inner_pad * 2));
    ui.scroll.global_settings_scroll = std.math.clamp(ui.scroll.global_settings_scroll, 0, ui.scroll.global_settings_max_scroll);

    r.fillRect(content_x, content_y, content_w, content_h, Colors.slider_bg);
    r.drawRect(content_x, content_y, content_w, content_h, Colors.border);

    if (ui.scroll.global_settings_max_scroll > 0) {
        const sb_x = content_x + content_w - Layout.scrollbar_gutter + @divFloor(Layout.scrollbar_gutter - Layout.scrollbar_width, 2);
        drawScrollbar(r, sb_x, content_y + 4, Layout.scrollbar_width, content_h - 8, ui.scroll.global_settings_scroll, ui.scroll.global_settings_max_scroll);
    }

    r.setClipRect(content_x + 1, content_y + 1, content_w - 2, content_h - 2);
    var draw_y: i32 = content_y + inner_pad - ui.scroll.global_settings_scroll;
    drawCategoryContent(r, ui, content_x + inner_pad, &draw_y, field_w, &project.global_settings, content_y, content_h);
    r.clearClipRect();
}
