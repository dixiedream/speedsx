/// Human-readable labels for SPD-SX global sysparam values (display only).
const std = @import("std");

pub const on_off = &[_][]const u8{ "OFF", "ON" };

pub const usb_dev_mode = &[_][]const u8{ "WAVE MGR", "AUDIO/MIDI" };

pub const auto_power_off = &[_][]const u8{ "OFF", "20min", "4hrs" };

pub const system_gain = &[_][]const u8{ "0dB", "6dB", "12dB" };

pub const fs_polarity = &[_][]const u8{ "NORMAL", "INVERSE" };

pub const kit_chain_bank = &[_][]const u8{ "A", "B", "C", "D", "E", "F", "G", "H" };

pub const pad_illumi = &[_][]const u8{ "OFF", "DYNAMIC", "STATE", "ALL ON" };

pub const tempo_indi = &[_][]const u8{ "OFF", "ON" };

pub const disp_mode = &[_][]const u8{ "SUB NAME", "LEVEL" };

pub const midi_sync = &[_][]const u8{ "OFF", "AUTO" };

pub const click_sound_group = &[_][]const u8{ "PRESET", "USER" };

pub const click_preset_sound = &[_][]const u8{
    "ELECTRONIC",
    "BEEP",
    "PULSE",
    "SWEEP",
    "OLD STYLE",
    "DRUM STICKS",
    "SNARE",
    "CLAVES",
    "COWBELL",
    "SHAKER",
};

pub const click_interval = &[_][]const u8{ "1/4", "1/8", "1/12" };

pub const click_output = &[_][]const u8{ "MASTER OUT", "SUB OUT", "PHONES ONLY" };

pub const audio_assign = &[_][]const u8{ "MASTER", "SUB OUT", "PHONES" };

pub const fx2_assign = &[_][]const u8{ "MASTER", "SUB OUT" };

pub const velocity_curve = &[_][]const u8{
    "LINEAR",
    "EXP1",
    "EXP2",
    "LOG1",
    "LOG2",
    "SPLINE",
    "LOUD1",
    "LOUD2",
};

pub const pad_ctrl = &[_][]const u8{
    "OFF",
    "KIT INC",
    "KIT DEC",
    "CLICK",
    "TAP TEMPO",
    "ALL SOUND OFF",
    "FX1 ON/OFF",
    "FX2 ON/OFF",
    "PAD CHECK",
};

pub const me_fltr_preset = &[_][]const u8{
    "Simple LPF",
    "Simple BPF",
    "Simple HPF",
    "LPF + Sync mod",
    "BPF + Sync mod",
    "HPF + Sync mod",
};

pub const me_dly_preset = &[_][]const u8{
    "Stereo normal",
    "Stereo sync",
    "Pan 1/4",
    "Pan dotted eight",
    "Pan double",
};

pub const me_sloop_preset = &[_][]const u8{
    "Manual",
    "Auto 1/4",
    "Auto 1/8",
    "Auto 1/16",
    "Auto freerun",
};

pub const me_fx_type = &[_][]const u8{
    "Thru",
    "Stereo delay",
    "Sync delay",
    "Tape echo",
    "Chorus",
    "Flanger",
    "Step flanger",
    "Phaser",
    "Step phaser",
    "Eq",
    "Compressor",
    "Filter",
    "Filter + drive",
    "Isolator",
    "Touch wah",
    "Distortion",
    "Ringmod",
    "Pitchshift",
    "Vibrato",
    "Reverb",
    "Slicer",
};

pub const meq_mid_freq = &[_][]const u8{
    "20.0Hz",
    "25.0Hz",
    "31.5Hz",
    "40.0Hz",
    "50.0Hz",
    "63.0Hz",
    "80.0Hz",
    "100Hz",
    "125Hz",
    "160Hz",
    "200Hz",
    "250Hz",
    "315Hz",
    "400Hz",
    "500Hz",
    "630Hz",
    "800Hz",
    "1.00kHz",
    "1.25kHz",
    "1.60kHz",
    "2.00kHz",
    "2.50kHz",
    "3.15kHz",
    "4.00kHz",
    "5.00kHz",
    "6.30kHz",
    "8.00kHz",
    "10.0kHz",
};

