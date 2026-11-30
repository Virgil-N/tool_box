//! 常用方法

const std = @import("std");

/// 生成 UUID v4（标准 128-bit 随机）
pub fn uuid_v4_(io: std.Io) ![32]u8 {
    var b: [16]u8 = undefined;

    try std.Io.randomSecure(io, &b);

    // 版本 4 (0100) + 变体 10
    b[6] = (b[6] & 0x0F) | 0x40;
    b[8] = (b[8] & 0x3F) | 0x80;

    // 格式化为字符串（简化版：直接 hex）
    var hex: [b.len * 2]u8 = undefined;
    _ = try std.mem.print(&hex, "{s}", .{std.fmt.bytesToHex(b, .lower)});
    return hex;
}

test "common" {
    try std.testing.expectEqual("common", "common");
}
