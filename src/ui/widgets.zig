/// Basic UI widgets - buttons, sliders, dropdowns, toggles
const std = @import("std");
const models = @import("../models.zig");
const types = @import("types.zig");
const renderer = @import("renderer.zig");
const state = @import("state.zig");

const Colors = types.Colors;
const Layout = types.Layout;
const DropdownFieldId = types.DropdownFieldId;
const U8DropdownLabelMode = types.U8DropdownLabelMode;
const Renderer = renderer.Renderer;
const EditorUI = state.EditorUI;
const global_labels = @import("global_setting_labels.zig");

const item_h: i32 = types.Layout.dropdown_item_height;
const max_visible_items: i32 = 8;

fn dropdownPopupHeight(item_count: u8) i32 {
    const visible: i32 = @min(max_visible_items, @as(i32, @intCast(item_count)));
    return visible * item_h + 2;
}

fn consumeDropdownClick(ui: *EditorUI) void {
    ui.input.mouse_clicked = false;
}

fn drawDropdownTrigger(
    r: *Renderer,
    ui: *const EditorUI,
    field_id: DropdownFieldId,
    x: i32,
    y: i32,
    w: i32,
    h: i32,
    current_text: []const u8,
    label: []const u8,
) void {
    if (label.len > 0) {
        r.drawTextSmall(label, x, y - r.labelAboveOffset(), Colors.text_dim);
    }

    const is_open = ui.dropdown_popup.open and ui.dropdown_popup.field_id == field_id;
    const hovered = ui.isHovered(x, y, w, h);
    const bg_color = if (is_open or hovered) Colors.panel_light else Colors.panel;

    r.drawRoundedRect(x, y, w, h, bg_color, true);
    r.drawRoundedRect(x, y, w, h, if (is_open) Colors.accent else Colors.border, false);
    const value_w = @max(8, w - 14);
    const clipped_value = r.truncateTextToWidth(current_text, value_w);
    r.drawTextSmall(clipped_value, x + 6, r.centeredTextYSmall(y, h), Colors.text);
    r.drawTextSmall("v", x + w - 10, r.centeredTextYSmall(y, h), Colors.text_dim);
}

/// Enum field: click opens a scrollable list of all options
pub fn drawEnumDropdown(
    comptime Enum: type,
    r: *Renderer,
    ui: *EditorUI,
    field_id: DropdownFieldId,
    x: i32,
    y: i32,
    w: i32,
    h: i32,
    value: *Enum,
    label: []const u8,
    comptime labelFn: fn (Enum) []const u8,
) void {
    drawDropdownTrigger(r, ui, field_id, x, y, w, h, labelFn(value.*), label);

    if (!ui.isModalOpen() and ui.isClicked(x, y, w, h)) {
        const values = std.enums.values(Enum);
        if (ui.dropdown_popup.open and ui.dropdown_popup.field_id == field_id) {
            ui.closeDropdown();
        } else {
            ui.openDropdown(field_id, x, y, w, h, values.len);
        }
    }
}

/// ON/OFF (or two-option) dropdown
pub fn drawBoolDropdown(
    r: *Renderer,
    ui: *EditorUI,
    field_id: DropdownFieldId,
    x: i32,
    y: i32,
    w: i32,
    h: i32,
    value: *bool,
    label: []const u8,
) void {
    const current_text = if (value.*) "ON" else "OFF";
    drawDropdownTrigger(r, ui, field_id, x, y, w, h, current_text, label);

    if (!ui.isModalOpen() and ui.isClicked(x, y, w, h)) {
        if (ui.dropdown_popup.open and ui.dropdown_popup.field_id == field_id) {
            ui.closeDropdown();
        } else {
            ui.openDropdown(field_id, x, y, w, h, 2);
        }
    }
}

