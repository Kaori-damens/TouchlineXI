class_name Duels

## Hệ thống tranh chấp, xoạc bóng, phạm lỗi, lợi thế và thẻ phạt — tách từ Match.

## Mức độ kiềm chế của cầu thủ đã nhận 1 thẻ vàng (0.0 = chưa thẻ / tắt; 0.35..1.0 = càng thông minh ít máu lửa càng giữ chân).
static func yellow_caution(p: MPlayer) -> float:
	if not Cfg.YELLOW_CAUTION or p == null or p.yellow <= 0 or p.is_gk:
		return 0.0
	return clampf(0.68 + (p.e("daw") - 72.0) * 0.008 - (p.e("agg") - 72.0) * 0.011, 0.35, 1.0)

static func duels(m: Match, dt: float) -> void:
	var c := m.ball.owner
	if c == null or c.gk_hands:
		return
	var T: MTeam = m.teams[1 - c.team] as MTeam
	var press_k := float(T.tac["press"]) / 10.0
	for o: MPlayer in T.on_pitch():
		if o.tackle_cd > 0.0 or o.stun > 0.0 or o.sent_off:
			continue
		var r := Cfg.TACKLE_R + o.tv("slide")
		var dd := o.pos.distance_to(c.pos)
		var yc := yellow_caution(o)
		# Xoạc bóng: người cầm bóng đã vượt qua / lao vào vùng nguy hiểm, cách 1.4 – SLIDE_R m
		if Cfg.SLIDE_REAL and not o.is_gk and dd > Cfg.TACKLE_R * 0.8 and dd < Cfg.SLIDE_R + o.tv("slide") * 1.5 + (Cfg.SP_RAZOR_R if Cfg.SPECIALS and o.tv("sp_razor") > 0.0 else 0.0) and slide_ok(m, o, c):
			if m.rng.randf() < Cfg.SLIDE_RATE * slide_skill(o) * (1.6 if Cfg.SPECIALS and o.tv("sp_razor") > 0.0 else 1.0) * (1.0 - yc * 0.72) * dt:
				slide(m, o, c)
				if m.ball.owner != c:
					return
				continue
		if dd > r:
			continue
		if o.is_gk:
			if m.in_box(o.team, o.pos) and dd < 1.4:
				gk_smother(m, o, c)
				return
			continue
		# Phạm lỗi chiến thuật: kéo người dừng phản công / người vừa vượt qua mình
		if Cfg.TACTICAL_FOUL and o.yellow == 0 and dd < 1.8 and cynical_ok(m, o, c):
			if m.rng.randf() < (0.7 + (o.e("agg") - 70.0) * 0.01) * dt:
				foul(m, o, c, true)
				return
		elif Cfg.TACTICAL_FOUL and Cfg.YELLOW_CAUTION and o.yellow == 1 and dd < 1.8 and m.minute() >= 80 and (m.teams[o.team] as MTeam).score - (m.teams[c.team] as MTeam).score == 1 and m.tf(o.team, c.pos).x < 42.0 and o.e("agg") >= 80.0 and cynical_ok(m, o, c):
			if m.rng.randf() < (0.18 + (o.e("agg") - 80.0) * 0.01) * dt:
				m.dbgc("yellow_desperate_foul")
				foul(m, o, c, true)
				return
		var engaged := o.mode == MPlayer.PRESS
		var rate := Cfg.TACKLE_RATE * (0.45 + press_k * 0.5 + (0.6 if engaged else 0.0) + o.ps_val("press") * 0.3) * (0.7 + o.e("agg") * 0.004)
		# Hậu vệ chắn ngay trước mặt người dắt bóng → tranh chấp nhiều hơn
		if c.face.dot((o.pos - c.pos).normalized()) > 0.4 and dd < 1.4:
			rate *= 1.6
		if m.in_box(o.team, c.pos):
			rate *= 1.3
		if dd > Cfg.TACKLE_R:
			rate *= 0.5
		if yc > 0.0:
			rate *= (1.0 - yc * 0.28)
		if m.rng.randf() < rate * dt:
			tackle(m, o, c, dd > Cfg.TACKLE_R)
			if m.ball.owner != c:
				return

## Độ giỏi xoạc 0.15 … 1.6: Ball Winning + kỹ năng Sliding Tackle.
static func slide_skill(o: MPlayer) -> float:
	return clampf((o.e("bwi") - 65.0) / 25.0, 0.15, 1.0) + o.tv("slide")

## Có nên xoạc: người cầm bóng chạy (> 3.5 m/s) đã ngang / vượt qua o, hoặc đang ở vùng nguy hiểm (< 35 m từ khung thành o).
## Tiền đạo chỉ xoạc khi có kỹ năng; trong vòng cấm chỉ người xoạc giỏi mới dám.
static func slide_ok(m: Match, o: MPlayer, c: MPlayer) -> bool:
	if c.vel.length() < 3.5 or c.gk_hands or o.ground_t > 0.0:
		return false
	if String(Tac.ROLE_GROUP.get(o.role, "MF")) == "FW" and o.tv("slide") <= 0.0:
		return false
	var cf := m.tf(o.team, c.pos).x
	if m.in_box(o.team, c.pos) and slide_skill(o) < 0.8:
		return false
	var yc := yellow_caution(o)
	if yc > 0.0:
		var behind_s := c.vel.normalized().dot((o.pos - c.pos).normalized()) < -0.3
		if behind_s and (cf >= 20.0 or yc >= 0.55):
			return false
		if m.in_box(o.team, c.pos) and yc >= 0.55 and slide_skill(o) < 1.15:
			return false
	return m.tf(o.team, o.pos).x > cf - 0.5 or cf < 35.0

