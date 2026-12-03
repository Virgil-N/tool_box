//! 提供根据关键词和一组目录路径找出目录中文件路径和名称中包含关键词的方法

const std = @import("std");

/// 匹配到搜索文本的自定义类型
pub const Matched = struct {
    /// 实体路径
    path: []const u8,
    /// 实体类型
    kind: std.Io.File.Kind,
};

/// 根据命令行提供的关键词参数进行搜索并打印
pub fn search(init: std.process.Init) !void {
    const args_slice = try init.minimal.args.toSlice(init.gpa);
    defer init.gpa.free(args_slice);

    const stdout_file = std.Io.File.stdout();
    var info_buf: [4096]u8 = undefined;
    var stdout_impl = stdout_file.writer(init.io, &info_buf);
    const stdout = &stdout_impl.interface;

    const info_str = blk: switch (args_slice.len) {
        1 => "缺少搜索字符串和搜索目录路径",
        2 => "缺少搜索目录路径",
        3 => break :blk "",
        else => "参数过多",
    };

    if (info_str.len > 0) {
        try stdout.print("{s}\n", .{info_str});
        try stdout.flush();
    } else {
        var result = try travers(init.gpa, init.io, args_slice[1], args_slice[2]);
        defer {
            for (result.items) |item| {
                init.gpa.free(item);
            }
            result.deinit(init.gpa);
        }

        for (result.items) |item| {
            try stdout.print("{s}\n", .{item});
        }
        try stdout.flush();
    }
}

/// 遍历指定的目录，返回路径匹配到搜索文本的自定义实体动态数组
///
/// ## Explain
/// - text: 搜索关键词
/// - dir_paths: 所有搜索目录路径
/// - data_map: 返回匹配到的路径，根据所在目录划分
pub fn travers(gpa: std.mem.Allocator, io: std.Io, text: []const u8, dir_paths: [][]const u8, data_map: *std.StringArrayHashMapUnmanaged([]Matched)) !void {
    for (dir_paths) |dir_path| {
        var matched_list = std.ArrayList(Matched).empty;
        const root_dir = try std.Io.Dir.openDirAbsolute(io, dir_path, .{ .iterate = true, .follow_symlinks = false });
        defer root_dir.close(io);

        var walker = try root_dir.walk(gpa);
        defer walker.deinit();

        while (true) {
            if (try walker.next(io)) |item| {
                const match = std.mem.find(u8, item.basename, text);

                if (match) |_| {
                    const item_path = try gpa.dupe(u8, item.path);
                    // const item_path = item.path;
                    const item_kind = item.kind;
                    try matched_list.append(gpa, Matched{ .path = item_path, .kind = item_kind });
                }
            } else {
                break;
            }
        }

        if (matched_list.items.len > 0) {
            try data_map.put(gpa, dir_path, matched_list.items);
        }
    }
}

test "file" {
    try std.testing.expect(std.mem.eql(u8, "file", "file"));
}

/// 获取或创建文件
pub fn getOrCreateFile(allocator: std.mem.Allocator, io: std.Io, file_path: []const u8) !std.Io.File {
    const dot_index = std.mem.findLast(u8, file_path, "/");
    if (dot_index) |index| {
        const dir = try getOrCreateDir(allocator, io, file_path[0..index]);
        defer dir.close(io);

        const file = try getOrCreateFileByDir(io, dir, file_path[index + 1 ..]);
        return file;
    } else {
        const dir = try getOrCreateDir(allocator, io, ".");
        defer dir.close(io);

        const file = try getOrCreateFileByDir(io, dir, file_path);
        return file;
    }
}

/// 获取或创建目录
pub fn getOrCreateDir(allocator: std.mem.Allocator, io: std.Io, data_path: []const u8) !std.Io.Dir {
    const curr_path = try std.process.executableDirPathAlloc(io, allocator);
    defer allocator.free(curr_path);

    const abs_dir_path = try std.fs.path.join(allocator, &.{ curr_path, data_path });
    defer allocator.free(abs_dir_path);

    // var opt_err: ?anyerror = null;

    const data_dir = std.Io.Dir.openDirAbsolute(io, abs_dir_path, .{ .iterate = true, .follow_symlinks = false }) catch |err| blk: {
        // opt_err = err;
        switch (err) {
            error.FileNotFound => {
                std.log.info("{s}", .{"Dir not found. Now creating."});
                try std.Io.Dir.createDirAbsolute(io, abs_dir_path, .default_dir);
                const new_dir = try std.Io.Dir.openDirAbsolute(io, abs_dir_path, .{ .iterate = true, .follow_symlinks = false });
                break :blk new_dir;
            },
            error.BadPathName => {
                std.log.info("{s}", .{"Bad pathname."});
                return err;
            },
            error.AccessDenied => {
                std.log.info("{s}", .{"Access data file denied."});
                return err;
            },
            error.NotDir => {
                std.log.info("{s}", .{"Not dir."});
                return err;
            },
            else => {
                std.log.info("{s}", .{"Unknown error."});
                return err;
            },
        }
    };
    // if (opt_err) |err| {
    //     std.log.err("{t}", .{err});
    //     // try log.saveLog(allocator, io, .{ .Error, @errorName(err) });
    // }
    return data_dir;
}

