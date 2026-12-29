/// SDL3 renderer wrapper with bitmap font support
const std = @import("std");
const sdl = @import("../sdl.zig");
const c = sdl.c;
const font = @import("../font.zig");
const types = @import("types.zig");
const Colors = types.Colors;

/// Bitmap font scale tiers in logical coordinates (before SDL presentation scaling).
const font_scale_small: i32 = types.Layout.font_scale_small;
const font_scale_normal: i32 = types.Layout.font_scale_normal;
const font_scale_large: i32 = types.Layout.font_scale_large;

/// SDL3 renderer wrapper with bitmap font
pub const Renderer = struct {
    sdl_renderer: *c.SDL_Renderer,

    pub fn init(sdl_renderer: *c.SDL_Renderer) Renderer {
        return .{ .sdl_renderer = sdl_renderer };
    }

    pub fn lineHeightSmall(_: *Renderer) i32 {
        return types.Layout.font_line_small;
    }

    pub fn lineHeightNormal(_: *Renderer) i32 {
        return font.CHAR_HEIGHT * font_scale_normal;
    }

    pub fn charAdvanceSmall(_: *Renderer) i32 {
        return (font.CHAR_WIDTH + font.CHAR_SPACING) * font_scale_small;
    }

    pub fn labelAboveOffset(_: *Renderer) i32 {
        return types.Layout.label_above;
    }

    pub fn centeredTextYSmall(self: *Renderer, y: i32, h: i32) i32 {
        return y + @divFloor(h - self.lineHeightSmall(), 2);
    }

    pub fn deinit(self: *Renderer) void {
        _ = self;
    }

    pub fn setClipRect(self: *Renderer, x: i32, y: i32, w: i32, h: i32) void {
        if (w <= 0 or h <= 0) {
            _ = c.SDL_SetRenderClipRect(self.sdl_renderer, null);
            return;
        }
        var clip: c.SDL_Rect = .{ .x = x, .y = y, .w = w, .h = h };
        _ = c.SDL_SetRenderClipRect(self.sdl_renderer, &clip);
    }

    pub fn clearClipRect(self: *Renderer) void {
        _ = c.SDL_SetRenderClipRect(self.sdl_renderer, null);
    }

    pub fn clear(self: *Renderer) void {
        Colors.setRenderColor(self.sdl_renderer, Colors.background);
        _ = c.SDL_RenderClear(self.sdl_renderer);
    }

    fn fRect(x: i32, y: i32, w: i32, h: i32) c.SDL_FRect {
        return .{
            .x = @floatFromInt(x),
            .y = @floatFromInt(y),
            .w = @floatFromInt(w),
            .h = @floatFromInt(h),
        };
    }

    pub fn present(self: *Renderer) void {
        _ = c.SDL_RenderPresent(self.sdl_renderer);
    }

    pub fn fillRect(self: *Renderer, x: i32, y: i32, w: i32, h: i32, col: u32) void {
        Colors.setRenderColor(self.sdl_renderer, col);
        const rect = fRect(x, y, w, h);
        _ = c.SDL_RenderFillRect(self.sdl_renderer, &rect);
    }

    pub fn drawRect(self: *Renderer, x: i32, y: i32, w: i32, h: i32, col: u32) void {
        Colors.setRenderColor(self.sdl_renderer, col);
        const rect = fRect(x, y, w, h);
        _ = c.SDL_RenderRect(self.sdl_renderer, &rect);
    }

    pub fn drawRoundedRect(self: *Renderer, x: i32, y: i32, w: i32, h: i32, col: u32, filled: bool) void {
        if (filled) {
            self.fillRect(x, y, w, h, col);
        } else {
            self.drawRect(x, y, w, h, col);
        }
    }

    /// Draw a character using embedded bitmap font
    fn drawChar(self: *Renderer, char: u8, x: i32, y: i32, col: u32, scale: i32) void {
        if (char < 32 or char > 126) return;

        const char_index: usize = char - 32;
        Colors.setRenderColor(self.sdl_renderer, col);

        // Draw each pixel of the character
        for (0..font.CHAR_HEIGHT) |row| {
            for (0..font.CHAR_WIDTH) |column| {
                if (font.getPixel(char_index, column, row)) {
                    const px = x + @as(i32, @intCast(column)) * scale;
                    const py = y + @as(i32, @intCast(row)) * scale;
                    const rect = fRect(px, py, scale, scale);
                    _ = c.SDL_RenderFillRect(self.sdl_renderer, &rect);
                }
            }
        }
    }

    pub fn drawText(self: *Renderer, text: []const u8, x: i32, y: i32, col: u32) void {
        self.drawTextScaled(text, x, y, col, font_scale_normal);
    }

    pub fn drawTextSmall(self: *Renderer, text: []const u8, x: i32, y: i32, col: u32) void {
        self.drawTextScaled(text, x, y, col, font_scale_small);
    }

    pub fn drawTextLarge(self: *Renderer, text: []const u8, x: i32, y: i32, col: u32) void {
        self.drawTextScaled(text, x, y, col, font_scale_large);
    }

    fn drawTextScaled(self: *Renderer, text: []const u8, x: i32, y: i32, col: u32, scale: i32) void {
        var cursor_x = x;
        for (text) |char| {
            self.drawChar(char, cursor_x, y, col, scale);
            cursor_x += (font.CHAR_WIDTH + font.CHAR_SPACING) * scale;
        }
    }

    pub fn measureTextSmall(_: *Renderer, text: []const u8) i32 {
        return font.textWidth(text) * font_scale_small;
    }

    pub fn measureText(_: *Renderer, text: []const u8) i32 {
        return font.textWidth(text) * font_scale_normal;
    }

    pub fn measureTextLarge(_: *Renderer, text: []const u8) i32 {
        return font.textWidth(text) * font_scale_large;
    }

    /// Longest prefix of `text` whose small-scale width is at most `max_width`.
    pub fn truncateTextToWidth(_: *Renderer, text: []const u8, max_width: i32) []const u8 {
        if (text.len == 0 or max_width <= 0) return "";
        var end: usize = 0;
        while (end <= text.len) : (end += 1) {
            const w = font.textWidth(text[0..end]) * font_scale_small;
            if (w > max_width) {
                if (end == 0) return "";
                return text[0 .. end - 1];
            }
        }
        return text;
    }

    /// Draw word-wrapped small text; returns number of lines drawn (at most `max_lines`).
    pub fn drawTextSmallWrapped(self: *Renderer, text: []const u8, x: i32, y: i32, max_w: i32, line_step: i32, max_lines: usize, col: u32) usize {
        if (text.len == 0 or max_w <= 0 or max_lines == 0) return 0;
        var line_start: usize = 0;
        var lines_drawn: usize = 0;
        var draw_y = y;
        while (line_start < text.len and lines_drawn < max_lines) {
            var end = line_start;
            var last_space: ?usize = null;
            while (end < text.len) {
                if (text[end] == ' ') last_space = end;
                if (self.measureTextSmall(text[line_start .. end + 1]) > max_w) {
                    if (last_space) |sp| {
                        if (sp > line_start) {
                            end = sp;
                            break;
                        }
                    }
                    if (end == line_start) end += 1;
                    break;
                }
                end += 1;
            }
            if (end > text.len) end = text.len;
            const trimmed = std.mem.trim(u8, text[line_start..end], " ");
            if (trimmed.len > 0) {
                const line = self.truncateTextToWidth(trimmed, max_w);
                self.drawTextSmall(line, x, draw_y, col);
                lines_drawn += 1;
                draw_y += line_step;
            }
            line_start = end;
            while (line_start < text.len and text[line_start] == ' ') line_start += 1;
        }
        return lines_drawn;
    }

    /// Draw small text clipped and centered within a rectangle (e.g. buttons).
    pub fn drawTextSmallInBox(self: *Renderer, text: []const u8, x: i32, y: i32, w: i32, h: i32, col: u32) void {
        if (w <= 0 or h <= 0) return;
        var clip: c.SDL_Rect = .{ .x = x, .y = y, .w = w, .h = h };
        _ = c.SDL_SetRenderClipRect(self.sdl_renderer, &clip);
        const clipped = self.truncateTextToWidth(text, w - 8);
        const text_width = self.measureTextSmall(clipped);
        const pad: i32 = 4;
        const text_x = x + @max(pad, @divFloor(w - text_width, 2));
        self.drawTextSmall(clipped, text_x, self.centeredTextYSmall(y, h), col);
        _ = c.SDL_SetRenderClipRect(self.sdl_renderer, null);
    }
};