## Xoạc bóng: trúng → bóng bật ra theo hướng xoạc (nằm 0.8 s); lỗi (xoạc sau lưng / người xoạc kém dễ lỗi, dễ thẻ); hụt → nằm sân lâu.
static func slide(m: Match, o: MPlayer, c: MPlayer) -> void:
	o.tackle_cd = 1.5
	o.st["tkl"] += 1
	c.st["drb"] += 1
	var sk := slide_skill(o)
	var dirv := (c.pos + c.vel * 0.2 - o.pos).normalized()
	o.ground_dir = dirv
	o.ground_kind = "slide"
	o.vel = dirv * maxf(o.vel.length(), 6.0)
	var att := c.e("dri") * 0.35 + c.e("bal") * 0.25 + c.e("tpo") * 0.2 + c.e("acc") * 0.2
	var df := o.e("bwi") * 0.55 + o.e("daw") * 0.2 + o.e("acc") * 0.1 + o.e("agg") * 0.15
	var behind := c.vel.normalized().dot((o.pos - c.pos).normalized()) < -0.3
	var pw := clampf(0.32 + (df - att) * 0.012 + sk * 0.14 - (0.1 if behind else 0.0), 0.1, 0.85)
	# Người xoạc giỏi canh bóng chuẩn → ít lỗi hẳn (cả khi xoạc từ sau lưng); người xoạc kém / xoạc sau lưng dễ phạm lỗi
	var clean := 1.0 - 0.6 * minf(sk, 1.2)
	var pf := clampf(0.14 * clean + (0.09 * clean if behind else 0.0) + (o.e("agg") - 60.0) * 0.001 + c.tv("gamesman"), 0.015, 0.45)
	if m.in_box(o.team, c.pos):
		pf *= 0.7
	var razor := Cfg.SPECIALS and o.tv("sp_razor") > 0.0
	if razor:
		pw = minf(0.92, pw + 0.18)
		pf *= 0.5
	if Cfg.SPECIALS and c.tv("sp_glide") > 0.0:
		pw = maxf(0.08, pw - 0.12)
	var yc := yellow_caution(o)
	if yc > 0.0:
		pw = maxf(0.08, pw - yc * 0.04)
		pf *= (1.0 - yc * 0.28)
	m.dbgc("slide")
	var tier := "giỏi" if sk >= 0.9 else "thường"
	m.dbgc("slidet_n_" + tier)
	var r := m.rng.randf()
	if r < pf:
		o.ground_t = 1.1
		m.dbgc("slide_foul")
		m.dbgc("slidet_foul_" + tier)
		foul(m, o, c, false, behind)
		return
	if r < pf + pw:
		o.ground_t = 0.8
		o.st["tkl_ok"] += 1
		(m.teams[o.team] as MTeam).stats["tkl"] += 1
		m.dbgc("slide_ok")
		m.dbgc("slidet_ok_" + tier)
		if razor:
			m.special(o, "razorTackle", "RAZOR TACKLE!", null, 25.0)
		else:
			m._fx("text", I18n.fx("sliding_tackle"), o.pos, o.team)
		m.ball.owner = null
		m.ball.last_touch = o
		m.ball.kicker = o
		m.ball.kind = "loose"
		m.ball.vel = dirv.rotated(m.rng.randf_range(-0.7, 0.7)) * m.rng.randf_range(5.0, 10.0)
		# Người xoạc giỏi: xoạc gọn, bóng tới chân đồng đội → phản công (Maldini / Nesta)
		if Cfg.SLIDE_KEEP and sk >= 0.9 and m.rng.randf() < 0.45:
			var mate := slide_mate(m, o, c.pos)
			if mate != null:
				var dv := mate.pos + mate.vel * 0.4 - c.pos
				m.ball.vel = dv.normalized() * clampf(dv.length() * 0.9 + 4.0, 7.0, 15.0)
				m.dbgc("slide_keep")
				if not razor and Flair.defensive_signature(m, o, "slide_keep", I18n.tf("xoạc chuẩn mở phản công tới %s", "clean slide launching counter to %s", [mate.short]), I18n.tf("tới chân %.0fm", "%.0fm pass", [o.pos.distance_to(mate.pos)]), false):
					m.ball.flair_tag = "slide_keep"
					m.ball.flair_until = m.time + 1.4
					m.ball.flair_sig = true
					m._trait_fx(o, "slidingTackle", o.tv("slide") > 0.0)
		m.ball.pos = c.pos
		m.ball.path_dirty = true
		c.kick_cd = 0.5
		o.kick_cd = 0.6
		appeal(m, c)
		return
	# Xoạc hụt: nằm sân lâu, mất vị trí
	o.ground_t = 1.7 - sk * 0.4
	c.st["drb_ok"] += 1
	(m.teams[c.team] as MTeam).stats["drb_ok"] += 1
	c.beat_t = m.time
	Specials.on_dribble_win(m, c, o)
	c.vel += c.face * 1.0
	m.dbgc("slide_miss")
	m._fx("text", I18n.fx("missed_slide"), o.pos, o.team)

## TM đội t đã rời khung thành (> 7 m) — khung thành trống.
static func goal_open(m: Match, t: int) -> bool:
	var g: MPlayer = (m.teams[t] as MTeam).gk()
	return g == null or g.pos.distance_to(m.own_goal(t)) > 7.0

