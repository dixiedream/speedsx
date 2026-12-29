const std = @import("std");
const Allocator = std.mem.Allocator;
const types = @import("types.zig");
const storage = @import("storage.zig");

const Kit = types.Kit;
const Pad = types.Pad;
const Wave = types.Wave;
const TagListEntry = types.TagListEntry;
const KitChain = types.KitChain;

/// Write errors
pub const WriteError = error{
    WriteError,
    CreateError,
} || Allocator.Error || std.Io.File.OpenError || std.Io.Writer.Error;

/// XML Writer helper
pub const XmlWriter = struct {
    out: *std.Io.Writer,
    indent_level: usize = 0,
    eol: []const u8 = "\r\n",

    pub fn init(out: *std.Io.Writer) XmlWriter {
        return .{ .out = out };
    }

    pub fn withEol(out: *std.Io.Writer, eol: []const u8) XmlWriter {
        return .{ .out = out, .eol = eol };
    }

    pub fn flush(self: *XmlWriter) WriteError!void {
        try self.out.flush();
    }

    fn writeBytes(self: *XmlWriter, bytes: []const u8) !void {
        try self.out.writeAll(bytes);
    }

    fn writeIndent(self: *XmlWriter) !void {
        var i: usize = 0;
        while (i < self.indent_level) : (i += 1) {
            try self.writeBytes("\t");
        }
    }

    pub fn openTag(self: *XmlWriter, name: []const u8) !void {
        try self.writeIndent();
        try self.writeBytes("<");
        try self.writeBytes(name);
        try self.writeBytes(">");
        try self.writeBytes(self.eol);
        self.indent_level += 1;
    }

    pub fn closeTag(self: *XmlWriter, name: []const u8) !void {
        self.indent_level -= 1;
        try self.writeIndent();
        try self.writeBytes("</");
        try self.writeBytes(name);
        try self.writeBytes(">");
        try self.writeBytes(self.eol);
    }

    pub fn writeElement(self: *XmlWriter, name: []const u8, value: []const u8) !void {
        try self.writeIndent();
        try self.writeBytes("<");
        try self.writeBytes(name);
        try self.writeBytes(">");
        try self.writeBytes(value);
        try self.writeBytes("</");
        try self.writeBytes(name);
        try self.writeBytes(">");
        try self.writeBytes(self.eol);
    }

    pub fn writeIntElement(self: *XmlWriter, name: []const u8, value: anytype) !void {
        var buf: [32]u8 = undefined;
        const str = std.fmt.bufPrint(&buf, "{d}", .{value}) catch return error.WriteError;
        try self.writeElement(name, str);
    }
};

/// Write a kit to a .spd file
pub fn writeKitFile(io: std.Io, kit: *const Kit, file_path: []const u8) !void {
    const file = try std.Io.Dir.createFileAbsolute(io, file_path, .{});
    defer file.close(io);

    var write_buf: [4096]u8 = undefined;
    var file_writer = std.Io.File.Writer.init(file, io, &write_buf);
    var writer = XmlWriter.init(&file_writer.interface);
    try writeKit(&writer, kit);
    try writer.flush();
}