fn tableLabel(table: []const []const u8, value: u8) []const u8 {
    if (value >= table.len) return "?";
    return table[value];
}

pub fn labelOnOff(value: u8) []const u8 {
    return tableLabel(on_off, value);
}

pub fn labelUsbDevMode(value: u8) []const u8 {
    return tableLabel(usb_dev_mode, value);
}

pub fn labelAutoPowerOff(value: u8) []const u8 {
    return tableLabel(auto_power_off, value);
}

pub fn formatSystemGain(buf: []u8, value: u8) []const u8 {
    if (value < system_gain.len) return system_gain[value];
    return std.fmt.bufPrint(buf, "{d}", .{value}) catch "?";
}

pub fn labelFsPolarity(value: u8) []const u8 {
    return tableLabel(fs_polarity, value);
}

pub fn labelKitChainBank(value: u8) []const u8 {
    return tableLabel(kit_chain_bank, value);
}

pub fn formatLcdScale(buf: []u8, value: u8) []const u8 {
    const display = @min(value + 1, 10);
    return std.fmt.bufPrint(buf, "{d}", .{display}) catch "?";
}

pub fn labelPadIllumi(value: u8) []const u8 {
    return tableLabel(pad_illumi, value);
}

pub fn labelTempoIndi(value: u8) []const u8 {
    return tableLabel(tempo_indi, value);
}

pub fn labelDispMode(value: u8) []const u8 {
    return tableLabel(disp_mode, value);
}

pub fn labelMidiSync(value: u8) []const u8 {
    return tableLabel(midi_sync, value);
}

pub fn formatClickSoundGroup(buf: []u8, value: u8) []const u8 {
    if (value <= 1) return tableLabel(click_sound_group, value);
    return std.fmt.bufPrint(buf, "USER {d}", .{value}) catch "?";
}

pub fn labelClickPresetSound(value: u8) []const u8 {
    return tableLabel(click_preset_sound, value);
}

pub fn labelClickInterval(value: u8) []const u8 {
    if (value < click_interval.len) return click_interval[value];
    return "?";
}

pub fn formatClickPan(buf: []u8, value: u8) []const u8 {
    if (value > 30) return "?";
    if (value == 15) return "CENTER";
    if (value < 15) {
        const n: u8 = 15 - value;
        return std.fmt.bufPrint(buf, "L{d}", .{n}) catch "?";
    }
    const n: u8 = value - 15;
    return std.fmt.bufPrint(buf, "R{d}", .{n}) catch "?";
}

pub fn labelClickOutput(value: u8) []const u8 {
    return tableLabel(click_output, value);
}

pub fn labelAudioAssign(value: u8) []const u8 {
    return tableLabel(audio_assign, value);
}

pub fn labelFx2Assign(value: u8) []const u8 {
    return tableLabel(fx2_assign, value);
}

pub fn labelVelocityCurve(value: u8) []const u8 {
    return tableLabel(velocity_curve, value);
}

pub fn labelPadCtrl(value: u8, allow_pad_check: bool) []const u8 {
    if (value >= pad_ctrl.len) return "?";
    if (value == 8 and !allow_pad_check) return "?";
    return pad_ctrl[value];
}

pub fn labelMeqMidFreq(value: u8) []const u8 {
    return tableLabel(meq_mid_freq, value);
}

pub fn labelMeFxType(value: u8) []const u8 {
    return tableLabel(me_fx_type, value);
}

pub fn formatEqGainDb(buf: []u8, value: u8) []const u8 {
    if (value > 24) return "?";
    const db: i16 = @as(i16, value) - 12;
    if (db == 0) return std.fmt.bufPrint(buf, "0dB", .{}) catch "?";
    if (db > 0) return std.fmt.bufPrint(buf, "+{d}dB", .{db}) catch "?";
    return std.fmt.bufPrint(buf, "{d}dB", .{db}) catch "?";
}