/// 根据 Dir 获取或创建文件
pub fn getOrCreateFileByDir(io: std.Io, curr_dir: std.Io.Dir, file_name: []const u8) !std.Io.File {
    // var opt_err: ?anyerror = null;

    const data_file = curr_dir.openFile(io, file_name, .{ .mode = .read_write, .follow_symlinks = false }) catch |err| blk: {
        // opt_err = err;
        switch (err) {
            error.FileNotFound => {
                std.log.info("{s}", .{"File not found. Now creating."});
                const new_file = try curr_dir.createFile(io, file_name, .{ .read = true });
                break :blk new_file;
            },
            error.AccessDenied => {
                std.log.info("{s}", .{"Access data file denied."});
                return err;
            },
            error.FileTooBig => {
                std.log.info("{s}", .{"Data file too big."});
                return err;
            },
            else => {
                std.log.info("{s}", .{"Unknown error."});
                return err;
            },
        }
        return err;
    };
    // if (opt_err) |err| {
    //     std.log.err("{t}", .{err});
    //     // try log.saveLog(allocator, io, .{ .Error, @errorName(err) });
    // }
    return data_file;
}

/// 计数结构体
pub const Count = struct {
    lines: usize,
    words: usize,
    bytes: usize,
};

/// 统计文件行数，单词数和字节数
///
/// ## Explain
/// - file_path: 文件路径
pub fn counter(allocator: std.mem.Allocator, io: std.Io, file_path: []const u8) !Count {
    const file = try getOrCreateFile(allocator, io, file_path);
    defer file.close(io);

    // 设置向量块大小
    const ChunkBit = u4096;
    const VSize = @bitSizeOf(ChunkBit);
    const Vector = @Vector(VSize, u8);
    const U1Vec = @Vector(VSize, u1);

    const ones: U1Vec = @splat(1);
    const zeros: U1Vec = @splat(0);
    const spaces: Vector = @splat(' ');
    const tabs: Vector = @splat('\t');
    const nls: Vector = @splat('\n');
    const crs: Vector = @splat('\r');
    var prev_was_space: ChunkBit = 1;

    var lines: usize = 0;
    var words: usize = 0;
    var bytes: usize = 0;

    var buf: [16 * VSize]u8 = undefined;
    var index: usize = 0;

    while (true) {
        const n = try file.readPositionalAll(io, &buf, index);
        if (n == 0) break;

        bytes += n;

        if (n < buf.len) {
            var i: usize = 0;
            while (i < n) : (i += 1) {
                const is_space = std.ascii.isWhitespace(buf[i]);
                if (!is_space and prev_was_space == 1) {
                    words += 1;
                }
                prev_was_space = if (is_space) 1 else 0;

                if (buf[i] == '\n') lines += 1;
            }
            break;
        } else {
            var inner_index: usize = 0;
            while (inner_index + VSize <= n) : (inner_index += VSize) {
                var chunk: [VSize]u8 = undefined;
                std.debug.print("{d}, {d}, {d}\n", .{ n, index, inner_index });
                @memcpy(&chunk, buf[inner_index .. inner_index + VSize]);
                const data: Vector = chunk;
                const spaces_vec: @Vector(VSize, u1) = @select(u1, (data == spaces) | ((data >= tabs) & (data <= crs)), ones, zeros);
                const curr_bits: ChunkBit = @bitCast(spaces_vec);
                const prev_bits = (curr_bits << 1) | prev_was_space;
                const words_start = ~curr_bits & prev_bits;
                words += @popCount(words_start);

                prev_was_space = curr_bits >> 31;

                const lines_vec: @Vector(VSize, u1) = @select(u1, data == nls, ones, zeros);
                const lines_bits: ChunkBit = @bitCast(lines_vec);
                lines += @popCount(lines_bits);
            }
            index += n;
        }
    }

    return Count{
        .words = words,
        .lines = lines,
        .bytes = bytes,
    };
}