## Xoạc người cản cú sút vào khung thành trống: trúng → bóng bật sang 2 bên, nằm 1 s; hụt → nằm 1.4 s.
static func slide_block(m: Match, q: MPlayer) -> bool:
	var sk := slide_skill(q)
	q.ground_kind = "slide"
	q.ground_dir = (m.ball.pos - q.pos).normalized()
	q.vel = q.ground_dir * 6.0
	m.dbgc("slide_block_try")
	if m.rng.randf() < clampf(0.38 + sk * 0.3 + q.tv("block"), 0.2, 0.85):
		q.ground_t = 1.0
		m.dbgc("slide_block")
		q.st["blk"] += 1
		var gl := m.tf(q.team, m.ball.pos).x < 5.0
		m._fx("text", I18n.fx("goal_line_clear" if gl else "last_ditch_slide"), q.pos, q.team)
		m._ev("block", q.team, I18n.tf("%s xoạc người phá bóng trên vạch vôi!" if gl else "%s xoạc người chặn cú sút vào khung thành trống!", "%s clears it off the goal line!" if gl else "%s slides in to block into an empty net!", [q.short]), q)
		if gl:
			Flair.defensive_signature(m, q, "goal_line_clear", I18n.t("cản phá ngay trên vạch vôi", "goal-line block"), I18n.tf("%.1fm từ vạch", "%.1fm off line", [m.tf(q.team, m.ball.pos).x]), true)
		var spd := m.ball.vel.length()
		var v0 := m.ball.vel.normalized() if spd > 0.1 else Vector2.RIGHT
		m._deflect(q, 0.5)
		var side := 1.0 if m.rng.randf() < 0.5 else -1.0
		m.ball.vel = v0.rotated(side * m.rng.randf_range(0.9, 1.7)) * maxf(3.0, spd * 0.5)
		return true
	q.ground_t = 1.4
	q.kick_cd = 0.4
	m.dbgc("slide_block_miss")
	return false

## Đồng đội nhận bóng sau cú xoạc chuẩn: gần nhất trong 18 m quanh điểm xoạc, đối thủ gần nhất cách ≥ 3 m.
static func slide_mate(m: Match, o: MPlayer, at: Vector2) -> MPlayer:
	var best: MPlayer = null
	var bd := 18.0
	for q: MPlayer in (m.teams[o.team] as MTeam).on_pitch():
		if q == o or q.is_gk or q.ground_t > 0.0:
			continue
		var d := q.pos.distance_to(at)
		if d >= bd:
			continue
		var free := 99.0
		for r: MPlayer in (m.teams[1 - o.team] as MTeam).on_pitch():
			free = minf(free, r.pos.distance_to(q.pos))
		if free >= 3.0:
			bd = d
			best = q
	return best

## Ăn vạ: cầu thủ tuyến trên vừa bị cướp bóng nằm sân đòi phạt (không lùi về phòng ngự); Gamesmanship hay ăn vạ hơn, đôi khi thẻ vàng.
static func appeal(m: Match, c: MPlayer) -> void:
	if not Cfg.APPEAL or c.ground_t > 0.0 or c.sent_off:
		return
	if not (Brain.FWD_ROLES.has(c.role) or ["AMF", "LMF", "RMF"].has(c.role)):
		return
	var appeal_p := 0.12 + c.tv("gamesman") * 2.0
	if Cfg.YELLOW_CAUTION and c.yellow >= 1:
		appeal_p *= clampf(0.28 + maxf(0.0, c.e("agg") - 80.0) * 0.008, 0.20, 0.45)
	if m.rng.randf() >= appeal_p:
		return
	c.ground_t = m.rng.randf_range(1.6, 2.8)
	c.ground_kind = "appeal"
	c.ground_dir = c.face
	c.vel *= 0.3
	m.dbgc("appeal")
	m._fx("text", I18n.fx("appeal_foul"), c.pos, c.team)
	m._ev("info", c.team, I18n.tf("%s nằm sân ăn vạ đòi phạt — không lùi về phòng ngự", "%s dives appealing for a foul and fails to track back", [c.short]), c)
	if m.rng.randf() < 0.06:
		c.yellow += 1
		(m.teams[c.team] as MTeam).stats["yc"] += 1
		m._ev("foul", c.team, I18n.tf("%s bị thẻ vàng vì ăn vạ 🟨", "%s booked for simulation 🟨", [c.short]), c)
		if c.yellow >= 2:
			send_off(m, c)

