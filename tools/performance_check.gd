extends SceneTree

## Hồi quy HUD và chạy bù sau khi cửa sổ bị khựng; tệp lưu test tách dữ liệu thật.
var failures := 0
func expect(ok: bool, text: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + text)
	if not ok: failures += 1

func _initialize() -> void:
	Replays.path = "res://.perf-test-replays.json"
	ContentSeries.path = "res://.perf-test-series.json"
	Cfg.CONTENT_AUDIO = false
	Cfg.HALF_SECONDS = 300.0
	var main: Main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.spectate = true
	main.home_key = "tsubasa"
	main.away_key = "bra"
	main.show_prematch(3)
	var ms: MatchScreen = main.screen
	ms.set_process(false)
	ms.performance_log_path = "res://.perf-test.log"
	ms._set_speed(8.0)
	await process_frame
	var m := main.m
	var ref := Match.new()
	ref.setup(DB.club("tsubasa"), DB.club("bra"), m.rec_setup["htac"].duplicate(true), m.rec_setup["atac"].duplicate(true), [], [], 3)
	var before := m.tick
	ms._process(5.0)
	expect(m.tick > before and m.tick - before <= 60, "Khựng 5 giây vẫn giới hạn chạy bù, cửa sổ được trả quyền vẽ")
	for i in 40:
		ms._process(1.0 / 60.0)
		await process_frame
	while ref.tick < m.tick:
		ref.step()
	expect(ref.rng.state == m.rng.state and ref.ball.pos == m.ball.pos and ref.teams[0].stats == m.teams[0].stats and ref.teams[1].stats == m.teams[1].stats, "Chạy bù giữ nguyên tick, RNG và diễn biến trận")
	ms.paused = true
	ms._update_hud()
	await process_frame
	var first: MatchScreen.Row = ms._list_rows[0][2]
	var count := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var memory := Performance.get_monitor(Performance.MEMORY_STATIC)
	for i in 200: ms._update_hud()
	await process_frame
	expect(ms._list_rows[0][2] == first and int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) == count, "200 lần cập nhật HUD không huỷ/dựng lại hàng cầu thủ")
	expect(Performance.get_monitor(Performance.MEMORY_STATIC) - memory < 3 * 1048576, "HUD lặp lại không tích thêm bộ nhớ đáng kể")
	var p := first.player
	p.stamina = 24
	p.yellow = 1
	p.st["g"] = 2
	m.ball.owner = p
	ms._update_hud()
	expect(first.name_label.text.contains("🥵") and first.name_label.text.contains("🟨") and first.stamina_bar.value == 0.24 and first.rating_label.text == "%.1f" % Ratings.live(m, p), "Thể lực, thẻ và điểm trận vẫn cập nhật trên hàng cũ")
	var T: MTeam = m.teams[0]
	T.pending.append([p, T.bench[0]])
	ms._update_hud()
	expect((ms._list_rows[0][2] as MatchScreen.Row).name_label.text.contains("⏳"), "Đề nghị thay người cập nhật dấu chờ")
	T.pending.clear()
	T.xi[2] = null
	ms._update_hud()
	expect(ms._list_rows[0].size() == 10, "Thẻ đỏ bỏ đúng hàng cầu thủ rời sân")
	T.xi[2] = p
	m.set_formation(0, "433", false, true)
	ms._update_hud()
	var correct := true
	for row: MatchScreen.Row in ms._list_rows[0]:
		correct = correct and T.xi.has(row.player)
	expect(correct and ms._list_rows[0].size() == 11, "Đổi sơ đồ dựng lại đúng người và vị trí")
	m._half_time()
	ms._process(0.0)
	expect(ms.overlay != null and m.phase == Match.HALFTIME, "Mở bảng nghỉ giữa hiệp đúng một lần")
	await process_frame
	var overlay := ms.overlay
	for i in 20: ms._process(0.3)
	expect(ms.overlay == overlay, "Màn nghỉ không tự dựng thêm bảng")
	ms._switch_view()
	await process_frame
	expect(ms.overlay != null and m.phase == Match.HALFTIME, "Đổi xem HLV ở giờ nghỉ vẫn giữ trận dừng")
	ms._close_tactics()
	expect(m.half == 2 and m.phase != Match.HALFTIME and ms.overlay == null, "Tiếp tục giờ nghỉ sang hiệp 2 bình thường")
	DirAccess.remove_absolute(ms.performance_log_path)
	DirAccess.remove_absolute(Replays.path)
	DirAccess.remove_absolute(ContentSeries.path)
	print("PERFORMANCE CHECK: ", failures, " lỗi")
	quit(1 if failures else 0)
