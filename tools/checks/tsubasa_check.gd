extends SceneTree

## Kiểm tra 13 đội Captain Tsubasa, bộ tuyệt chiêu mới, phân tầng OVR, cô lập với đội thường và bộ lọc Menu.
var failures := 0

func expect(ok: bool, text: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + text)
	if not ok:
		failures += 1

func _avg_top11(c: Dictionary) -> float:
	var ovrs: Array = []
	for p: Dictionary in c["players"]:
		ovrs.append(float(p["ovr"]))
	ovrs.sort()
	ovrs.reverse()
	var s := 0.0
	for i in 11:
		s += float(ovrs[i])
	return s / 11.0

func _run_match(hk: String, ak: String, seed_: int, half_sec: float) -> Dictionary:
	Cfg.HALF_SECONDS = half_sec
	var hc := DB.club(hk)
	var ac := DB.club(ak)
	var m := Match.new()
	m.setup(hc, ac, hc["tac"].duplicate(true), ac["tac"].duplicate(true), [], [], seed_)
	var guard := 0
	while m.phase != Match.FULLTIME and guard < 22000:
		if m.phase == Match.HALFTIME:
			m.start_second_half()
			m.pause_request = ""
		m.step()
		guard += 1
	var finite := m.ball.pos.is_finite() and is_finite(m.ball.z)
	for p: MPlayer in m.on:
		finite = finite and p.pos.is_finite()
	var sp_events := []
	for e: Dictionary in m.events:
		if String(e.get("kind", "")) == "special":
			sp_events.append(String(e.get("text", "")))
	return {"m": m, "fulltime": m.phase == Match.FULLTIME, "finite": finite, "specials": sp_events}

