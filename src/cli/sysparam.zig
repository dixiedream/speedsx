const std = @import("std");
const Allocator = std.mem.Allocator;
const xml = @import("xml.zig");

pub const NUM_INT_PADS: usize = 9;
pub const NUM_EXT_PADS: usize = 4;
pub const FX_BLOCK_PRM_COUNT: usize = 20;

pub const IntPadPrm = struct {
    sens: u8 = 8,
    threshold: u8 = 2,
    curve: u8 = 0,
};

pub const ExtPadPrm = struct {
    input_mode: u8 = 0,
    pad_type: u8 = 6,
    sens: u8 = 8,
    threshold: u8 = 21,
    curve: u8 = 0,
    scan_time: u8 = 12,
    retrig_cxl: u8 = 4,
    mask_time: u8 = 8,
    xtalk_cxl: u8 = 40,
    rim_adjust: u8 = 0,
    rim_gain: u8 = 15,
    noise_cxl: u8 = 0,
};

pub const SetupPrm = struct {
    lcd_contrast: u8 = 4,
    lcd_bright: u8 = 4,
    pad_illumi: u8 = 1,
    tempo_indi: u8 = 0,
    fs1_porality: u8 = 0,
    fs2_porality: u8 = 0,
    midi_ch: u8 = 9,
    midi_sync: u8 = 0,
    local_ctrl: u8 = 1,
    soft_thru: u8 = 0,
    midi_pc_ctrl: u8 = 0,
    midi_cc_ctrl: u8 = 0,
    mefct_cc_sel: u8 = 0,
    mefct_cc_knob1: u8 = 0,
    mefct_cc_knob2: u8 = 0,
    usb_midi_thru: u8 = 0,
    pad_lock: u8 = 0,
    auto_power_off: u8 = 1,
    disp_mode: u8 = 1,
    multi_view: u8 = 0,
    usb_dev_mode: u8 = 0,
    startup_kit: u8 = 0,
    int_pads: [NUM_INT_PADS]IntPadPrm = @splat(.{}),
    ext_pads: [NUM_EXT_PADS]ExtPadPrm = @splat(.{}),

    pub fn init() SetupPrm {
        return .{};
    }
};

pub const SysPrm = struct {
    click_snd_grp: u8 = 0,
    click_snd: u8 = 9,
    click_wv: u8 = 0,
    click_interval: u8 = 0,
    click_pan: u8 = 15,
    click_asgn: u8 = 1,
    click_level: u8 = 100,
    aud_in_level: u8 = 100,
    aud_in_asgn: u8 = 0,
    fx2_asgn: u8 = 0,
    system_gain: u8 = 2,
    sub_out_level: u8 = 100,
    usbd_aud_in_level: u8 = 100,
    kit_chain_sw: u8 = 0,
    kit_chain_bank: u8 = 0,
    pad_ctrl_pad: [9]u8 = @splat(0),
    pad_ctrl_ext: [4]u8 = @splat(0),
    pad_ctrl_fs1: u8 = 0,
    pad_ctrl_fs2: u8 = 0,
    vlink_mode: u8 = 0,
    vlink_bank: i8 = -1,
    vlink_ch: u8 = 0,
    vlink_knob1_cc: u8 = 0,
    vlink_knob2_cc: u8 = 0,
    vlink_ctrl_only: u8 = 0,

    pub fn init() SysPrm {
        return .{};
    }
};

/// Internal storage: 0 = -12dB .. 12 = 0dB .. 24 = +12dB (1 dB steps).
pub const meq_gain_center: u8 = 12;
pub const meq_gain_min: u8 = 0;
pub const meq_gain_max: u8 = 24;

pub fn meqGainFromXml(db: i16) u8 {
    const clamped = std.math.clamp(db, -12, 12);
    return @intCast(clamped + 12);
}

pub fn meqGainToXml(index: u8) i8 {
    const clamped = std.math.clamp(index, meq_gain_min, meq_gain_max);
    return @intCast(@as(i16, clamped) - 12);
}

