const std = @import("std");

pub const Config = struct {
    version: []const u8,
    target: std.Target,
    exe_installed_path: []const u8,
};

pub const Result = struct {
    install_step: *std.Build.Step,
    check_step: *std.Build.Step,
    archive_path: []const u8,
};

pub fn printAssetId(target: std.Target, buf: []u8) []const u8 {
    const os: []const u8 = switch (target.os.tag) {
        .linux => "linux",
        .macos => "macos",
        .windows => "windows",
        else => @panic("unsupported release OS"),
    };
    const arch: []const u8 = switch (target.cpu.arch) {
        .x86_64 => "x86_64",
        .aarch64 => "aarch64",
        else => @panic("unsupported release CPU"),
    };
    return std.fmt.bufPrint(buf, "{s}-{s}", .{ os, arch }) catch unreachable;
}

pub fn init(b: *std.Build, cfg: Config, install_exe_step: *std.Build.Step) !Result {
    var asset_id_buf: [32]u8 = undefined;
    const asset_id = printAssetId(cfg.target, &asset_id_buf);

    const staging = b.fmt("zig-out/staging-{s}", .{asset_id});
    const dist_dir = "zig-out/dist";
    const archive_name = if (cfg.target.os.tag == .windows)
        b.fmt("speedsx-{s}-{s}.zip", .{ cfg.version, asset_id })
    else
        b.fmt("speedsx-{s}-{s}.tar.gz", .{ cfg.version, asset_id });
    const archive_path = b.fmt("{s}/{s}", .{ dist_dir, archive_name });

    const bundle = bundleStep(b, cfg, staging, install_exe_step);

    const archive = b.addSystemCommand(&.{"bash", "scripts/make-release-archive.sh"});
    archive.addArg(cfg.version);
    archive.addArg(asset_id);
    archive.addArg(staging);
    archive.addArg(dist_dir);
    archive.step.dependOn(&bundle.step);
    archive.expectExitCode(0);

    const install = b.addInstallFile(
        .{ .cwd_relative = archive_path },
        b.fmt("dist/{s}", .{archive_name}),
    );
    install.step.dependOn(&archive.step);

    const check = if (cfg.target.os.tag == .windows)
        b.addSystemCommand(&.{ "pwsh", "-File", "scripts/distcheck-archive.ps1" })
    else
        b.addSystemCommand(&.{ "bash", "scripts/distcheck-archive.sh" });
    check.addArg(archive_path);
    check.step.dependOn(&install.step);
    check.expectExitCode(0);

    return .{
        .install_step = &install.step,
        .check_step = &check.step,
        .archive_path = archive_path,
    };
}

fn bundleStep(
    b: *std.Build,
    cfg: Config,
    staging: []const u8,
    install_exe_step: *std.Build.Step,
) *std.Build.Step.Run {
    const run = if (cfg.target.os.tag == .windows) blk: {
        const cmd = b.addSystemCommand(&.{ "bash", "scripts/bundle-windows-release.sh" });
        cmd.addArg(cfg.exe_installed_path);
        cmd.addArg(staging);
        break :blk cmd;
    } else blk: {
        const cmd = b.addSystemCommand(&.{ "bash", "scripts/bundle-sdl.sh" });
        cmd.addArg(cfg.exe_installed_path);
        cmd.addArg(staging);
        break :blk cmd;
    };
    run.step.dependOn(install_exe_step);
    run.expectExitCode(0);
    return run;
}