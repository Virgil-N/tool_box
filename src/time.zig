//! 时间相关的方法

const std = @import("std");

/// 将时间戳转换成字符串切片
pub fn convertTimeStampToDateString(allocator: std.mem.Allocator, tstp: std.Io.Clock.Timestamp) ![]const u8 {
    // toSeconds 底层调用的是 @intCast 在参数数据不对的情况下会报错
    // const occurred_at_number = std.math.cast(u64, tstp.raw.toSeconds());
    const occurred_at_number = std.math.cast(u64, @divTrunc(tstp.raw.nanoseconds, std.time.ns_per_s));

    if (occurred_at_number) |occurred_at| {
        const day_epoch: std.time.epoch.EpochSeconds = .{ .secs = @truncate(occurred_at) };
        const year = day_epoch.getEpochDay().calculateYearDay().year;
        const month = day_epoch.getEpochDay().calculateYearDay().calculateMonthDay().month.numeric();
        const day = day_epoch.getEpochDay().calculateYearDay().calculateMonthDay().day_index + 1;
        const hour = day_epoch.getDaySeconds().getHoursIntoDay();
        const minute = day_epoch.getDaySeconds().getMinutesIntoHour();
        const second = day_epoch.getDaySeconds().getSecondsIntoMinute();

        const formatted_time_text = try allocator.print("{d:0>4}-{d:0>2}-{d:0>2} {d:0>2}:{d:0>2}:{d:0>2}", .{ year, month, day, hour, minute, second });

        return formatted_time_text;
    } else {
        return try allocator.print("unknown time", .{});
    }
}

/// 将 utc 标准时间转换成 utc 地区时间
///
/// ## Explain
/// - offset: 相对于标准 utc 时间(utc-0)的偏移
pub fn offsetUtc(tstp: std.Io.Clock.Timestamp, offset: i8) std.Io.Clock.Timestamp {
    const nanoseconds = tstp.raw.toNanoseconds() + @as(i96, offset) * std.time.ns_per_hour;
    const new_timestamp: std.Io.Clock.Timestamp = .{ .clock = .real, .raw = .{ .nanoseconds = nanoseconds } };
    return new_timestamp;
}
