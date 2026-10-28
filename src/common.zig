//! 通用库

const std = @import("std");

/// 生成 UUID v4（标准 128-bit 随机）
pub fn uuid_v4(io: std.Io, allocator: std.mem.Allocator) ![]const u8 {
    var b: [16]u8 = undefined;

    std.Io.random(io, &b);

    // 版本 4 (0100) + 变体 10
    b[6] = (b[6] & 0x0F) | 0x40;
    b[8] = (b[8] & 0x3F) | 0x80;

    // 格式化为字符串（简化版：直接 hex）
    var hex: [b.len * 2]u8 = undefined;
    _ = try std.fmt.bufPrint(&hex, "{s}", .{std.fmt.bytesToHex(b, .lower)});
    return try allocator.dupe(u8, &hex);
}

test "package_common" {
    try std.testing.expectEqual("common", "common");
}