/// Write kit data using XmlWriter
fn writeKit(writer: *XmlWriter, kit: *const Kit) !void {
    try writer.openTag("KitPrm");

    try writer.writeIntElement("Level", kit.level);
    try writer.writeIntElement("Tempo", kit.tempo);

    // Write name
    try writer.writeIntElement("Nm0", kit.nm[0]);
    try writer.writeIntElement("Nm1", kit.nm[1]);
    try writer.writeIntElement("Nm2", kit.nm[2]);
    try writer.writeIntElement("Nm3", kit.nm[3]);
    try writer.writeIntElement("Nm4", kit.nm[4]);
    try writer.writeIntElement("Nm5", kit.nm[5]);
    try writer.writeIntElement("Nm6", kit.nm[6]);
    try writer.writeIntElement("Nm7", kit.nm[7]);

    // Write sub-name
    try writer.writeIntElement("SubNm0", kit.sub_nm[0]);
    try writer.writeIntElement("SubNm1", kit.sub_nm[1]);
    try writer.writeIntElement("SubNm2", kit.sub_nm[2]);
    try writer.writeIntElement("SubNm3", kit.sub_nm[3]);
    try writer.writeIntElement("SubNm4", kit.sub_nm[4]);
    try writer.writeIntElement("SubNm5", kit.sub_nm[5]);
    try writer.writeIntElement("SubNm6", kit.sub_nm[6]);
    try writer.writeIntElement("SubNm7", kit.sub_nm[7]);
    try writer.writeIntElement("SubNm8", kit.sub_nm[8]);
    try writer.writeIntElement("SubNm9", kit.sub_nm[9]);
    try writer.writeIntElement("SubNm10", kit.sub_nm[10]);
    try writer.writeIntElement("SubNm11", kit.sub_nm[11]);
    try writer.writeIntElement("SubNm12", kit.sub_nm[12]);
    try writer.writeIntElement("SubNm13", kit.sub_nm[13]);
    try writer.writeIntElement("SubNm14", kit.sub_nm[14]);
    try writer.writeIntElement("SubNm15", kit.sub_nm[15]);

    // Write FX settings
    try writer.writeIntElement("Fx2Asgn", kit.fx2_asgn);
    try writer.writeIntElement("LinkPad0", kit.link_pad0);
    try writer.writeIntElement("LinkPad1", kit.link_pad1);
    try writer.writeIntElement("Fx1Sw", kit.fx1_sw);
    try writer.writeIntElement("Fx1Type", kit.fx1_type);

    // Write FX1 parameters
    try writer.writeIntElement("Fx1Prm0", kit.fx1_prm[0]);
    try writer.writeIntElement("Fx1Prm1", kit.fx1_prm[1]);
    try writer.writeIntElement("Fx1Prm2", kit.fx1_prm[2]);
    try writer.writeIntElement("Fx1Prm3", kit.fx1_prm[3]);
    try writer.writeIntElement("Fx1Prm4", kit.fx1_prm[4]);
    try writer.writeIntElement("Fx1Prm5", kit.fx1_prm[5]);
    try writer.writeIntElement("Fx1Prm6", kit.fx1_prm[6]);
    try writer.writeIntElement("Fx1Prm7", kit.fx1_prm[7]);
    try writer.writeIntElement("Fx1Prm8", kit.fx1_prm[8]);
    try writer.writeIntElement("Fx1Prm9", kit.fx1_prm[9]);
    try writer.writeIntElement("Fx1Prm10", kit.fx1_prm[10]);
    try writer.writeIntElement("Fx1Prm11", kit.fx1_prm[11]);
    try writer.writeIntElement("Fx1Prm12", kit.fx1_prm[12]);
    try writer.writeIntElement("Fx1Prm13", kit.fx1_prm[13]);
    try writer.writeIntElement("Fx1Prm14", kit.fx1_prm[14]);
    try writer.writeIntElement("Fx1Prm15", kit.fx1_prm[15]);
    try writer.writeIntElement("Fx1Prm16", kit.fx1_prm[16]);
    try writer.writeIntElement("Fx1Prm17", kit.fx1_prm[17]);
    try writer.writeIntElement("Fx1Prm18", kit.fx1_prm[18]);
    try writer.writeIntElement("Fx1Prm19", kit.fx1_prm[19]);

    try writer.writeIntElement("Fx2Sw", kit.fx2_sw);
    try writer.writeIntElement("Fx2Type", kit.fx2_type);

    // Write FX2 parameters
    try writer.writeIntElement("Fx2Prm0", kit.fx2_prm[0]);
    try writer.writeIntElement("Fx2Prm1", kit.fx2_prm[1]);
    try writer.writeIntElement("Fx2Prm2", kit.fx2_prm[2]);
    try writer.writeIntElement("Fx2Prm3", kit.fx2_prm[3]);
    try writer.writeIntElement("Fx2Prm4", kit.fx2_prm[4]);
    try writer.writeIntElement("Fx2Prm5", kit.fx2_prm[5]);
    try writer.writeIntElement("Fx2Prm6", kit.fx2_prm[6]);
    try writer.writeIntElement("Fx2Prm7", kit.fx2_prm[7]);
    try writer.writeIntElement("Fx2Prm8", kit.fx2_prm[8]);
    try writer.writeIntElement("Fx2Prm9", kit.fx2_prm[9]);
    try writer.writeIntElement("Fx2Prm10", kit.fx2_prm[10]);
    try writer.writeIntElement("Fx2Prm11", kit.fx2_prm[11]);
    try writer.writeIntElement("Fx2Prm12", kit.fx2_prm[12]);
    try writer.writeIntElement("Fx2Prm13", kit.fx2_prm[13]);
    try writer.writeIntElement("Fx2Prm14", kit.fx2_prm[14]);
    try writer.writeIntElement("Fx2Prm15", kit.fx2_prm[15]);
    try writer.writeIntElement("Fx2Prm16", kit.fx2_prm[16]);
    try writer.writeIntElement("Fx2Prm17", kit.fx2_prm[17]);
    try writer.writeIntElement("Fx2Prm18", kit.fx2_prm[18]);
    try writer.writeIntElement("Fx2Prm19", kit.fx2_prm[19]);

    // Write pads
    for (&kit.pads) |*pad| {
        try writePad(writer, pad);
    }

    try writer.closeTag("KitPrm");
}