static func tackle(m: Match, o: MPlayer, c: MPlayer, is_slide: bool) -> void:
	o.tackle_cd = 1.0
	o.st["tkl"] += 1
	c.st["drb"] += 1
	var att := c.e("dri") * 0.35 + c.e("bal") * 0.25 + c.e("tpo") * 0.25 + c.e("phy") * 0.15
	var df := o.e("bwi") * 0.45 + o.e("daw") * 0.25 + o.e("phy") * 0.15 + o.e("agg") * 0.15
	var to_o := (o.pos - c.pos).normalized()
	var fdot := c.face.dot(to_o)
	var behind := fdot < -0.3
	# Ngữ cảnh pha rê: xoay người thoát (bị áp từ sau/cạnh) · lao vào hậu vệ · đối mặt sát chậm
	var ctx := "turn" if fdot < 0.3 else ("run" if c.vel.length() > 4.5 else "close")
	var dtr := m._dribble_traits(c, ctx)
	var bonus := 0.0
	for tid in dtr:
		bonus += float((Traits.DEFS[tid]["hooks"] as Dictionary).get("takeon", 0.0))
	bonus = minf(0.1, bonus)
	if ctx == "turn":
		bonus += c.tv("shield")
	var pw := Cfg.TACKLE_BASE + (df - att) * 0.012 - bonus
	if behind:
		pw -= 0.08
	if is_slide:
		pw += 0.05
	var plk := Linkup.find_family(m.teams[o.team] as MTeam, "press2")
	var plk_mate: MPlayer = null
	if not plk.is_empty() and (o == plk["cp"] or o == plk["km"]):
		var cand_m: MPlayer = plk["km"] if o == plk["cp"] else plk["cp"]
		if cand_m.on and cand_m.pos.distance_to(c.pos) < 5.0:
			plk_mate = cand_m
			pw += 0.05
	# Vừa qua 1 người: mất thăng bằng → người thứ 2 dễ đoạt (trừ cầu thủ rê bóng đỉnh cao)
	var pidm := PlayerID.tackle_mod(m, o, c, ctx)
	var spm := Specials.dribble_mod(m, o, c)
	var chain := m.time - c.beat_t < 1.4
	if chain:
		var elite := clampf(((c.e("dri") + c.e("bal") + c.e("acc")) / 3.0 - 84.0) / 8.0, 0.0, 1.0)
		pw += 0.22 * (1.0 - elite) * float(pidm["chain_mult"]) * float(spm["chain_mult"])
	var yc := yellow_caution(o)
	if yc > 0.0:
		pw -= yc * 0.06
	pw += float(pidm["pw_delta"]) + float(spm["pw_delta"])
	if Cfg.PHYSICAL_DUEL and c.jostle_with == o:
		pw -= c.arm_strength * 0.11
		pw += c.jostle_unbal * 0.12
	pw = clampf(pw, 0.08, 0.88)
	var pf := Cfg.FOUL_BASE + (o.e("agg") - 60.0) * 0.0012 - (o.e("daw") - 70.0) * 0.001 + c.tv("gamesman")
	if behind:
		pf += 0.1
	if is_slide:
		pf += 0.05
	if (m.teams[o.team] as MTeam).has_adv("tight_marking"):
		pf += 0.03 * (1.0 - yc * 0.6) if yc > 0.0 else 0.03
	pf = clampf(pf, 0.02, 0.4)
	if yc > 0.0:
		pf *= (1.0 - yc * 0.42)
		m.dbgc("yellow_cautious_tackle")
	# Trong vòng cấm hậu vệ vào bóng rất thận trọng
	if m.in_box(o.team, c.pos):
		pf *= 0.15
	var r := m.rng.randf()
	if r < pf:
		foul(m, o, c)
		return
	if r < pf + pw:
		o.st["tkl_ok"] += 1
		var oT := m.teams[o.team] as MTeam
		oT.stats["tkl"] += 1
		if oT.gegen_active(m.time) or o.mode == MPlayer.PRESS:
			oT.stats["press_win"] += 1
		if plk_mate != null:
			Linkup.on_trigger(m, o, plk_mate, plk)
		appeal(m, c)
		Specials.on_tackle_win(m, o, c)
		if m.rng.randf() < 0.55 and not is_slide:
			m.ball.owner = null
			m._take_possession(o)
		else:
			m.ball.owner = null
			m.ball.last_touch = o
			m.ball.kicker = o
			m.ball.kind = "loose"
			var dirv := (c.pos - o.pos).normalized().rotated(m.rng.randf_range(-1.0, 1.0))
			m.ball.vel = dirv * m.rng.randf_range(3.0, 7.0)
			m.ball.pos = c.pos
			m.ball.path_dirty = true
			c.kick_cd = 0.4
			o.kick_cd = 0.15
	else:
		# Qua người thành công
		c.st["drb_ok"] += 1
		(m.teams[c.team] as MTeam).stats["drb_ok"] += 1
		o.stun = maxf(o.stun, float(pidm["beat_stun"]))
		c.vel += c.face * 1.2
		var pressed := pressed_by(m, c, o)
		if chain:
			m._fx("text", I18n.fx("beat_2"), c.pos, c.team)
		elif pressed:
			m._fx("text", I18n.fx("press_beaten"), c.pos, c.team)
		if pressed:
			press_escape(m, c, "drb")
		c.beat_t = m.time
		Specials.on_dribble_win(m, c, o)
		Flair.after_takeon(m, c, o, ctx, dtr)
		# Huy hiệu: chỉ trait đúng ngữ cảnh pha rê, tối đa 1 lần / 5 s mỗi cầu thủ, 1 lần / 2 s toàn sân
		if not dtr.is_empty() and m.time - c.fx_t > 5.0 and m.time - m._drb_fx_t > 2.0:
			c.fx_t = m.time
			m._drb_fx_t = m.time
			m._trait_fx(c, String(dtr[m.rng.randi() % dtr.size()]), true)

## Người cầm bóng đang bị pressing rát: người tranh bóng / ≥ 1 đối thủ gần đang ở chế độ áp sát (hoặc gegenpress), và
## ≥ 2 đối thủ trong 4.5 m hoặc độ ép ≥ 0.6.
static func pressed_by(m: Match, c: MPlayer, o: MPlayer = null) -> bool:
	var D: MTeam = m.teams[1 - c.team] as MTeam
	var near := 0
	var hunting := D.gegen_active(m.time) or (o != null and o.mode == MPlayer.PRESS)
	for q: MPlayer in D.on_pitch():
		var dd := q.pos.distance_to(c.pos)
		if dd < 4.5:
			near += 1
			if q.mode == MPlayer.PRESS:
				hunting = true
	return hunting and (near >= 2 or m.pressure(c) >= 0.6)

