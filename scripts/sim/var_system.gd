class_name VarSystem

## Hệ thống kiểm tra VAR (việt vị, phạt đền mép vòng cấm, thẻ đỏ trực tiếp) — tách từ Match.

## Khoảng cách có dấu tới mép vòng cấm 16m50 đội t phòng ngự (dương = bên trong, âm = bên ngoài).
static func box_edge_signed_dist(m: Match, def_team: int, p: Vector2) -> float:
	var q := m.tf(def_team, p)
	var dx := Cfg.BOX_D - q.x
	var dy := Cfg.BOX_HALF - absf(q.y)
	if dx >= 0.0 and dy >= 0.0:
		return minf(dx, dy)
	return -Vector2(maxf(0.0, -dx), maxf(0.0, -dy)).length()

static func start_review(m: Match, kind: String, payload: Dictionary) -> void:
	m.var_count += 1
	var dur := m.rng.randf_range(2.2, 2.8)
	var check_t := dur * 0.62
	var header := "VAR CHECK"
	var vtxt := ""
	var vsub := ""
	var vred := false
	var line_wx := 0.0
	var att_wx := 0.0
	var pass_pos := Vector2.ZERO
	var def_pos := Vector2.ZERO
	var att_pos := Vector2.ZERO
	var dot_pos := Vector2.ZERO
	var box_wx := 0.0
	var def_team := -1
	var rv_team := -1
	var focus_pos := m.ball.pos
	if kind == "offside":
		var vo: Dictionary = payload["vo"]
		var is_off := bool(vo.get("is_offside", false))
		var att_p: MPlayer = vo.get("att")
		var diff := float(vo.get("diff", 0.0))
		header = "VAR CHECK · OFFSIDE"
		vred = is_off
		vtxt = "NO GOAL · OFFSIDE" if is_off else "GOAL STANDS · ONSIDE"
		vsub = I18n.tf("%s lệch +%.2f m", "%s offside +%.2f m", [att_p.short if att_p else "?", absf(diff)]) if is_off else I18n.tf("%s hợp lệ (%.2f m)", "%s onside (%.2f m)", [att_p.short if att_p else "?", diff])
		line_wx = float(vo.get("line_wx", m.ball.pos.x))
		att_wx = float(vo.get("att_wx", m.ball.pos.x))
		pass_pos = vo.get("pass_pos", m.ball.pos)
		def_pos = vo.get("def_pos", m.ball.pos)
		att_pos = vo.get("att_pos", m.ball.pos)
		dot_pos = pass_pos
		rv_team = int(payload.get("team", -1))
		focus_pos = att_pos
	elif kind == "penalty":
		var actual_pen := bool(payload.get("actual_pen", false))
		var o: MPlayer = payload.get("o")
		header = "VAR CHECK · PENALTY"
		vred = actual_pen
		vtxt = "PENALTY CONFIRMED!" if actual_pen else "FREE KICK · OUTSIDE"
		vsub = I18n.tf("Lỗi của %s trong vòng 16m50", "Foul by %s inside the box", [o.short if o else "?"]) if actual_pen else I18n.t("Lỗi ngoài vòng cấm", "Foul outside the box")
		dot_pos = payload.get("dot_pos", m.ball.pos)
		box_wx = float(payload.get("box_wx", 0.0))
		def_team = int(payload.get("def_team", -1))
		rv_team = int(payload.get("att_team", -1))
		focus_pos = dot_pos
	elif kind == "red_card":
		var up := bool(payload.get("upgrade_red", false))
		var had_new_y := bool(payload.get("had_new_yellow", false))
		var o2: MPlayer = payload.get("o")
		var no_yc := (not had_new_y) and (o2 == null or o2.yellow == 0)
		header = "VAR CHECK · RED CARD"
		vred = up
		vtxt = "DIRECT RED CARD!" if up else ("NO RED CARD" if no_yc else "YELLOW STANDS")
		vsub = I18n.tf("%s bị truất quyền thi đấu", "%s sent off", [o2.short if o2 else "?"]) if up else (I18n.tf("Không rút thẻ đỏ (%s)", "No red card (%s)", [o2.short if o2 else "?"]) if no_yc else I18n.tf("Giữ nguyên thẻ vàng (%s)", "Yellow card stands (%s)", [o2.short if o2 else "?"]))
		dot_pos = payload.get("dot_pos", m.ball.pos)
		rv_team = o2.team if o2 != null else -1
		focus_pos = dot_pos
	m.var_review = {
		"kind": kind,
		"stage": "checking",
		"age": 0.0,
		"dur": dur,
		"check_t": check_t,
		"header": header,
		"verdict_text": vtxt,
		"verdict_sub": vsub,
		"verdict_red": vred,
		"line_wx": line_wx,
		"att_wx": att_wx,
		"pass_pos": pass_pos,
		"def_pos": def_pos,
		"att_pos": att_pos,
		"dot_pos": dot_pos,
		"box_wx": box_wx,
		"def_team": def_team,
		"team": rv_team,
		"pos": focus_pos,
		"payload": payload
	}
	if not m.restart.is_empty():
		m.restart["timer"] = maxf(float(m.restart.get("timer", 0.0)), dur + 0.35)
	m._ev("info", rv_team, I18n.tf("📺 %s — trọng tài đang xem lại tình huống...", "📺 %s — referee reviewing the incident...", [header]))
	m.dbgc("var_check")
	m.dbgc("var_" + kind)

