const std = @import("std");
const models = @import("../models.zig");
const types = @import("types.zig");
const renderer = @import("renderer.zig");
const state = @import("state.zig");
const widgets = @import("widgets.zig");
const drawing = @import("drawing.zig");

const Colors = types.Colors;
const Layout = types.Layout;
const Renderer = renderer.Renderer;
const EditorUI = state.EditorUI;
const drawButton = widgets.drawButton;
const drawScrollbar = widgets.drawScrollbar;
const drawKitChainNameInput = drawing.drawKitChainNameInput;

fn drawChainListColumn(
    r: *Renderer,
    ui: *EditorUI,
    x: i32,
    list_y: i32,
    w: i32,
    list_h: i32,
    library: *models.KitChainLibrary,
) void {
    const item_h: i32 = Layout.list_item_height;
    const inner_h = list_h;
    const total_h = @as(i32, @intCast(library.count)) * item_h;
    ui.scroll.kit_chains_chain_max_scroll = @max(0, total_h - inner_h);
    ui.scroll.kit_chains_chain_scroll = std.math.clamp(ui.scroll.kit_chains_chain_scroll, 0, ui.scroll.kit_chains_chain_max_scroll);
    ui.scroll.kit_chains_chain_bounds = .{ .x = x, .y = list_y, .w = w, .h = list_h };

    const gutter: i32 = if (ui.scroll.kit_chains_chain_max_scroll > 0) Layout.scrollbar_gutter else 0;
    if (ui.scroll.kit_chains_chain_max_scroll > 0) {
        const sb_x = x + w - gutter + @divFloor(gutter - Layout.scrollbar_width, 2);
        drawScrollbar(r, sb_x, list_y, Layout.scrollbar_width, list_h, ui.scroll.kit_chains_chain_scroll, ui.scroll.kit_chains_chain_max_scroll);
    }

    r.setClipRect(x + 1, list_y + 1, w - 2 - gutter, list_h - 2);

    if (library.count == 0) {
        r.drawTextSmall("No chains", x + 8, list_y + @divFloor(list_h - Layout.font_line_small, 2), Colors.text_dim);
    } else {
        var i: u8 = 0;
        while (i < library.count) : (i += 1) {
            const citem_y = list_y + @as(i32, i) * item_h - ui.scroll.kit_chains_chain_scroll;
            if (citem_y + item_h < list_y or citem_y >= list_y + list_h) continue;

            const chain = &library.chains[i];
            const is_selected = ui.selected_chain == i;
            const item_hovered = ui.isHovered(x + 2, citem_y, w - 4, item_h);

            if (is_selected) {
                r.fillRect(x + 2, citem_y, w - 4 - gutter, item_h, Colors.accent_dark);
            } else if (item_hovered) {
                r.fillRect(x + 2, citem_y, w - 4 - gutter, item_h, Colors.panel_light);
            }

            var num_buf: [8]u8 = undefined;
            const num_str = std.fmt.bufPrint(&num_buf, "{d}.", .{i + 1}) catch "?";
            r.drawTextSmall(num_str, x + 6, citem_y + @divFloor(item_h - Layout.font_line_small, 2), Colors.text_dim);

            const chain_name = chain.getName();
            const name_to_show = r.truncateTextToWidth(if (chain_name.len > 0) chain_name else "Unnamed", w - 56 - gutter);
            r.drawTextSmall(name_to_show, x + 24, citem_y + @divFloor(item_h - Layout.font_line_small, 2), Colors.text);

            var step_buf: [8]u8 = undefined;
            const step_str = std.fmt.bufPrint(&step_buf, "({d})", .{chain.step_count}) catch "";
            r.drawTextSmall(step_str, x + w - 28 - gutter, citem_y + @divFloor(item_h - Layout.font_line_small, 2), Colors.text_dim);

            if (item_hovered and ui.isClicked(x + 2, citem_y, w - 4, item_h)) {
                ui.selected_chain = i;
                ui.selected_chain_step = 0;
            }
        }
    }
    r.clearClipRect();
}

