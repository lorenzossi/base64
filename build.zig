const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const base64_module = b.addModule("base64", .{
        .root_source_file = b.path("src/base64.zig"),
        .target = target,
        .optimize = optimize,
    });

    _ = base64_module;
}