fn processEnumPopupInputForField(
    comptime Enum: type,
    ui: *EditorUI,
    pop: *types.DropdownPopupState,
    value: *Enum,
) void {
    if (!ui.input.mouse_clicked) return;

    const values = std.enums.values(Enum);
    const popup_h = dropdownPopupHeight(pop.item_count);

    var i: usize = 0;
    while (i < values.len) : (i += 1) {
        const item_y = pop.y + 1 + @as(i32, @intCast(i)) * item_h - pop.scroll;
        if (item_y + item_h < pop.y or item_y > pop.y + popup_h) continue;

        if (ui.isHovered(pop.x, item_y, pop.w, item_h)) {
            value.* = values[i];
            ui.closeDropdown();
            consumeDropdownClick(ui);
            return;
        }
    }

    const over_popup = ui.isHovered(pop.x, pop.y, pop.w, popup_h);
    const over_anchor = ui.isHovered(pop.anchor_x, pop.anchor_y, pop.anchor_w, pop.anchor_h);
    if (over_anchor) {
        ui.closeDropdown();
        consumeDropdownClick(ui);
        return;
    }
    if (over_popup) {
        consumeDropdownClick(ui);
        return;
    }
    ui.closeDropdown();
    consumeDropdownClick(ui);
}

fn processBoolPopupInput(ui: *EditorUI, pop: *types.DropdownPopupState, value: *bool) void {
    if (!ui.input.mouse_clicked) return;

    const popup_h = 2 * item_h + 2;
    const options_len: usize = 2;
    var idx: usize = 0;
    while (idx < options_len) : (idx += 1) {
        const item_y = pop.y + 1 + @as(i32, @intCast(idx)) * item_h;
        if (ui.isHovered(pop.x, item_y, pop.w, item_h)) {
            value.* = idx == 1;
            ui.closeDropdown();
            consumeDropdownClick(ui);
            return;
        }
    }

    const over_popup = ui.isHovered(pop.x, pop.y, pop.w, popup_h);
    const over_anchor = ui.isHovered(pop.anchor_x, pop.anchor_y, pop.anchor_w, pop.anchor_h);
    if (over_anchor) {
        ui.closeDropdown();
        consumeDropdownClick(ui);
        return;
    }
    if (over_popup) {
        consumeDropdownClick(ui);
        return;
    }
    ui.closeDropdown();
    consumeDropdownClick(ui);
}

pub fn formatU8DropdownOption(buf: []u8, mode: U8DropdownLabelMode, value: u8, table: []const []const u8) []const u8 {
    return switch (mode) {
        .table => if (value < table.len) table[value] else "?",
        .level => global_labels.formatLevel(buf, value),
        .midi_cc => global_labels.formatMidiCc(buf, value),
        .midi_channel => global_labels.formatMidiChannel(buf, value),
        .eq_gain_db => global_labels.formatEqGainDb(buf, value),
        .lcd_scale => global_labels.formatLcdScale(buf, value),
        .sensitivity => global_labels.formatSensitivity(buf, value),
        .click_pan => global_labels.formatClickPan(buf, value),
        .startup_kit => global_labels.formatStartupKit(buf, value),
        .wave_index => global_labels.formatWaveIndex(buf, value),
        .preset_index => global_labels.formatPreset(buf, value),
        .xtalk_percent => global_labels.formatXtalkPercent(buf, value),
    };
}

/// Draw trigger for a u8 field backed by a scrollable value list (global settings, etc.)
pub fn drawU8ValueDropdown(
    r: *Renderer,
    ui: *EditorUI,
    x: i32,
    y: i32,
    w: i32,
    h: i32,
    value: *u8,
    label: []const u8,
    current_text: []const u8,
    min_val: u8,
    max_val: u8,
    mode: U8DropdownLabelMode,
    option_labels: []const []const u8,
) void {
    drawDropdownTrigger(r, ui, .u8_value, x, y, w, h, current_text, label);

    if (!ui.isModalOpen() and ui.isClicked(x, y, w, h)) {
        if (ui.dropdown_popup.open and ui.dropdown_popup.field_id == .u8_value and ui.dropdown_popup.u8_target == value) {
            ui.closeDropdown();
        } else {
            ui.openU8ValueDropdown(x, y, w, h, value, min_val, max_val, mode, option_labels);
        }
    }
}