/// Write pad data using XmlWriter
fn writePad(writer: *XmlWriter, pad: *const Pad) !void {
    try writer.openTag("PadPrm");

    try writer.writeIntElement("Wv", pad.wv);
    try writer.writeIntElement("WvLevel", pad.wv_level);
    try writer.writeIntElement("WvPan", pad.wv_pan);
    try writer.writeIntElement("PlayMode", pad.play_mode);
    try writer.writeIntElement("OutAsgn", pad.out_asgn);
    try writer.writeIntElement("MuteGrp", pad.mute_grp);
    try writer.writeIntElement("TempoSync", pad.tempo_sync);
    try writer.writeIntElement("PadMidiCh", pad.pad_midi_ch);
    try writer.writeIntElement("NoteNum", pad.note_num);
    try writer.writeIntElement("MidiCtrl", pad.midi_ctrl);
    try writer.writeIntElement("Loop", pad.loop);
    try writer.writeIntElement("TrigType", pad.trig_type);
    try writer.writeIntElement("GateTime", pad.gate_time);
    try writer.writeIntElement("Dynamics", pad.dynamics);
    try writer.writeIntElement("VoiceAsgn", pad.voice_asgn);
    try writer.writeIntElement("Reverse", pad.reverse);
    try writer.writeIntElement("SubWv", pad.sub_wv);
    try writer.writeIntElement("SubWvLevel", pad.sub_wv_level);
    try writer.writeIntElement("SubWvPan", pad.sub_wv_pan);

    try writer.closeTag("PadPrm");
}

/// Write a wave to a .spd file
pub fn writeWaveFile(io: std.Io, wave: *const Wave, file_path: []const u8) !void {
    const file = try std.Io.Dir.createFileAbsolute(io, file_path, .{});
    defer file.close(io);

    var write_buf: [4096]u8 = undefined;
    var file_writer = std.Io.File.Writer.init(file, io, &write_buf);
    var writer = XmlWriter.init(&file_writer.interface);
    try writeWave(&writer, wave);
    try writer.flush();
}

/// Write wave data using XmlWriter
fn writeWave(writer: *XmlWriter, wave: *const Wave) !void {
    try writer.openTag("WvPrm");

    // Write name
    try writer.writeIntElement("Nm0", wave.nm[0]);
    try writer.writeIntElement("Nm1", wave.nm[1]);
    try writer.writeIntElement("Nm2", wave.nm[2]);
    try writer.writeIntElement("Nm3", wave.nm[3]);
    try writer.writeIntElement("Nm4", wave.nm[4]);
    try writer.writeIntElement("Nm5", wave.nm[5]);
    try writer.writeIntElement("Nm6", wave.nm[6]);
    try writer.writeIntElement("Nm7", wave.nm[7]);
    try writer.writeIntElement("Nm8", wave.nm[8]);
    try writer.writeIntElement("Nm9", wave.nm[9]);
    try writer.writeIntElement("Nm10", wave.nm[10]);
    try writer.writeIntElement("Nm11", wave.nm[11]);

    try writer.writeElement("Path", wave.getPath());
    try writer.writeIntElement("Tag", wave.tag);
    try writer.writeIntElement("Tempo", wave.tempo);
    try writer.writeIntElement("Beat", wave.beat);
    try writer.writeIntElement("Measure", wave.measure);
    try writer.writeIntElement("Start", wave.start);
    try writer.writeIntElement("End", wave.end);

    try writer.closeTag("WvPrm");
}

/// Write tag list to tag_list.spd
pub fn writeTagListFile(io: std.Io, tags: []const TagListEntry, file_path: []const u8) !void {
    const file = try std.Io.Dir.createFileAbsolute(io, file_path, .{});
    defer file.close(io);

    var write_buf: [4096]u8 = undefined;
    var file_writer = std.Io.File.Writer.init(file, io, &write_buf);
    var writer = XmlWriter.init(&file_writer.interface);

    try writer.openTag("TagList");

    for (tags) |*tag| {
        try writer.openTag("TagPrm");

        try writer.writeIntElement("Nm0", tag.nm[0]);
        try writer.writeIntElement("Nm1", tag.nm[1]);
        try writer.writeIntElement("Nm2", tag.nm[2]);
        try writer.writeIntElement("Nm3", tag.nm[3]);
        try writer.writeIntElement("Nm4", tag.nm[4]);
        try writer.writeIntElement("Nm5", tag.nm[5]);
        try writer.writeIntElement("Nm6", tag.nm[6]);
        try writer.writeIntElement("Nm7", tag.nm[7]);
        try writer.writeIntElement("Nm8", tag.nm[8]);
        try writer.writeIntElement("Nm9", tag.nm[9]);
        try writer.writeIntElement("Nm10", tag.nm[10]);
        try writer.writeIntElement("Nm11", tag.nm[11]);
        try writer.writeIntElement("Order", tag.order);

        try writer.closeTag("TagPrm");
    }

    try writer.closeTag("TagList");
    try writer.flush();
}

