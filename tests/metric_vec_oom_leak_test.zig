const std = @import("std");
const metrics = @import("metrics");

test "MetricVec.dupe and buildAttributes do not leak memory on OOM" {
    const Labels = struct {
        method: []const u8,
        path: []const u8,
        code: u16,
    };

    var io_threaded: std.Io.Threaded = .init_single_threaded;
    const io = io_threaded.io();

    // Test every OOM point during CounterVec.incr (which calls buildAttributes + dupe + HashMap insert).
    var fail_index: usize = 0;
    while (fail_index < 12) : (fail_index += 1) {
        var failing = std.testing.FailingAllocator.init(std.testing.allocator, .{ .fail_index = fail_index });
        var cv = try metrics.CounterVec(u64, Labels).init(failing.allocator(), io, "req_total", .{}, .{});
        defer cv.deinit();

        cv.incr(.{ .method = "GET\"x", .path = "/api\nv1", .code = 200 }) catch |err| {
            try std.testing.expectEqual(error.OutOfMemory, err);
        };
    }
}