pub fn processU8ValueDropdownInput(ui: *EditorUI) void {
    if (!ui.dropdown_popup.open or ui.dropdown_popup.field_id != .u8_value) return;
    const pop = &ui.dropdown_popup;
    const target = pop.u8_target orelse {
        ui.closeDropdown();
        return;
    };

    if (!ui.input.mouse_clicked) return;

    const popup_h = dropdownPopupHeight(pop.item_count);

    var i: usize = 0;
    while (i < pop.item_count) : (i += 1) {
        const item_y = pop.y + 1 + @as(i32, @intCast(i)) * item_h - pop.scroll;
        if (item_y + item_h < pop.y or item_y > pop.y + popup_h) continue;

        if (ui.isHovered(pop.x, item_y, pop.w, item_h)) {
            const new_val: u8 = switch (pop.u8_label_mode) {
                .table => @intCast(i),
                else => pop.u8_min +% @as(u8, @intCast(i)),
            };
            target.* = @min(new_val, pop.u8_max);
            ui.closeDropdown();
            consumeDropdownClick(ui);
            return;
        }
    }

    const over_popup = ui.isHovered(pop.x, pop.y, pop.w, popup_h);
    const over_anchor = ui.isHovered(pop.anchor_x, pop.anchor_y, pop.anchor_w, pop.anchor_h);
    if (over_anchor) {
        ui.closeDropdown();
        consumeDropdownClick(ui);
        return;
    }
    if (over_popup) {
        consumeDropdownClick(ui);
        return;
    }
    ui.closeDropdown();
    consumeDropdownClick(ui);
}

pub fn drawU8ValueDropdownPopup(r: *Renderer, ui: *EditorUI, label_buf: []u8) void {
    if (!ui.dropdown_popup.open or ui.dropdown_popup.field_id != .u8_value) return;
    const pop = &ui.dropdown_popup;
    const target = pop.u8_target orelse return;

    const popup_h = dropdownPopupHeight(pop.item_count);

    r.fillRect(pop.x + 2, pop.y + 2, pop.w, popup_h, 0x80000000);
    r.fillRect(pop.x, pop.y, pop.w, popup_h, Colors.panel);
    r.drawRect(pop.x, pop.y, pop.w, popup_h, Colors.accent);

    var i: usize = 0;
    while (i < pop.item_count) : (i += 1) {
        const item_y = pop.y + 1 + @as(i32, @intCast(i)) * item_h - pop.scroll;
        if (item_y + item_h < pop.y or item_y > pop.y + popup_h) continue;

        const opt_val: u8 = switch (pop.u8_label_mode) {
            .table => @intCast(i),
            else => pop.u8_min +% @as(u8, @intCast(i)),
        };
        const hovered = ui.isHovered(pop.x, item_y, pop.w, item_h);
        if (hovered) {
            r.fillRect(pop.x + 1, item_y, pop.w - 2, item_h, Colors.accent_dark);
        }
        const selected = target.* == opt_val;
        const text_color = if (selected) Colors.accent else Colors.text;
        const text = formatU8DropdownOption(label_buf, pop.u8_label_mode, opt_val, pop.u8_option_labels);
        r.drawTextSmall(text, pop.x + 8, item_y + @divFloor(item_h - types.Layout.font_line_small, 2), text_color);
    }
}

/// Slider with − / + buttons (easier to adjust than dragging at min/max)
pub fn drawU8StepperSlider(
    r: *Renderer,
    ui: *const EditorUI,
    x: i32,
    y: i32,
    w: i32,
    h: i32,
    value: *u8,
    min_val: u8,
    max_val: u8,
    label: []const u8,
    display: []const u8,
) void {
    const btn_w: i32 = 22;
    const gap: i32 = 4;
    const track_w = w - btn_w * 2 - gap * 2;
    const track_x = x + btn_w + gap;
    const plus_x = track_x + track_w + gap;

    r.drawTextSmall(label, x, y - r.labelAboveOffset(), Colors.text_dim);

    if (value.* > min_val and drawButton(r, ui, x, y, btn_w, h, "-", true)) {
        value.* -= 1;
    } else {
        _ = drawButton(r, ui, x, y, btn_w, h, "-", value.* > min_val);
    }
    drawSliderWithDisplay(r, ui, track_x, y, track_w, h, value, min_val, max_val, "", display);
    if (value.* < max_val and drawButton(r, ui, plus_x, y, btn_w, h, "+", true)) {
        value.* += 1;
    } else {
        _ = drawButton(r, ui, plus_x, y, btn_w, h, "+", value.* < max_val);
    }
}

