const std = @import("std");
const Io = std.Io;

pub const common = @import("common.zig");
pub const file = @import("file.zig");

test "root" {
    _ = common;
    _ = file;
}
