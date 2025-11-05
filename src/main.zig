const std = @import("std");
const Base64 = @import("base64").Base64;

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    const allocator = gpa.allocator();

    const encoded = try Base64.encode(allocator, "ZigLang");
    defer allocator.free(encoded);

    std.debug.print("Encoded: {s}\n", .{encoded});
}
