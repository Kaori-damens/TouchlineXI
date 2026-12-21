extends SceneTree

## Kiểm tra 7 đội Blue Lock, hệ thống Ego Weapons, Metavision, Chemical Reaction, Flow,
## Star Change (Master Strikers), cô lập với đội thường/Tsubasa, bộ lọc 5 tab Menu và PlayerCard.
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
	var saw_meta := false
	var saw_chem := false
	var saw_flow := false
	var saw_star := false
	var saw_clash := false
	var saw_weapon := false
	var saw_bl_special := false
	while m.phase != Match.FULLTIME and guard < 24000:
		if m.phase == Match.HALFTIME:
			m.start_second_half()
			m.pause_request = ""
		m.step()
		guard += 1
		if int(m.dbg.get("bl_metavision", 0)) > 0 or int(m.dbg.get("bl_defmeta", 0)) > 0:
			saw_meta = true
		if int(m.dbg.get("bl_chem", 0)) > 0:
			saw_chem = true
		if int(m.dbg.get("bl_flow", 0)) > 0:
			saw_flow = true
		if int(m.dbg.get("bl_star_change", 0)) > 0:
			saw_star = true
		if int(m.dbg.get("bl_clash", 0)) > 0:
			saw_clash = true
		for dk in m.dbg:
			var ks := String(dk)
			if ks.begins_with("bl_bl") and int(m.dbg[dk]) > 0:
				saw_weapon = true
			if ks.begins_with("sp_bl") and int(m.dbg[dk]) > 0:
				saw_bl_special = true
	var finite := m.ball.pos.is_finite() and is_finite(m.ball.z)
	for p: MPlayer in m.on:
		finite = finite and p.pos.is_finite()
	var sp_events: Array = []
	for e: Dictionary in m.events:
		if String(e.get("kind", "")) == "special":
			sp_events.append(String(e.get("text", "")))
	return {
		"m": m, "fulltime": m.phase == Match.FULLTIME, "finite": finite,
		"specials": sp_events, "meta": saw_meta, "chem": saw_chem,
		"flow": saw_flow, "star": saw_star, "clash": saw_clash,
		"weapon": saw_weapon, "bl_special": saw_bl_special,
	}