const xml = @import("xml.zig");

const sysparam = @import("sysparam.zig");
const SetupPrm = sysparam.SetupPrm;
const SysPrm = sysparam.SysPrm;
const MasterEffectPrm = sysparam.MasterEffectPrm;

fn writeIntPad(writer: *XmlWriter, pad: sysparam.IntPadPrm) !void {
    try writer.openTag("IntPad");
    try writer.writeIntElement("Sens", pad.sens);
    try writer.writeIntElement("Threshold", pad.threshold);
    try writer.writeIntElement("Curve", pad.curve);
    try writer.closeTag("IntPad");
}

fn writeExtPad(writer: *XmlWriter, pad: sysparam.ExtPadPrm) !void {
    try writer.openTag("ExtPad");
    try writer.writeIntElement("InputMode", pad.input_mode);
    try writer.writeIntElement("PadType", pad.pad_type);
    try writer.writeIntElement("Sens", pad.sens);
    try writer.writeIntElement("Threshold", pad.threshold);
    try writer.writeIntElement("Curve", pad.curve);
    try writer.writeIntElement("ScanTime", pad.scan_time);
    try writer.writeIntElement("RetrigCxl", pad.retrig_cxl);
    try writer.writeIntElement("MaskTime", pad.mask_time);
    try writer.writeIntElement("XtalkCxl", pad.xtalk_cxl);
    try writer.writeIntElement("RimAdjust", pad.rim_adjust);
    try writer.writeIntElement("RimGain", pad.rim_gain);
    try writer.writeIntElement("NoiseCxl", pad.noise_cxl);
    try writer.closeTag("ExtPad");
}

fn writeSetupPrm(writer: *XmlWriter, setup: *const SetupPrm) !void {
    try writer.openTag("SetupPrm");
    try writer.writeIntElement("LCDContrast", setup.lcd_contrast);
    try writer.writeIntElement("LCDBright", setup.lcd_bright);
    try writer.writeIntElement("PadIllumi", setup.pad_illumi);
    try writer.writeIntElement("TempoIndi", setup.tempo_indi);
    try writer.writeIntElement("FS1Porality", setup.fs1_porality);
    try writer.writeIntElement("FS2Porality", setup.fs2_porality);
    try writer.writeIntElement("MIDICh", setup.midi_ch);
    try writer.writeIntElement("MIDISync", setup.midi_sync);
    try writer.writeIntElement("LocalCtrl", setup.local_ctrl);
    try writer.writeIntElement("SoftThru", setup.soft_thru);
    try writer.writeIntElement("MIDIPCCtrl", setup.midi_pc_ctrl);
    try writer.writeIntElement("MIDICCCtrl", setup.midi_cc_ctrl);
    try writer.writeIntElement("MEfctCCSel", setup.mefct_cc_sel);
    try writer.writeIntElement("MEfctCCKnob1", setup.mefct_cc_knob1);
    try writer.writeIntElement("MEfctCCKnob2", setup.mefct_cc_knob2);
    try writer.writeIntElement("USBMIDIThru", setup.usb_midi_thru);
    try writer.writeIntElement("PadLock", setup.pad_lock);
    try writer.writeIntElement("AutoPowerOff", setup.auto_power_off);
    try writer.writeIntElement("DispMode", setup.disp_mode);
    try writer.writeIntElement("MultiView", setup.multi_view);
    try writer.writeIntElement("USBDevMode", setup.usb_dev_mode);
    try writer.writeIntElement("StartupKit", setup.startup_kit);
    for (setup.int_pads) |pad| {
        try writeIntPad(writer, pad);
    }
    for (setup.ext_pads) |pad| {
        try writeExtPad(writer, pad);
    }
    try writer.closeTag("SetupPrm");
}

