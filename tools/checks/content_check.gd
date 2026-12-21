extends SceneTree

## Kiểm tra luồng content và chụp UI khi truyền visual. Dữ liệu test được cô lập khỏi dữ liệu thật.
var failures := 0
var main: Main
var visual := false

func expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
	else:
		print("PASS: ", message)

func finish_match(m: Match) -> void:
	var guard := 0
	while m.phase != Match.FULLTIME and guard < 200000:
		if m.phase == Match.HALFTIME:
			m.start_second_half()
			m.pause_request = ""
		m.step()
		guard += 1
	expect(m.phase == Match.FULLTIME, "Trận kết thúc bình thường")

func _initialize() -> void:
	visual = OS.get_cmdline_user_args().has("visual")
	ContentSeries.path = "res://.content-test-series.json"
	Replays.path = "res://.content-test-replays.json"
	DB.ensure()
	Cfg.HALF_SECONDS = 120.0
	Cfg.CONTENT_AUDIO = false
	var h := DB.club("tsubasa")
	var a := DB.club("bra")
	var base := (h["tac"] as Dictionary).duplicate(true)
	var bold := Coaches.tactic(base, "bold")
	var pragmatic := Coaches.tactic(a["tac"], "pragmatic")
	expect(int(bold["press"]) == 8 and int(pragmatic["press"]) == 4, "Hồ sơ HLV thay đổi chiến thuật thực tế")
	expect(base == h["tac"], "Không sửa dữ liệu đội gốc")
	expect(Coaches.tactic(bold, "bold") == bold, "Áp hồ sơ lần hai không cộng dồn chỉ số")
	var code := Replays.code_of("tsubasa", "bra", 3, 120, true, "bold", "pragmatic")
	var parsed := Replays.parse(code)
	expect(parsed.get("hcoach") == "bold" and parsed.get("acoach") == "pragmatic", "Mã replay giữ hai HLV")
	expect(not Replays.parse("TXI-barca-inter-3-180-s").is_empty(), "Mã replay cũ vẫn mở được")
	expect(Replays.parse("TXI-barca-inter-3-180-x").is_empty(), "Từ chối mã replay sai chế độ")
	var m := Match.new()
	m.setup(h, a, bold, pragmatic, [], [], 3)
	finish_match(m)
	var m2 := Match.new()
	m2.setup(h, a, bold, pragmatic, [], [], 3)
	finish_match(m2)
	expect(m.teams[0].score == m2.teams[0].score and m.teams[1].score == m2.teams[1].score and m.rng.state == m2.rng.state, "Cùng seed và HLV tái hiện cùng kết quả và RNG")
	var same_events := m.events.size() == m2.events.size()
	for i in mini(m.events.size(), m2.events.size()):
		same_events = same_events and m.events[i]["text"] == m2.events[i]["text"] and m.events[i]["kind"] == m2.events[i]["kind"] and m.events[i]["t"] == m2.events[i]["t"]
	expect(same_events, "Bình luận tất định theo trận")
	expect(Manager._mentality(m.teams[0], m.teams[1], 65, 0, 0.65) != Manager._mentality(m.teams[0], m.teams[1], 65, 0, -0.65), "HLV liều lĩnh và thực dụng phản ứng khác khi hoà ở phút 65")
	var lines := {}
	var special_count := 0
	for e: Dictionary in m.events:
		lines[String(e["kind"])] = int(lines.get(e["kind"], 0)) + 1
		if e["kind"] == "special":
			special_count += 1
	print("EVENTS: ", lines)
	expect(lines.has("shot") and lines.has("analysis") and lines.has("coach"), "Log có cú sút, đọc trận và bản sắc HLV")
	expect(special_count > 0 and Cfg.SP_SLOWMO == 1.0, "Skill vẫn kích hoạt, slow motion vẫn tắt")
	var items := Highlights.collect(m)
	expect(not items.is_empty(), "Thu được highlight từ trận thực")
	for item: Dictionary in items:
		expect(float(item["until"]) > float(item["frm"]) and float(item["until"]) <= m.time and not (item["frame"] as Dictionary).is_empty(), "Highlight có thời gian hợp lệ và ảnh vị trí")
	var league := ContentSeries.create("Giải test", "league", ["tsubasa", "bra", "ned", "eng"], {"tsubasa": "bold", "bra": "pragmatic"}, 120, 3)
	expect(league["fixtures"].size() == 6, "Vòng tròn 4 đội có đúng 6 trận")
	expect(ContentSeries.create("", "tour", ["tsubasa", "tsubasa"], {}, 120, 1).is_empty(), "Không tạo series một đội hoặc đội trùng")
	var tour := ContentSeries.create("Tour test", "tour", ["tsubasa", "bra", "ned"], {}, 120, 3)
	expect(tour["fixtures"].size() == 2 and tour["fixtures"][0]["home"] == "tsubasa", "Hành trình giữ đội trung tâm và có đủ đối thủ")
	var series := ContentSeries.create("Tái đấu test", "rematch", ["tsubasa", "bra"], {"tsubasa": "bold", "bra": "pragmatic"}, 120, 3)
	expect(series["fixtures"][1]["home"] == "bra", "Tái đấu đổi sân lượt hai")
	expect(ContentSeries.save_all([series]), "Lưu được series")
	var rec := {"code": code, "home": "tsubasa", "away": "bra", "seed": 3, "half": 120, "spectate": true,
		"ball_model": 2, "flair": true, "htac": bold, "atac": pragmatic, "hcoach": "bold", "acoach": "pragmatic", "score": [m.teams[0].score, m.teams[1].score], "highlights": items}
	expect(ContentSeries.record(series["id"], 0, rec), "Ghi kết quả tập đầu")
	expect(not ContentSeries.record(series["id"], 0, rec), "Không cộng lại điểm khi ghi một trận lần hai")
	var saved: Dictionary = ContentSeries.load_all()[0]
	expect(ContentSeries.next_index(saved) == 1, "Mở lại dữ liệu và tiếp tục đúng tập thứ hai")
	var standings := ContentSeries.standings(saved)
	expect(int(standings[0]["played"]) == 1 and int(standings[1]["played"]) == 1, "Bảng điểm ghi đúng số trận")
	var f: Dictionary = saved["fixtures"][1]
	var rec2 := {"home": f["home"], "away": f["away"], "seed": f["seed"], "score": [1, 1], "code": "test-2"}
	expect(ContentSeries.record(series["id"], 1, rec2), "Ghi kết quả lượt về")
	expect(ContentSeries.next_index(ContentSeries.load_all()[0]) == -1, "Series kết thúc khi đủ các tập")
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.home_coach = "bold"
	main.away_coach = "pragmatic"
	main.home_key = "tsubasa"
	main.away_key = "bra"
	main.show_menu()
	await snapshot("content_menu")
	main.show_series()
	await snapshot("content_series")
	main.show_highlights(rec, items)
	var desk: HighlightDesk = main.screen
	var camera: CheckBox = desk.get_node("HighlightCamera")
	var closeup: CheckBox = desk.get_node("HighlightCloseup")
	camera.button_pressed = false
	closeup.button_pressed = false
	var camera_job := Highlights.write_job(rec, [items[0]], "res://test-output/camera-settings", false)
	var camera_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(camera_job))
	expect(not Cfg.FLAIR_CAMERA and not Cfg.FLAIR_CLOSEUP and not camera_data["flair_camera"] and not camera_data["flair_closeup"], "Tùy chọn Bàn dựng được giữ trong cấu hình xuất clip")
	camera.button_pressed = true
	closeup.button_pressed = true
	DirAccess.remove_absolute(camera_job)
	expect(not desk._valid({"frm": -1, "until": 2}) and not desk._valid({"frm": 3, "until": 2}) and not desk._valid({"frm": 0, "until": 121}), "Bàn dựng từ chối mốc âm, đảo ngược và clip quá dài")
	desk._select_items(5)
	var selected_count := 0
	for check: CheckBox in desk.checks:
		selected_count += 1 if check.button_pressed else 0
	expect(selected_count == mini(5, items.size()), "Chọn Top 5 hoạt động đúng")
	await snapshot("content_desk")
	var preview: Dictionary = items[0].duplicate(true)
	main.preview_highlight(rec, preview, items)
	var screen: MatchScreen = main.screen
	screen.paused = true
	expect(screen.pv.highlight_mode, "Preview bật trình diễn camera highlight")
	await check_skill_camera(screen.pv, true, "highlight_skill_camera")
	expect(absf(main.m.time - float(preview["frm"])) <= Cfg.DT * 2.0, "Preview bắt đầu tại mốc cắt")
	await snapshot("content_preview")
	main.end_preview()
	expect(main.screen is HighlightDesk and main.preview_context.is_empty(), "Quay lại bàn dựng sau preview")
	expect(main.start_replay(rec), "Mở replay với hai hồ sơ HLV")
	(main.screen as MatchScreen).paused = true
	expect(not (main.screen as MatchScreen).pv.highlight_mode, "Replay toàn trận không bật zoom/cận cảnh")
	await check_skill_camera((main.screen as MatchScreen).pv, false, "full_match_skill_camera")
	finish_match(main.m)
	expect(main.m.teams[0].score == m.teams[0].score and main.m.teams[1].score == m.teams[1].score and main.m.rng.state == m.rng.state, "Replay UI khớp mô phỏng gốc")
	main.show_result(main.m, 0)
	await snapshot("content_result")
	# Kiểm tra đường lưu tiến trình thật qua Main, không ghi vào lịch sử người dùng.
	var flow := ContentSeries.create("Luồng series test", "rematch", ["tsubasa", "bra"], {"tsubasa": "bold", "bra": "pragmatic"}, 60, 5)
	ContentSeries.save_all([flow])
	main.play_episode(flow)
	(main.screen as MatchScreen).paused = true
	expect(not (main.screen as MatchScreen).pv.highlight_mode, "Trận series giữ góc toàn sân")
	finish_match(main.m)
	main.show_result(main.m, 0)
	expect(ContentSeries.next_index(ContentSeries.load_all()[0]) == 1 and main.active_series.is_empty(), "Luồng xem tập → kết quả tự lưu và chuyển sang tập kế")
	expect(Replays.load_all().size() == 1, "Series lưu bản replay kèm highlight")
	# Nhánh người chỉ đạo vẫn tái hiện được đối thủ có hồ sơ HLV.
	main.spectate = false
	main.new_match(9)
	main.m.reset_kickoff()
	main.m.rec_pre = false
	finish_match(main.m)
	var human_rec := Replays.record_of(main, main.m)
	var human_rng := main.m.rng.state
	var human_score := [main.m.teams[0].score, main.m.teams[1].score]
	main.start_replay(human_rec)
	(main.screen as MatchScreen).paused = true
	finish_match(main.m)
	expect(main.m.rng.state == human_rng and [main.m.teams[0].score, main.m.teams[1].score] == human_score, "Replay nhánh cũ giữ được HLV đối thủ và thao tác trước trận")
	if OS.get_cmdline_user_args().has("export"):
		var short_item: Dictionary = items[0].duplicate(true)
		short_item["title"] = "Pha cứu thua — thử phụ đề 100%: O'Brien"
		short_item["frm"] = maxf(0.0, float(short_item["tg"]) - 1.0)
		short_item["until"] = float(short_item["tg"]) + 1.0
		var dir := ProjectSettings.globalize_path("res://test-output/export")
		Cfg.CONTENT_AUDIO = true
		var job := Highlights.write_job(rec, [short_item], dir, true)
		var exporter := HighlightExport.new()
		root.add_child(exporter)
		expect(exporter.start(job), "Bắt đầu worker xuất video")
		while exporter.worker != null:
			await process_frame
		expect(bool(exporter.result.get("ok", false)), "Xuất clip MP4 và bản tổng hợp: " + exporter.status)
		Cfg.CONTENT_AUDIO = false
		job = Highlights.write_job(rec, [short_item, short_item], dir + "-silent", false)
		expect(exporter.start(job), "Xuất nhiều clip không replay / tắt âm thanh")
		while exporter.worker != null:
			await process_frame
		expect(bool(exporter.result.get("ok", false)), "Ghép hai clip im lặng, giữ phụ đề Unicode và ký tự đặc biệt")
		exporter.queue_free()
	DirAccess.remove_absolute(ContentSeries.path)
	DirAccess.remove_absolute(Replays.path)
	print("CONTENT CHECK: ", failures, " lỗi")
	quit(0 if failures == 0 else 1)