func _initialize() -> void:
	Replays.path = "res://.tsubasa-test-replays.json"
	ContentSeries.path = "res://.tsubasa-test-series.json"
	DB.ensure()
	expect(DB.clubs.size() == 45, "Tổng số đội đúng 45 (9 CLB + 16 tuyển + 13 Tsubasa + 7 Blue Lock)")

	# Kiểm tra ID: không trùng trong từng đội; 20 đội anime không trùng chéo nhau và không đụng ID đội thật
	var real_ids := {}
	var anime_ids := {}
	var team_dup := false
	var anime_cross_dup := false
	var anime_real_collision := false
	for c: Dictionary in DB.clubs:
		var is_anime := bool(c.get("anime", false))
		var team_ids := {}
		for p: Dictionary in c["players"]:
			var pid := String(p["id"])
			if team_ids.has(pid):
				team_dup = true
			team_ids[pid] = true
			if not is_anime:
				real_ids[pid] = true
	for c: Dictionary in DB.clubs:
		if not bool(c.get("anime", false)):
			continue
		for p: Dictionary in c["players"]:
			var pid := String(p["id"])
			if anime_ids.has(pid):
				anime_cross_dup = true
			if real_ids.has(pid):
				anime_real_collision = true
			anime_ids[pid] = true
	expect(not team_dup, "Không trùng ID cầu thủ trong từng đội (45 đội)")
	expect(not anime_cross_dup and not anime_real_collision, "20 đội anime không trùng ID chéo nhau và không đụng ID đội thật")

	var anime_clubs: Array = []
	for c: Dictionary in DB.clubs:
		if bool(c.get("anime", false)) and String(c.get("anime_series", "tsubasa")) == "tsubasa":
			anime_clubs.append(c)
	expect(anime_clubs.size() == 13, "Đủ 13 đội anime Captain Tsubasa")

	var all_ok := true
	var tier_s := ["tsubasa", "ct_ger", "ct_bra", "ct_esp"]
	var tier_a := ["ct_fra", "ct_arg", "ct_ita", "ct_ned", "ct_swe"]
	var tier_b := ["ct_uru", "ct_chn", "ct_mex", "ct_tha"]
	var sum_s := 0.0
	var sum_a := 0.0
	var sum_b := 0.0
	for c: Dictionary in anime_clubs:
		var key := String(c["key"])
		var ps: Array = c["players"]
		var gks := 0
		var valid := ps.size() == 23 and not key.contains("-")
		var names := {}
		for p: Dictionary in ps:
			names[p["name"]] = true
			if p["pos"] == "GK":
				gks += 1
			valid = valid and (p["s"] as Dictionary).size() == 26
			for sv in (p["s"] as Dictionary).values():
				valid = valid and float(sv) >= 25.0 and float(sv) <= 99.0
			for tid in p.get("sk", []):
				valid = valid and Traits.DEFS.has(String(tid))
			for tid in p.get("ai", []):
				valid = valid and Traits.DEFS.has(String(tid))
			valid = valid and Tac.PLAYSTYLES.has(String(p["style"]))
		valid = valid and names.size() == 23 and gks >= 2
		var m := Match.new()
		var opp := DB.club("eng")
		m.setup(c, opp, c["tac"].duplicate(true), opp["tac"].duplicate(true), [], [], 77)
		var xi_ok: bool = m.teams[0].xi.size() == 11 and m.teams[0].xi[0] != null and m.teams[0].xi[0].is_gk
		for mp: MPlayer in m.teams[0].xi:
			xi_ok = xi_ok and mp != null and mp.fitm >= 0.8
		var code := Replays.code_of(key, "eng", 77, 120.0, true)
		var parsed_ok: bool = Replays.parse(code).get("home") == key
		expect(valid and xi_ok and parsed_ok, key + ": 23 cầu thủ, trait/playstyle hợp lệ, XI hợp vị trí, mã replay đọc được")
		all_ok = all_ok and valid and xi_ok and parsed_ok
		var avg11 := _avg_top11(c)
		if tier_s.has(key):
			sum_s += avg11
		elif tier_a.has(key):
			sum_a += avg11
		elif tier_b.has(key):
			sum_b += avg11

	sum_s /= tier_s.size()
	sum_a /= tier_a.size()
	sum_b /= tier_b.size()
	print("Phân tầng top-11 TB: Tier S = %.2f · Tier A = %.2f · Tier B = %.2f" % [sum_s, sum_a, sum_b])
	expect(sum_s > sum_a and sum_a > sum_b, "Phân tầng OVR đúng: Tier S > Tier A > Tier B")

	# Chạy 7 trận trọn vẹn phủ đủ cả 13 đội
	var fixtures := [
		["tsubasa", "ct_ger", 201],
		["ct_bra", "ct_esp", 202],
		["ct_fra", "ct_arg", 203],
		["ct_ita", "ct_ned", 204],
		["ct_swe", "ct_uru", 205],
		["ct_chn", "ct_mex", 206],
		["ct_tha", "tsubasa", 207],
	]
	var total_sp := 0
	var cats := {"shot": false, "combo_air": false, "dribble_play": false, "defense": false, "gk": false}
	var shot_kw := ["FIRE", "TIGER", "DRIVE", "EAGLE", "TORNADO", "SKYWING", "MIRACLE", "LEVIN", "SLIDER", "CANNON", "SPIRAL", "HAYABUSA", "DRAGON SHOT", "TWIN SHOT", "PHANTOM"]
	var combo_kw := ["GOLDEN COMBI", "EIFFEL", "BRAZIL COMBI", "SKYLAB", "SEPAK"]
	var drb_kw := ["ANGELIC", "CHOKKAKU", "BACKFLIP", "FIELD PRINCE"]
	var def_kw := ["POWER BLOCK", "RIGHT-ANGLE", "MUAY THAI", "FACE BLOCK", "RAZOR TACKLE", "WORKHORSE", "DRAGON CANNON"]
	var gk_kw := ["SGGK", "PHANTOM CATCH", "GOLDEN RIGHT HAND", "TRIANGLE JUMP", "CONDOR SAVE"]
	for fx in fixtures:
		var res := _run_match(String(fx[0]), String(fx[1]), int(fx[2]), 120.0)
		var m2: Match = res["m"]
		var sp_list: Array = res["specials"]
		total_sp += sp_list.size()
		for st: String in sp_list:
			for kw: String in shot_kw:
				if st.contains(kw): cats["shot"] = true
			for kw: String in combo_kw:
				if st.contains(kw): cats["combo_air"] = true
			for kw: String in drb_kw:
				if st.contains(kw): cats["dribble_play"] = true
			for kw: String in def_kw:
				if st.contains(kw): cats["defense"] = true
			for kw: String in gk_kw:
				if st.contains(kw): cats["gk"] = true
		expect(bool(res["fulltime"]) and bool(res["finite"]), "%s vs %s: hết 2 hiệp, tọa độ hữu hạn (%d-%d, %d chiêu)" % [fx[0], fx[1], m2.teams[0].score, m2.teams[1].score, sp_list.size()])

	print("Tổng tuyệt chiêu 7 trận: %d · Nhóm: %s" % [total_sp, JSON.stringify(cats)])
	expect(total_sp >= 15, "Đủ nhiều tuyệt chiêu nổ trong 7 trận (>= 15)")
	expect(bool(cats["shot"]) and bool(cats["dribble_play"]) and bool(cats["defense"]), "Kích hoạt đủ nhóm sút, rê/kiến tạo và phòng ngự")
	if not bool(cats["combo_air"]) or not bool(cats["gk"]):
		print("NOTE: Nhóm combo_air=%s gk=%s (phụ thuộc seed)" % [str(cats["combo_air"]), str(cats["gk"])])

	# Cô lập với đội thường (không phải anime)
	var reg := _run_match("barca", "mc", 301, 90.0)
	expect(bool(reg["fulltime"]) and (reg["specials"] as Array).is_empty(), "Trận thường barca vs mc: 0 sự kiện tuyệt chiêu (không rò rỉ)")

	# Kiểm tra bộ lọc Menu + PlayerCard
	var main: Main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var menu: MenuScreen = main.screen
	expect(menu.grids[0].get_child_count() == 45, "Bộ lọc Tất cả hiện đúng 45 đội")
	var filter_cases := [
		["Filter_club", 9, "Bộ lọc CLB hiện đúng 9 đội"],
		["Filter_national", 16, "Bộ lọc Đội tuyển hiện đúng 16 đội"],
		["Filter_anime", 13, "Bộ lọc ★ Tsubasa hiện đúng 13 đội"],
		["Filter_blue_lock", 7, "Bộ lọc ◆ Blue Lock hiện đúng 7 đội"],
	]
	for fc: Array in filter_cases:
		var fbar := menu.get_node_or_null("FilterBar0") as HBoxContainer
		var btn := (fbar.get_node_or_null(String(fc[0])) as Button) if fbar != null else null
		if btn == null:
			expect(false, "%s (thiếu FilterBar0/%s)" % [String(fc[2]), String(fc[0])])
			break
		btn.pressed.emit()
		await process_frame
		expect(menu.grids[0].get_child_count() == int(fc[1]), String(fc[2]))

	var pc := PlayerCard.new()
	root.add_child(pc)
	var test_m := Match.new()
	var bra := DB.club("ct_bra")
	test_m.setup(bra, DB.club("ct_ger"), bra["tac"].duplicate(true), DB.club("ct_ger")["tac"].duplicate(true), [], [], 5)
	pc.show_player(test_m.teams[0].xi[7], test_m, false)
	expect(pc.box.get_child_count() >= 5, "PlayerCard hiển thị cầu thủ Tsubasa có tuyệt chiêu không lỗi")
	pc.queue_free()
	main.queue_free()

	DirAccess.remove_absolute(Replays.path)
	DirAccess.remove_absolute(ContentSeries.path)
	print("TSUBASA CHECK: ", failures, " lỗi")
	quit(1 if failures else 0)