pub fn formatMidiChannel(buf: []u8, value: u8) []const u8 {
    if (value > 15) return "?";
    return std.fmt.bufPrint(buf, "Ch{d}", .{value + 1}) catch "?";
}

pub fn formatMidiCc(buf: []u8, value: u8) []const u8 {
    if (value == 0) return "OFF";
    if (value > 95) return std.fmt.bufPrint(buf, "#{d}", .{value}) catch "?";
    return std.fmt.bufPrint(buf, "#{d:0>2}", .{value}) catch "?";
}

pub fn formatLevel(buf: []u8, value: u8) []const u8 {
    return std.fmt.bufPrint(buf, "{d}", .{value}) catch "?";
}

pub fn formatStartupKit(buf: []u8, value: u8) []const u8 {
    return std.fmt.bufPrint(buf, "Kit {d:0>3}", .{value + 1}) catch "?";
}

pub fn formatWaveIndex(buf: []u8, value: u8) []const u8 {
    return std.fmt.bufPrint(buf, "Wave {d}", .{value}) catch "?";
}

pub fn formatSensitivity(buf: []u8, value: u8) []const u8 {
    return std.fmt.bufPrint(buf, "{d}", .{value + 1}) catch "?";
}

pub fn formatPreset(buf: []u8, value: u8) []const u8 {
    return std.fmt.bufPrint(buf, "Preset {d}", .{value}) catch "?";
}

pub fn formatVlinkBank(buf: []u8, value: i8) []const u8 {
    if (value < 0) return "OFF";
    return std.fmt.bufPrint(buf, "{d}", .{value + 1}) catch "?";
}

pub fn formatXtalkPercent(buf: []u8, value: u8) []const u8 {
    const pct = (@as(u16, value) * 80 + 32) / 64;
    return std.fmt.bufPrint(buf, "{d}%", .{pct}) catch "?";
}

test "click pan center and sides" {
    var buf: [16]u8 = undefined;
    try std.testing.expectEqualStrings("L15", formatClickPan(&buf, 0));
    try std.testing.expectEqualStrings("CENTER", formatClickPan(&buf, 15));
    try std.testing.expectEqualStrings("R15", formatClickPan(&buf, 30));
}

test "eq gain midpoint" {
    var buf: [16]u8 = undefined;
    try std.testing.expectEqualStrings("0dB", formatEqGainDb(&buf, 12));
    try std.testing.expectEqualStrings("+6dB", formatEqGainDb(&buf, 18));
    try std.testing.expectEqualStrings("-12dB", formatEqGainDb(&buf, 0));
}

test "velocity curve and pad ctrl" {
    try std.testing.expectEqualStrings("LINEAR", labelVelocityCurve(0));
    try std.testing.expectEqualStrings("LOUD2", labelVelocityCurve(7));
    try std.testing.expectEqualStrings("KIT INC", labelPadCtrl(1, false));
    try std.testing.expectEqualStrings("OFF", labelPadCtrl(0, true));
}

test "auto power off and system gain" {
    var buf: [8]u8 = undefined;
    try std.testing.expectEqualStrings("20min", labelAutoPowerOff(1));
    try std.testing.expectEqualStrings("12dB", formatSystemGain(&buf, 2));
}

test "mid freq boundaries" {
    try std.testing.expectEqualStrings("20.0Hz", labelMeqMidFreq(0));
    try std.testing.expectEqualStrings("10.0kHz", labelMeqMidFreq(27));
}

test "master fx type labels" {
    try std.testing.expectEqualStrings("Simple HPF", tableLabel(me_fltr_preset, 2));
    try std.testing.expectEqualStrings("Pan 1/4", tableLabel(me_dly_preset, 2));
    try std.testing.expectEqualStrings("Manual", tableLabel(me_sloop_preset, 0));
    try std.testing.expectEqualStrings("Reverb", labelMeFxType(19));
}