fn writeSysPrm(writer: *XmlWriter, sys: *const SysPrm) !void {
    try writer.openTag("SysPrm");
    try writer.writeIntElement("ClickSndGrp", sys.click_snd_grp);
    try writer.writeIntElement("ClickSnd", sys.click_snd);
    try writer.writeIntElement("ClickWv", sys.click_wv);
    try writer.writeIntElement("ClickInterval", sys.click_interval);
    try writer.writeIntElement("ClickPan", sys.click_pan);
    try writer.writeIntElement("ClickAsgn", sys.click_asgn);
    try writer.writeIntElement("ClickLevel", sys.click_level);
    try writer.writeIntElement("AudInLevel", sys.aud_in_level);
    try writer.writeIntElement("AudInAsgn", sys.aud_in_asgn);
    try writer.writeIntElement("Fx2Asgn", sys.fx2_asgn);
    try writer.writeIntElement("SystemGain", sys.system_gain);
    try writer.writeIntElement("SubOutLevel", sys.sub_out_level);
    try writer.writeIntElement("USBDAudInLevel", sys.usbd_aud_in_level);
    try writer.writeIntElement("KitChainSw", sys.kit_chain_sw);
    try writer.writeIntElement("KitChainBank", sys.kit_chain_bank);
    try writer.writeIntElement("PadCtrlPad1", sys.pad_ctrl_pad[0]);
    try writer.writeIntElement("PadCtrlPad2", sys.pad_ctrl_pad[1]);
    try writer.writeIntElement("PadCtrlPad3", sys.pad_ctrl_pad[2]);
    try writer.writeIntElement("PadCtrlPad4", sys.pad_ctrl_pad[3]);
    try writer.writeIntElement("PadCtrlPad5", sys.pad_ctrl_pad[4]);
    try writer.writeIntElement("PadCtrlPad6", sys.pad_ctrl_pad[5]);
    try writer.writeIntElement("PadCtrlPad7", sys.pad_ctrl_pad[6]);
    try writer.writeIntElement("PadCtrlPad8", sys.pad_ctrl_pad[7]);
    try writer.writeIntElement("PadCtrlPad9", sys.pad_ctrl_pad[8]);
    try writer.writeIntElement("PadCtrlExt1", sys.pad_ctrl_ext[0]);
    try writer.writeIntElement("PadCtrlExt2", sys.pad_ctrl_ext[1]);
    try writer.writeIntElement("PadCtrlExt3", sys.pad_ctrl_ext[2]);
    try writer.writeIntElement("PadCtrlExt4", sys.pad_ctrl_ext[3]);
    try writer.writeIntElement("PadCtrlFS1", sys.pad_ctrl_fs1);
    try writer.writeIntElement("PadCtrlFS2", sys.pad_ctrl_fs2);
    try writer.writeIntElement("VLinkMode", sys.vlink_mode);
    try writer.writeIntElement("VLinkBank", sys.vlink_bank);
    try writer.writeIntElement("VLinkCh", sys.vlink_ch);
    try writer.writeIntElement("VLinkKnob1CC", sys.vlink_knob1_cc);
    try writer.writeIntElement("VLinkKnob2CC", sys.vlink_knob2_cc);
    try writer.writeIntElement("VLinkCtrlOnly", sys.vlink_ctrl_only);
    try writer.closeTag("SysPrm");
}

/// SPD-SX sysparam.spd writes FltrPrm5 before FltrPrm4 (device XML order).
const fltr_prm_write_order: [sysparam.FX_BLOCK_PRM_COUNT]u8 = .{ 0, 1, 2, 3, 5, 4, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19 };

const sequential_prm_order: [sysparam.FX_BLOCK_PRM_COUNT]u8 = .{ 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19 };

fn writeMePrmBlock(writer: *XmlWriter, prefix: []const u8, prms: *const [sysparam.FX_BLOCK_PRM_COUNT]u8, index_order: []const u8) !void {
    for (index_order) |i| {
        var name_buf: [16]u8 = undefined;
        const tag = try std.fmt.bufPrint(&name_buf, "{s}{d}", .{ prefix, i });
        try writer.writeIntElement(tag, prms[i]);
    }
}

fn writeMasterEffectPrm(writer: *XmlWriter, me: *const MasterEffectPrm) !void {
    try writer.openTag("MEfctPrm");
    try writer.writeIntElement("MEQLoGain", sysparam.meqGainToXml(me.meq_lo_gain));
    try writer.writeIntElement("MEQMidFreq", me.meq_mid_freq);
    try writer.writeIntElement("MEQMidGain", sysparam.meqGainToXml(me.meq_mid_gain));
    try writer.writeIntElement("MEQHiGain", sysparam.meqGainToXml(me.meq_hi_gain));
    try writer.writeIntElement("FltrPreset", me.fltr_preset);
    try writer.writeIntElement("DlyPreset", me.dly_preset);
    try writer.writeIntElement("SLoopPreset", me.sloop_preset);
    try writer.writeIntElement("FltrType", me.fltr_type);
    try writeMePrmBlock(writer, "FltrPrm", &me.fltr_prm, &fltr_prm_write_order);
    try writer.writeIntElement("DrType", me.dr_type);
    try writeMePrmBlock(writer, "DrPrm", &me.dr_prm, &sequential_prm_order);
    try writer.writeIntElement("SpType", me.sp_type);
    try writeMePrmBlock(writer, "SpPrm", &me.sp_prm, &sequential_prm_order);
    try writer.writeIntElement("FxType", me.fx_type);
    try writeMePrmBlock(writer, "FxPrm", &me.fx_prm, &sequential_prm_order);
    try writer.closeTag("MEfctPrm");
}

