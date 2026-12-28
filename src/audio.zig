/// Cross-platform audio playback using SDL3
/// Supports WAV file playback on Linux, macOS, and Windows
const std = @import("std");
const sdl = @import("sdl.zig");
const c = sdl.c;
const file_io = @import("file_io.zig");

/// Audio playback errors
pub const AudioError = error{
    InitFailed,
    DeviceOpenFailed,
    FileLoadFailed,
    FileNotFound,
    UnsupportedFormat,
    OutOfMemory,
    ConversionFailed,
};

/// Audio sample data with converted buffer
pub const AudioSample = struct {
    original_data: ?[*]u8 = null,
    original_length: u32 = 0,
    original_spec: c.SDL_AudioSpec = std.mem.zeroes(c.SDL_AudioSpec),

    converted_data: ?[]u8 = null,
    converted_length: u32 = 0,
    owns_converted_data: bool = false,

    loaded: bool = false,
    allocator: ?std.mem.Allocator = null,

    pub fn deinit(self: *AudioSample) void {
        if (self.owns_converted_data) {
            if (self.converted_data) |data| {
                if (self.allocator) |alloc| {
                    alloc.free(data);
                }
            }
        }
        self.converted_data = null;
        self.owns_converted_data = false;

        if (self.original_data) |ptr| {
            c.SDL_free(ptr);
            self.original_data = null;
        }

        self.loaded = false;
        self.original_length = 0;
        self.converted_length = 0;
    }
};