static func step_review(m: Match, dt: float) -> void:
	m.ball.pos += m.ball.vel * dt
	m.ball.vel *= maxf(0.0, 1.0 - 4.0 * dt)
	for p: MPlayer in m.on:
		p.vel *= maxf(0.0, 1.0 - 5.0 * dt)
		p.pos += p.vel * dt
	m.var_review["age"] = float(m.var_review["age"]) + dt
	if String(m.var_review["stage"]) == "checking" and float(m.var_review["age"]) >= float(m.var_review["check_t"]):
		m.var_review["stage"] = "verdict"
		resolve_verdict(m)
	if float(m.var_review["age"]) >= float(m.var_review["dur"]):
		m.var_review = {}

static func resolve_verdict(m: Match) -> void:
	var kind := String(m.var_review.get("kind", ""))
	var payload: Dictionary = m.var_review.get("payload", {})
	if kind == "offside":
		var vo: Dictionary = payload["vo"]
		var ctx: Dictionary = payload["ctx"]
		var t := int(payload.get("team", 0))
		var att: MPlayer = vo.get("att")
		var diff := float(vo.get("diff", 0.0))
		var is_off := bool(vo.get("is_offside", false))
		if is_off:
			(m.teams[t] as MTeam).stats["offsides"] += 1
			var off_pos: Vector2 = vo.get("offside_pos", m.ball.pos)
			m._ev("var", t, I18n.tf("📺 VAR · KHÔNG CÔNG NHẬN BÀN THẮNG! %s đã việt vị (lệch %.2f m).", "📺 VAR · NO GOAL! %s was offside (+%.2f m).", [att.short if att else "?", absf(diff)]), att)
			m._fx("banner", I18n.t("VAR: KHÔNG CÔNG NHẬN (VIỆT VỊ)", "VAR: NO GOAL (OFFSIDE)"), off_pos, t)
			m._set_restart("freekick", 1 - t, off_pos, Cfg.DEAD_FREEKICK, true, true)
			if not m.restart.is_empty():
				m.restart["timer"] = maxf(float(m.restart.get("timer", 0.0)), float(m.var_review.get("dur", 2.4)) - float(m.var_review.get("age", 0.0)) + 0.5)
			m.dbgc("var_offside_disallowed")
		else:
			m._commit_goal(t, ctx, true)
			m._ev("var", t, I18n.tf("📺 VAR · CÔNG NHẬN BÀN THẮNG! %s vẫn đứng trên vạch việt vị.", "📺 VAR · GOAL STANDS! %s was onside.", [att.short if att else "?"]), att)
			m.dbgc("var_offside_goal_ok")
	elif kind == "penalty":
		var actual_pen := bool(payload.get("actual_pen", false))
		var o: MPlayer = payload.get("o")
		var c: MPlayer = payload.get("c")
		var def_t := int(payload.get("def_team", 0))
		var att_t := int(payload.get("att_team", 1))
		var dot_pos: Vector2 = payload.get("dot_pos", m.ball.pos)
		if actual_pen:
			m._ev("var", att_t, I18n.tf("📺 VAR · XÁC NHẬN PHẠT ĐỀN! Điểm phạm lỗi của %s nằm trong vòng 16m50.", "📺 VAR · PENALTY CONFIRMED! %s fouled inside the box.", [o.short if o else "?"]), c)
			m._ev("penalty", att_t, I18n.tf("PHẠT ĐỀN cho %s!", "PENALTY for %s!", [(m.teams[att_t] as MTeam).name]), c)
			m._fx("banner", I18n.t("VAR: PHẠT ĐỀN!", "VAR: PENALTY!"), dot_pos, att_t)
			m._set_restart("penalty", att_t, m.wf(att_t, Cfg.L - Cfg.PEN_D, 0.0), Cfg.DEAD_FREEKICK + 0.8)
			if not m.restart.is_empty():
				m.restart["timer"] = maxf(float(m.restart.get("timer", 0.0)), float(m.var_review.get("dur", 2.4)) - float(m.var_review.get("age", 0.0)) + 0.8)
			m.dbgc("var_pen_yes")
		else:
			m._ev("var", def_t, I18n.tf("📺 VAR · KHÔNG CÓ PHẠT ĐỀN! Lỗi của %s xảy ra ngoài vạch 16m50 — đá phạt trực tiếp.", "📺 VAR · NO PENALTY! %s fouled outside the box — free kick awarded.", [o.short if o else "?"]), o)
			m._fx("banner", I18n.t("VAR: ĐÁ PHẠT NGOÀI VÒNG CẤM", "VAR: FREE KICK OUTSIDE"), dot_pos, att_t)
			m._foul_restart(att_t, dot_pos)
			if not m.restart.is_empty():
				m.restart["timer"] = maxf(float(m.restart.get("timer", 0.0)), float(m.var_review.get("dur", 2.4)) - float(m.var_review.get("age", 0.0)) + 0.8)
			m.dbgc("var_pen_no")
	elif kind == "red_card":
		var upgrade_red := bool(payload.get("upgrade_red", false))
		var had_new_yellow := bool(payload.get("had_new_yellow", false))
		var o2: MPlayer = payload.get("o")
		if o2 != null and upgrade_red:
			if had_new_yellow:
				o2.yellow = maxi(0, o2.yellow - 1)
				var o2T := m.teams[o2.team] as MTeam
				o2T.stats["yc"] = maxi(0, int(o2T.stats["yc"]) - 1)
			m._send_off(o2)
			m._ev("var", o2.team, I18n.tf("📺 VAR · THẺ ĐỎ TRỰC TIẾP! %s bị truất quyền thi đấu sau pha xoạc nguy hiểm từ phía sau.", "📺 VAR · DIRECT RED CARD! %s is sent off for a reckless challenge from behind.", [o2.short]), o2)
			m.dbgc("var_red_yes")
		elif o2 != null:
			if not had_new_yellow and o2.yellow == 0:
				m._ev("var", o2.team, I18n.tf("📺 VAR · KHÔNG CÓ THẺ ĐỎ cho %s.", "📺 VAR · NO RED CARD for %s.", [o2.short]), o2)
			else:
				m._ev("var", o2.team, I18n.tf("📺 VAR · GIỮ NGUYÊN THẺ VÀNG cho %s.", "📺 VAR · YELLOW CARD STANDS for %s.", [o2.short]), o2)
			m.dbgc("var_red_no")