pub fn drawI8StepperSlider(
    r: *Renderer,
    ui: *const EditorUI,
    x: i32,
    y: i32,
    w: i32,
    h: i32,
    value: *i8,
    min_val: i8,
    max_val: i8,
    label: []const u8,
    display: []const u8,
) void {
    const btn_w: i32 = 22;
    const gap: i32 = 4;
    const track_w = w - btn_w * 2 - gap * 2;
    const track_x = x + btn_w + gap;
    const plus_x = track_x + track_w + gap;
    const range: i16 = max_val - min_val;

    r.drawTextSmall(label, x, y - r.labelAboveOffset(), Colors.text_dim);

    if (value.* > min_val and drawButton(r, ui, x, y, btn_w, h, "-", true)) {
        value.* -= 1;
    } else {
        _ = drawButton(r, ui, x, y, btn_w, h, "-", value.* > min_val);
    }

    var uval: u8 = @intCast(@max(0, @as(i16, value.*) - min_val));
    drawSliderWithDisplay(r, ui, track_x, y, track_w, h, &uval, 0, @intCast(@min(255, range)), "", display);
    value.* = @intCast(@as(i16, min_val) + uval);

    if (value.* < max_val and drawButton(r, ui, plus_x, y, btn_w, h, "+", true)) {
        value.* += 1;
    } else {
        _ = drawButton(r, ui, plus_x, y, btn_w, h, "+", value.* < max_val);
    }
}

/// Handle dropdown popup clicks before panel drawing; consumes mouse_clicked when handled
pub fn processDropdownPopupInput(ui: *EditorUI, kit: *models.Kit, pad: *models.Pad) void {
    if (!ui.dropdown_popup.open) return;
    if (ui.dropdown_popup.field_id == .u8_value) {
        processU8ValueDropdownInput(ui);
        return;
    }
    const pop = &ui.dropdown_popup;

    switch (pop.field_id) {
        .pad_link => processEnumPopupInputForField(models.PadLink, ui, pop, &kit.pad_link),
        .pad_link_target => processEnumPopupInputForField(models.PadLink, ui, pop, &kit.pad_link_target),
        .mute_group => processEnumPopupInputForField(models.MuteGroup, ui, pop, &pad.mute_group),
        .tempo_sync => processEnumPopupInputForField(models.TempoSync, ui, pop, &pad.tempo_sync),
        .loop_mode => processEnumPopupInputForField(models.LoopMode, ui, pop, &pad.loop_mode),
        .trigger_mode => processEnumPopupInputForField(models.TriggerMode, ui, pop, &pad.trigger_mode),
        .dynamics => processEnumPopupInputForField(models.Dynamics, ui, pop, &pad.dynamics),
        .poly_mono => processEnumPopupInputForField(models.PolyMono, ui, pop, &pad.poly_mono),
        .output_assign => processEnumPopupInputForField(models.OutputAssign, ui, pop, &pad.output_assign),
        .reverse => processBoolPopupInput(ui, pop, &pad.reverse),
        .midi_channel => processEnumPopupInputForField(models.Pad.MidiChannel, ui, pop, &pad.midi_channel),
        .midi_ext_ctrl => processBoolPopupInput(ui, pop, &pad.midi_ext_ctrl),
        .fx1_switch => processBoolPopupInput(ui, pop, &kit.fx1_switch),
        .fx1_type => processEnumPopupInputForField(models.FxType, ui, pop, &kit.fx1_type),
        .fx2_switch => processBoolPopupInput(ui, pop, &kit.fx2_switch),
        .fx2_type => processEnumPopupInputForField(models.FxType, ui, pop, &kit.fx2_type),
        .u8_value => {},
        .none => ui.closeDropdown(),
    }
}

fn drawEnumPopupForField(
    comptime Enum: type,
    r: *Renderer,
    ui: *EditorUI,
    pop: *types.DropdownPopupState,
    value: *Enum,
    comptime labelFn: fn (Enum) []const u8,
) void {
    const values = std.enums.values(Enum);
    const popup_h = dropdownPopupHeight(pop.item_count);

    r.fillRect(pop.x + 2, pop.y + 2, pop.w, popup_h, 0x80000000);
    r.fillRect(pop.x, pop.y, pop.w, popup_h, Colors.panel);
    r.drawRect(pop.x, pop.y, pop.w, popup_h, Colors.accent);

    var i: usize = 0;
    while (i < values.len) : (i += 1) {
        const item_y = pop.y + 1 + @as(i32, @intCast(i)) * item_h - pop.scroll;
        if (item_y + item_h < pop.y or item_y > pop.y + popup_h) continue;

        const opt = values[i];
        const hovered = ui.isHovered(pop.x, item_y, pop.w, item_h);
        if (hovered) {
            r.fillRect(pop.x + 1, item_y, pop.w - 2, item_h, Colors.accent_dark);
        }
        const text_color = if (opt == value.*) Colors.accent else Colors.text;
        r.drawTextSmall(labelFn(opt), pop.x + 8, item_y + @divFloor(item_h - types.Layout.font_line_small, 2), text_color);
    }
}

