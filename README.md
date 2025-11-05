# base64.zig

A simple and efficient Base64 encoder and decoder for Zig.

## Features

- Pure Zig implementation
- Zero dependencies
- Encode and decode Base64 strings
- Full test coverage

## Requirements

- Zig 0.15.2 or later

## Installation

Add this package to your `build.zig.zon` dependencies:
```bash
zig fetch --save git+https://github.com/YOUR_USERNAME/base64.zig.git
```

Then in your `build.zig`, add:
```zig
const base64_dep = b.dependency("base64", .{
    .target = target,
    .optimize = optimize,
});
exe.root_module.addImport("base64", base64_dep.module("base64"));
```

## Usage
```zig
const std = @import("std");
const Base64 = @import("base64").Base64;

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    // Encode
    const encoded = try Base64.encode(allocator, "Hello, Zig!");
    defer allocator.free(encoded);
    std.debug.print("Encoded: {s}\n", .{encoded});

    // Decode
    const decoded = try Base64.decode(allocator, encoded);
    defer allocator.free(decoded);
    std.debug.print("Decoded: {s}\n", .{decoded});
}
```

## Testing

Run the test suite:
```bash
zig build test
```

## License

MIT License - see [LICENSE](LICENSE) for details.