/// Audio player using an SDL3 device-bound audio stream
pub const AudioPlayer = struct {
    stream: ?*c.SDL_AudioStream = null,
    playback_spec: c.SDL_AudioSpec = std.mem.zeroes(c.SDL_AudioSpec),
    is_initialized: bool = false,
    volume: u8 = 128,
    allocator: std.mem.Allocator,

    pub fn init(allocator: std.mem.Allocator) AudioPlayer {
        var player = AudioPlayer{
            .allocator = allocator,
        };

        if (c.SDL_WasInit(c.SDL_INIT_AUDIO) == 0) {
            if (!c.SDL_InitSubSystem(c.SDL_INIT_AUDIO)) {
                std.debug.print("Failed to initialize SDL audio: {s}\n", .{c.SDL_GetError()});
                return player;
            }
        }

        const desired = c.SDL_AudioSpec{
            .format = c.SDL_AUDIO_S16,
            .channels = 2,
            .freq = 44100,
        };

        player.stream = c.SDL_OpenAudioDeviceStream(
            c.SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK,
            &desired,
            null,
            null,
        );
        if (player.stream == null) {
            std.debug.print("Failed to open audio stream: {s}\n", .{c.SDL_GetError()});
            return player;
        }

        _ = c.SDL_GetAudioStreamFormat(player.stream, null, &player.playback_spec);
        _ = c.SDL_SetAudioStreamGain(player.stream, 1.0);
        _ = c.SDL_ResumeAudioDevice(c.SDL_GetAudioStreamDevice(player.stream.?));

        player.is_initialized = true;
        return player;
    }

    pub fn deinit(self: *AudioPlayer) void {
        self.stop();
        if (self.stream) |stream| {
            c.SDL_DestroyAudioStream(stream);
            self.stream = null;
        }
        self.is_initialized = false;
    }

    fn loadWavFromPath(path_z: [*:0]const u8, spec: *c.SDL_AudioSpec, audio_buf: *[*]u8, audio_len: *u32) bool {
        var buf_ptr: [*c]u8 = undefined;
        var len: u32 = undefined;
        if (!c.SDL_LoadWAV(path_z, spec, &buf_ptr, &len)) return false;
        audio_buf.* = buf_ptr;
        audio_len.* = len;
        return true;
    }

    pub fn loadFile(self: *AudioPlayer, path: []const u8, sample: *AudioSample) AudioError!void {
        if (!self.is_initialized) return AudioError.InitFailed;

        var path_buf: [512:0]u8 = undefined;
        if (path.len >= path_buf.len) return AudioError.FileNotFound;
        @memcpy(path_buf[0..path.len], path);
        path_buf[path.len] = 0;

        sample.deinit();
        sample.allocator = self.allocator;

        var audio_buf: [*]u8 = undefined;
        var audio_len: u32 = undefined;
        var file_spec: c.SDL_AudioSpec = std.mem.zeroes(c.SDL_AudioSpec);

        if (!loadWavFromPath(&path_buf, &file_spec, &audio_buf, &audio_len)) {
            std.debug.print("Failed to load WAV: {s}\n", .{c.SDL_GetError()});
            return AudioError.FileLoadFailed;
        }

        sample.original_data = audio_buf;
        sample.original_length = audio_len;
        sample.original_spec = file_spec;

        try self.convertSample(sample);
        sample.loaded = true;
    }

    fn convertSample(self: *AudioPlayer, sample: *AudioSample) AudioError!void {
        const src_data = sample.original_data orelse return AudioError.FileLoadFailed;

        const playback = self.playback_spec;
        const needs_convert = sample.original_spec.freq != playback.freq or
            sample.original_spec.format != playback.format or
            sample.original_spec.channels != playback.channels;

        if (!needs_convert) {
            sample.converted_data = src_data[0..sample.original_length];
            sample.converted_length = sample.original_length;
            sample.owns_converted_data = false;
            return;
        }

        var dst_ptr: [*c]u8 = null;
        var dst_len: c_int = 0;
        if (!c.SDL_ConvertAudioSamples(
            &sample.original_spec,
            src_data,
            @intCast(sample.original_length),
            &playback,
            &dst_ptr,
            &dst_len,
        )) {
            std.debug.print("Audio conversion failed: {s}\n", .{c.SDL_GetError()});
            sample.converted_data = src_data[0..sample.original_length];
            sample.converted_length = sample.original_length;
            sample.owns_converted_data = false;
            return AudioError.ConversionFailed;
        }
        defer c.SDL_free(dst_ptr);

        const conv_slice = dst_ptr[0..@intCast(dst_len)];
        const owned = self.allocator.alloc(u8, conv_slice.len) catch return AudioError.OutOfMemory;
        @memcpy(owned, conv_slice);
        sample.converted_data = owned;
        sample.converted_length = @intCast(conv_slice.len);
        sample.owns_converted_data = true;
    }

    pub fn play(self: *AudioPlayer, sample: *AudioSample) void {
        const stream = self.stream orelse return;
        if (!self.is_initialized or !sample.loaded) return;

        const data = sample.converted_data orelse return;

        _ = c.SDL_ClearAudioStream(stream);
        _ = c.SDL_SetAudioStreamGain(stream, @as(f32, @floatFromInt(self.volume)) / 128.0);
        _ = c.SDL_PutAudioStreamData(stream, data.ptr, @intCast(data.len));
        _ = c.SDL_ResumeAudioDevice(c.SDL_GetAudioStreamDevice(stream));
    }

    pub fn playFile(self: *AudioPlayer, path: []const u8, sample: *AudioSample) AudioError!void {
        try self.loadFile(path, sample);
        self.play(sample);
    }

    pub fn stop(self: *AudioPlayer) void {
        if (self.stream) |stream| {
            _ = c.SDL_ClearAudioStream(stream);
        }
    }

    pub fn isPlaying(self: *const AudioPlayer) bool {
        const stream = self.stream orelse return false;
        if (!self.is_initialized) return false;
        return c.SDL_GetAudioStreamQueued(stream) > 0;
    }

    pub fn loadWaveformData(self: *AudioPlayer, path: []const u8, waveform_out: []i16, total_samples: *u32, sample_rate: *u32, channels: *u8) AudioError!void {
        _ = self;

        var path_buf: [512:0]u8 = undefined;
        if (path.len >= path_buf.len) return AudioError.FileNotFound;
        @memcpy(path_buf[0..path.len], path);
        path_buf[path.len] = 0;

        var file_spec: c.SDL_AudioSpec = std.mem.zeroes(c.SDL_AudioSpec);
        var audio_buf: [*]u8 = undefined;
        var audio_len: u32 = undefined;

        if (!loadWavFromPath(&path_buf, &file_spec, &audio_buf, &audio_len)) {
            return AudioError.FileLoadFailed;
        }
        defer c.SDL_free(audio_buf);

        const format: c_int = @intCast(file_spec.format);
        const bytes_per_sample: u32 = switch (format) {
            c.SDL_AUDIO_S16LE, c.SDL_AUDIO_S16BE => 2,
            c.SDL_AUDIO_S32LE, c.SDL_AUDIO_S32BE => 4,
            c.SDL_AUDIO_F32LE, c.SDL_AUDIO_F32BE => 4,
            else => 1,
        };
        const num_channels: u32 = @intCast(@max(file_spec.channels, 1));
        const frame_size = bytes_per_sample * num_channels;
        const total_frames = if (frame_size > 0) audio_len / frame_size else 0;

        total_samples.* = total_frames;
        sample_rate.* = @intCast(file_spec.freq);
        channels.* = @intCast(file_spec.channels);

        if (total_frames == 0 or waveform_out.len == 0) return;

        const samples_per_bucket = @max(1, total_frames / @as(u32, @intCast(waveform_out.len)));
        const audio_data = audio_buf[0..audio_len];

        var bucket_idx: usize = 0;
        while (bucket_idx < waveform_out.len) : (bucket_idx += 1) {
            const start_frame = bucket_idx * samples_per_bucket;
            const end_frame = @min(start_frame + samples_per_bucket, total_frames);

            var max_val: i32 = 0;
            var min_val: i32 = 0;

            var frame: usize = start_frame;
            while (frame < end_frame) : (frame += 1) {
                const byte_offset = frame * frame_size;
                if (byte_offset + bytes_per_sample > audio_len) break;

                const sample_val: i16 = if (bytes_per_sample == 2) blk: {
                    const lo = audio_data[byte_offset];
                    const hi = audio_data[byte_offset + 1];
                    break :blk @bitCast(@as(u16, hi) << 8 | @as(u16, lo));
                } else if (bytes_per_sample == 1) blk: {
                    const val = audio_data[byte_offset];
                    break :blk @as(i16, @intCast(val)) - 128;
                } else blk: {
                    const b2 = audio_data[byte_offset + 2];
                    const b3 = audio_data[byte_offset + 3];
                    break :blk @bitCast(@as(u16, b3) << 8 | @as(u16, b2));
                };

                if (sample_val > max_val) max_val = sample_val;
                if (sample_val < min_val) min_val = sample_val;
            }

            waveform_out[bucket_idx] = @intCast(@divTrunc(max_val - min_val, 2));
        }
    }
};

/// Check if a file is a supported audio format (delegates to file_io)
pub const isSupportedAudioFile = file_io.isSupportedAudio;

test "audio format detection" {
    try std.testing.expect(isSupportedAudioFile("test.wav"));
    try std.testing.expect(isSupportedAudioFile("test.WAV"));
    try std.testing.expect(isSupportedAudioFile("test.aiff"));
    try std.testing.expect(isSupportedAudioFile("test.aif"));
    try std.testing.expect(!isSupportedAudioFile("test.mp3"));
    try std.testing.expect(!isSupportedAudioFile("test.txt"));
}