fn drawBoolPopup(r: *Renderer, ui: *EditorUI, pop: *types.DropdownPopupState, value: *bool) void {
    const popup_h = 2 * item_h + 2;
    r.fillRect(pop.x + 2, pop.y + 2, pop.w, popup_h, 0x80000000);
    r.fillRect(pop.x, pop.y, pop.w, popup_h, Colors.panel);
    r.drawRect(pop.x, pop.y, pop.w, popup_h, Colors.accent);

    const options = [_][]const u8{ "OFF", "ON" };
    for (options, 0..) |text, idx| {
        const item_y = pop.y + 1 + @as(i32, @intCast(idx)) * item_h;
        const hovered = ui.isHovered(pop.x, item_y, pop.w, item_h);
        if (hovered) {
            r.fillRect(pop.x + 1, item_y, pop.w - 2, item_h, Colors.accent_dark);
        }
        const selected = (idx == 1) == value.*;
        const text_color = if (selected) Colors.accent else Colors.text;
        r.drawTextSmall(text, pop.x + 8, item_y + @divFloor(item_h - types.Layout.font_line_small, 2), text_color);
    }
}

/// Draw the active option list on top of the UI; call once per frame after panels
pub fn drawDropdownPopup(r: *Renderer, ui: *EditorUI, kit: *models.Kit, pad: *models.Pad) void {
    if (!ui.dropdown_popup.open) return;
    if (ui.dropdown_popup.field_id == .u8_value) return;
    const pop = &ui.dropdown_popup;

    switch (pop.field_id) {
        .pad_link => drawEnumPopupForField(models.PadLink, r, ui, pop, &kit.pad_link, models.PadLink.toString),
        .pad_link_target => drawEnumPopupForField(models.PadLink, r, ui, pop, &kit.pad_link_target, models.PadLink.toString),
        .mute_group => drawEnumPopupForField(models.MuteGroup, r, ui, pop, &pad.mute_group, models.MuteGroup.toString),
        .tempo_sync => drawEnumPopupForField(models.TempoSync, r, ui, pop, &pad.tempo_sync, models.TempoSync.toString),
        .loop_mode => drawEnumPopupForField(models.LoopMode, r, ui, pop, &pad.loop_mode, models.LoopMode.toString),
        .trigger_mode => drawEnumPopupForField(models.TriggerMode, r, ui, pop, &pad.trigger_mode, models.TriggerMode.toString),
        .dynamics => drawEnumPopupForField(models.Dynamics, r, ui, pop, &pad.dynamics, models.Dynamics.toString),
        .poly_mono => drawEnumPopupForField(models.PolyMono, r, ui, pop, &pad.poly_mono, models.PolyMono.toString),
        .output_assign => drawEnumPopupForField(models.OutputAssign, r, ui, pop, &pad.output_assign, models.OutputAssign.toString),
        .reverse => drawBoolPopup(r, ui, pop, &pad.reverse),
        .midi_channel => drawEnumPopupForField(models.Pad.MidiChannel, r, ui, pop, &pad.midi_channel, models.Pad.MidiChannel.toString),
        .midi_ext_ctrl => drawBoolPopup(r, ui, pop, &pad.midi_ext_ctrl),
        .fx1_switch => drawBoolPopup(r, ui, pop, &kit.fx1_switch),
        .fx1_type => drawEnumPopupForField(models.FxType, r, ui, pop, &kit.fx1_type, models.FxType.toString),
        .fx2_switch => drawBoolPopup(r, ui, pop, &kit.fx2_switch),
        .fx2_type => drawEnumPopupForField(models.FxType, r, ui, pop, &kit.fx2_type, models.FxType.toString),
        .u8_value => {},
        .none => ui.closeDropdown(),
    }
}

