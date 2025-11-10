const std = @import("std");

pub const Base64 = struct {

    // Lookup table for converting 6-bit values into Base64 ASCII characters
    const table = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";

    // Map that maps int values of chars to their index inside table
    const map = blk: {
        var temp: [256]u8 = [_]u8{255} ** 256;
        for (table, 0..) |c, i| {
            temp[c] = @intCast(i);
        }
        break :blk temp;
    };

    /// Encodes arbitrary bytes into Base64 (RFC 4648).
    /// Caller owns returned memory and must free it.
    /// Returns error.OutOfMemory if allocation fails.
    pub fn encode(allocator: std.mem.Allocator, input: []const u8) ![]u8 {

        // Prepare variables for iteration
        const input_blocks: usize = (input.len + 2) / 3;
        var output_index: usize = 0;

        // Allocate output buffer on the heap
        const output_size = calc_encode_length(input);
        var output = try allocator.alloc(u8, output_size);
        errdefer allocator.free(output);

        // Process input in blocks of 3 bytes
        for (0..input_blocks) |block| {

            // Index of the first byte in this block
            const block_start = block * 3;

            // Read up to 3 bytes, or use 0 for missing bytes (padding)
            const byte0 = if (block_start < input.len) input[block_start] else 0;
            const byte1 = if (block_start + 1 < input.len) input[block_start + 1] else 0;
            const byte2 = if (block_start + 2 < input.len) input[block_start + 2] else 0;

            // Convert 3 bytes into 4 Base64 characters
            output[output_index] = index_to_char((byte0 >> 2) & 0x3F);
            output[output_index + 1] = index_to_char(((byte0 & 0x03) << 4) | ((byte1 >> 4) & 0x0F));
            output[output_index + 2] = index_to_char(((byte1 & 0x0F) << 2) | ((byte2 >> 6) & 0x03));
            output[output_index + 3] = index_to_char(byte2 & 0x3F);

            // Move to the next output position
            output_index += 4;
        }

        // Add '=' padding for incomplete 3-byte groups
        const padding_bytes = (3 - (input.len % 3)) % 3;
        if (padding_bytes > 0) {
            output[output_size - 1] = '=';
            if (padding_bytes == 2) {
                output[output_size - 2] = '=';
            }
        }

        return output;
    }

    /// Decodes Base64 into arbitrary bytes.
    /// Caller owns returned memory and must free it.
    /// Returns error.OutOfMemory if allocation fails.
    pub fn decode(allocator: std.mem.Allocator, input: []const u8) ![]u8 {
        // Check for empty input
        if (input.len == 0) return allocator.alloc(u8, 0);

        // Check if input is multiple of 4
        if (input.len % 4 != 0) {
            return error.InvalidBase64Length;
        }

        // Count input padding (=)
        var padding_count: usize = 0;
        if (input[input.len - 1] == '=') padding_count += 1;
        if (input[input.len - 2] == '=') padding_count += 1;

        // Check for invalida caracters in input
        if (padding_count > 0) {
            for (input[0 .. input.len - padding_count]) |c| {
                if (c == '=') return error.InvalidBase64Character;
                if (char_to_index(c) == 255) return error.InvalidBase64Character;
            }
        }

        // Prepare variables for iteration
        const input_blocks: usize = input.len / 4;
        var output_index: usize = 0;

        // Allocate output buffer on the heap
        const output_size = calc_decode_length(input);
        var output = try allocator.alloc(u8, output_size);
        errdefer allocator.free(output);

        // Process input in blocks of 4 bytes
        for (0..input_blocks) |block| {

            // Index of the first byte in this block
            const block_start = block * 4;

            // Read up to 4 bytes
            const byte0 = char_to_index(input[block_start]);
            const byte1 = char_to_index(input[block_start + 1]);
            const byte2 = char_to_index(input[block_start + 2]);
            const byte3 = char_to_index(input[block_start + 3]);

            // Convert 3 bytes (24 bits) into 4 Base64 characters (4 × 6 bits)
            output[output_index] = (byte0 << 2) | (byte1 >> 4);
            if ((output_index + 1) < output_size) output[output_index + 1] = (byte1 << 4) | (byte2 >> 2);
            if ((output_index + 2) < output_size) output[output_index + 2] = (byte2 << 6) | byte3;

            // Move to the next output position
            output_index += 3;
        }

        return output;
    }

    // Calculate the length of the encoded output in 6-bit chunks
    fn calc_encode_length(input: []const u8) usize {
        const length_out = (input.len + 2) / 3;
        return length_out * 4;
    }

    // Calculate the length of the decoded output in 8-bit chunks
    fn calc_decode_length(input: []const u8) usize {
        std.debug.assert(input.len >= 4);
        const num_blocks_out = input.len / 4;

        if (input[input.len - 2] == '=' and input[input.len - 1] == '=') {
            return (num_blocks_out * 3) - 2;
        } else if (input[input.len - 1] == '=') {
            return (num_blocks_out * 3) - 1;
        }

        return num_blocks_out * 3;
    }

    fn index_to_char(input: u8) u8 {
        return table[input];
    }

    fn char_to_index(input: u8) u8 {
        return map[input];
    }
};

pub const encode = Base64.encode;
pub const decode = Base64.decode;

test "Base64 encode" {
    const allocator = std.testing.allocator;

    const result = try encode(allocator, "Hello");
    defer allocator.free(result);
    try std.testing.expectEqualStrings("SGVsbG8=", result);
}

test "Base64 decode basic" {
    const allocator = std.testing.allocator;
    const result = try decode(allocator, "SGVsbG8=");
    defer allocator.free(result);
    try std.testing.expectEqualStrings("Hello", result);
}

test "Base64 roundtrip" {
    const allocator = std.testing.allocator;
    const input = "Hello world!";

    const encoded = try encode(allocator, input);
    defer allocator.free(encoded);

    const decoded = try decode(allocator, encoded);
    defer allocator.free(decoded);

    try std.testing.expectEqualStrings(input, decoded);
}

test "Base64 empty input" {
    const allocator = std.testing.allocator;

    const encoded = try encode(allocator, "");
    defer allocator.free(encoded);
    try std.testing.expectEqualStrings("", encoded);

    const decoded = try decode(allocator, "");
    defer allocator.free(decoded);
    try std.testing.expectEqualStrings("", decoded);
}

test "Base64 invalid character" {
    const allocator = std.testing.allocator;
    try std.testing.expectError(error.InvalidBase64Character, decode(allocator, "SGVs!G8="));
}

test "Base64 invalid length" {
    const allocator = std.testing.allocator;
    try std.testing.expectError(error.InvalidBase64Length, decode(allocator, "SGs"));
}

test "Base64 padding in wrong position" {
    const allocator = std.testing.allocator;
    try std.testing.expectError(error.InvalidBase64Character, decode(allocator, "SG=sbG8="));
    try std.testing.expectError(error.InvalidBase64Character, decode(allocator, "A==="));
    try std.testing.expectError(error.InvalidBase64Character, decode(allocator, "AB=C"));
}

test "Base64 valid double padding" {
    const allocator = std.testing.allocator;

    // "Hi" encodes to "SGk=" with 1 padding
    // "H" encodes to "SA==" with 2 padding
    const result = try decode(allocator, "SA==");
    defer allocator.free(result);
    try std.testing.expectEqualStrings("H", result);
}