fn parseMeqGainFromElement(element: *const xml.XmlElement, name: []const u8, default: u8) u8 {
    if (element.findChild(name)) |e| {
        const raw = e.getInt(i16) orelse return default;
        if (raw >= -12 and raw <= 12) return meqGainFromXml(raw);
        if (raw >= 13 and raw <= 24) return @intCast(raw);
    }
    return default;
}

pub const MasterEffectPrm = struct {
    meq_lo_gain: u8 = meq_gain_center,
    meq_mid_freq: u8 = 17,
    meq_mid_gain: u8 = meq_gain_center,
    meq_hi_gain: u8 = meq_gain_center,
    fltr_preset: u8 = 0,
    dly_preset: u8 = 0,
    sloop_preset: u8 = 0,
    fltr_type: u8 = 0,
    fltr_prm: [FX_BLOCK_PRM_COUNT]u8 = @splat(0),
    dr_type: u8 = 0,
    dr_prm: [FX_BLOCK_PRM_COUNT]u8 = @splat(0),
    sp_type: u8 = 0,
    sp_prm: [FX_BLOCK_PRM_COUNT]u8 = @splat(0),
    fx_type: u8 = 0,
    fx_prm: [FX_BLOCK_PRM_COUNT]u8 = @splat(0),

    pub fn init() MasterEffectPrm {
        return .{};
    }
};

pub const GlobalSysparam = struct {
    setup: SetupPrm = .{},
    sys: SysPrm = .{},
    master_effect: MasterEffectPrm = .{},

    pub fn init() GlobalSysparam {
        return .{};
    }
};

fn getChildValue(element: *const xml.XmlElement, name: []const u8, comptime T: type, default: T) T {
    if (element.findChild(name)) |e| {
        return e.getInt(T) orelse default;
    }
    return default;
}

fn parseIntPad(element: *const xml.XmlElement) IntPadPrm {
    return .{
        .sens = getChildValue(element, "Sens", u8, 8),
        .threshold = getChildValue(element, "Threshold", u8, 2),
        .curve = getChildValue(element, "Curve", u8, 0),
    };
}

fn parseExtPad(element: *const xml.XmlElement) ExtPadPrm {
    return .{
        .input_mode = getChildValue(element, "InputMode", u8, 0),
        .pad_type = getChildValue(element, "PadType", u8, 6),
        .sens = getChildValue(element, "Sens", u8, 8),
        .threshold = getChildValue(element, "Threshold", u8, 21),
        .curve = getChildValue(element, "Curve", u8, 0),
        .scan_time = getChildValue(element, "ScanTime", u8, 12),
        .retrig_cxl = getChildValue(element, "RetrigCxl", u8, 4),
        .mask_time = getChildValue(element, "MaskTime", u8, 8),
        .xtalk_cxl = getChildValue(element, "XtalkCxl", u8, 40),
        .rim_adjust = getChildValue(element, "RimAdjust", u8, 0),
        .rim_gain = getChildValue(element, "RimGain", u8, 15),
        .noise_cxl = getChildValue(element, "NoiseCxl", u8, 0),
    };
}