/// Draw a styled button
pub fn drawButton(r: *Renderer, ui: *const EditorUI, x: i32, y: i32, w: i32, h: i32, text: []const u8, enabled: bool) bool {
    const hovered = ui.isHovered(x, y, w, h);
    const clicked = enabled and ui.isClicked(x, y, w, h);

    var bg_color = if (enabled) Colors.panel_light else Colors.panel;
    if (hovered and enabled) bg_color = Colors.accent_dark;

    r.drawRoundedRect(x, y, w, h, bg_color, true);
    r.drawRoundedRect(x, y, w, h, Colors.border, false);

    const text_color = if (enabled) Colors.text else Colors.text_dim;
    r.drawTextSmallInBox(text, x, y, w, h, text_color);

    return clicked;
}

/// Draw a green-styled button
pub fn drawGreenButton(r: *Renderer, ui: *const EditorUI, x: i32, y: i32, w: i32, h: i32, text: []const u8, enabled: bool) bool {
    const hovered = ui.isHovered(x, y, w, h);
    const clicked = enabled and ui.isClicked(x, y, w, h);

    var bg_color = if (enabled) Colors.button_green else Colors.panel;
    if (hovered and enabled) bg_color = 0xFF3AAA3A;

    r.drawRoundedRect(x, y, w, h, bg_color, true);
    r.drawRoundedRect(x, y, w, h, Colors.border, false);

    const text_color = if (enabled) Colors.text else Colors.text_dim;
    r.drawTextSmallInBox(text, x, y, w, h, text_color);

    return clicked;
}

/// Draw a slider (internal implementation)
fn drawSliderInternal(r: *Renderer, ui: *const EditorUI, x: i32, y: i32, w: i32, h: i32, value: *u8, min_val: u8, max_val: u8, label: []const u8, show_value: bool) void {
    if (label.len > 0) {
        r.drawTextSmall(label, x, y - r.labelAboveOffset(), Colors.text_dim);
    }
    const value_reserve: i32 = if (show_value) Layout.slider_value_width else 0;
    const track_w = @max(8, w - value_reserve);
    r.drawRoundedRect(x, y, track_w, h, Colors.slider_bg, true);

    const range: f32 = @floatFromInt(max_val - min_val);
    const normalized = @as(f32, @floatFromInt(value.* - min_val)) / range;
    const fill_width: i32 = @intFromFloat(normalized * @as(f32, @floatFromInt(track_w)));

    if (fill_width > 0) {
        r.fillRect(x, y, fill_width, h, Colors.slider_fill);
    }

    if (!ui.isModalOpen() and ui.isHovered(x, y, track_w, h) and ui.input.mouse_down) {
        const relative_x: f32 = @floatFromInt(ui.input.mouse_x - x);
        const new_normalized = std.math.clamp(relative_x / @as(f32, @floatFromInt(track_w)), 0, 1);
        value.* = @intFromFloat(new_normalized * range + @as(f32, @floatFromInt(min_val)));
    }

    if (show_value) {
        var buf: [8]u8 = undefined;
        const val_str = std.fmt.bufPrint(&buf, "{d}", .{value.*}) catch "?";
        r.drawTextSmall(val_str, x + track_w + 4, r.centeredTextYSmall(y, h), Colors.text);
    }
}

/// Draw a slider with custom value text to the right of the track
pub fn drawSliderWithDisplay(r: *Renderer, ui: *const EditorUI, x: i32, y: i32, w: i32, h: i32, value: *u8, min_val: u8, max_val: u8, label: []const u8, display: []const u8) void {
    if (label.len > 0) {
        r.drawTextSmall(label, x, y - r.labelAboveOffset(), Colors.text_dim);
    }
    const track_w = @max(8, w - Layout.slider_value_width);
    r.drawRoundedRect(x, y, track_w, h, Colors.slider_bg, true);

    const range: f32 = @floatFromInt(max_val - min_val);
    const normalized = @as(f32, @floatFromInt(value.* - min_val)) / range;
    const fill_width: i32 = @intFromFloat(normalized * @as(f32, @floatFromInt(track_w)));

    if (fill_width > 0) {
        r.fillRect(x, y, fill_width, h, Colors.slider_fill);
    }

    if (!ui.isModalOpen() and ui.isHovered(x, y, track_w, h) and ui.input.mouse_down) {
        const relative_x: f32 = @floatFromInt(ui.input.mouse_x - x);
        const new_normalized = std.math.clamp(relative_x / @as(f32, @floatFromInt(track_w)), 0, 1);
        value.* = @intFromFloat(new_normalized * range + @as(f32, @floatFromInt(min_val)));
    }

    const clipped_display = r.truncateTextToWidth(display, Layout.slider_value_width - 4);
    r.drawTextSmall(clipped_display, x + track_w + 4, r.centeredTextYSmall(y, h), Colors.text);
}

