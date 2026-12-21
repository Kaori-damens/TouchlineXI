extends SceneTree

var failures := 0
var visual := false
const KLOPP := "m1_17609902885263"
const MOURINHO := "m1_17608560707469"
var main: Main

func expect(ok: bool, message: String) -> void:
	print("PASS: " if ok else "FAIL: ", message)
	if not ok:
		failures += 1

func shot(name_: String) -> void:
	await process_frame
	await process_frame
	if visual:
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_recursive_absolute("res://shots")
		root.get_texture().get_image().save_png("res://shots/" + name_ + ".png")

func finish_match(m: Match) -> void:
	var guard := 0
	while m.phase != Match.FULLTIME and guard < 200000:
		if m.phase == Match.HALFTIME:
			m.start_second_half()
			m.pause_request = ""
		m.step()
		guard += 1
	expect(m.phase == Match.FULLTIME, "Trận hoàn tất qua hai hiệp")

func _initialize() -> void:
	visual = OS.get_cmdline_user_args().has("visual")
	Cfg.CONTENT_AUDIO = false
	Cfg.HALF_SECONDS = 120
	Replays.path = "res://.coaches-replays.json"
	ContentSeries.path = "res://.coaches-series.json"
	DB.ensure()
	expect(Coaches.order().size() == 19, "15 thẻ thật và 4 hồ sơ cũ")
	var club := DB.club("tsubasa")
	var original := club.duplicate(true)
	for id in Coaches.order():
		var t := Coaches.tactic(club["tac"], id)
		expect(t == Coaches.tactic(t, id) and t["fm"] == club["tac"]["fm"], "Hồ sơ ổn định, giữ sơ đồ: " + id)
		if Coaches.is_card(id):
			expect(ResourceLoader.exists(Coaches.definition(id)["portrait"]), "Có ảnh offline: " + id)
	expect(original == club, "Không sửa dữ liệu/chỉ số cầu thủ gốc")
	expect(Coaches.tactic(club["tac"], KLOPP)["style"] == "quick_counter" and Coaches.tactic(club["tac"], MOURINHO)["style"] == "long_ball_counter", "Klopp và Mourinho khác lối chơi thực")
	expect(Coaches.valid("missing") == "auto", "HLV không hợp lệ về bản sắc đội")
	expect(Replays.parse("TXI-tsubasa-eng-3-120-s").get("hcoach") == "auto", "Replay cũ vẫn đọc được")
	expect(Replays.parse("TXI-tsubasa-eng-3-120-s-missing-auto").is_empty(), "Từ chối mã HLV không tồn tại")
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.home_key = "tsubasa"
	main.away_key = "eng"
	main.show_menu()
	await process_frame
	var menu: MenuScreen = main.screen
	menu.team_scrolls[0].scroll_vertical = 200
	var old_scroll: int = menu.team_scrolls[0].scroll_vertical
	menu._open_coaches(0)
	var picker: CoachPicker = menu.get_node("CoachPicker")
	picker._preview(KLOPP)
	await shot("coaches_picker")
	picker._cancel()
	await process_frame
	expect(main.home_coach == "auto", "Hủy chọn không đổi HLV")
	menu._open_coaches(0)
	picker = menu.get_node("CoachPicker")
	picker._preview(KLOPP)
	picker._confirm()
	await process_frame
	await process_frame
	expect(main.home_coach == KLOPP and menu.pick == ["tsubasa", "eng"], "Chọn HLV nhà giữ nguyên hai đội")
	expect(menu.team_scrolls[0].scroll_vertical == old_scroll, "Giữ vị trí cuộn danh sách đội")
	menu._open_coaches(1)
	picker = menu.get_node("CoachPicker")
	picker._preview(MOURINHO)
	picker._confirm()
	await shot("coaches_menu")
	expect(main.away_coach == MOURINHO and main.home_coach == KLOPP, "Hai đội chọn HLV độc lập")
	var m := main.new_match(3)
	expect(m.teams[0].tac["coach"] == KLOPP and m.teams[1].tac["coach"] == MOURINHO, "Trận đơn dùng đúng hai thẻ")
	var parsed := Replays.parse(m.code)
	expect(parsed.get("hcoach") == KLOPP and parsed.get("acoach") == MOURINHO, "Mã replay giữ ID thẻ")
	finish_match(m)
	var rng_state := m.rng.state
	var events := m.events.duplicate(true)
	expect(m.teams[0].tac["style"] == "quick_counter" and m.teams[1].tac["style"] == "long_ball_counter", "HLV thích nghi nhưng giữ sở trường thẻ")
	expect(main.start_replay(parsed), "Mở replay thẻ thật")
	(main.screen as MatchScreen).paused = true
	finish_match(main.m)
	var same_events := main.m.events.size() == events.size()
	for i in mini(main.m.events.size(), events.size()):
		for key in ["text", "kind", "t"]:
			same_events = same_events and main.m.events[i][key] == events[i][key]
	expect(main.m.rng.state == rng_state and same_events, "Replay tất định: RNG và toàn bộ nhật ký khớp")
	main.spectate = false
	var human := main.new_match(5)
	expect(human.teams[0].human and human.teams[0].tac["coach"] == KLOPP, "Chế độ bạn chỉ đạo dùng thẻ đã chọn")
	main.start_replay(Replays.parse(human.code))
	(main.screen as MatchScreen).paused = true
	expect(main.m.teams[0].tac["coach"] == KLOPP, "Replay chế độ chỉ đạo giữ thẻ")
	var s := ContentSeries.create("Test HLV", "rematch", ["tsubasa", "eng"], {"tsubasa": KLOPP, "eng": MOURINHO}, 120, 3)
	ContentSeries.save_all([s])
	expect(ContentSeries.load_all()[0]["coaches"] == s["coaches"], "Series lưu và đọc ID thẻ")
	main.play_episode(s)
	(main.screen as MatchScreen).paused = true
	expect(main.m.teams[0].tac["coach"] == KLOPP and main.m.teams[1].tac["coach"] == MOURINHO, "Tập series áp dụng đúng hai thẻ")
	for path in [Replays.path, ContentSeries.path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	main.queue_free()
	await process_frame
	print("COACHES_CHECK failures=", failures)
	quit(1 if failures else 0)