pub fn parseSetupElement(element: *const xml.XmlElement) SetupPrm {
    var setup = SetupPrm.init();
    setup.lcd_contrast = getChildValue(element, "LCDContrast", u8, setup.lcd_contrast);
    setup.lcd_bright = getChildValue(element, "LCDBright", u8, setup.lcd_bright);
    setup.pad_illumi = getChildValue(element, "PadIllumi", u8, setup.pad_illumi);
    setup.tempo_indi = getChildValue(element, "TempoIndi", u8, setup.tempo_indi);
    setup.fs1_porality = getChildValue(element, "FS1Porality", u8, setup.fs1_porality);
    setup.fs2_porality = getChildValue(element, "FS2Porality", u8, setup.fs2_porality);
    setup.midi_ch = getChildValue(element, "MIDICh", u8, setup.midi_ch);
    setup.midi_sync = getChildValue(element, "MIDISync", u8, setup.midi_sync);
    setup.local_ctrl = getChildValue(element, "LocalCtrl", u8, setup.local_ctrl);
    setup.soft_thru = getChildValue(element, "SoftThru", u8, setup.soft_thru);
    setup.midi_pc_ctrl = getChildValue(element, "MIDIPCCtrl", u8, setup.midi_pc_ctrl);
    setup.midi_cc_ctrl = getChildValue(element, "MIDICCCtrl", u8, setup.midi_cc_ctrl);
    setup.mefct_cc_sel = getChildValue(element, "MEfctCCSel", u8, setup.mefct_cc_sel);
    setup.mefct_cc_knob1 = getChildValue(element, "MEfctCCKnob1", u8, setup.mefct_cc_knob1);
    setup.mefct_cc_knob2 = getChildValue(element, "MEfctCCKnob2", u8, setup.mefct_cc_knob2);
    setup.usb_midi_thru = getChildValue(element, "USBMIDIThru", u8, setup.usb_midi_thru);
    setup.pad_lock = getChildValue(element, "PadLock", u8, setup.pad_lock);
    setup.auto_power_off = getChildValue(element, "AutoPowerOff", u8, setup.auto_power_off);
    setup.disp_mode = getChildValue(element, "DispMode", u8, setup.disp_mode);
    setup.multi_view = getChildValue(element, "MultiView", u8, setup.multi_view);
    setup.usb_dev_mode = getChildValue(element, "USBDevMode", u8, setup.usb_dev_mode);
    setup.startup_kit = getChildValue(element, "StartupKit", u8, setup.startup_kit);

    var int_i: usize = 0;
    var ext_i: usize = 0;
    for (element.children.items) |*child| {
        if (std.mem.eql(u8, child.name, "IntPad") and int_i < NUM_INT_PADS) {
            setup.int_pads[int_i] = parseIntPad(child);
            int_i += 1;
        } else if (std.mem.eql(u8, child.name, "ExtPad") and ext_i < NUM_EXT_PADS) {
            setup.ext_pads[ext_i] = parseExtPad(child);
            ext_i += 1;
        }
    }
    return setup;
}