/// Draw a slider with value display
pub fn drawSlider(r: *Renderer, ui: *const EditorUI, x: i32, y: i32, w: i32, h: i32, value: *u8, min_val: u8, max_val: u8, label: []const u8) void {
    drawSliderInternal(r, ui, x, y, w, h, value, min_val, max_val, label, true);
}

/// Draw a slider without value display (value shown separately as custom label)
pub fn drawSliderNoValue(r: *Renderer, ui: *const EditorUI, x: i32, y: i32, w: i32, h: i32, value: *u8, min_val: u8, max_val: u8, label: []const u8) void {
    drawSliderInternal(r, ui, x, y, w, h, value, min_val, max_val, label, false);
}

/// Draw signed slider
pub fn drawSignedSlider(r: *Renderer, ui: *const EditorUI, x: i32, y: i32, w: i32, h: i32, value: *i8, min_val: i8, max_val: i8, label: []const u8) void {
    if (label.len > 0) {
        r.drawTextSmall(label, x, y - r.labelAboveOffset(), Colors.text_dim);
    }
    const track_w = @max(8, w - Layout.slider_value_width);
    r.drawRoundedRect(x, y, track_w, h, Colors.slider_bg, true);

    const center_x = x + @divFloor(track_w, 2);
    r.fillRect(center_x, y + 2, 1, h - 4, Colors.border);

    const range: f32 = @floatFromInt(max_val - min_val);
    const normalized = (@as(f32, @floatFromInt(value.*)) - @as(f32, @floatFromInt(min_val))) / range;
    const pos_x: i32 = x + @as(i32, @intFromFloat(normalized * @as(f32, @floatFromInt(track_w))));

    const fill_x = @min(center_x, pos_x);
    const fill_w = @max(center_x, pos_x) - fill_x;
    if (fill_w > 0) {
        r.fillRect(fill_x, y, fill_w, h, Colors.slider_fill);
    }

    if (!ui.isModalOpen() and ui.isHovered(x, y, track_w, h) and ui.input.mouse_down) {
        const relative_x: f32 = @floatFromInt(ui.input.mouse_x - x);
        const new_normalized = std.math.clamp(relative_x / @as(f32, @floatFromInt(track_w)), 0, 1);
        value.* = @intFromFloat(new_normalized * range + @as(f32, @floatFromInt(min_val)));
    }

    var buf: [8]u8 = undefined;
    const val_str = std.fmt.bufPrint(&buf, "{d}", .{value.*}) catch "?";
    r.drawTextSmall(val_str, x + track_w + 4, r.centeredTextYSmall(y, h), Colors.text);
}

/// Draw toggle
pub fn drawToggle(r: *Renderer, ui: *const EditorUI, x: i32, y: i32, value: *bool, label: []const u8) void {
    const toggle_w: i32 = 36;
    const toggle_h: i32 = Layout.control_height - 4;

    r.drawTextSmall(label, x + toggle_w + 8, r.centeredTextYSmall(y, toggle_h), Colors.text);

    if (ui.isClicked(x, y, toggle_w, toggle_h)) {
        value.* = !value.*;
    }

    const bg_color = if (value.*) Colors.accent else Colors.slider_bg;
    r.drawRoundedRect(x, y, toggle_w, toggle_h, bg_color, true);

    const knob_x: i32 = if (value.*) x + toggle_w - toggle_h + 2 else x + 2;
    r.fillRect(knob_x, y + 2, toggle_h - 4, toggle_h - 4, Colors.text);
}