/// Match line endings in an existing SPD-SX XML file when merging; default CRLF for new files.
fn detectLineEnding(data: []const u8) []const u8 {
    if (std.mem.indexOf(u8, data, "\r\n") != null) return "\r\n";
    return "\n";
}

fn formatSetupPrmSection(allocator: Allocator, setup: *const SetupPrm, eol: []const u8) ![]u8 {
    var buf = std.Io.Writer.Allocating.init(allocator);
    defer buf.deinit();
    var writer = XmlWriter.withEol(&buf.writer, eol);
    try writeSetupPrm(&writer, setup);
    return buf.toOwnedSlice();
}

fn formatSysPrmSection(allocator: Allocator, sys: *const SysPrm, eol: []const u8) ![]u8 {
    var buf = std.Io.Writer.Allocating.init(allocator);
    defer buf.deinit();
    var writer = XmlWriter.withEol(&buf.writer, eol);
    try writeSysPrm(&writer, sys);
    return buf.toOwnedSlice();
}

fn formatMasterEffectSection(allocator: Allocator, me: *const MasterEffectPrm, eol: []const u8) ![]u8 {
    var buf = std.Io.Writer.Allocating.init(allocator);
    defer buf.deinit();
    var writer = XmlWriter.withEol(&buf.writer, eol);
    try writeMasterEffectPrm(&writer, me);
    return buf.toOwnedSlice();
}

fn trailingWhitespaceSuffix(slice: []const u8) []const u8 {
    var i = slice.len;
    while (i > 0) {
        const c = slice[i - 1];
        if (c == '\n' or c == '\r' or c == ' ' or c == '\t') {
            i -= 1;
            continue;
        }
        break;
    }
    return slice[i..];
}

fn trimTrailingWhitespace(slice: []const u8) []const u8 {
    var i = slice.len;
    while (i > 0) {
        const c = slice[i - 1];
        if (c == '\n' or c == '\r' or c == ' ' or c == '\t') {
            i -= 1;
            continue;
        }
        break;
    }
    return slice[0..i];
}

fn restoreTrailingWhitespace(allocator: Allocator, content: []const u8, desired_suffix: []const u8) ![]u8 {
    const body = trimTrailingWhitespace(content);
    if (desired_suffix.len == 0) return try allocator.dupe(u8, body);
    return try std.mem.concat(allocator, u8, &.{ body, desired_suffix });
}

/// Drop one line break after a replaced section close tag (new section already ends with EOL).
fn skipOneLeadingLineBreak(slice: []const u8) []const u8 {
    if (slice.len >= 2 and slice[0] == '\r' and slice[1] == '\n') return slice[2..];
    if (slice.len >= 1 and slice[0] == '\n') return slice[1..];
    return slice;
}

/// Replace a top-level XML section by open/close tag names, or append if missing.
pub fn replaceTopLevelSection(allocator: Allocator, existing: []const u8, open_tag: []const u8, close_tag: []const u8, new_section: []const u8) ![]u8 {
    const start = std.mem.indexOf(u8, existing, open_tag) orelse {
        if (existing.len == 0) return try allocator.dupe(u8, new_section);
        const merged = try std.mem.concat(allocator, u8, &.{ existing, "\r\n", new_section });
        return merged;
    };
    const tail = existing[start..];
    const close_rel = std.mem.indexOf(u8, tail, close_tag) orelse {
        return try allocator.dupe(u8, new_section);
    };
    const end = start + close_rel + close_tag.len;
    const after = skipOneLeadingLineBreak(existing[end..]);

    const merged = try std.mem.concat(allocator, u8, &.{ existing[0..start], new_section, after });
    return merged;
}

const kit_chain_open = "<KitChainPrm>";
const kit_chain_close = "</KitChainPrm>";

/// Replace only the KitChainPrm section, preserving SetupPrm, MEfctPrm, etc.
pub fn replaceKitChainPrmSection(allocator: Allocator, existing: []const u8, new_section: []const u8) ![]u8 {
    return replaceTopLevelSection(allocator, existing, kit_chain_open, kit_chain_close, new_section);
}