pub fn parseSysElement(element: *const xml.XmlElement) SysPrm {
    var sys = SysPrm.init();
    sys.click_snd_grp = getChildValue(element, "ClickSndGrp", u8, sys.click_snd_grp);
    sys.click_snd = getChildValue(element, "ClickSnd", u8, sys.click_snd);
    sys.click_wv = getChildValue(element, "ClickWv", u8, sys.click_wv);
    sys.click_interval = getChildValue(element, "ClickInterval", u8, sys.click_interval);
    sys.click_pan = getChildValue(element, "ClickPan", u8, sys.click_pan);
    sys.click_asgn = getChildValue(element, "ClickAsgn", u8, sys.click_asgn);
    sys.click_level = getChildValue(element, "ClickLevel", u8, sys.click_level);
    sys.aud_in_level = getChildValue(element, "AudInLevel", u8, sys.aud_in_level);
    sys.aud_in_asgn = getChildValue(element, "AudInAsgn", u8, sys.aud_in_asgn);
    sys.fx2_asgn = getChildValue(element, "Fx2Asgn", u8, sys.fx2_asgn);
    sys.system_gain = getChildValue(element, "SystemGain", u8, sys.system_gain);
    sys.sub_out_level = getChildValue(element, "SubOutLevel", u8, sys.sub_out_level);
    sys.usbd_aud_in_level = getChildValue(element, "USBDAudInLevel", u8, sys.usbd_aud_in_level);
    sys.kit_chain_sw = getChildValue(element, "KitChainSw", u8, sys.kit_chain_sw);
    sys.kit_chain_bank = getChildValue(element, "KitChainBank", u8, sys.kit_chain_bank);
    sys.pad_ctrl_pad[0] = getChildValue(element, "PadCtrlPad1", u8, 0);
    sys.pad_ctrl_pad[1] = getChildValue(element, "PadCtrlPad2", u8, 0);
    sys.pad_ctrl_pad[2] = getChildValue(element, "PadCtrlPad3", u8, 0);
    sys.pad_ctrl_pad[3] = getChildValue(element, "PadCtrlPad4", u8, 0);
    sys.pad_ctrl_pad[4] = getChildValue(element, "PadCtrlPad5", u8, 0);
    sys.pad_ctrl_pad[5] = getChildValue(element, "PadCtrlPad6", u8, 0);
    sys.pad_ctrl_pad[6] = getChildValue(element, "PadCtrlPad7", u8, 0);
    sys.pad_ctrl_pad[7] = getChildValue(element, "PadCtrlPad8", u8, 0);
    sys.pad_ctrl_pad[8] = getChildValue(element, "PadCtrlPad9", u8, 0);
    sys.pad_ctrl_ext[0] = getChildValue(element, "PadCtrlExt1", u8, 0);
    sys.pad_ctrl_ext[1] = getChildValue(element, "PadCtrlExt2", u8, 0);
    sys.pad_ctrl_ext[2] = getChildValue(element, "PadCtrlExt3", u8, 0);
    sys.pad_ctrl_ext[3] = getChildValue(element, "PadCtrlExt4", u8, 0);
    sys.pad_ctrl_fs1 = getChildValue(element, "PadCtrlFS1", u8, sys.pad_ctrl_fs1);
    sys.pad_ctrl_fs2 = getChildValue(element, "PadCtrlFS2", u8, sys.pad_ctrl_fs2);
    sys.vlink_mode = getChildValue(element, "VLinkMode", u8, sys.vlink_mode);
    sys.vlink_bank = getChildValue(element, "VLinkBank", i8, sys.vlink_bank);
    sys.vlink_ch = getChildValue(element, "VLinkCh", u8, sys.vlink_ch);
    sys.vlink_knob1_cc = getChildValue(element, "VLinkKnob1CC", u8, sys.vlink_knob1_cc);
    sys.vlink_knob2_cc = getChildValue(element, "VLinkKnob2CC", u8, sys.vlink_knob2_cc);
    sys.vlink_ctrl_only = getChildValue(element, "VLinkCtrlOnly", u8, sys.vlink_ctrl_only);
    return sys;
}

fn readPrmBlock(element: *const xml.XmlElement, prefix: []const u8, dest: *[FX_BLOCK_PRM_COUNT]u8) void {
    var i: usize = 0;
    while (i < FX_BLOCK_PRM_COUNT) : (i += 1) {
        var name_buf: [16]u8 = undefined;
        const tag = std.fmt.bufPrint(&name_buf, "{s}{d}", .{ prefix, i }) catch continue;
        dest[i] = getChildValue(element, tag, u8, dest[i]);
    }
}

pub fn parseMasterEffectElement(element: *const xml.XmlElement) MasterEffectPrm {
    var me = MasterEffectPrm.init();
    me.meq_lo_gain = parseMeqGainFromElement(element, "MEQLoGain", me.meq_lo_gain);
    me.meq_mid_freq = getChildValue(element, "MEQMidFreq", u8, me.meq_mid_freq);
    me.meq_mid_gain = parseMeqGainFromElement(element, "MEQMidGain", me.meq_mid_gain);
    me.meq_hi_gain = parseMeqGainFromElement(element, "MEQHiGain", me.meq_hi_gain);
    me.fltr_preset = getChildValue(element, "FltrPreset", u8, me.fltr_preset);
    me.dly_preset = getChildValue(element, "DlyPreset", u8, me.dly_preset);
    me.sloop_preset = getChildValue(element, "SLoopPreset", u8, me.sloop_preset);
    me.fltr_type = getChildValue(element, "FltrType", u8, me.fltr_type);
    readPrmBlock(element, "FltrPrm", &me.fltr_prm);
    me.dr_type = getChildValue(element, "DrType", u8, me.dr_type);
    readPrmBlock(element, "DrPrm", &me.dr_prm);
    me.sp_type = getChildValue(element, "SpType", u8, me.sp_type);
    readPrmBlock(element, "SpPrm", &me.sp_prm);
    me.fx_type = getChildValue(element, "FxType", u8, me.fx_type);
    readPrmBlock(element, "FxPrm", &me.fx_prm);
    return me;
}