func snapshot(name_: String) -> void:
	await process_frame
	await process_frame
	if visual:
		DirAccess.make_dir_recursive_absolute("res://shots")
		root.get_texture().get_image().save_png("res://shots/" + name_ + ".png")

func check_skill_camera(view: PitchView, enabled: bool, name_: String) -> void:
	var previous_fx := view.m.fx.duplicate()
	var p: MPlayer = view.m.teams[0].xi[8]
	view.m.fx = [{"kind": "flair", "sid": "sombrero", "age": 0.3, "life": 1.5, "team": p.team, "p": p, "pos": p.pos, "text": "SOMBRERO"}]
	view._layout()
	var base_scale := view.sc
	var base_origin := view.origin
	var previous_rng := view.m.rng.state
	var previous_tick := view.m.tick
	FlairView.camera(view)
	expect(view.sc > base_scale if enabled else (view.sc == base_scale and view.origin == base_origin), "Zoom chỉ chạy trong highlight" if enabled else "Skill không đổi góc sân trong trận chính")
	if enabled:
		Cfg.FLAIR_CAMERA = false
		view._layout()
		FlairView.camera(view)
		expect(view.sc == base_scale and view.origin == base_origin, "Tắt tùy chọn zoom trả về toàn sân trong highlight")
		Cfg.FLAIR_CAMERA = true
	expect(previous_rng == view.m.rng.state and previous_tick == view.m.tick, "Camera không đổi RNG hoặc tick trận")
	await snapshot(name_)
	view.m.fx = previous_fx
