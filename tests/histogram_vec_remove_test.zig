const std = @import("std");
const metrics = @import("metrics");

test "HistogramVec.Impl.remove removes labeled series cleanly without compile error" {
    var io_threaded: std.Io.Threaded = .init_single_threaded;
    const io = io_threaded.io();

    const H = metrics.HistogramVec(u32, struct { path: []const u8 }, &.{ 5, 10 });
    var h = try H.init(std.testing.allocator, io, "http_dur", .{}, .{});
    defer h.deinit();

    try h.observe(.{ .path = "/a" }, 3);
    try h.observe(.{ .path = "/b" }, 7);
    h.impl.remove(.{ .path = "/a" });

    var out: std.Io.Writer.Allocating = .init(std.testing.allocator);
    defer out.deinit();
    try h.write(&out.writer);

    try std.testing.expect(std.mem.indexOf(u8, out.writer.buffered(), "path=\"/a\"") == null);
    try std.testing.expect(std.mem.indexOf(u8, out.writer.buffered(), "path=\"/b\"") != null);
}