pub fn drawKitChainsPanel(r: *Renderer, ui: *EditorUI, x: i32, y: i32, width: i32, height: i32, project: *models.Project) void {
    r.fillRect(x, y, width, height, Colors.panel);
    r.drawRect(x, y, width, height, Colors.border);

    const title_y = y + Layout.global_settings_padding;
    r.drawTextLarge("KIT CHAINS", x + 12, title_y, Colors.text);

    const library = &project.kit_chain_library;
    const pad: i32 = 12;
    const col_gap: i32 = 12;
    const btn_h: i32 = Layout.button_height;
    const footer_h: i32 = Layout.font_line_small + 12;
    const btn_row_h: i32 = btn_h + 8;

    const columns_top = title_y + Layout.font_line_large + Layout.global_settings_title_tab_gap;
    const bottom_reserve = btn_row_h + footer_h + Layout.global_settings_padding;
    const list_h = height - (columns_top - y) - bottom_reserve;

    const usable_w = width - pad * 2 - col_gap * 2;
    const chain_w: i32 = @max(160, @divFloor(usable_w, 5));
    const steps_w: i32 = @max(220, @divFloor(usable_w * 2, 5));
    const kits_w: i32 = usable_w - chain_w - steps_w;

    var col_x = x + pad;
    const label_y = columns_top;

    r.drawTextSmall("Chains", col_x, label_y, Colors.text);
    const chain_list_y = label_y + Layout.font_line_small + 6;
    r.fillRect(col_x, chain_list_y, chain_w, list_h, Colors.slider_bg);
    r.drawRect(col_x, chain_list_y, chain_w, list_h, Colors.border);
    drawChainListColumn(r, ui, col_x, chain_list_y, chain_w, list_h, library);

    const chain_btn_y = chain_list_y + list_h + 8;
    const chain_btn_w: i32 = @divFloor(chain_w - 8, 3);

    if (drawButton(r, ui, col_x, chain_btn_y, chain_btn_w, btn_h, "New", library.count < models.KitChainLibrary.MAX_CHAINS)) {
        if (library.addChain()) |_| {
            ui.selected_chain = library.count - 1;
        }
    }
    if (drawButton(r, ui, col_x + chain_btn_w + 4, chain_btn_y, chain_btn_w, btn_h, "Delete", library.count > 0)) {
        if (library.deleteChain(ui.selected_chain)) {
            if (ui.selected_chain >= library.count and library.count > 0) {
                ui.selected_chain = library.count - 1;
            }
        }
    }
    if (drawButton(r, ui, col_x + (chain_btn_w + 4) * 2, chain_btn_y, chain_btn_w, btn_h, "Copy", library.count > 0 and library.count < models.KitChainLibrary.MAX_CHAINS)) {
        _ = library.duplicateChain(ui.selected_chain);
    }

    col_x += chain_w + col_gap;

    r.drawTextSmall("Chain Steps", col_x, label_y, Colors.text);
    const steps_list_y = label_y + Layout.font_line_small + 6;
    r.fillRect(col_x, steps_list_y, steps_w, list_h, Colors.slider_bg);
    r.drawRect(col_x, steps_list_y, steps_w, list_h, Colors.border);

    ui.scroll.kit_chains_steps_bounds = .{ .x = col_x, .y = steps_list_y, .w = steps_w, .h = list_h };

    const step_item_h: i32 = Layout.list_item_height;
    const name_input_h: i32 = Layout.control_height;

    if (library.count > 0 and ui.selected_chain < library.count) {
        const chain = &library.chains[ui.selected_chain];
        _ = drawKitChainNameInput(r, ui, col_x + 4, steps_list_y + 4, steps_w - 8, name_input_h, chain);

        const step_list_top = steps_list_y + name_input_h + 6;
        const step_visible_h = list_h - name_input_h - 10;
        const step_total = @as(i32, @intCast(chain.step_count)) * step_item_h;
        ui.scroll.kit_chains_steps_max_scroll = @max(0, step_total - step_visible_h);
        ui.scroll.kit_chains_steps_scroll = std.math.clamp(ui.scroll.kit_chains_steps_scroll, 0, ui.scroll.kit_chains_steps_max_scroll);

        const steps_gutter: i32 = if (ui.scroll.kit_chains_steps_max_scroll > 0) Layout.scrollbar_gutter else 0;
        if (ui.scroll.kit_chains_steps_max_scroll > 0) {
            const sb_x = col_x + steps_w - steps_gutter + @divFloor(steps_gutter - Layout.scrollbar_width, 2);
            drawScrollbar(r, sb_x, step_list_top, Layout.scrollbar_width, step_visible_h, ui.scroll.kit_chains_steps_scroll, ui.scroll.kit_chains_steps_max_scroll);
        }

        r.setClipRect(col_x + 1, step_list_top, steps_w - 2 - steps_gutter, step_visible_h);

        if (chain.step_count == 0) {
            r.drawTextSmall("No steps yet", col_x + 8, step_list_top + @divFloor(step_visible_h - Layout.font_line_small, 2), Colors.text_dim);
        } else {
            var s: u8 = 0;
            while (s < chain.step_count) : (s += 1) {
                const s_y = step_list_top + @as(i32, s) * step_item_h - ui.scroll.kit_chains_steps_scroll;
                if (s_y + step_item_h < step_list_top or s_y >= step_list_top + step_visible_h) continue;

                const is_step_selected = ui.selected_chain_step == s;
                const step_hovered = ui.isHovered(col_x + 2, s_y, steps_w - 4, step_item_h);

                if (is_step_selected) {
                    r.fillRect(col_x + 2, s_y, steps_w - 4 - steps_gutter, step_item_h, Colors.accent_dark);
                } else if (step_hovered) {
                    r.fillRect(col_x + 2, s_y, steps_w - 4 - steps_gutter, step_item_h, Colors.panel_light);
                }

                var snum_buf: [8]u8 = undefined;
                const snum_str = std.fmt.bufPrint(&snum_buf, "{d}.", .{s + 1}) catch "?";
                r.drawTextSmall(snum_str, col_x + 6, s_y + @divFloor(step_item_h - Layout.font_line_small, 2), Colors.text_dim);

                if (chain.getStep(s)) |kit_idx| {
                    if (kit_idx < project.kit_count) {
                        const kit = &project.kits[kit_idx];
                        const kit_name = kit.getName();
                        const kit_show = r.truncateTextToWidth(kit_name, steps_w - 90 - steps_gutter);
                        r.drawTextSmall(kit_show, col_x + 28, s_y + @divFloor(step_item_h - Layout.font_line_small, 2), Colors.text);

                        var knum_buf: [16]u8 = undefined;
                        const knum_str = std.fmt.bufPrint(&knum_buf, "(K{d})", .{kit_idx + 1}) catch "";
                        r.drawTextSmall(knum_str, col_x + steps_w - 40 - steps_gutter, s_y + @divFloor(step_item_h - Layout.font_line_small, 2), Colors.text_dim);
                    } else {
                        r.drawTextSmall("<Invalid>", col_x + 28, s_y + @divFloor(step_item_h - Layout.font_line_small, 2), 0xFFE04040);
                    }
                }

                if (step_hovered and ui.isClicked(col_x + 2, s_y, steps_w - 4, step_item_h)) {
                    ui.selected_chain_step = s;
                }
            }
        }
        r.clearClipRect();

        const step_btn_y = steps_list_y + list_h + 8;
        const step_btn_w: i32 = 56;
        var step_btn_x = col_x;

        if (drawButton(r, ui, step_btn_x, step_btn_y, step_btn_w, btn_h, "Remove", chain.step_count > 0)) {
            _ = chain.removeStep(ui.selected_chain_step);
            if (ui.selected_chain_step >= chain.step_count and chain.step_count > 0) {
                ui.selected_chain_step = chain.step_count - 1;
            }
        }
        step_btn_x += step_btn_w + 4;
        if (drawButton(r, ui, step_btn_x, step_btn_y, 36, btn_h, "Up", ui.selected_chain_step > 0)) {
            if (chain.moveStepUp(ui.selected_chain_step)) {
                ui.selected_chain_step -= 1;
            }
        }
        step_btn_x += 40;
        if (drawButton(r, ui, step_btn_x, step_btn_y, 36, btn_h, "Dn", ui.selected_chain_step < chain.step_count -| 1)) {
            if (chain.moveStepDown(ui.selected_chain_step)) {
                ui.selected_chain_step += 1;
            }
        }
        step_btn_x += 40;
        if (drawButton(r, ui, step_btn_x, step_btn_y, step_btn_w, btn_h, "Clear", chain.step_count > 0)) {
            chain.clear();
            ui.selected_chain_step = 0;
        }
    } else {
        r.drawTextSmall("Select a chain", col_x + 8, steps_list_y + @divFloor(list_h - Layout.font_line_small, 2), Colors.text_dim);
    }

    col_x += steps_w + col_gap;

    r.drawTextSmall("Available Kits (click to add)", col_x, label_y, Colors.text);
    const kits_list_y = label_y + Layout.font_line_small + 6;
    r.fillRect(col_x, kits_list_y, kits_w, list_h, Colors.slider_bg);
    r.drawRect(col_x, kits_list_y, kits_w, list_h, Colors.border);

    const kit_item_h: i32 = Layout.list_item_height;
    const kits_total = @as(i32, @intCast(project.kit_count)) * kit_item_h;
    ui.scroll.kit_chains_kits_max_scroll = @max(0, kits_total - list_h);
    ui.scroll.kit_chains_kits_scroll = std.math.clamp(ui.scroll.kit_chains_kits_scroll, 0, ui.scroll.kit_chains_kits_max_scroll);
    ui.scroll.kit_chains_kits_bounds = .{ .x = col_x, .y = kits_list_y, .w = kits_w, .h = list_h };

    const kits_gutter: i32 = if (ui.scroll.kit_chains_kits_max_scroll > 0) Layout.scrollbar_gutter else 0;
    if (ui.scroll.kit_chains_kits_max_scroll > 0) {
        const sb_x = col_x + kits_w - kits_gutter + @divFloor(kits_gutter - Layout.scrollbar_width, 2);
        drawScrollbar(r, sb_x, kits_list_y, Layout.scrollbar_width, list_h, ui.scroll.kit_chains_kits_scroll, ui.scroll.kit_chains_kits_max_scroll);
    }

    r.setClipRect(col_x + 1, kits_list_y + 1, kits_w - 2 - kits_gutter, list_h - 2);

    if (project.kit_count == 0) {
        r.drawTextSmall("No kits", col_x + 8, kits_list_y + @divFloor(list_h - Layout.font_line_small, 2), Colors.text_dim);
    } else {
        var k: u8 = 0;
        while (k < project.kit_count) : (k += 1) {
            const k_y = kits_list_y + @as(i32, k) * kit_item_h - ui.scroll.kit_chains_kits_scroll;
            if (k_y + kit_item_h < kits_list_y or k_y >= kits_list_y + list_h) continue;

            const kit = &project.kits[k];
            const kit_hovered = ui.isHovered(col_x + 2, k_y, kits_w - 4, kit_item_h);

            if (kit_hovered) {
                r.fillRect(col_x + 2, k_y, kits_w - 4 - kits_gutter, kit_item_h, Colors.button_green);
            }

            var knum_buf: [8]u8 = undefined;
            const knum_str = std.fmt.bufPrint(&knum_buf, "{d}.", .{k + 1}) catch "?";
            r.drawTextSmall(knum_str, col_x + 6, k_y + @divFloor(kit_item_h - Layout.font_line_small, 2), Colors.text_dim);

            const kit_name_show = r.truncateTextToWidth(kit.getName(), kits_w - 40 - kits_gutter);
            r.drawTextSmall(kit_name_show, col_x + 26, k_y + @divFloor(kit_item_h - Layout.font_line_small, 2), Colors.text);

            if (library.count > 0 and ui.selected_chain < library.count) {
                const chain = &library.chains[ui.selected_chain];
                if (kit_hovered and ui.isClicked(col_x + 2, k_y, kits_w - 4, kit_item_h)) {
                    if (chain.step_count < models.KitChain.MAX_STEPS) {
                        _ = chain.addStep(k);
                    }
                }
            }
        }
    }
    r.clearClipRect();

    const footer_y = y + height - Layout.global_settings_padding - Layout.font_line_small;
    const help_line = "Click a kit on the right to add it to the chain";
    r.drawTextSmall(r.truncateTextToWidth(help_line, width - pad * 2), x + pad, footer_y, Colors.text_dim);
}