func _initialize() -> void:
	Replays.path = "res://.bluelock-test-replays.json"
	ContentSeries.path = "res://.bluelock-test-series.json"
	DB.ensure()
	expect(DB.clubs.size() == 45, "Tổng số đội đúng 45 (9 CLB + 16 tuyển + 13 Tsubasa + 7 Blue Lock)")

	var bl_clubs: Array = []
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
		if is_anime and String(c.get("anime_series", "")) == "blue_lock":
			bl_clubs.append(c)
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
	expect(not anime_cross_dup and not anime_real_collision, "20 đội anime (13 Tsubasa + 7 Blue Lock) không trùng ID chéo nhau hoặc đụng đội thật")
	expect(bl_clubs.size() == 7, "Đủ 7 đội anime Blue Lock")

	var tier_s := ["bl_bm", "bl_pxg"]
	var tier_a := ["bl_ubers", "bl_eleven", "bl_manshine"]
	var tier_b := ["bl_u20", "bl_barcha"]
	var sum_s := 0.0
	var sum_a := 0.0
	var sum_b := 0.0
	for c: Dictionary in bl_clubs:
		var key := String(c["key"])
		var ps: Array = c["players"]
		var gks := 0
		var valid := ps.size() == 23 and not key.contains("-")
		var names := {}
		var master_in_xi := false
		var masters := 0
		var xi_arr: Array = c.get("xi", [])
		for p: Dictionary in ps:
			names[p["name"]] = true
			if p["pos"] == "GK":
				gks += 1
			if bool(p.get("is_master", false)):
				masters += 1
				if xi_arr.has(p["id"]):
					master_in_xi = true
			valid = valid and (p["s"] as Dictionary).size() == 26
			for sv in (p["s"] as Dictionary).values():
				valid = valid and float(sv) >= 25.0 and float(sv) <= 99.0
			for tid in p.get("sk", []):
				valid = valid and Traits.DEFS.has(String(tid))
			for tid in p.get("ai", []):
				valid = valid and Traits.DEFS.has(String(tid))
			valid = valid and Tac.PLAYSTYLES.has(String(p["style"]))
		valid = valid and names.size() == 23 and gks >= 2
		if String(c.get("arc", "")) == "nel":
			valid = valid and masters == 1 and not master_in_xi
		var m := Match.new()
		var opp := DB.club("eng")
		m.setup(c, opp, c["tac"].duplicate(true), opp["tac"].duplicate(true), [], [], 77)
		var xi_ok: bool = m.has_bluelock and m.teams[0].xi.size() == 11 and m.teams[0].xi[0] != null and m.teams[0].xi[0].is_gk
		for mp: MPlayer in m.teams[0].xi:
			xi_ok = xi_ok and mp != null and mp.fitm >= 0.8
		var code := Replays.code_of(key, "eng", 77, 120.0, true)
		var parsed_ok: bool = Replays.parse(code).get("home") == key
		expect(valid and xi_ok and parsed_ok, key + ": 23 người, trait/playstyle/XI/Master/replay hợp lệ")
		m.dispose()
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
	print("Phân tầng Blue Lock top-11 TB: Tier S = %.2f · Tier A = %.2f · Tier B = %.2f" % [sum_s, sum_a, sum_b])
	expect(sum_s > sum_a and sum_a > sum_b, "Phân tầng OVR Blue Lock đúng: Tier S > Tier A > Tier B")

	# 6 trận trọn vẹn phủ đủ 7 đội Blue Lock + cross-anime vs Tsubasa
	var fixtures := [
		["bl_bm", "bl_pxg", 401],
		["bl_ubers", "bl_manshine", 402],
		["bl_eleven", "bl_u20", 403],
		["bl_barcha", "bl_bm", 404],
		["bl_bm", "ct_ger", 405],
		["bl_ubers", "tsubasa", 406],
	]
	var any_meta := false
	var any_chem := false
	var any_flow := false
	var any_star := false
	var any_clash := false
	var any_weapon := false
	var total_sp := 0
	for fx in fixtures:
		var res := _run_match(String(fx[0]), String(fx[1]), int(fx[2]), 150.0)
		var m2: Match = res["m"]
		total_sp += (res["specials"] as Array).size()
		any_meta = any_meta or bool(res["meta"])
		any_chem = any_chem or bool(res["chem"])
		any_flow = any_flow or bool(res["flow"])
		any_star = any_star or bool(res["star"])
		any_clash = any_clash or bool(res["clash"])
		any_weapon = any_weapon or (bool(res["weapon"]) or bool(res["bl_special"]))
		expect(bool(res["fulltime"]) and bool(res["finite"]), "%s vs %s: hết 2 hiệp, tọa độ hữu hạn (%d-%d, %d ev, star=%s flow=%s)" % [
			fx[0], fx[1], m2.teams[0].score, m2.teams[1].score, (res["specials"] as Array).size(), str(res["star"]), str(res["flow"])
		])
		m2.dispose()
	print("Tổng sự kiện đặc biệt 6 trận BL: %d | meta=%s chem=%s flow=%s star=%s clash=%s weapon=%s" % [
		total_sp, str(any_meta), str(any_chem), str(any_flow), str(any_star), str(any_clash), str(any_weapon)
	])
	expect(any_meta, "Metavision kích hoạt thực tế")
	expect(any_chem, "Chemical Reaction kích hoạt thực tế")
	expect(any_star, "Star Change (Master Striker) kích hoạt thực tế")
	expect(any_weapon, "Vũ khí Blue Lock (Ego Weapons) kích hoạt thực tế")
	if not any_flow or not any_clash:
		print("NOTE: flow=%s clash=%s (phụ thuộc seed)" % [str(any_flow), str(any_clash)])

	# Cô lập tuyệt đối
	var reg := _run_match("barca", "mc", 501, 90.0)
	var m_reg: Match = reg["m"]
	expect(not m_reg.has_bluelock and (reg["specials"] as Array).is_empty(), "Trận thường barca vs mc: has_bluelock=false, 0 tuyệt chiêu/Ego")
	m_reg.dispose()
	var ct := _run_match("tsubasa", "ct_ger", 502, 90.0)
	var m_ct: Match = ct["m"]
	expect(not m_ct.has_bluelock and not bool(ct["star"]) and not bool(ct["meta"]), "Trận Tsubasa vs CT Germany: has_bluelock=false, 0 rò rỉ Blue Lock")
	m_ct.dispose()

	# Kiểm tra 5 tab Menu + PlayerCard Blue Lock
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
	var bm := DB.club("bl_bm")
	var pxg := DB.club("bl_pxg")
	test_m.setup(bm, pxg, bm["tac"].duplicate(true), pxg["tac"].duplicate(true), [], [], 7)
	var isagi: MPlayer = test_m.teams[0].xi[8]
	isagi.ego_value = 78.0
	isagi.flow_until = 25.0
	isagi.flow_title = "Puzzle Complete"
	pc.show_player(isagi, test_m, true)
	expect(pc.box.get_child_count() >= 5, "PlayerCard hiển thị Isagi + Ego/Flow không lỗi")
	var noa: MPlayer = null
	for bp: MPlayer in test_m.teams[0].bench:
		if bp.is_master:
			noa = bp
			break
	expect(noa != null, "Bastard München có Master Striker (Noa) dự bị mặc định")
	if noa != null:
		pc.show_player(noa, test_m, false)
		expect(pc.box.get_child_count() >= 4, "PlayerCard hiển thị Master Striker không lỗi")
	test_m.dispose()
	pc.queue_free()
	main.queue_free()

	DirAccess.remove_absolute(Replays.path)
	DirAccess.remove_absolute(ContentSeries.path)
	print("BLUE LOCK CHECK: ", failures, " lỗi")
	quit(1 if failures else 0)
