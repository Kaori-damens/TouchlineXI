extends SceneTree

## Hồi quy tuyển mới: đội hình hợp lệ, chỉ số đủ, chạy hết trận và mã xem lại.
var failures := 0

func expect(ok: bool, text: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + text)
	if not ok: failures += 1

func _initialize() -> void:
	Replays.path = "res://.nations-test-replays.json"
	ContentSeries.path = "res://.nations-test-series.json"
	DB.ensure()
	Cfg.HALF_SECONDS = 90.0
	var registry: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tools/data/national_teams.json"))
	expect(DB.clubs.size() == 45, "Có 9 CLB, 16 tuyển thật, 13 đội Tsubasa và 7 đội Blue Lock")
	for cfg: Dictionary in registry:
		var key := String(cfg["key"])
		var c := DB.club(key)
		var names := {}
		var ids := {}
		var gks := 0
		var complete := true
		for p: Dictionary in c["players"]:
			names[p["name"]] = true
			ids[p["id"]] = true
			gks += 1 if p["pos"] == "GK" else 0
			complete = complete and p["s"].size() == 26
			for stat in p["s"].values():
				complete = complete and float(stat) >= 25.0 and float(stat) <= 99.0
		expect(c["players"].size() == 23 and names.size() == 23 and ids.size() == 23 and gks >= 2 and complete,
			key + ": 23 người, có TM dự bị, đủ chỉ số và không trùng")
		var m := Match.new()
		var away := DB.club("eng")
		m.setup(c, away, c["tac"].duplicate(true), away["tac"].duplicate(true), [], [], 101)
		var lineup_ok: bool = m.teams[0].xi.size() == 11 and m.teams[0].xi[0].is_gk
		for p: MPlayer in m.teams[0].xi:
			lineup_ok = lineup_ok and p.fitm >= 0.8
		if key == "arg":
			var starters := []
			for p: MPlayer in m.teams[0].xi: starters.append(p.name)
			expect(starters.has("Lionel Messi") and starters.has("Diego Maradona"), "Argentina: Messi và Maradona xuất phát")
		expect(lineup_ok, key + ": tự xếp đủ 11 vị trí phù hợp")
		var code := Replays.code_of(key, "eng", 101, 90, true)
		expect(Replays.parse(code).get("home") == key, key + ": mã trận mở được tuyển mới")
		var guard := 0
		while m.phase != Match.FULLTIME and guard < 15000:
			if m.phase == Match.HALFTIME:
				m.start_second_half()
				m.pause_request = ""
			m.step()
			guard += 1
		var finite := m.ball.pos.is_finite() and is_finite(m.ball.z)
		for p: MPlayer in m.on:
			finite = finite and p.pos.is_finite()
		expect(m.phase == Match.FULLTIME and finite, key + ": đá hết hai hiệp, không phát sinh vị trí lỗi")
	var main: Main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var menu: MenuScreen = main.screen
	for scroll: ScrollContainer in menu.team_scrolls: scroll.scroll_vertical = 100000
	await process_frame
	await process_frame
	var last_card: Button = menu.grids[0].get_child(DB.clubs.size() - 1)
	expect(menu.team_scrolls[0].get_global_rect().encloses(last_card.get_global_rect()), "Cuộn tới đội cuối, thẻ nằm trong vùng chọn")
	last_card.pressed.emit()
	await process_frame
	await process_frame
	expect(menu.pick[0] == String(DB.clubs[-1]["key"]) and menu.team_scrolls[0].scroll_vertical > 0, "Chọn đội cuối và giữ vị trí cuộn")
	menu._open_series()
	await process_frame
	expect(main.screen is SeriesScreen and main.screen.get_node("SeriesFormScroll") != null, "Form series vẫn truy cập được khi có 38 đội")
	DirAccess.remove_absolute(Replays.path)
	DirAccess.remove_absolute(ContentSeries.path)
	print("NATIONS CHECK: ", failures, " lỗi")
	quit(1 if failures else 0)