fn writeKitChainPrm(writer: *XmlWriter, chains: []const KitChain) !void {
    try writer.openTag("KitChainPrm");

    for (chains) |*chain| {
        try writer.openTag("KitChain");

        try writer.writeIntElement("Nm0", chain.nm[0]);
        try writer.writeIntElement("Nm1", chain.nm[1]);
        try writer.writeIntElement("Nm2", chain.nm[2]);
        try writer.writeIntElement("Nm3", chain.nm[3]);
        try writer.writeIntElement("Nm4", chain.nm[4]);
        try writer.writeIntElement("Nm5", chain.nm[5]);
        try writer.writeIntElement("Nm6", chain.nm[6]);
        try writer.writeIntElement("Nm7", chain.nm[7]);
        try writer.writeIntElement("Nm8", chain.nm[8]);
        try writer.writeIntElement("Nm9", chain.nm[9]);

        try writer.writeIntElement("Stp0", chain.steps[0]);
        try writer.writeIntElement("Stp1", chain.steps[1]);
        try writer.writeIntElement("Stp2", chain.steps[2]);
        try writer.writeIntElement("Stp3", chain.steps[3]);
        try writer.writeIntElement("Stp4", chain.steps[4]);
        try writer.writeIntElement("Stp5", chain.steps[5]);
        try writer.writeIntElement("Stp6", chain.steps[6]);
        try writer.writeIntElement("Stp7", chain.steps[7]);
        try writer.writeIntElement("Stp8", chain.steps[8]);
        try writer.writeIntElement("Stp9", chain.steps[9]);
        try writer.writeIntElement("Stp10", chain.steps[10]);
        try writer.writeIntElement("Stp11", chain.steps[11]);
        try writer.writeIntElement("Stp12", chain.steps[12]);
        try writer.writeIntElement("Stp13", chain.steps[13]);
        try writer.writeIntElement("Stp14", chain.steps[14]);
        try writer.writeIntElement("Stp15", chain.steps[15]);
        try writer.writeIntElement("Stp16", chain.steps[16]);
        try writer.writeIntElement("Stp17", chain.steps[17]);
        try writer.writeIntElement("Stp18", chain.steps[18]);
        try writer.writeIntElement("Stp19", chain.steps[19]);

        try writer.closeTag("KitChain");
    }

    try writer.closeTag("KitChainPrm");
}

/// Format KitChainPrm XML into an allocated buffer.
pub fn formatKitChainPrm(allocator: Allocator, chains: []const KitChain, eol: []const u8) ![]u8 {
    var allocating = std.Io.Writer.Allocating.init(allocator);
    defer allocating.deinit();

    var writer = XmlWriter.withEol(&allocating.writer, eol);
    try writeKitChainPrm(&writer, chains);
    return allocating.toOwnedSlice();
}

fn writeFileContents(io: std.Io, file_path: []const u8, data: []const u8) !void {
    const file = try std.Io.Dir.createFileAbsolute(io, file_path, .{});
    defer file.close(io);

    var write_buf: [4096]u8 = undefined;
    var file_writer = std.Io.File.Writer.init(file, io, &write_buf);
    try file_writer.interface.writeAll(data);
    try file_writer.interface.flush();
}

/// Write kit chains to sysparam.spd, preserving other top-level sections when present.
pub fn writeKitChainFile(allocator: Allocator, io: std.Io, chains: []const KitChain, file_path: []const u8) !void {
    try writeSysparamFile(allocator, io, null, chains, file_path);
}

/// Write global sections and kit chains to sysparam.spd, merging with existing content.
pub fn writeSysparamFile(
    allocator: Allocator,
    io: std.Io,
    global: ?*const sysparam.GlobalSysparam,
    chains: []const KitChain,
    file_path: []const u8,
) !void {
    var data = xml.readFileContents(allocator, io, file_path, 1024 * 1024) catch |err| switch (err) {
        error.FileNotFound => try allocator.alloc(u8, 0),
        else => return err,
    };

    const orig_trail = try allocator.dupe(u8, trailingWhitespaceSuffix(data));
    defer allocator.free(orig_trail);

    const eol = detectLineEnding(data);

    const chain_section = try formatKitChainPrm(allocator, chains, eol);
    defer allocator.free(chain_section);

    if (global) |g| {
        const setup_section = try formatSetupPrmSection(allocator, &g.setup, eol);
        defer allocator.free(setup_section);
        const next = try replaceTopLevelSection(allocator, data, "<SetupPrm>", "</SetupPrm>", setup_section);
        allocator.free(data);
        data = next;

        const sys_section = try formatSysPrmSection(allocator, &g.sys, eol);
        defer allocator.free(sys_section);
        const next2 = try replaceTopLevelSection(allocator, data, "<SysPrm>", "</SysPrm>", sys_section);
        allocator.free(data);
        data = next2;

        const mefct_section = try formatMasterEffectSection(allocator, &g.master_effect, eol);
        defer allocator.free(mefct_section);
        const next3 = try replaceTopLevelSection(allocator, data, "<MEfctPrm>", "</MEfctPrm>", mefct_section);
        allocator.free(data);
        data = next3;
    }

    const merged = try replaceKitChainPrmSection(allocator, data, chain_section);
    allocator.free(data);

    const final = try restoreTrailingWhitespace(allocator, merged, orig_trail);
    defer allocator.free(merged);
    defer allocator.free(final);

    try writeFileContents(io, file_path, final);
}

