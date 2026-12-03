//! 密码学相关的方法

const std = @import("std");

/// 密码学安全随机数生成器
///
/// ## Explain
/// - `len`: 生成随机数长度
/// - `max`: 每个数值的最大值(0 <= x <= 255)
///
/// ## Examples
/// ```zig
/// const n = try random_number(io, 16, 127);
/// ```
pub fn random_number(io: std.Io, comptime len: u32, comptime max: u32) ![len]u8 {
    var buf: [len]u8 = undefined;
    var index: usize = 0;

    if (max == 0) return error.MacEqlZero;
    if (max > std.math.maxInt(u8)) return error.MaxArgumentOverflow;

    const original_range: u32 = max + 1;
    const limited_range: u32 = 256 - 256 % original_range;
    var generated: [1]u8 = undefined;

    while (index < len) {
        try io.randomSecure(&generated);
        const value: u32 = @intCast(generated[0]);

        // 丢弃均匀范围外的生成值(拒绝采样消除取模偏差)
        if (value < limited_range) {
            // 大范围折叠为小范围
            buf[index] = @intCast(value % original_range);
            index += 1;
        }
    }
    return buf;
}

/// 密码学安全随机数生成器生成密码
///
/// ## Explain
/// - charset: 随机数映射的字符串
///
/// ## Examples
/// ```zig
/// const n_1 = try generate_password_(allocator, io, "ABCabc_-+=");
/// defer allocator.free(n_1);
/// const n_2 = try generate_password_(allocator, io, null);
/// defer allocator.free(n_2);
/// ```
pub fn generate_password(allocator: std.mem.Allocator, io: std.Io, comptime charset: ?[]const u8) ![]const u8 {
    const preset_charset = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!@#$%^&*-_";

    const set = if (charset) |value| value else preset_charset;
    const len: usize = set.len;
    var index: usize = 0;
    var buf = try allocator.alloc(u8, len);

    const limited_range: u32 = 256 - 256 % len;
    var generated: [1]u8 = undefined;

    while (index < len) {
        try io.randomSecure(&generated);
        const value: u32 = @intCast(generated[0]);

        // 丢弃均匀范围外的生成值(拒绝采样消除取模偏差)
        if (value < limited_range) {
            // 大范围折叠为小范围
            buf[index] = set[@intCast(value % len)];
            index += 1;
        }
    }
    return buf;
}
