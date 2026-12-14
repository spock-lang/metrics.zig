const std = @import("std");
const metrics = @import("metrics");

test "Histogram and HistogramVec bucket counts use usize and do not overflow/wrap for small V" {
    var h = metrics.Histogram(u8, &.{ 10, 50, 100 }).init("tiny_latency", .{}, .{});
    for (0..300) |_| {
        h.observe(0);
    }

    var out: std.Io.Writer.Allocating = .init(std.testing.allocator);
    defer out.deinit();
    try h.write(&out.writer);

    try std.testing.expect(std.mem.indexOf(u8, out.writer.buffered(), "tiny_latency_bucket{le=\"10\"} 300\n") != null);
    try std.testing.expect(std.mem.indexOf(u8, out.writer.buffered(), "tiny_latency_bucket{le=\"+Inf\"} 300\n") != null);
    try std.testing.expect(std.mem.indexOf(u8, out.writer.buffered(), "tiny_latency_count 300\n") != null);

    var io_threaded: std.Io.Threaded = .init_single_threaded;
    const io = io_threaded.io();
    var hv = try metrics.HistogramVec(u8, struct { op: []const u8 }, &.{ 10, 50 }).init(std.testing.allocator, io, "tiny_vec", .{}, .{});
    defer hv.deinit();
    for (0..300) |_| {
        try hv.observe(.{ .op = "ping" }, 0);
    }

    out.clearRetainingCapacity();
    try hv.write(&out.writer);
    try std.testing.expect(std.mem.indexOf(u8, out.writer.buffered(), "tiny_vec_bucket{le=\"10\",op=\"ping\"} 300\n") != null);
    try std.testing.expect(std.mem.indexOf(u8, out.writer.buffered(), "tiny_vec_count{op=\"ping\"} 300\n") != null);
}