/// Draw text box (read-only display). When `is_active_drop`, show accent while dragging over this drop zone.
pub fn drawTextBox(r: *Renderer, ui: *const EditorUI, x: i32, y: i32, w: i32, h: i32, text: []const u8, is_active_drop: bool) void {
    const hovered = ui.isHovered(x, y, w, h);
    var bg_color = if (hovered) Colors.panel_light else Colors.slider_bg;
    if (is_active_drop) {
        bg_color = Colors.accent_dark;
    }

    r.drawRoundedRect(x, y, w, h, bg_color, true);
    const border_col = if (is_active_drop) Colors.accent else Colors.border;
    r.drawRoundedRect(x, y, w, h, border_col, false);

    const display_text = if (text.len > 0) r.truncateTextToWidth(text, w - 8) else "-";
    r.drawTextSmall(display_text, x + 4, r.centeredTextYSmall(y, h), Colors.text);
}

/// Draw scrollbar
pub fn drawScrollbar(r: *Renderer, x: i32, y: i32, w: i32, h: i32, scroll_pos: i32, max_scroll: i32) void {
    if (max_scroll <= 0) return;

    const track_h = h - 4;
    const thumb_h = @max(20, @divFloor(track_h * track_h, track_h + max_scroll));
    const available_h = track_h - thumb_h;
    const thumb_pos: i32 = if (max_scroll > 0)
        @divFloor(scroll_pos * available_h, max_scroll)
    else
        0;

    r.fillRect(x, y + 2, w, track_h, Colors.slider_bg);
    r.fillRect(x, y + 2 + thumb_pos, w, thumb_h, Colors.border);
}

/// Utility: Lerp between two colors
pub fn lerpColor(a: u32, b: u32, t: f32) u32 {
    const t_clamped = std.math.clamp(t, 0.0, 1.0);
    const inv_t = 1.0 - t_clamped;

    const ar: f32 = @floatFromInt((a >> 16) & 0xFF);
    const ag: f32 = @floatFromInt((a >> 8) & 0xFF);
    const ab: f32 = @floatFromInt(a & 0xFF);
    const aa: f32 = @floatFromInt((a >> 24) & 0xFF);

    const br: f32 = @floatFromInt((b >> 16) & 0xFF);
    const bg: f32 = @floatFromInt((b >> 8) & 0xFF);
    const bb: f32 = @floatFromInt(b & 0xFF);
    const ba: f32 = @floatFromInt((b >> 24) & 0xFF);

    const rr: u32 = @intFromFloat(ar * inv_t + br * t_clamped);
    const rg: u32 = @intFromFloat(ag * inv_t + bg * t_clamped);
    const rb: u32 = @intFromFloat(ab * inv_t + bb * t_clamped);
    const ra: u32 = @intFromFloat(aa * inv_t + ba * t_clamped);

    return (ra << 24) | (rr << 16) | (rg << 8) | rb;
}

/// Utility: Lighten a color
pub fn lightenColor(col: u32, amount: f32) u32 {
    const white: u32 = 0xFFFFFFFF;
    return lerpColor(col, white, amount);
}

/// Semi-transparent band drawn over glyphs so selection stays visible on bitmap font.
const text_selection_overlay: u32 = 0x803070C0;

/// Draw field text and keyboard selection highlight (`display_text` may be truncated for width).
pub fn drawTextFieldSelectionAndText(
    r: *Renderer,
    ui: *const EditorUI,
    text_x: i32,
    field_y: i32,
    field_h: i32,
    text_y: i32,
    display_text: []const u8,
) void {
    if (display_text.len > 0) {
        r.drawTextSmall(display_text, text_x, text_y, Colors.text);
    }

    if (!ui.text_input.has_selection) return;

    const sel_a = ui.text_input.selection_start;
    const sel_b = ui.text_input.selection_end;
    if (sel_a == sel_b) return;

    const sel_start: usize = @min(@as(usize, sel_a), @as(usize, sel_b));
    const sel_end: usize = @min(@max(@as(usize, sel_a), @as(usize, sel_b)), display_text.len);
    if (sel_start >= sel_end) return;

    const char_w = r.charAdvanceSmall();
    const sel_w: i32 = @as(i32, @intCast(sel_end - sel_start)) * char_w;
    r.fillRect(text_x + @as(i32, @intCast(sel_start)) * char_w, field_y + 2, sel_w, field_h - 4, text_selection_overlay);
}