static func press_escape(m: Match, p: MPlayer, kind: String) -> void:
	m.esc_log.append([m.time, p.team, kind, p])
	if Cfg.PRESS_GAP:
		# Người áp sát quanh đó bị bỏ lại: mất nhịp xoay người (nhanh nhẹn xoay nhanh hơn), không áp sát lại ngay
		var D: MTeam = m.teams[1 - p.team] as MTeam
		var beaten := 0
		for q: MPlayer in D.on_pitch():
			if q.mode == MPlayer.PRESS and q.pos.distance_to(p.pos) < 7.0:
				q.wait = maxf(q.wait, clampf(0.75 - (q.e("acc") + q.e("bal") - 150.0) * 0.006, 0.35, 0.8))
				q.press_ban = m.time + 1.5
				beaten += 1
		# Đội vừa thoát: phản công nhanh khi bỏ lại cả cụm ép (≥ 2 người) hoặc phía trước còn ≤ 5 người cản
		# (đội ép đã dâng nhiều người lên, sau lưng trống)
		var T: MTeam = m.teams[p.team] as MTeam
		var ahead := 0
		var pf := m.tf(p.team, p.pos).x
		for q: MPlayer in D.on_pitch():
			if not q.is_gk and m.tf(p.team, q.pos).x > pf:
				ahead += 1
		if not T.counter_active(m.time) and pf < 75.0 and (beaten >= 2 or ahead <= 5):
			T.counter_until = m.time + 4.0
			T.counter_kind = "quick"
			T.stats["counters"] += 1
			m.dbgc("press_gap_counter")
	p.st["press_esc"] = int(p.st.get("press_esc", 0)) + 1
	var pT := m.teams[p.team] as MTeam
	pT.stats["press_esc"] = int(pT.stats.get("press_esc", 0)) + 1
	m.dbgc("press_esc_" + kind)

static func gk_smother(m: Match, gk: MPlayer, c: MPlayer) -> void:
	gk.tackle_cd = 1.2
	var pw := 0.35 + (gk.e("gre") - c.e("dri")) * 0.01
	if m.rng.randf() < pw:
		m.ball.owner = null
		m._take_possession(gk)
		gk.gk_hands = true
		gk.decide_cd = 1.4
		Brain.roll_buildup(m, m.teams[gk.team] as MTeam)
		m._ev("save", gk.team, I18n.tf("%s lao ra ôm gọn bóng trong chân %s!", "%s rushes out to smother the ball at %s's feet!", [gk.short, c.short]), gk)

## Phạm lỗi chiến thuật được không: ngoài vòng cấm nhà, khu giữa sân (30–75 m từ khung thành người phạm lỗi), đối thủ đang phản công
## hoặc người cầm bóng đã vượt qua o (gần khung thành o hơn), phía sau còn ≤ 4 đồng đội (cầu thủ ngoài sân gần khung thành hơn bóng).
static func cynical_ok(m: Match, o: MPlayer, c: MPlayer) -> bool:
	var cf := m.tf(o.team, c.pos).x
	if cf < 30.0 or cf > 75.0 or m.in_box(o.team, c.pos):
		return false
	var beaten := m.tf(o.team, o.pos).x > cf + 0.5
	if not ((m.teams[c.team] as MTeam).counter_active(m.time) or beaten):
		return false
	var behind := 0
	for q: MPlayer in (m.teams[o.team] as MTeam).on_pitch():
		if q != o and not q.is_gk and m.tf(o.team, q.pos).x < cf:
			behind += 1
	return behind <= 4

