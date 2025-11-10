const std = @import("std");
const base64 = @import("base64.zig");

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    const encoded = try base64.encode(allocator, "Hello");
    defer allocator.free(encoded);

    const decoded = try base64.decode(allocator, encoded);
    defer allocator.free(decoded);

    std.debug.print("Encoded: {s}\n", .{encoded});
    std.debug.print("Decoded: {s}\n", .{decoded});
}
