const std = @import("std");
const Io = std.Io;

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    var stdout_buffer: [256]u8 = undefined;
    var stdout_file_writer: Io.File.Writer = .init(.stdout(), io, &stdout_buffer);
    const stdout_writer = &stdout_file_writer.interface;

    const clock = std.Io.Clock.boot;

    const width: usize = 128;
    const height: usize = 64;

    const arena: std.mem.Allocator = init.arena.allocator();

    var currentCells = try arena.alloc(bool, width * height);
    defer arena.free(currentCells);
    @memset(currentCells, false);

    var nextCells = try arena.alloc(bool, width * height);
    defer arena.free(nextCells);
    @memset(nextCells, false);

    const gx: usize = 2;
    const gy: usize = 2;

    setupAcorn(currentCells, gx, gy, width, height);
    try stdout_writer.writeAll("\x1b[2J"); // clear the screen
    while (true) {
        try stdout_writer.writeAll("\x1b[H"); // go to start
        try draw(stdout_writer, currentCells, width);
        try stdout_writer.flush();
        step(currentCells, nextCells, width, height);
        std.mem.swap([]bool, &currentCells, &nextCells);
        try io.sleep(std.Io.Duration.fromMilliseconds(10), clock);
    }
}

fn draw(writer: *Io.Writer, frame: []bool, width: u32) Io.Writer.Error!void {
    for (frame, 0..) |isTaken, index| {
        if (index % width == 0 and index != 0) {
            try writer.writeAll("\n");
        }
        const cell: [1]u8 = if (isTaken) [_]u8{'#'} else [_]u8{'.'};
        try writer.writeAll(&cell);
    }
}

fn step(currentCells: []bool, nextCells: []bool, width: usize, height: usize) void {
    for (currentCells, 0..) |
        _,
        index,
    | {
        const y = index / width;
        const x = index % width;
        const neighbors = countNeighbors(currentCells, x, y, width, height);
        switch (neighbors) {
            3 => nextCells[index] = true,
            2 => nextCells[index] = currentCells[index],
            else => nextCells[index] = false,
        }
    }
}

fn countNeighbors(cells: []bool, x: usize, y: usize, width: usize, height: usize) u8 {
    var count: u8 = 0;
    for ([_]isize{ -1, 0, 1 }) |dy| {
        for ([_]isize{ -1, 0, 1 }) |dx| {
            if (dx == 0 and dy == 0) continue;

            const nx = @mod(@as(isize, @intCast(x)) + dx, @as(isize, @intCast(width)));
            const ny = @mod(@as(isize, @intCast(y)) + dy, @as(isize, @intCast(height)));

            const index: usize = @intCast(ny * @as(isize, @intCast(width)) + nx);

            if (cells[index]) count += 1;
        }
    }
    return count;
}

fn setupGlider(cells: []bool, x: u32, y: u32, width: u32, height: u32) void {
    const gliderPattern: [3][3]bool = .{
        .{ false, true, false },
        .{ false, false, true },
        .{ true, true, true },
    };
    for (gliderPattern, 0..) |row, dy| {
        for (row, 0..) |isTaken, dx| {
            const cellX = @mod((x + dx + width), width);
            const cellY = @mod((y + dy + height), height);
            cells[@as(usize, @intCast(cellY * width + cellX))] = isTaken;
        }
    }
}

fn setupAcorn(cells: []bool, x: u32, y: u32, width: u32, height: u32) void {
    const acornPattern: [3][7]bool = .{
        .{ false, true, false, false, false, false, false },
        .{ false, false, false, true, false, false, false },
        .{ true, true, false, false, true, true, true },
    };
    for (acornPattern, 0..) |row, dy| {
        for (row, 0..) |isTaken, dx| {
            const cellX = @mod((x + dx + width), width);
            const cellY = @mod((y + dy + height), height);
            cells[@as(usize, @intCast(cellY * width + cellX))] = isTaken;
        }
    }
}

fn setupRandom(cells: []bool) void {
    var rng = std.rand.DefaultPrng.init(0);
    for (cells) |*cell| {
        cell.* = rng.random() < 0.2; // 20% chance of being alive
    }
}