static func foul(m: Match, o: MPlayer, c: MPlayer, cynical := false, reckless := false, no_adv := false) -> void:
	o.st["fouls"] += 1
	var oT := m.teams[o.team] as MTeam
	var cT := m.teams[c.team] as MTeam
	oT.stats["fouls"] += 1
	var pen := m.in_box(o.team, c.pos)
	var counter_stop: bool = cT.counter_active(m.time) or m.tf(c.team, c.pos).x > 70.0
	var py := 0.1 + (0.18 if counter_stop else 0.0) + (o.e("agg") - 60.0) * 0.002
	if reckless:
		py += 0.2   # xoạc từ sau lưng
	if cynical:
		py = 0.85
		m.dbgc("tac_foul")
		m._fx("text", I18n.fx("tactical_foul"), c.pos, o.team)
	var card := ""
	var got_yellow_now := false
	if m.rng.randf() < py:
		got_yellow_now = true
		o.yellow += 1
		oT.stats["yc"] += 1
		card = " 🟨"
		if o.yellow >= 2:
			card = I18n.t(" 🟥 (2 thẻ vàng)", " 🟥 (2nd yellow)")
	if c.tv("gamesman") > 0.0:
		m._trait_fx(c, "gamesmanship", true)
	if Cfg.ADVANTAGE and not no_adv and not pen and not cynical and o.yellow < 2 and advantage_ok(m, o, c):
		m._ev("foul", o.team, I18n.tf("%s phạm lỗi với %s%s — trọng tài cho hưởng lợi thế", "%s fouls %s%s — advantage played", [o.short, c.short, card]), o)
		m.adv = {"team": c.team, "pos": c.pos, "t": m.time}
		m._fx("text", I18n.fx("advantage"), c.pos, c.team)
		m.dbgc("loi_the")
		# Người bị phạm lỗi loạng choạng nhưng vẫn giữ bóng; người phạm lỗi mất nhịp
		c.vel *= 0.55
		o.stun = maxf(o.stun, 0.6)
		return
	m._ev("foul", o.team, I18n.tf("%s kéo người dừng pha phản công của %s%s" if cynical else "%s phạm lỗi với %s%s", "%s pulls back %s to stop the counter%s" if cynical else "%s fouls %s%s", [o.short, c.short, card]), o)
	m.ball.owner = null
	if o.yellow >= 2:
		send_off(m, o)
	if Cfg.VAR_CHECK and m.var_count < Cfg.VAR_MAX_PER_MATCH:
		var sdist := m.box_edge_signed_dist(o.team, c.pos)
		if absf(sdist) <= Cfg.VAR_PEN_MARGIN and m.tf(o.team, c.pos).x > 2.0:
			var pen_var_p := 0.55 if absf(sdist) <= 0.70 else 0.35
			if m.rng.randf() < pen_var_p:
				var foul_pos := c.pos
				if pen:
					m._set_restart("penalty", c.team, m.wf(c.team, Cfg.L - Cfg.PEN_D, 0.0), Cfg.DEAD_FREEKICK + 1.0)
				else:
					foul_restart(m, c.team, foul_pos)
				m._start_var_review("penalty", {
					"actual_pen": pen,
					"sdist": sdist,
					"dot_pos": foul_pos,
					"box_wx": m.wf(o.team, Cfg.BOX_D, Cfg.CY).x,
					"def_team": o.team,
					"att_team": c.team,
					"o": o,
					"c": c
				})
				return
	if pen:
		m._ev("penalty", c.team, I18n.tf("PHẠT ĐỀN cho %s!", "PENALTY for %s!", [cT.name]), c)
		m._fx("banner", I18n.fx("penalty_banner"), c.pos, c.team)
		m._set_restart("penalty", c.team, m.wf(c.team, Cfg.L - Cfg.PEN_D, 0.0), Cfg.DEAD_FREEKICK + 1.0)
	else:
		foul_restart(m, c.team, c.pos)
	if Cfg.VAR_CHECK and m.var_count < Cfg.VAR_MAX_PER_MATCH and reckless and not o.is_gk and not o.sent_off:
		var rc_p := clampf(0.18 + (o.e("agg") - 72.0) * 0.005 + (0.10 if counter_stop else 0.0), 0.12, 0.32)
		if m.rng.randf() < rc_p:
			var upgrade_red := m.rng.randf() < 0.48
			m._start_var_review("red_card", {
				"upgrade_red": upgrade_red,
				"had_new_yellow": got_yellow_now,
				"o": o,
				"c": c,
				"dot_pos": c.pos,
				"pen": pen
			})
			return

## Đá phạt: quả nguy hiểm (gần khung thành) dàn xếp + còi; phạt thường xa khung thành đặt bóng đá luôn.
static func foul_restart(m: Match, t: int, pos: Vector2) -> void:
	if Cfg.FK_FLOW and m.tf(t, pos).x < Cfg.FK_FLOW_X:
		m._set_restart("freekick", t, pos, Cfg.DEAD_FK_FLOW)
		m.restart["routine"] = true
	else:
		m._set_restart("freekick", t, pos, Cfg.DEAD_FREEKICK)

## Có cho hưởng lợi thế không: người bị phạm lỗi đứng vững giữ bóng (thăng bằng + tì đè + che bóng) VÀ pha bóng đáng giá hơn
## quả đá phạt — đang phản công, hoặc ở phần sân đối phương mà không bị vây (≤ 1 đối thủ khác trong 5 m). Gần vòng cấm
## (quả phạt nguy hiểm) chỉ cho lợi thế khi không còn ai áp sát.
static func advantage_ok(m: Match, o: MPlayer, c: MPlayer) -> bool:
	var keep := clampf(0.3 + (c.e("bal") - 70.0) * 0.012 + (c.e("phy") - 70.0) * 0.006 + c.tv("shield") * 2.0, 0.15, 0.75)
	if m.rng.randf() > keep:
		return false
	var f := m.tf(c.team, c.pos).x
	var near := 0
	for q: MPlayer in (m.teams[o.team] as MTeam).on_pitch():
		if q != o and q.pos.distance_to(c.pos) < 5.0:
			near += 1
	if (m.teams[c.team] as MTeam).counter_active(m.time):
		return near <= 1
	if f < 45.0:
		return false
	if f > 75.0:
		return near == 0
	return near <= 1

## Theo dõi lợi thế: đội được hưởng mất bóng trong ADV_WINDOW s → quay lại thổi phạt chỗ cũ; quá hạn → lợi thế đã thành.
static func check_advantage(m: Match) -> void:
	var t := int(m.adv["team"])
	var el := m.time - float(m.adv["t"])
	if m.ball.owner != null and m.ball.owner.team != t:
		var pos: Vector2 = m.adv["pos"]
		m.adv = {}
		if el < Cfg.ADV_WINDOW:
			m._fx("text", I18n.fx("back_fk"), pos, t)
			m.dbgc("loi_the_quay_lai")
			foul_restart(m, t, pos)
		return
	if el >= Cfg.ADV_WINDOW:
		m.dbgc("loi_the_thanh")
		m.adv = {}

static func send_off(m: Match, p: MPlayer) -> void:
	var T: MTeam = m.teams[p.team] as MTeam
	p.sent_off = true
	p.on = false
	T.stats["rc"] += 1
	if p.slot >= 0 and p.slot < T.xi.size():
		T.xi[p.slot] = null
	p.slot = -1
	p.pos = Vector2(Cfg.L * 0.5, -4.0)
	m._rebuild_on()
	m._fx("banner", I18n.fx("red_card_banner", [p.short]), p.pos, p.team)
	if m.ball.owner == p:
		m.ball.owner = null

