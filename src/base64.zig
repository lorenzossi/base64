const std = @import("std");

pub const Base64 = struct {
    
    // Lookup table for converting 6-bit values into Base64 ASCII characters
    const table = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";

    // Takes an input string and returns its Base64-encoded representation
    // Requires an allocator, which must be freed by the caller
    pub fn encode(allocator: std.mem.Allocator, input: []const u8) ![]u8 {
        
        // Prepare variables for iteration
        const input_blocks: usize = (input.len + 2) / 3;
        var output_index: usize = 0;

        // Allocate output buffer on the heap
        const output_size = calc_encode_length(input);
        var output = try allocator.alloc(u8, output_size);
        errdefer allocator.free(output);

        // Process input in blocks of 3 bytes
        for (0..input_blocks) |block|{

            // Index of the first byte in this block
            const block_start = block * 3;
            
            // Read up to 3 bytes, or use 0 for missing bytes (padding)
            const byte0 = if (block_start < input.len) input[block_start] else 0;
            const byte1 = if (block_start + 1 < input.len) input[block_start + 1] else 0;
            const byte2 = if (block_start + 2 < input.len) input[block_start + 2] else 0;

            // Convert 3 bytes (24 bits) into 4 Base64 characters (4 × 6 bits)
            output[output_index] = table[(byte0 >> 2) & 0x3F];
            output[output_index + 1] = table[((byte0 & 0x03) << 4) | ((byte1 >> 4) & 0x0F)];
            output[output_index + 2] = table[((byte1 & 0x0F) << 2) | ((byte2 >> 6) & 0x03)];
            output[output_index + 3] = table[byte2 & 0x3F];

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

    // Calculate the length of the encoded output in 6-bit chunks
    fn calc_encode_length(input: []const u8) usize {
        const num_blocks_out = (input.len + 2) / 3;
        return num_blocks_out * 4;
    }
};