/// Export entire configuration to SPD-SX directory structure
pub fn exportConfiguration(io: std.Io, data_store: *const storage.DataStore, base_path: []const u8, allocator: Allocator) !void {
    // Create directory structure
    const kit_dir = try std.fmt.allocPrint(allocator, "{s}/SPD-SX/KIT", .{base_path});
    defer allocator.free(kit_dir);

    const system_dir = try std.fmt.allocPrint(allocator, "{s}/SPD-SX/SYSTEM", .{base_path});
    defer allocator.free(system_dir);

    std.Io.Dir.createDirPath(.cwd(), io, kit_dir) catch {};
    std.Io.Dir.createDirPath(.cwd(), io, system_dir) catch {};

    // Write kits
    for (data_store.kits.getAll(), 0..) |*kit, i| {
        var filename_buf: [512]u8 = undefined;
        const filename = try std.fmt.bufPrint(&filename_buf, "{s}/kit{d:0>3}.spd", .{ kit_dir, i });
        try writeKitFile(io, kit, filename);
    }

    // Write waves
    for (data_store.waves.getAll()) |*wave| {
        const wave_dir = try std.fmt.allocPrint(allocator, "{s}/SPD-SX/WAVE/PRM/{d:0>2}", .{ base_path, wave.wave_id / 100 });
        defer allocator.free(wave_dir);

        std.Io.Dir.createDirPath(.cwd(), io, wave_dir) catch {};

        var filename_buf: [512]u8 = undefined;
        const filename = try std.fmt.bufPrint(&filename_buf, "{s}/{d:0>2}.spd", .{ wave_dir, wave.wave_id % 100 });
        try writeWaveFile(io, wave, filename);
    }

    // Write tag list
    const tag_file = try std.fmt.allocPrint(allocator, "{s}/tag_list.spd", .{system_dir});
    defer allocator.free(tag_file);
    try writeTagListFile(io, data_store.tags.getAll(), tag_file);

    // Write sysparam (global settings + kit chains)
    const chain_file = try std.fmt.allocPrint(allocator, "{s}/sysparam.spd", .{system_dir});
    defer allocator.free(chain_file);
    try writeSysparamFile(allocator, io, &data_store.global, data_store.kit_chains.getAll(), chain_file);
}

test "replaceKitChainPrmSection preserves surrounding sysparam content" {
    const allocator = std.testing.allocator;
    const existing =
        \\<SetupPrm>
        \\<StartupKit>5</StartupKit>
        \\</SetupPrm>
        \\<KitChainPrm>
        \\<KitChain><Stp0>1</Stp0></KitChain>
        \\</KitChainPrm>
        \\<MEfctPrm></MEfctPrm>
    ;
    const new_section =
        \\<KitChainPrm>
        \\<KitChain><Stp0>2</Stp0></KitChain>
        \\</KitChainPrm>
    ;

    const merged = try replaceKitChainPrmSection(allocator, existing, new_section);
    defer allocator.free(merged);

    try std.testing.expect(std.mem.startsWith(u8, merged, "<SetupPrm>"));
    try std.testing.expect(std.mem.indexOf(u8, merged, "<StartupKit>5</StartupKit>") != null);
    try std.testing.expect(std.mem.indexOf(u8, merged, "<Stp0>2</Stp0>") != null);
    try std.testing.expect(std.mem.indexOf(u8, merged, "<MEfctPrm>") != null);
    try std.testing.expect(std.mem.indexOf(u8, merged, "<Stp0>1</Stp0>") == null);
}

test "writeKitFile persists non-empty kit XML" {
    var threaded: std.Io.Threaded = .init(std.testing.allocator, .{});
    defer threaded.deinit();
    const io = threaded.io();

    var tmp_dir = std.testing.tmpDir(.{});
    defer tmp_dir.cleanup();

    const base_path = try tmp_dir.dir.realPathFileAlloc(io, ".", std.testing.allocator);
    defer std.testing.allocator.free(base_path);

    const kit_file_path = try std.fmt.allocPrint(std.testing.allocator, "{s}/kit000.spd", .{base_path});
    defer std.testing.allocator.free(kit_file_path);

    var kit = Kit.init();
    kit.level = 100;
    kit.tempo = 1200;

    try writeKitFile(io, &kit, kit_file_path);

    const parsed = try xml.parseKitFile(std.testing.allocator, io, kit_file_path);
    try std.testing.expectEqual(@as(u8, 100), parsed.level);
    try std.testing.expectEqual(@as(u16, 1200), parsed.tempo);
}