## Hệ thống tì đè phòng ngự (shoulder-barge), dùng tay cản / che bóng khi rê (arm-fend / shield),
## và tranh chấp vai kề vai bóng 50-50. Chạy mỗi tick trong PLAY trước _move().
static func step_physical(m: Match, dt: float) -> void:
	for p: MPlayer in m.on:
		p.jostle_cd = maxf(0.0, p.jostle_cd - dt)
		p.jostle_unbal = maxf(0.0, p.jostle_unbal - dt * 1.4)
	if not Cfg.PHYSICAL_DUEL:
		for p: MPlayer in m.on:
			p.clear_jostle()
			p.jostle_unbal = 0.0
		return

	var active_a: MPlayer = null
	var active_b: MPlayer = null
	var c := m.ball.owner

	# A. Người cầm bóng vs hậu vệ áp sát gần nhất (tì đè + tay cản / che bóng)
	if c != null and not c.gk_hands and c.ground_t <= 0.0 and c.air_t <= 0.0 and c.jostle_cd <= 0.0:
		var best_o: MPlayer = null
		var best_d := Cfg.JOSTLE_R
		for cand: MPlayer in (m.teams[1 - c.team] as MTeam).on_pitch():
			if cand.is_gk or cand.sent_off or cand.ground_t > 0.0 or cand.stun > 0.0 or cand.jostle_cd > 0.0:
				continue
			var d_cand := cand.pos.distance_to(c.pos)
			if d_cand <= best_d:
				best_d = d_cand
				best_o = cand
		if best_o != null:
			var to_o := (best_o.pos - c.pos) / maxf(best_d, 0.01)
			var fdot := c.face.dot(to_o)
			if not (fdot > 0.58 and best_d > 1.45):
				active_a = c
				active_b = best_o
				var role_c := "shield" if fdot < -0.35 else "fend"
				c.jostle_role = role_c
				best_o.jostle_role = "barge"
				if c.jostle_with == best_o:
					c.jostle_t += dt
					best_o.jostle_t = c.jostle_t
				else:
					c.jostle_t = dt
					best_o.jostle_t = dt
					c.jostle_adv = 0.0
					best_o.jostle_adv = 0.0
					m.dbgc("phys_engage")
				c.jostle_with = best_o
				best_o.jostle_with = c

				var h_c := (float(c.d.get("h", 178)) - 178.0) * 0.25
				var h_o := (float(best_o.d.get("h", 178)) - 178.0) * 0.25
				var yc := yellow_caution(best_o)
				var def_pow := best_o.e("phy") * 0.44 + best_o.e("bal") * 0.16 + best_o.e("bwi") * 0.20 + best_o.e("agg") * 0.20 + h_o + (4.0 if best_o.mode == MPlayer.PRESS else 0.0) - yc * 7.0
				var att_pow := c.e("phy") * 0.36 + c.e("bal") * 0.30 + c.e("tpo") * 0.20 + c.e("dri") * 0.14 + h_c * 0.7 + c.tv("shield") * 65.0 + (4.5 if role_c == "shield" else 0.0)
				c.jostle_adv = clampf(c.jostle_adv + ((att_pow - def_pow) / 16.0) * dt * 1.65, -1.0, 1.0)
				best_o.jostle_adv = -c.jostle_adv

				c.arm_dir = to_o
				var prox := clampf(1.0 - (best_d - 0.85) / maxf(Cfg.JOSTLE_R - 0.85, 0.2), 0.15, 1.0)
				c.arm_strength = clampf(((att_pow - 52.0) / 42.0) * (0.65 + 0.35 * prox) + c.jostle_adv * 0.20, 0.22, 1.0)
				if fdot > 0.55:
					c.arm_strength *= 0.65

				var target_unbal := clampf(((def_pow - att_pow + 16.0) / 38.0) * prox, 0.0, 0.85)
				c.jostle_unbal = maxf(c.jostle_unbal, lerpf(c.jostle_unbal, target_unbal, minf(1.0, dt * 6.0)))

				var push_dir := (-to_o).normalized()
				var barge_force := clampf(0.45 + (-c.jostle_adv) * 0.75, 0.15, 1.25)
				c.vel += push_dir * barge_force * 2.2 * dt
				best_o.vel += to_o * c.arm_strength * 2.4 * dt

				c.stamina = maxf(1.0, c.stamina - (0.40 + (1.0 - c.arm_strength) * 0.35) * dt)
				best_o.stamina = maxf(1.0, best_o.stamina - (0.46 + c.arm_strength * 0.35) * dt)

				# Phân định thắng thua khi tì đè kéo dài đủ lâu và áp sát đủ gần
				if c.jostle_t >= Cfg.BARGE_WIN_T and best_d < 1.75:
					if c.jostle_adv < -0.14:
						var p_barge := clampf((0.85 + (-c.jostle_adv) * 1.45) * dt, 0.0, 0.55)
						if m.rng.randf() < p_barge:
							var pf_barge := clampf(0.06 + (best_o.e("agg") - 72.0) * 0.0025 + (0.14 if fdot < -0.5 else 0.0) - (best_o.e("daw") - 70.0) * 0.001, 0.015, 0.28) * (1.0 - yc * 0.45)
							if m.in_box(best_o.team, c.pos):
								pf_barge *= 0.15
							if m.rng.randf() < pf_barge:
								c.clear_jostle()
								best_o.clear_jostle()
								c.jostle_cd = 1.4
								best_o.jostle_cd = 1.4
								m.dbgc("phys_barge_foul")
								m._fx("text", I18n.fx("push_foul"), c.pos, best_o.team)
								foul(m, best_o, c)
								_clear_inactive_jostle(m, dt, null, null)
								return
							best_o.st["tkl"] += 1
							best_o.st["tkl_ok"] += 1
							(m.teams[best_o.team] as MTeam).stats["tkl"] += 1
							c.vel += (-to_o) * 2.4
							c.stun = maxf(c.stun, 0.32)
							c.kick_cd = 0.35
							m.ball.owner = null
							m._take_possession(best_o)
							c.clear_jostle()
							best_o.clear_jostle()
							c.jostle_cd = 1.4
							best_o.jostle_cd = 1.4
							m.dbgc("phys_barge_win")
							if m.time - m._phys_fx_t > 3.5:
								m._phys_fx_t = m.time
								m._fx("text", I18n.fx("shoulder_barge"), best_o.pos, best_o.team)
							_clear_inactive_jostle(m, dt, null, null)
							return
					elif c.jostle_adv > 0.16 and c.arm_strength >= 0.40:
						var p_fend := clampf((0.80 + c.jostle_adv * 1.40) * dt, 0.0, 0.55)
						if m.rng.randf() < p_fend:
							var pf_arm := clampf(0.025 + maxf(0.0, c.e("agg") - 72.0) * 0.0018 + (0.03 if c.stamina < 45.0 else 0.0) - maxf(0.0, c.e("bal") - 75.0) * 0.001, 0.005, 0.10)
							if m.rng.randf() < pf_arm:
								c.clear_jostle()
								best_o.clear_jostle()
								c.jostle_cd = 1.4
								best_o.jostle_cd = 1.4
								m.dbgc("phys_arm_foul")
								m._fx("text", I18n.fx("arm_foul"), c.pos, c.team)
								foul(m, c, best_o, false, false, true)
								_clear_inactive_jostle(m, dt, null, null)
								return
							c.st["drb"] += 1
							c.st["drb_ok"] += 1
							(m.teams[c.team] as MTeam).stats["drb_ok"] += 1
							best_o.vel += to_o * 2.6
							best_o.stun = maxf(best_o.stun, 0.34)
							best_o.tackle_cd = maxf(best_o.tackle_cd, 0.55)
							c.vel += c.face * 1.15
							c.jostle_unbal = 0.0
							c.clear_jostle()
							best_o.clear_jostle()
							c.jostle_cd = 1.3
							best_o.jostle_cd = 1.3
							m.dbgc("phys_fend_win")
							if m.time - m._phys_fx_t > 3.5:
								m._phys_fx_t = m.time
								m._fx("text", I18n.fx("arm_fend"), c.pos, c.team)
							_clear_inactive_jostle(m, dt, null, null)
							return

	# B. Tranh chấp vai kề vai bóng lỏng 50-50
	elif m.ball.owner == null and m.ball.z < 2.2:
		var best0: MPlayer = null
		var best1: MPlayer = null
		var best_pair := 1.35
		for p0: MPlayer in (m.teams[0] as MTeam).on_pitch():
			if p0.is_gk or p0.ground_t > 0.0 or p0.stun > 0.0 or (p0.mode != MPlayer.CHASE and p0.mode != MPlayer.RECEIVE):
				continue
			if p0.pos.distance_to(m.ball.pos) >= 6.0:
				continue
			for p1: MPlayer in (m.teams[1] as MTeam).on_pitch():
				if p1.is_gk or p1.ground_t > 0.0 or p1.stun > 0.0 or (p1.mode != MPlayer.CHASE and p1.mode != MPlayer.RECEIVE):
					continue
				if p1.pos.distance_to(m.ball.pos) >= 6.0:
					continue
				var pd := p0.pos.distance_to(p1.pos)
				if pd < best_pair:
					best_pair = pd
					best0 = p0
					best1 = p1
		if best0 != null and best1 != null:
			active_a = best0
			active_b = best1
			var was_pair := best0.jostle_with == best1 and best0.jostle_role == "clash"
			best0.jostle_with = best1
			best1.jostle_with = best0
			best0.jostle_role = "clash"
			best1.jostle_role = "clash"
			best0.jostle_t = best0.jostle_t + dt if was_pair else dt
			best1.jostle_t = best0.jostle_t
			if not was_pair:
				m.dbgc("phys_5050")
			var s0 := best0.e("phy") * 0.6 + best0.e("bal") * 0.4
			var s1 := best1.e("phy") * 0.6 + best1.e("bal") * 0.4
			var diff := clampf((s0 - s1) / 25.0, -1.0, 1.0)
			var n01 := (best1.pos - best0.pos) / maxf(best_pair, 0.01)
			if diff > 0.05:
				best1.vel += n01 * diff * dt * 2.0
			elif diff < -0.05:
				best0.vel += (-n01) * (-diff) * dt * 2.0

	_clear_inactive_jostle(m, dt, active_a, active_b)

static func _clear_inactive_jostle(m: Match, dt: float, active_a: MPlayer, active_b: MPlayer) -> void:
	for p: MPlayer in m.on:
		if p == active_a or p == active_b:
			continue
		var prev_str := p.arm_strength
		p.jostle_with = null
		p.jostle_role = ""
		p.jostle_t = 0.0
		p.jostle_adv = 0.0
		p.arm_strength = maxf(0.0, prev_str - dt * 3.0)
		if p.arm_strength <= 0.01:
			p.arm_strength = 0.0
			p.arm_dir = Vector2.ZERO
