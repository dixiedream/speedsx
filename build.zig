const std = @import("std");
const SpeedsxDist = @import("src/build/SpeedsxDist.zig");

fn mingwLibDirFromPkgConfig(b: *std.Build) ?[]const u8 {
    const pc_env = b.graph.environ_map.get("PKG_CONFIG_PATH") orelse return null;
    return std.fs.path.dirname(pc_env);
}

/// MSYS2 MinGW: link SDL2.dll (import lib), not static libSDL2.a; SDL2main is static-only.
fn linkSdl2Windows(b: *std.Build, mod: *std.Build.Module) void {
    const no_pkg_config: std.Build.Module.LinkSystemLibraryOptions = .{ .use_pkg_config = .no };
    if (mingwLibDirFromPkgConfig(b)) |lib_dir| {
        mod.addLibraryPath(.{ .cwd_relative = lib_dir });
    }
    mod.linkSystemLibrary("mingw32", no_pkg_config);
    mod.linkSystemLibrary("SDL2main", .{
        .use_pkg_config = .no,
        .preferred_link_mode = .static,
    });
    mod.linkSystemLibrary("SDL2.dll", .{
        .use_pkg_config = .no,
        .preferred_link_mode = .dynamic,
    });
}

fn linkSdl2MacOS(mod: *std.Build.Module) void {
    const frameworks = [_][]const u8{
        "CoreMedia",
        "CoreVideo",
        "Cocoa",
        "IOKit",
        "ForceFeedback",
        "Carbon",
        "GameController",
        "CoreHaptics",
        "Metal",
        "QuartzCore",
    };
    for (frameworks) |name| {
        mod.linkFramework(name, .{});
    }
}

fn sdlBindingsModule(b: *std.Build, target: std.Build.ResolvedTarget, optimize: std.builtin.OptimizeMode) *std.Build.Module {
    const c_builtins = b.createModule(.{
        .root_source_file = b.path("src/bindings/c_builtins.zig"),
        .target = target,
        .optimize = optimize,
    });
    const helpers = b.createModule(.{
        .root_source_file = b.path("src/bindings/helpers.zig"),
        .target = target,
        .optimize = optimize,
    });
    const c_mod = b.createModule(.{
        .root_source_file = b.path("src/bindings/sdl2.zig"),
        .target = target,
        .optimize = optimize,
        .link_libc = true,
        .imports = &.{
            .{ .name = "c_builtins", .module = c_builtins },
            .{ .name = "helpers", .module = helpers },
        },
    });
    return c_mod;
}

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const strip = b.option(bool, "strip", "Strip debug symbols from the executable") orelse false;
    const release_version = b.option([]const u8, "version", "Semver for release archive names (e.g. 0.2.6)") orelse "dev";

    const sdl_pkg_config: std.Build.Module.LinkSystemLibraryOptions = .{
        .use_pkg_config = switch (target.result.os.tag) {
            .macos, .windows => .yes,
            else => .force,
        },
    };

    const c_mod = sdlBindingsModule(b, target, optimize);

    const root_module = b.createModule(.{
        .root_source_file = b.path("src/main.zig"),
        .target = target,
        .optimize = optimize,
        .imports = &.{
            .{ .name = "c", .module = c_mod },
        },
    });
    if (target.result.os.tag == .windows) {
        linkSdl2Windows(b, root_module);
    } else {
        root_module.linkSystemLibrary("SDL2", sdl_pkg_config);
    }
    root_module.link_libc = true;
    if (target.result.os.tag == .macos) {
        linkSdl2MacOS(root_module);
    }

    const exe = b.addExecutable(.{
        .name = "speedsx",
        .root_module = root_module,
    });
    if (strip) root_module.strip = true;
    if (target.result.os.tag == .windows) {
        exe.subsystem = .windows;
    }

    b.installArtifact(exe);

    const run_cmd = b.addRunArtifact(exe);
    run_cmd.step.dependOn(b.getInstallStep());
    run_cmd.addPassthruArgs();

    const run_step = b.step("run", "Run SpeedSX");
    run_step.dependOn(&run_cmd.step);

    const test_core_exe = b.addTest(.{
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/core_tests.zig"),
            .target = target,
            .optimize = optimize,
            .link_libc = true,
        }),
    });

    const run_core_tests = b.addRunArtifact(test_core_exe);
    const test_core_step = b.step("test-core", "Run core unit tests (models, CLI formats)");
    test_core_step.dependOn(&run_core_tests.step);

    const test_step = b.step("test", "Run core unit tests (alias for test-core)");
    test_step.dependOn(&run_core_tests.step);

    const exe_installed_path: []const u8 = if (target.result.os.tag == .windows)
        "zig-out/bin/speedsx.exe"
    else
        "zig-out/bin/speedsx";

    const dist = try SpeedsxDist.init(b, .{
        .version = release_version,
        .target = target.result,
        .exe_installed_path = exe_installed_path,
    }, b.getInstallStep());

    const release_step = b.step("release", "Build portable release archive under zig-out/dist");
    release_step.dependOn(dist.install_step);

    const dist_step = b.step("dist", "Alias for release (portable archive)");
    dist_step.dependOn(dist.install_step);

    const distcheck_step = b.step("distcheck", "Build release archive and smoke-test extracted bundle");
    distcheck_step.dependOn(dist.check_step);
    distcheck_step.dependOn(dist.install_step);
}