pub fn parseGlobalFromSysparamContent(allocator: Allocator, content: []const u8) !GlobalSysparam {
    const wrapped: []const u8 = if (!std.mem.startsWith(u8, content, "<sys>"))
        try std.fmt.allocPrint(allocator, "<sys>\n{s}\n</sys>", .{content})
    else
        content;
    defer if (wrapped.ptr != content.ptr) allocator.free(@constCast(wrapped));

    var parser = xml.XmlParser.init(allocator, wrapped);
    var root = try parser.parse() orelse return error.InvalidXml;
    defer root.deinit();

    var global = GlobalSysparam.init();
    for (root.children.items) |*child| {
        if (std.mem.eql(u8, child.name, "SetupPrm")) {
            global.setup = parseSetupElement(child);
        } else if (std.mem.eql(u8, child.name, "SysPrm")) {
            global.sys = parseSysElement(child);
        } else if (std.mem.eql(u8, child.name, "MEfctPrm")) {
            global.master_effect = parseMasterEffectElement(child);
        }
    }
    return global;
}

pub fn parseGlobalSysparamFile(allocator: Allocator, io: std.Io, file_path: []const u8) !GlobalSysparam {
    const content = try xml.readFileContents(allocator, io, file_path, 1024 * 1024);
    defer allocator.free(content);
    return parseGlobalFromSysparamContent(allocator, content);
}

test "global sysparam parse fields" {
    const snippet =
        \\<SetupPrm><StartupKit>7</StartupKit><MIDICh>10</MIDICh></SetupPrm>
        \\<SysPrm><ClickLevel>80</ClickLevel></SysPrm>
        \\<MEfctPrm><FxType>19</FxType></MEfctPrm>
    ;
    const global = try parseGlobalFromSysparamContent(std.testing.allocator, snippet);
    try std.testing.expectEqual(@as(u8, 7), global.setup.startup_kit);
    try std.testing.expectEqual(@as(u8, 10), global.setup.midi_ch);
    try std.testing.expectEqual(@as(u8, 80), global.sys.click_level);
    try std.testing.expectEqual(@as(u8, 19), global.master_effect.fx_type);
}

test "meq gain xml conversion" {
    try std.testing.expectEqual(@as(u8, 8), meqGainFromXml(-4));
    try std.testing.expectEqual(@as(u8, 16), meqGainFromXml(4));
    try std.testing.expectEqual(@as(u8, 12), meqGainFromXml(0));
    try std.testing.expectEqual(@as(i8, -4), meqGainToXml(8));
    try std.testing.expectEqual(@as(i8, 4), meqGainToXml(16));
    try std.testing.expectEqual(@as(i8, 0), meqGainToXml(12));
}

test "parse master eq gains from signed dB xml" {
    const snippet =
        \\<MEfctPrm>
        \\<MEQLoGain>-4</MEQLoGain>
        \\<MEQMidGain>4</MEQMidGain>
        \\<MEQHiGain>0</MEQHiGain>
        \\</MEfctPrm>
    ;
    const global = try parseGlobalFromSysparamContent(std.testing.allocator, snippet);
    const me = global.master_effect;
    try std.testing.expectEqual(@as(u8, 8), me.meq_lo_gain);
    try std.testing.expectEqual(@as(u8, 16), me.meq_mid_gain);
    try std.testing.expectEqual(@as(u8, 12), me.meq_hi_gain);
}

test "parse legacy meq gain indices 13..24" {
    const snippet =
        \\<MEfctPrm><MEQLoGain>20</MEQLoGain></MEfctPrm>
    ;
    const global = try parseGlobalFromSysparamContent(std.testing.allocator, snippet);
    try std.testing.expectEqual(@as(u8, 20), global.master_effect.meq_lo_gain);
}