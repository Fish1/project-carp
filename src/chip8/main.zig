const std = @import("std");

const window = @import("window");
const components = @import("./components.zig");

const clap = @import("clap");

const Bus = @import("bus.zig").Bus;

pub const std_options: std.Options = .{
    .log_level = .debug,
};

pub fn main() !void {
    std.log.info("Welcome to Chip8!", .{});

    const gpa = std.heap.page_allocator;

    const params = comptime clap.parseParamsComptime(
        \\-h, --help        Display this help.
        \\-b, --bin <STR>   Binary to run.
        \\-l, --log         Log all bytes executed.
    );

    const parsers = comptime .{
        .STR = clap.parsers.string,
    };

    var diag = clap.Diagnostic{};
    var res = clap.parse(clap.Help, &params, parsers, .{
        .diagnostic = &diag,
        .allocator = gpa,
    }) catch unreachable;
    defer res.deinit();

    if (res.args.help != 0) {
        std.debug.print("--help\n", .{});
        return;
    }

    if (res.args.bin) |s| {
        std.log.err("please specify a file {s}", .{s});
        return;
    } else {
        std.log.err("please specify a file", .{});
        return;
    }

    var memory = components.memory.Memory.init();
    var cpu = components.cpu.CPU.init();
    var timers = components.timers.Timers.init();
    var keyboard = components.keyboard.Keyboard.init();
    var display = components.display.Display.init();

    var bus = Bus.init(.{
        .memory = &memory,
        .cpu = &cpu,
        .timers = &timers,
        .keyboard = &keyboard,
        .display = &display,
    });

    try window.init();
    defer window.deinit();

    try bus.load_bios("./bin/bios.ch8");

    // try bus.load_program("./bin/1-chip8-logo.ch8");
    // try bus.load_program("./bin/2-ibm-logo.ch8");
    // try bus.load_program("./bin/3-corax+.ch8");
    // try bus.load_program("./bin/4-flags.ch8");
    // try bus.load_program("./bin/5-quirks.ch8");
    try bus.load_program("./bin/6-keypad.ch8");

    var delta_timer = try std.time.Timer.start();
    var delta: f64 = 0.0;

    var quit = false;
    while (quit == false) {
        try window.tick();

        while (window.poll()) |event| {
            keyboard.handle_event(event);
            switch (event) {
                .quit => quit = true,
                else => {},
            }
        }

        // try bus.tick_burst(delta);
        try bus.tick_hertz(delta);

        delta = @as(f64, @floatFromInt(delta_timer.read())) / @as(f64, @floatFromInt(std.time.ns_per_s));
        delta_timer.reset();
    }
}
