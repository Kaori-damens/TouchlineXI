extends SceneTree

## Hồi quy tổng hợp các cơ chế luật & bóng chết:
## dispose(), OFFSIDE_TRAP_ACTIVE, VAR_CHECK, YELLOW_CAUTION, breakaway_open, SETPIECE_PRO.
var failures := 0

func expect(ok: bool, msg: String) -> void:
	if ok:
		print("PASS: ", msg)
	else:
		failures += 1
		push_error("FAIL: " + msg)

func make_match(h := "bra", a := "ned", sd := 41) -> Match:
	var m := Match.new()
	m.setup(DB.club(h), DB.club(a), DB.club(h)["tac"], DB.club(a)["tac"], [], [], sd)
	return m

func decisive_duels(m: Match) -> int:
	return int(m.dbg.get("phys_barge_win", 0)) + int(m.dbg.get("phys_fend_win", 0))

func _initialize() -> void:
	DB.ensure()

	# 1. Match.dispose() & MBall.clear_scratch()
	var m := make_match()
	var p0: MPlayer = m.teams[0].xi[2]
	var p1: MPlayer = m.teams[1].xi[9]
	p0.mark_on = p1
	p0.mark_prev = p1
	p0.cover_for = m.teams[0].xi[3]
	m.teams[0].man_marks[p0] = p1
	m.ball.owner = p0
	m.dispose()
	expect(p0.mark_on == null and p0.mark_prev == null and p0.cover_for == null and m.teams.is_empty() and m.ball.owner == null,
		"Match.dispose() cắt sạch vòng tham chiếu MPlayer / MTeam / MBall")

	# 2. OFFSIDE_TRAP_ACTIVE + VAR_CHECK sanity
	m = make_match("ned", "bra", 55)
	expect(Cfg.OFFSIDE_TRAP_ACTIVE and Cfg.VAR_CHECK and Cfg.VAR_MAX_PER_MATCH >= 1,
		"Các cờ OFFSIDE_TRAP_ACTIVE và VAR_CHECK được bật mặc định")

	# 3. YELLOW_CAUTION
	m = make_match()
	var smart_d: MPlayer = m.teams[1].xi[2]
	var hot_d: MPlayer = m.teams[1].xi[3]
	smart_d.base["daw"] = 90
	smart_d.base["agg"] = 70
	smart_d.refresh()
	smart_d.yellow = 1
	hot_d.base["daw"] = 74
	hot_d.base["agg"] = 94
	hot_d.refresh()
	hot_d.yellow = 1
	expect(m.yellow_caution(smart_d) > m.yellow_caution(hot_d) and m.yellow_caution(hot_d) >= 0.35,
		"YELLOW_CAUTION phân hoá kỷ luật theo daw vs agg")
	m.phase = Match.PLAY
	var at: MPlayer = m.teams[0].xi[9]
	at.pos = Vector2(75.0, 34.0)
	at.vel = Vector2(6.0, 0.0)
	smart_d.traits = []
	smart_d.hooks = {}
	smart_d.pos = Vector2(72.5, 34.0)
	smart_d.ground_t = 0.0
	expect(not m._slide_ok(smart_d, at), "Cầu thủ 1 thẻ kiềm chế bị chặn xoạc từ sau lưng ngoài 20m")

	# 4. breakaway_open + TRUE_ONETOUCH guard
	m = make_match("uru", "bra", 730225887)
	m.phase = Match.PLAY
	m.teams[1].tac["style"] = "possession"
	m.teams[1].tac["adv"] = ["tiki_taka"]
	var carrier: MPlayer = m.teams[1].xi[1]
	var mate_pass: MPlayer = m.teams[1].xi[9]
	carrier.base["lpa"] = 90
	carrier.base["fin"] = 74
	carrier.refresh()
	carrier.traits = []
	carrier.hooks = {}
	carrier.pos = m.wf(1, 69.5, -4.1)
	carrier.face = (m.goal_pos(1) - carrier.pos).normalized()
	for o: MPlayer in m.teams[0].on_pitch():
		if not o.is_gk:
			o.pos = m.wf(1, 58.0, 0.0)
	m.teams[0].gk().pos = m.wf(1, 102.0, 0.0)
	expect(m.breakaway_open(carrier), "breakaway_open phát hiện chính xác hành lang trống gôn")
	m.ball_pass_open = true
	m.ball.owner = null
	m.ball.kicker = mate_pass
	m.ball.intended = carrier
	m.ball.kind = "pass"
	m.ball.pass_kind = "pass"
	m.ball.z = 0.1
	m.ball.pos = carrier.pos
	m.ball.vel = Vector2(-10.0, 0.0)
	var ot0 := int(m.dbg.get("true_onetouch_pass", 0))
	m._take_possession(carrier)
	expect(m.ball.owner == carrier and int(m.dbg.get("true_onetouch_pass", 0)) == ot0,
		"Thoát xuống trống gôn không bị ép chuyền 1 chạm TRUE_ONETOUCH")

	# 5. SETPIECE_PRO — Trivela FK
	m = make_match("bra", "ned", 19)
	var fk_taker: MPlayer = m.teams[0].xi[8]
	fk_taker.traits = []
	fk_taker.hooks = {}
	fk_taker.base["cur"] = 90
	fk_taker.stamina = 95.0
	fk_taker.refresh()
	var saw_trivela := false
	for tick_i in 30:
		m.tick = tick_i * 7 + 1
		if BallStyles.choose(m, fk_taker, "freekick", 22.0, 0.0) == "trivela":
			saw_trivela = true
			break
	expect(saw_trivela, "BallStyles.choose hỗ trợ Trivela FK ở cự ly 18–27.5 m")

	# 6. SETPIECE_PRO — Direct FK (Wall Jump, Under-Wall, Drafter Block, Lay-off, Dummy)
	m = make_match("bra", "ned", 91)
	var bpos := Vector2(83.5, 34.0)
	m._set_restart("freekick", 0, bpos, 1.0, false, false)
	var r := m.restart
	expect(bool(r.get("direct", false)) and r.has("taker2") and r.has("fk_play"),
		"SetPieces.setup_freekick gán đủ taker2 và fk_play do HLV chọn")

	# 6a. Under-wall passes under jumping wall
	m = make_match("bra", "ned", 92)
	m._set_restart("freekick", 0, bpos, 1.0, false, false)
	var tk: MPlayer = m.restart["taker"]
	tk.base["spk"] = 92
	tk.refresh()
	m.restart["fk_play"] = "under_wall"
	m.phase = Match.PLAY
	m.ball.owner = tk
	SetPieces.execute_direct_fk(m, tk)
	var wall: Array = m.restart.get("wall_ids", [])
	var wall_jumped := not wall.is_empty() and (wall[0] as MPlayer).air_t > 0.3
	expect(wall_jumped and m.ball.fk_tag == "under_wall" and m.ball.z < 0.35,
		"Đá phạt Under-Wall đi sệt và hàng rào nhảy lên")
	# Put wall player right on ball path while jumping -> must glide under feet (no block)
	var w0: MPlayer = wall[0]
	w0.pos = m.ball.pos + m.ball.vel.normalized() * 0.2
	m.ball.prev_pos = m.ball.pos
	m.ball.pos = m.ball.pos + m.ball.vel.normalized() * 0.4
	var prev_blocks := int(m.dbg.get("sk_shot_bị chặn", 0))
	m._touch_checks()
	expect(int(m.dbg.get("sp_under_wall_pass", 0)) >= 1 and int(m.dbg.get("sk_shot_bị chặn", 0)) == prev_blocks,
		"Bóng chui gầm lướt qua dưới chân hàng rào đang nhảy")

	# 6b. Drafter blocks under-wall shot
	var dr: MPlayer = m.teams[1].xi[3]
	if wall.has(dr):
		dr = m.teams[1].xi[4]
	dr.ground_kind = "drafter"
	dr.ground_t = 0.8
	dr.kick_cd = 0.0
	dr.stun = 0.0
	dr.pos = m.ball.pos + m.ball.vel.normalized() * 0.1
	var blocked_by_drafter := false
	for _try in 12:
		m.ball.kind = "shot"
		m.ball.freekick = true
		m.ball.fk_tag = "under_wall"
		m.ball.kicker = tk
		m.ball.z = 0.15
		m.ball.prev_pos = dr.pos - Vector2(0.2, 0.0)
		m.ball.pos = dr.pos + Vector2(0.2, 0.0)
		m._touch_checks()
		if int(m.dbg.get("sp_drafter_block", 0)) >= 1:
			blocked_by_drafter = true
			break
	expect(blocked_by_drafter, "Drafter nằm sau rào chặn được cú sút chui gầm")

	# 6c. Lay-off triggers 1st-time blast by taker2
	m = make_match("bra", "ned", 93)
	m._set_restart("freekick", 0, bpos, 1.0, false, false)
	tk = m.restart["taker"]
	var tk2: MPlayer = m.restart["taker2"]
	m.restart["fk_play"] = "layoff"
	m.phase = Match.PLAY
	m.ball.owner = tk
	SetPieces.execute_direct_fk(m, tk)
	expect(m.sp_layoff_shooter == tk2 and int(m.dbg.get("sp_fk_layoff", 0)) >= 1,
		"FK Lay-off gẩy bóng và đánh dấu sp_layoff_shooter = taker2")
	m.ball_pass_open = true
	m.ball.owner = null
	m.ball.kicker = tk
	m.ball.intended = tk2
	m.ball.kind = "pass"
	m.ball.pos = tk2.pos
	m._take_possession(tk2)
	expect(m.ball.owner == null and m.ball.kind == "shot" and m.ball.fk_tag == "layoff",
		"Người thứ 2 nhận bóng Lay-off tung cú sút 1 chạm ngay")

	# 6d. Dummy Run hesitates GK
	m = make_match("bra", "ned", 94)
	m._set_restart("freekick", 0, bpos, 1.0, false, false)
	tk = m.restart["taker"]
	m.restart["fk_play"] = "dummy"
	var gk_def: MPlayer = m.teams[1].gk()
	gk_def.wait = 0.0
	m.phase = Match.PLAY
	m.ball.owner = tk
	SetPieces.execute_direct_fk(m, tk)
	expect(gk_def.wait >= 0.2 and int(m.dbg.get("sp_fk_dummy", 0)) >= 1,
		"FK Dummy Run làm thủ môn khựng nhịp")

	# 7. SETPIECE_PRO — Coach-driven 5 Corner Routines + in-bounds + knockdown/edge volley
	var cplays := {}
	var presets := [
		["control", "possession", ["tiki_taka"]],
		["bold", "quick_counter", ["gegenpress"]],
		["pragmatic", "long_ball_counter", []],
		["auto", "out_wide", ["centering_targets"]],
	]
	var all_in_bounds := true
	for pi in presets.size():
		var pr: Array = presets[pi]
		for si in 18:
			var mc := make_match("bra", "ned", 500 + pi * 50 + si)
			mc.teams[0].tac["coach"] = pr[0]
			mc.teams[0].tac["style"] = pr[1]
			mc.teams[0].tac["adv"] = (pr[2] as Array).duplicate()
			mc._set_restart("corner", 0, Vector2(104.1, 0.9), 1.0, false, false)
			var cp := String(mc.restart.get("corner_play", ""))
			if cp != "":
				cplays[cp] = true
			mc.phase = Match.PLAY
			var ctk: MPlayer = mc.restart["taker"]
			mc.ball.owner = ctk
			Carrier._corner(mc, ctk)
			if mc.ball.kind == "cross":
				var reach_c := ctk.pos.distance_to(mc.ball.target) * 0.90
				for _st in int(1.2 / Cfg.DT):
					mc.ball.integrate(Cfg.DT)
					if mc.ball.pos.x <= 0.0 or mc.ball.pos.x >= Cfg.L or mc.ball.pos.y <= 0.0 or mc.ball.pos.y >= Cfg.W:
						all_in_bounds = false
						break
					if mc.ball.pos.distance_to(ctk.pos) >= reach_c:
						break
	expect(cplays.has("near_flick") and cplays.has("far_knockdown") and cplays.has("train_5m50") and cplays.has("edge_volley") and cplays.has("short_2v1"),
		"HLV tự chọn đủ 5 bài phạt góc theo chiến thuật (%s)" % str(cplays.keys()))
	expect(all_in_bounds, "Mọi đường tạt phạt góc của cả 5 bài đều giữ bóng trong sân")

	# 7b. Seed determinism full 2 halves with SETPIECE_PRO = true
	# Đếm tình huống hiếm trên bốn cặp đấu, mỗi seed chỉ tính một lần.
	var duel_wins := 0
	var d_res := []
	for _run in 2:
		var md := make_match("bra", "ned", 314)
		while md.phase != Match.FULLTIME:
			if md.phase == Match.HALFTIME:
				md.start_second_half()
			md.step()
		d_res.append([md.teams[0].score, md.teams[1].score, md.dbg.duplicate()])
		if _run == 0:
			duel_wins += decisive_duels(md)
		md.dispose()
	expect(d_res[0] == d_res[1], "Trận đầy đủ 2 hiệp với SETPIECE_PRO giữ 100%% tất định theo seed")

	# 8. PLAYER_ID — Silent Archetypes (Bale/Henry touchline_turbo, R9 phenomeno_burst, Ronaldinho joga_bonito, Robben cut_inside, Messi la_pausa)
	var m_fr := make_match("fra", "arg", 901)
	var m_br := make_match("bra", "ned", 902)
	var henry: MPlayer = null
	for q: MPlayer in m_fr.teams[0].squad:
		if q.name.to_lower().contains("henry"):
			henry = q
	var messi: MPlayer = null
	for q: MPlayer in m_fr.teams[1].squad:
		if q.name.to_lower().contains("messi"):
			messi = q
	var r9: MPlayer = null
	var dinho: MPlayer = null
	for q: MPlayer in m_br.teams[0].squad:
		if q.name.to_lower() == "ronaldo":
			r9 = q
		elif q.name.to_lower().contains("ronaldinho"):
			dinho = q
	var robben: MPlayer = null
	for q: MPlayer in m_br.teams[1].squad:
		if q.name.to_lower().contains("robben"):
			robben = q
	var gk_id: MPlayer = m_fr.teams[0].gk()
	expect(Cfg.PLAYER_ID and henry != null and PlayerID.has_tag(henry, "touchline_turbo") \
		and r9 != null and PlayerID.has_tag(r9, "phenomeno_burst") \
		and dinho != null and PlayerID.has_tag(dinho, "joga_bonito") \
		and robben != null and PlayerID.has_tag(robben, "cut_inside") \
		and messi != null and PlayerID.has_tag(messi, "cut_inside") and PlayerID.has_tag(messi, "la_pausa") \
		and gk_id != null and gk_id.pid_tags.is_empty(),
		"PlayerID.assign_tags gắn đúng 5 archetype huyền thoại và bỏ qua GK")

	# 8a. touchline_turbo (Henry bứt tốc vòng biên ngoài vạch dọc, bóng giữ trong sân, không popup FX)
	var mp := make_match("fra", "ned", 777)
	var hp: MPlayer = null
	for q: MPlayer in mp.teams[0].on_pitch():
		if q.name.to_lower().contains("henry"):
			hp = q
	mp.phase = Match.PLAY
	mp.fx.clear()
	mp.events.clear()
	for q: MPlayer in mp.teams[0].on_pitch():
		if q != hp:
			q.pos = Vector2(20.0, 50.0)
	var def_edge: MPlayer = null
	for q: MPlayer in mp.teams[1].on_pitch():
		if not q.is_gk and def_edge == null:
			def_edge = q
			q.pos = Vector2(60.5, 4.5)
			q.vel = Vector2.ZERO
			q.ground_t = 0.0
		else:
			q.pos = Vector2(18.0, 55.0)
	hp.pos = Vector2(58.0, 2.2)
	hp.vel = Vector2(6.0, 0.0)
	hp.face = Vector2.RIGHT
	hp.stamina = 90.0
	hp.pid_cd = -99.0
	hp.pid_state.clear()
	hp.flair.clear()
	mp.ball.owner = hp
	var started_turbo := false
	for _try_t in 20:
		if PlayerID.try_start(mp, hp):
			started_turbo = true
			break
	var st0 := hp.stamina
	var min_y := hp.pos.y
	var ball_in_bounds := true
	for _s in int(1.35 / Cfg.DT):
		mp.step()
		min_y = minf(min_y, hp.pos.y)
		if mp.ball.owner == hp and (mp.ball.pos.y < 0.3 or mp.ball.pos.y > Cfg.W - 0.3):
			ball_in_bounds = false
	expect(started_turbo and min_y < 0.25 and ball_in_bounds and hp.stamina < st0 - 1.5 and mp.fx.is_empty(),
		"touchline_turbo lách vòng biên ngoài vạch dọc, giữ bóng trong sân, tốn thể lực và 0 popup FX")

	# 8b. phenomeno_burst (R9) & joga_bonito (Ronaldinho) + tự huỷ sạch khi mất bóng
	var mp2 := make_match("bra", "ned", 888)
	var r9_p: MPlayer = null
	var dinho_p: MPlayer = null
	for q: MPlayer in mp2.teams[0].on_pitch():
		if q.name.to_lower() == "ronaldo":
			r9_p = q
		elif q.name.to_lower().contains("ronaldinho"):
			dinho_p = q
	mp2.phase = Match.PLAY
	mp2.fx.clear()
	mp2.events.clear()
	for q: MPlayer in mp2.teams[0].on_pitch():
		if q != r9_p and q != dinho_p:
			q.pos = Vector2(18.0, 52.0)
	var op0: MPlayer = mp2.teams[1].xi[2]
	for q: MPlayer in mp2.teams[1].on_pitch():
		if q != op0:
			q.pos = Vector2(15.0, 56.0)
	r9_p.pos = Vector2(68.0, 34.0)
	r9_p.vel = Vector2(4.0, 0.0)
	r9_p.face = Vector2.RIGHT
	r9_p.stamina = 90.0
	r9_p.pid_cd = -99.0
	r9_p.pid_state.clear()
	r9_p.flair.clear()
	dinho_p.pos = Vector2(20.0, 15.0)
	op0.pos = Vector2(70.8, 34.0)
	op0.vel = Vector2.ZERO
	mp2.ball.owner = r9_p
	var started_r9 := false
	for _try_r in 20:
		if PlayerID.try_start(mp2, r9_p):
			started_r9 = true
			break
	var r9_start_silent := mp2.fx.is_empty() and mp2.events.is_empty()
	for _s2 in int(0.8 / Cfg.DT):
		mp2.step()
	var r9_no_skill_banner := true
	for fx_i: Dictionary in mp2.fx:
		if ["flair", "special", "banner"].has(String(fx_i.get("kind", ""))):
			r9_no_skill_banner = false
	expect(started_r9 and r9_start_silent and r9_no_skill_banner and r9_p.pos.x > 70.0,
		"phenomeno_burst giúp R9 bứt qua phía trước và không bật popup/banner chiêu")

	mp2.fx.clear()
	mp2.events.clear()
	dinho_p.pos = Vector2(68.0, 34.0)
	dinho_p.vel = Vector2(2.0, 0.0)
	dinho_p.face = Vector2.RIGHT
	dinho_p.stamina = 90.0
	dinho_p.pid_cd = -99.0
	dinho_p.pid_state.clear()
	dinho_p.flair.clear()
	op0.pos = Vector2(70.5, 34.0)
	op0.vel = Vector2.ZERO
	mp2.ball.owner = dinho_p
	var started_joga := false
	for _try_j in 20:
		if PlayerID.try_start(mp2, dinho_p):
			started_joga = true
			break
	mp2.step()
	var fx_empty_j := mp2.fx.is_empty() and mp2.events.is_empty()
	mp2.ball.owner = null
	mp2.step()
	expect(started_joga and fx_empty_j and dinho_p.pid_state.is_empty(),
		"joga_bonito kích hoạt êm (0 popup FX) và tự huỷ sạch khi mất bóng")

	# 8c. Trận 90 phút fra vs bra tất định theo seed và phát sinh tự nhiên
	var pid_res := []
	var pid_total := 0
	for _pr in 2:
		var mpid := make_match("fra", "bra", 4242)
		while mpid.phase != Match.FULLTIME:
			if mpid.phase == Match.HALFTIME:
				mpid.start_second_half()
			mpid.step()
		pid_res.append([mpid.teams[0].score, mpid.teams[1].score, mpid.rng.state, decisive_duels(mpid)])
		if _pr == 0:
			for k in mpid.dbg:
				if String(k).begins_with("pid_"):
					pid_total += int(mpid.dbg[k])
			duel_wins += decisive_duels(mpid)
		mpid.dispose()
	expect(pid_res[0] == pid_res[1] and pid_total > 0,
		"PLAYER_ID trận 90 phút tất định theo seed và phát sinh tự nhiên (%d lần)" % pid_total)

	# 9. Song ngữ I18n + đổi tên CURVED PASS / SUPER CURVED + 0 lệch RNG giữa VI và EN
	I18n.set_lang("vi", false)
	expect(String(BallStyles.NAMES.get("banana_pass", "")) == "CURVED PASS" and String(BallStyles.NAMES.get("banana_loft", "")) == "SUPER CURVED" and String(BallStyles.NAMES.get("finesse", "")) == "FINESSE SHOT",
		"Chế độ VI giữ tên kỹ thuật chuyền/sút tiếng Anh (CURVED PASS / SUPER CURVED / FINESSE SHOT)")
	I18n.set_lang("en", false)
	var en_banner := I18n.fx("goal_banner", ["BAR", 1, 0, "INT"])
	expect(I18n.tag("Khối thấp") == "Low Block" and en_banner.begins_with("GOAL!") and I18n.style_name("possession") == "Possession Game",
		"Chế độ EN dịch UI/tag/banner sang tiếng Anh")
	var sigs := []
	for lng in ["vi", "en"]:
		I18n.set_lang(lng, false)
		var mlang := make_match("barca", "inter", 1337)
		while mlang.phase != Match.FULLTIME:
			if mlang.phase == Match.HALFTIME:
				mlang.start_second_half()
			mlang.step()
		sigs.append([mlang.teams[0].score, mlang.teams[1].score, int(mlang.teams[0].stats["sh"]), int(mlang.teams[1].stats["sh"]), int(mlang.teams[0].stats["pas"]), int(mlang.teams[1].stats["pas"]), mlang.rng.state, decisive_duels(mlang)])
		if lng == "vi":
			duel_wins += decisive_duels(mlang)
		mlang.dispose()
	I18n.set_lang("vi", false)
	expect(sigs[0] == sigs[1], "VI và EN với cùng seed có kết quả và RNG giống hệt nhau (0 drift)")

	# 10. Hệ thống Tì đè phòng ngự (shoulder-barge) & Dùng tay cản khi rê (arm-fend / shield)
	expect(Cfg.PHYSICAL_DUEL and Cfg.JOSTLE_R >= 1.8 and Cfg.FEND_MIN_DIST > 1.0,
		"PHYSICAL_DUEL bật mặc định với bán kính tì đè và cự ly tay cản hợp lệ")

	# 10a. Tư thế vai kề vai -> "fend" + "barge", ép sau lưng -> "shield"
	var mp_ph := make_match("bra", "ned", 701)
	mp_ph.phase = Match.PLAY
	var c_ph: MPlayer = mp_ph.teams[0].xi[9]
	var o_ph: MPlayer = mp_ph.teams[1].xi[2]
	c_ph.pos = Vector2(60.0, 34.0)
	c_ph.vel = Vector2(5.0, 0.0)
	c_ph.face = Vector2.RIGHT
	c_ph.stamina = 100.0
	o_ph.pos = Vector2(60.2, 35.35)
	o_ph.vel = Vector2(5.0, -0.5)
	o_ph.face = Vector2(0.8, -0.6).normalized()
	o_ph.stamina = 100.0
	mp_ph.ball.owner = c_ph
	Duels.step_physical(mp_ph, Cfg.DT)
	var to_o_dir := (o_ph.pos - c_ph.pos).normalized()
	expect(o_ph.jostle_role == "barge" and c_ph.jostle_role == "fend" and c_ph.arm_strength > 0.2 and c_ph.arm_dir.dot(to_o_dir) > 0.9,
		"Kèm vai kề vai kích hoạt barge + tay cản hướng thẳng về hậu vệ")
	o_ph.pos = Vector2(58.65, 34.0)
	o_ph.vel = Vector2(5.0, 0.0)
	Duels.step_physical(mp_ph, Cfg.DT)
	expect(c_ph.jostle_role == "shield" and o_ph.jostle_role == "barge",
		"Áp sát từ sau lưng kích hoạt thế che bóng (shield) + hậu vệ tì đè")
	mp_ph.dispose()

	# 10b. Hậu vệ thể lực & tì đè mạnh tạo mất thăng bằng & ép lợi thế âm cho người cầm bóng yếu
	var res_unbal := []
	var res_adv := []
	for def_strong in [true, false]:
		var ms := make_match("bra", "ned", 702)
		ms.phase = Match.PLAY
		var cs: MPlayer = ms.teams[0].xi[9]
		var os: MPlayer = ms.teams[1].xi[2]
		cs.base["phy"] = 55; cs.base["bal"] = 60; cs.base["tpo"] = 65; cs.base["dri"] = 70
		cs.traits = []; cs.hooks = {}; cs.stamina = 95.0; cs.refresh()
		os.base["phy"] = 95 if def_strong else 55
		os.base["agg"] = 88 if def_strong else 58
		os.base["bwi"] = 92 if def_strong else 60
		os.base["bal"] = 86 if def_strong else 60
		os.traits = []; os.hooks = {}; os.stamina = 95.0; os.refresh()
		os.mode = MPlayer.PRESS
		cs.pos = Vector2(60.0, 34.0); cs.face = Vector2.RIGHT; cs.vel = Vector2(4.0, 0.0)
		os.pos = Vector2(60.1, 35.15); os.vel = Vector2(4.0, -0.2)
		ms.ball.owner = cs
		var max_u := 0.0
		var min_a := 0.0
		for _tick in 10:
			Duels.step_physical(ms, Cfg.DT)
			max_u = maxf(max_u, cs.jostle_unbal)
			if cs.jostle_with == os:
				min_a = minf(min_a, cs.jostle_adv)
			if ms.ball.owner != cs:
				break
		res_unbal.append(max_u)
		res_adv.append(min_a)
		ms.dispose()
	expect(float(res_unbal[0]) > float(res_unbal[1]) and float(res_adv[0]) < float(res_adv[1]),
		"Hậu vệ phy/agg/bwi cao tì đè gây mất thăng bằng lớn hơn (%.2f vs %.2f)" % [float(res_unbal[0]), float(res_unbal[1])])

	# 10c. Người rê phy/bal/tpo cao dùng tay cản giữ khoảng cách > 1.0 m qua _separate() & chiếm ưu thế
	var mfend := make_match("bra", "ned", 703)
	mfend.phase = Match.PLAY
	var cf: MPlayer = mfend.teams[0].xi[9]
	var of: MPlayer = mfend.teams[1].xi[2]
	for q: MPlayer in mfend.on:
		if q != cf and q != of:
			q.pos = Vector2(5.0, 5.0)
	cf.base["phy"] = 92; cf.base["bal"] = 92; cf.base["tpo"] = 90; cf.base["dri"] = 92
	cf.traits = []; cf.hooks = {}; cf.stamina = 100.0; cf.refresh()
	of.base["phy"] = 66; of.base["agg"] = 65; of.base["bwi"] = 68; of.base["bal"] = 66
	of.traits = []; of.hooks = {}; of.stamina = 100.0; of.refresh()
	cf.pos = Vector2(60.0, 34.0); cf.face = Vector2.RIGHT; cf.vel = Vector2(5.0, 0.0)
	of.pos = Vector2(60.0, 35.02); of.vel = Vector2(5.0, -0.8)
	mfend.ball.owner = cf
	var peak_adv := 0.0
	var peak_arm := 0.0
	var max_sep := 0.0
	for _tf in 10:
		Duels.step_physical(mfend, Cfg.DT)
		peak_adv = maxf(peak_adv, cf.jostle_adv)
		peak_arm = maxf(peak_arm, cf.arm_strength)
		mfend._separate()
		max_sep = maxf(max_sep, cf.pos.distance_to(of.pos))
	expect(peak_adv > 0.0 and peak_arm > 0.6 and max_sep > 1.02,
		"Người rê tay cản mạnh chiếm ưu thế (%.2f) và đẩy giữ cự ly %.2f m (> 1.0 m)" % [peak_adv, max_sep])
	mfend.dispose()
	expect(cf.jostle_with == null and of.jostle_with == null,
		"Match.dispose() xoá sạch tham chiếu jostle_with (0 rò rỉ ObjectDB)")

	# 10d. Trận 90 phút tất định theo seed, phát sinh tì đè/tay cản tự nhiên và giữ số lỗi hợp lý
	var ph_sigs := []
	var ph_eng := 0
	var ph_decisive := 0
	var ph_fouls := 0
	for _pr2 in 2:
		var mph := make_match("barca", "real", 7788)
		while mph.phase != Match.FULLTIME:
			if mph.phase == Match.HALFTIME:
				mph.start_second_half()
			mph.step()
		ph_sigs.append([mph.teams[0].score, mph.teams[1].score, int(mph.teams[0].stats["fouls"]), int(mph.teams[1].stats["fouls"]), mph.rng.state, decisive_duels(mph)])
		if _pr2 == 0:
			ph_eng = int(mph.dbg.get("phys_engage", 0))
			ph_decisive = decisive_duels(mph)
			ph_fouls = int(mph.teams[0].stats["fouls"]) + int(mph.teams[1].stats["fouls"])
		mph.dispose()
	expect(ph_sigs[0] == ph_sigs[1] and ph_eng > 0 and ph_fouls <= 45,
		"PHYSICAL_DUEL 90 phút tất định, phát sinh tự nhiên (%d pha, %d phân định, %d tổng lỗi)" % [ph_eng, ph_decisive, ph_fouls])
	duel_wins += ph_decisive
	expect(duel_wins > 0, "PHYSICAL_DUEL có pha thắng tì đè tự nhiên (%d lần trong 4 trận)" % duel_wins)

	print("SIM RULES CHECK: ", failures, " lỗi")
	quit(1 if failures > 0 else 0)
