class_name Manager
extends RefCounted

## HLV máy (đội AI) / trợ lý (đội người chơi nếu bật): thay người mệt + chỉnh chiến thuật theo diễn biến trận.
## Cfg.AI_ADAPT: HLV thích nghi (tâm thế theo tỉ số + phản ứng theo số liệu, đổi sơ đồ / thay người chiến thuật);
## tắt thì dùng bản cũ (_tactics: 3 luật 1 lần / trận + halftime).

static func think(m: Match, T: MTeam, minute: int) -> void:
	var O: MTeam = m.teams[1 - T.idx]
	var diff := T.score - O.score
	if T.auto_subs:
		_subs(m, T, minute, diff)
	if T.auto_tactics:
		if Cfg.AI_ADAPT:
			_adapt(m, T, minute, diff, false)
		else:
			_tactics(m, T, minute, diff)

## HLV thích nghi: tổng lượt thay (đã thay + chờ) tối đa theo mốc phút — giờ nghỉ / < 55' 1 · < 65' 2 · < 73' 3 · < 81' 4.
static func _sub_cap(minute: int) -> int:
	if not Cfg.AI_ADAPT or not Cfg.AI_SUBCAP:
		return Cfg.SUBS_MAX
	if minute < 55:
		return 1
	if minute < 65:
		return 2
	if minute < 73:
		return 3
	if minute < 81:
		return 4
	return Cfg.SUBS_MAX

static func _subs(m: Match, T: MTeam, minute: int, diff: int) -> void:
	if minute < 55 or minute % 3 != 0:
		return
	var left := mini(Cfg.SUBS_MAX, _sub_cap(minute)) - T.subs_used - T.pending.size()
	if left <= 0:
		return
	var thresh := 46.0 if minute < 70 else 56.0
	var tired: Array = []
	var y_subs := {}
	for p: MPlayer in T.on_pitch():
		if p.is_gk or (Cfg.BL_EGO and Cfg.BL_STAR_CHANGE and p == T.star_master):
			continue
		var pending_out := false
		for pr in T.pending:
			if pr[0] == p:
				pending_out = true
		if pending_out:
			continue
		var is_tired := p.stamina < thresh or (p.yellow >= 1 and minute > 70 and p.stamina < 65.0)
		var is_yrisk := false
		if Cfg.YELLOW_CAUTION and p.yellow >= 1 and minute >= 58 and not is_tired:
			var def_role := ["CB", "DMF", "LB", "RB", "LWB", "RWB"].has(p.role)
			var fouls := int(p.st.get("fouls", 0))
			is_yrisk = (def_role and (p.e("agg") >= 82.0 or fouls >= 2) and p.stamina < 78.0) or fouls >= 3 or (p.e("agg") >= 86.0 and p.stamina < 75.0)
		if is_tired or is_yrisk:
			tired.append(p)
			if is_yrisk:
				y_subs[p.id] = true
	tired.sort_custom(func(a: MPlayer, b: MPlayer) -> bool:
		var sa := a.stamina - (14.0 if y_subs.has(a.id) else 0.0)
		var sb := b.stamina - (14.0 if y_subs.has(b.id) else 0.0)
		return sa < sb
	)
	var done := 0
	for p: MPlayer in tired:
		if done >= 2 or left <= 0:
			break
		var want_att := diff < 0 and minute >= 65 or T.mentality >= 2
		var best: MPlayer = null
		var bv := -1.0
		var best_fit := 0.0
		for b: MPlayer in T.bench:
			if b.used or b.is_gk or (Cfg.BL_EGO and Cfg.BL_STAR_CHANGE and b.is_master):
				continue
			var taken := false
			for pr in T.pending:
				if pr[1] == b:
					taken = true
			if taken:
				continue
			var fit := Tac.fit(b.d, p.role)
			var v := float(b.ovr()) * pow(fit, 3.0)
			if want_att and Tac.ROLE_GROUP.get(String(b.d["pos"]), "MF") == "FW":
				v += 6.0
			if v > bv:
				bv = v
				best = b
				best_fit = fit
		if y_subs.has(p.id) and best_fit < 0.75:
			best = null
		if best != null and m.request_sub(T.idx, p, best):
			if y_subs.has(p.id):
				m._ev("tactic", T.idx, I18n.tf("📋 HLV %s chuẩn bị rút %s (đã 1 thẻ vàng) ra nghỉ sớm tránh thẻ đỏ", "📋 Coach %s prepares to sub %s off early (on a yellow) to avoid a red card", [T.short, p.short]), p)
				m.dbgc("yellow_sub")
			done += 1
			left -= 1

static func _tactics(m: Match, T: MTeam, minute: int, diff: int) -> void:
	var adv: Array = T.tac["adv"]
	# Đội đuối sức mà vẫn ép cao → hạ cường độ pressing, bỏ gegenpress (1 lần / trận)
	if Cfg.PRESS_COST and not T.ai_flags.has("tired_press") and (int(T.tac["press"]) >= 7 or adv.has("gegenpress")):
		var tot := 0.0
		var n := 0
		for p: MPlayer in T.on_pitch():
			if not p.is_gk:
				tot += p.stamina
				n += 1
		var avg := tot / maxf(1.0, float(n))
		if avg < Cfg.PRESS_TIRED_AVG:
			T.ai_flags["tired_press"] = true
			T.tac["press"] = maxi(4, int(T.tac["press"]) - 3)
			adv.erase("gegenpress")
			m._ev("tactic", T.idx, I18n.tf("📋 %s hạ cường độ pressing vì đội đuối sức (thể lực TB %d)", "📋 %s eases pressing due to fatigue (avg stamina %d)", [T.short, int(avg)]))
	if minute >= 66 and diff < 0 and not T.ai_flags.has("chase"):
		T.ai_flags["chase"] = true
		T.tac["line"] = mini(10, int(T.tac["line"]) + 2)
		T.tac["press"] = mini(10, int(T.tac["press"]) + 2)
		if adv.has("deep_line"):
			adv.erase("deep_line")
		_add_adv(T, "attacking_fullbacks")
		m._ev("tactic", T.idx, I18n.tf("📋 %s dồn đội hình lên tấn công (dâng hàng thủ, tăng pressing, hậu vệ biên dâng cao)", "📋 %s pushes up to chase the game (higher line, higher press, attacking full-backs)", [T.short]))
	elif minute >= 76 and diff > 0 and not T.ai_flags.has("park"):
		T.ai_flags["park"] = true
		T.tac["line"] = maxi(1, int(T.tac["line"]) - 2)
		T.tac["compact"] = mini(10, int(T.tac["compact"]) + 2)
		adv.erase("attacking_fullbacks")
		_add_adv(T, "deep_line")
		m._ev("tactic", T.idx, I18n.tf("📋 %s lùi về giữ tỉ số (hàng thủ thấp, bó gọn đội hình)", "📋 %s drops deep to protect the lead (low line, compact shape)", [T.short]))

## Giờ nghỉ giữa hiệp: HLV máy đọc trận qua thống kê hiệp 1 rồi chỉnh.
static func halftime(m: Match, T: MTeam) -> void:
	var O: MTeam = m.teams[1 - T.idx]
	var diff := T.score - O.score
	if Cfg.AI_ADAPT:
		_adapt(m, T, 45, diff, true)
		return
	var tot := float(T.stats["poss"]) + float(O.stats["poss"])
	var poss := float(T.stats["poss"]) / maxf(1.0, tot)
	var notes: Array = []
	if int(O.stats["counters"]) >= 6 and int(T.tac["line"]) >= 6:
		T.tac["line"] = int(T.tac["line"]) - 2
		notes.append(I18n.tf("hạ hàng thủ vì bị phản công %d lần", "lowered line after conceding %d counters", [int(O.stats["counters"])]))
	if poss < 0.4 and String(T.tac["style"]) != "long_ball_counter":
		T.tac["press"] = mini(10, int(T.tac["press"]) + 2)
		notes.append(I18n.tf("tăng pressing vì chỉ cầm bóng %d%%", "increased pressing with %d%% possession", [int(poss * 100.0)]))
	if diff < 0:
		T.tac["line"] = mini(10, int(T.tac["line"]) + 1)
		if float(T.stats["xg"]) < float(O.stats["xg"]) and String(T.tac["style"]) == "possession":
			T.tac["style"] = "out_wide"
			notes.append(I18n.t("đổi sang Tấn công biên để tạo đột biến", "switched to Out Wide for width"))
		else:
			_add_adv(T, "centering_targets")
			notes.append(I18n.t("dồn thêm người vào vòng cấm", "pushed more targets into the box"))
	elif diff > 0 and float(O.stats["xg"]) > float(T.stats["xg"]) + 0.5:
		T.tac["compact"] = mini(10, int(T.tac["compact"]) + 2)
		notes.append(I18n.t("bó gọn đội hình vì đối thủ tạo nhiều cơ hội hơn", "tightened compactness as opponent created more chances"))
	if not notes.is_empty():
		m._ev("tactic", T.idx, I18n.tf("📋 Giờ nghỉ — HLV %s: %s", "📋 Half-time — Coach %s: %s", [T.short, "; ".join(notes)]))

static func _add_adv(T: MTeam, id_: String) -> void:
	var adv: Array = T.tac["adv"]
	if adv.has(id_):
		return
	var side := String(Tac.ADV[id_]["side"])
	var same: Array = []
	for a in adv:
		if String(Tac.ADV[a]["side"]) == side:
			same.append(a)
	if same.size() >= 2:
		adv.erase(same[0])
	adv.append(id_)

# ─── HLV thích nghi (Cfg.AI_ADAPT) ────────────────────────────────────────────
# Chiến thuật đích = chiến thuật gốc lúc giao bóng + TÂM THẾ (tỉ số + thời gian + chênh quân số, sớm / muộn theo tính cách HLV)
# + PHẢN ỨNG (số liệu ~10 phút gần nhất, giữ ≥ FIX_MIN phút). Mỗi lần xét thấy khác chiến thuật đang dùng → đổi + bình luận
# + bảng trên sân. Thay người chiến thuật khi dồn ép / giữ tỉ số; sơ đồ mới xếp lại sau khi người vào sân (after_subs).

const MENT_VI := {-3: "Tử thủ", -2: "Giữ tỉ số", -1: "Kiểm soát nhịp", 0: "Cân bằng", 1: "Đẩy cao đội hình", 2: "Dồn ép", 3: "Tất tay"}
const MENT_EN := {-3: "PARK THE BUS", -2: "PROTECT THE LEAD", -1: "MANAGE THE GAME", 0: "BACK TO BALANCE", 1: "PUSH UP",
	2: "CHASE THE GAME", 3: "ALL-OUT ATTACK"}
# Độ tấn công của sơ đồ: dồn ép → lên bậc, giữ tỉ số → xuống bậc
const ATT_RANK := {"343": 5.0, "433": 4.0, "41212": 3.5, "442": 3.0, "352": 3.0, "4231": 2.5, "4141": 1.5, "532": 0.0}
# Đổi lối chơi chỉ sang Phản công nhanh (chọc khe / chạy sau lưng — lối tạo xG tốt nhất trong engine; Bóng dài / Tấn công biên
# kém hơn rõ ở sim.gd mode=styles: bóng dài −0.4…−0.9 xG, tạt cánh −0.05…−0.4 so với đội gương)
const FIX_ORDER := ["press_up", "exploit", "drop_line", "go_long", "go_direct", "false9", "rest"]
const FIX_VI := {"press_up": "Pressing đòi bóng", "exploit": "Tăng tốc ép đối thủ đuối sức", "drop_line": "Hạ hàng thủ",
	"go_long": "Đánh trực diện vượt pressing", "go_direct": "Đánh nhanh, chọc khe sau lưng", "false9": "Số 9 ảo kéo trung vệ", "rest": "Giữ sức"}
const FIX_EN := {"press_up": "PRESS TO WIN IT BACK", "exploit": "TURN UP THE HEAT", "drop_line": "DROP THE LINE",
	"go_long": "BYPASS THE PRESS", "go_direct": "GO DIRECT — RUNS IN BEHIND", "false9": "FALSE NINE", "rest": "SAVE ENERGY"}
const SL_VI := {"press": "Pressing", "line": "Hàng thủ", "compact": "Độ bó", "width": "Bề rộng"}
const FIX_MIN := 10

static func _adapt(m: Match, T: MTeam, minute: int, diff: int, ht: bool) -> void:
	var O: MTeam = m.teams[1 - T.idx]
	var F := T.ai_flags
	if not F.has("base"):
		F["base"] = T.tac.duplicate(true)
		F["hist"] = {}
		F["fix"] = {}
		F["next"] = 18 + m.rng.randi_range(0, 4)
		F["seen"] = [T.score, O.score]
		F["bold"] = _bold(T)
	(F["hist"] as Dictionary)[minute] = _snap(T, O)
	var seen: Array = F["seen"]
	if int(seen[0]) != T.score or int(seen[1]) != O.score:
		F["seen"] = [T.score, O.score]
		# Vừa có bàn: HLV phản ứng sau 1–2 phút (đầu trận thì chưa vội)
		if minute >= 15:
			F["next"] = mini(int(F["next"]), minute + 1 + m.rng.randi_range(0, 1))
	if not ht and minute < int(F["next"]):
		return
	F["next"] = minute + Cfg.AI_EVAL_EVERY + m.rng.randi_range(0, 2)
	_evaluate(m, T, O, minute, diff, ht)

## Tính cách HLV (−0.7 thận trọng … 0.7 liều): lối chơi gốc + pressing gốc + chút khác biệt theo tên đội.
static func _bold(T: MTeam) -> float:
	var coach := Coaches.valid(String(T.tac.get("coach", "auto")))
	if coach != "auto":
		return float(Coaches.definition(coach)["bold"])
	var st := String(T.tac["style"])
	var b := float({"quick_counter": 0.3, "possession": 0.2, "out_wide": 0.1, "long_ball": -0.1, "long_ball_counter": -0.3}.get(st, 0.0))
	b += (float(T.tac["press"]) - 5.0) * 0.06
	b += float(absi(hash(T.name)) % 7 - 3) * 0.08
	return clampf(b, -0.7, 0.7)

static func _snap(T: MTeam, O: MTeam) -> Array:
	return [float(T.stats["poss"]), float(O.stats["poss"]), float(T.stats["xg"]), float(O.stats["xg"]),
		float(O.stats["counters"]), float(O.stats["press_win"]), float(O.stats["through_ok"])]

## Số liệu trong khoảng `back` phút gần nhất: span (phút), poss (tỉ lệ cầm bóng), xg / oxg, ctr (đối thủ phản công),
## pw (đối thủ pressing đoạt bóng), thr (đối thủ chọc khe thành công).
static func _window(T: MTeam, O: MTeam, minute: int, back: int) -> Dictionary:
	var hist: Dictionary = T.ai_flags["hist"]
	var m0 := maxi(0, minute - back)
	var bk := -1
	var lo := 9999
	for kk in hist.keys():
		var ki := int(kk)
		lo = mini(lo, ki)
		if ki <= m0 and ki > bk:
			bk = ki
	if bk < 0:
		bk = lo
	var a: Array = hist[bk]
	var b := _snap(T, O)
	var pt := float(b[0]) - float(a[0])
	var po := float(b[1]) - float(a[1])
	return {"span": float(minute - bk), "poss": pt / maxf(1.0, pt + po), "xg": float(b[2]) - float(a[2]), "oxg": float(b[3]) - float(a[3]),
		"ctr": int(float(b[4]) - float(a[4])), "pw": int(float(b[5]) - float(a[5])), "thr": int(float(b[6]) - float(a[6]))}

static func _avg_sta(T: MTeam) -> float:
	var tot := 0.0
	var n := 0
	for p: MPlayer in T.on_pitch():
		if not p.is_gk:
			tot += p.stamina
			n += 1
	return tot / maxf(1.0, float(n))

## Tâm thế theo tỉ số + thời gian: bị dẫn → đẩy cao (từ ~25') → dồn ép (~66', sớm hơn nếu thua 2) → tất tay (82'+);
## dẫn 1 → kiểm soát nhịp (60') → giữ tỉ số (~75') → tử thủ (87'+); hoà cuối trận → đẩy cao. HLV liều đổi sớm hơn.
## Chênh quân số: thiếu người → lùi 1 bậc (bị dẫn thì tối đa đẩy cao), đối thủ thiếu người → lên 1 bậc.
static func _mentality(T: MTeam, O: MTeam, minute: int, diff: int, bold: float) -> int:
	var men := 0
	if diff < 0:
		var d := -diff
		if minute >= 82 or (d >= 2 and minute >= 72):
			men = 3
		elif minute >= int(66.0 - 8.0 * bold) or (d >= 2 and minute >= 50):
			men = 2
		elif minute >= int(25.0 - 10.0 * bold) or d >= 2:
			men = 1
	elif diff == 0:
		if (minute >= 80 and bold >= -0.2) or (minute >= 65 and bold > 0.25):
			men = 1
	elif diff >= 3:
		men = -1 if minute >= 55 else 0
	elif diff == 2:
		men = -2 if minute >= 80 else (-1 if minute >= 60 else 0)
	else:
		men = -3 if minute >= 87 else (-2 if minute >= int(75.0 + 6.0 * bold) else (-1 if minute >= 60 else 0))
	var nme := T.on_pitch().size()
	var nop := O.on_pitch().size()
	if nme < nop:
		men = mini(men, 1) if diff < 0 else men - 1
	elif nop < nme and diff <= 1:
		men += 1
	return clampi(men, -3, 3)

static func _evaluate(m: Match, T: MTeam, O: MTeam, minute: int, diff: int, ht: bool) -> void:
	var F := T.ai_flags
	var base: Dictionary = F["base"]
	var men := _mentality(T, O, minute, diff, float(F["bold"]))
	var men_old := T.mentality
	var tgt: Dictionary = base.duplicate(true)
	_apply_mentality(tgt, men)
	var why := {}
	var ended: Array = []
	_react(T, O, minute, men, _window(T, O, minute, 45 if ht else 15), base, int(tgt["line"]), F["fix"], why, ended)
	for id_ in FIX_ORDER:
		if (F["fix"] as Dictionary).has(id_):
			_apply_fix(tgt, id_)
	# Thay người chiến thuật; sơ đồ chọn theo đội hình SAU khi người vào, đổi ngay (người vào sân thì xếp lại — after_subs)
	var sub_txt := _tac_sub(m, T, men, minute, diff, ht)
	var cards: Array = []
	for p: MPlayer in T.on_pitch():
		var inn := _pending_in(T, p)
		cards.append(inn.d if inn != null else p.d)
	var fm_t := _pick_fm(T, men, String(base["fm"]), cards)
	var parts: Array = []
	var fm_now := String(T.tac["fm"])
	var fm_chg := fm_t != fm_now
	if fm_chg:
		parts.append(I18n.tf("sơ đồ %s → %s", "formation %s → %s", [String(Tac.FORMATIONS[fm_now]["name"]), String(Tac.FORMATIONS[fm_t]["name"])]))
		m.set_formation(T.idx, fm_t, false, true)
	elif sub_txt != "" and T.pending.is_empty() and T.on_pitch().size() == T.xi.size():
		# Giờ nghỉ: người vào sân ngay → xếp lại để đá đúng vị trí sở trường (không nhận nguyên vị trí người ra)
		m.set_formation(T.idx, fm_now, false, true)
	if not T.pending.is_empty() and (fm_chg or sub_txt != ""):
		F["relineup"] = true
	if sub_txt != "":
		parts.append(sub_txt)
	if Coaches.is_card(String(base.get("coach", "auto"))):
		tgt["style"] = base["style"]
	var st0 := String(T.tac["style"])
	var st1 := String(tgt["style"])
	if st0 != st1:
		parts.append(I18n.tf("lối chơi %s → %s", "style %s → %s", [I18n.style_name(st0), I18n.style_name(st1)]))
		T.tac["style"] = st1
	for k in ["press", "line", "compact", "width"]:
		if int(tgt[k]) != int(T.tac[k]):
			parts.append("%s %d→%d" % [I18n.slider_name(k, String(SL_VI[k])), int(T.tac[k]), int(tgt[k])])
			T.tac[k] = int(tgt[k])
	var a0: Array = T.tac["adv"]
	var a1: Array = tgt["adv"]
	for a in a1:
		if not a0.has(a):
			parts.append("+ %s" % I18n.adv_name(String(a)))
	for a in a0:
		if not a1.has(a):
			parts.append("− %s" % I18n.adv_name(String(a)))
	T.tac["adv"] = a1.duplicate()
	T.mentality = men
	if parts.is_empty():
		return
	# Lý do: đổi tâm thế (kèm tình huống tỉ số) + phản ứng mới bật / vừa thôi
	var heads: Array = []
	var en := ""
	var sit := I18n.tf("hoà %d-%d", "level %d-%d", [T.score, O.score])
	if diff < 0:
		sit = I18n.tf("bị dẫn %d-%d", "trailing %d-%d", [T.score, O.score])
	elif diff > 0:
		sit = I18n.tf("dẫn %d-%d", "leading %d-%d", [T.score, O.score])
	if T.on_pitch().size() != O.on_pitch().size():
		sit += I18n.tf(", %d đấu %d", ", %dv%d", [T.on_pitch().size(), O.on_pitch().size()])
	if men != men_old:
		heads.append("%s (%s)" % [I18n.mentality_name(men) if I18n.is_en() else String(MENT_VI[men]), sit])
		en = String(MENT_EN[men])
	for id_ in FIX_ORDER:
		if why.has(id_):
			var flbl := String(FIX_EN[id_]).capitalize() if I18n.is_en() else String(FIX_VI[id_])
			heads.append("%s (%s)" % [flbl, String(why[id_])])
			if en == "":
				en = String(FIX_EN[id_])
	if not ended.is_empty():
		var ends: Array = []
		for id_ in ended:
			var s := String(FIX_EN[id_]).to_lower() if I18n.is_en() else String(FIX_VI[id_])
			if not I18n.is_en():
				s = s.substr(0, 1).to_lower() + s.substr(1)
			ends.append(s)
		heads.append(I18n.t("Thôi " if heads.is_empty() else "thôi ", "Stop " if heads.is_empty() else "stop ") + ", ".join(ends))
		if en == "":
			en = "BACK TO SHAPE"
	if heads.is_empty() and sub_txt != "":
		heads.append(I18n.tf("Thay người chiến thuật (%s)", "Tactical sub (%s)", [sit]))
		en = "ATTACKING CHANGE" if diff < 0 or men > 0 else "DEFENSIVE CHANGE"
	if heads.is_empty():
		heads.append(I18n.t("Điều chỉnh lại thế trận", "Tactical adjustment"))
		en = "TACTICAL TWEAK"
	if fm_chg:
		en += " · " + String(Tac.FORMATIONS[fm_t]["name"])
	var ht_pre := I18n.t("Giờ nghỉ — ", "Half-time — ") if ht else ""
	m._ev("tactic", T.idx, "📋 %s%s — %s: %s" % [ht_pre, T.short, "; ".join(heads), " · ".join(parts)])
	m._fx("tactic", "%s: %s" % [T.short, en], Vector2.ZERO, T.idx)

## Phản ứng theo số liệu ~15 phút gần nhất (giờ nghỉ: cả hiệp 1). Mỗi phản ứng: điều kiện BẬT (chặt) / GIỮ (lỏng hơn — tránh
## đổi qua đổi lại) / hợp tâm thế. Bật thì giữ ít nhất FIX_MIN phút; hết hạn mà điều kiện giữ không còn → thôi (ghi vào `ended`).
static func _react(T: MTeam, O: MTeam, minute: int, men: int, w: Dictionary, base: Dictionary, line_t: int, fixes: Dictionary,
		why: Dictionary, ended: Array) -> void:
	var sta := _avg_sta(T)
	var osta := _avg_sta(O)
	var ok_w := float(w["span"]) >= 10.0
	var poss := float(w["poss"])
	var xg := float(w["xg"])
	var bst := String(base["style"])
	var mins := int(w["span"])
	var ctr := int(w["ctr"])
	var thr := int(w["thr"])
	var pw := int(w["pw"])
	var per := 15.0 / maxf(15.0, float(w["span"]))   # quy số đếm về / 15 phút
	var sterile_on := ok_w and poss >= 0.58 and xg < 0.15
	var sterile_keep := not ok_w or (poss >= 0.5 and xg < 0.3)
	# [id, bật, giữ, hợp tâm thế, lý do]
	var rules := [
		["rest", sta < Cfg.PRESS_TIRED_AVG, sta < Cfg.PRESS_TIRED_AVG + 5.0, men < 3, I18n.tf("thể lực TB còn %d", "avg stamina %d", [int(sta)])],
		["press_up", ok_w and poss <= 0.38 and sta >= 58.0 and int(base["press"]) <= 7, not ok_w or poss <= 0.47, men >= -1 and men < 3,
			I18n.tf("chỉ cầm %d%% bóng %d phút qua", "only %d%% poss over last %d'", [int(poss * 100.0), mins])],
		["exploit", osta < 52.0 and sta >= osta + 8.0, osta < 56.0 and sta >= osta + 4.0, men >= 0,
			I18n.tf("đối thủ còn %d thể lực, mình %d", "opp stamina %d vs ours %d", [int(osta), int(sta)])],
		["drop_line", ok_w and line_t >= 5 and ((ctr * per >= 2.0 and float(w["oxg"]) * per >= 0.35) or thr * per >= 4.0),
			not ok_w or ctr * per >= 1.0 or thr * per >= 2.0, men <= 0,
			I18n.tf("bị phản công %d lần, bị chọc khe %d lần", "%d counters, %d through balls against", [ctr, thr])],
		["go_long", ok_w and pw * per >= 3.0, not ok_w or pw * per >= 2.0, men > -2 and bst != "long_ball" and bst != "long_ball_counter",
			I18n.tf("bị pressing đoạt bóng %d lần", "pressed out %d times", [pw])],
		["go_direct", sterile_on, sterile_keep, men >= 0 and bst != "quick_counter", I18n.tf("cầm %d%% bóng mà chỉ tạo %.2f xG", "%d%% poss for only %.2f xG", [int(poss * 100.0), xg])],
		["false9", sterile_on, sterile_keep, men >= 0 and bst == "quick_counter", I18n.tf("cầm %d%% bóng mà chỉ tạo %.2f xG", "%d%% poss for only %.2f xG", [int(poss * 100.0), xg])],
	]
	for r: Array in rules:
		var id_ := String(r[0])
		var compat := bool(r[3]) and Cfg.AI_FIXES
		if fixes.has(id_):
			if not compat or (int(fixes[id_]) <= minute and not bool(r[2])):
				fixes.erase(id_)
				if compat:
					ended.append(id_)
		elif compat and bool(r[1]):
			fixes[id_] = minute + FIX_MIN
			why[id_] = String(r[4])
	# Đuối sức thì không ép thêm
	if fixes.has("rest"):
		for id_ in ["press_up", "exploit"]:
			fixes.erase(id_)
			why.erase(id_)

static func _bump(t: Dictionary, k: String, d: int) -> void:
	t[k] = clampi(int(t[k]) + d, 1, 10)

## Thêm chỉ dẫn (tối đa 2 mỗi phía như eFootball: đầy thì bỏ cái cũ nhất).
static func _adv_add(t: Dictionary, id_: String) -> void:
	var adv: Array = t["adv"]
	if adv.has(id_):
		return
	var side := String(Tac.ADV[id_]["side"])
	var same: Array = []
	for a in adv:
		if String(Tac.ADV[a]["side"]) == side:
			same.append(a)
	if same.size() >= 2:
		adv.erase(same[0])
	adv.append(id_)

static func _adv_rm(t: Dictionary, id_: String) -> void:
	(t["adv"] as Array).erase(id_)

static func _apply_mentality(t: Dictionary, men: int) -> void:
	var st := String(t["style"])
	match men:
		1:
			_bump(t, "press", 1)
			_bump(t, "line", 1)
			_adv_rm(t, "deep_line")
			_adv_add(t, "attacking_fullbacks")
			if st == "long_ball_counter":
				t["style"] = "quick_counter"
		2:
			_bump(t, "press", 2)
			_bump(t, "line", 2)
			_bump(t, "width", 1)
			_adv_rm(t, "deep_line")
			_adv_rm(t, "swarm_box")
			_adv_add(t, "attacking_fullbacks")
			_adv_add(t, "gegenpress")
			if st == "long_ball_counter" or st == "long_ball":
				t["style"] = "quick_counter"
		3:
			_bump(t, "press", 3)
			_bump(t, "line", 3)
			_bump(t, "width", 2)
			_bump(t, "compact", -1)
			_adv_rm(t, "deep_line")
			_adv_rm(t, "swarm_box")
			_adv_rm(t, "anchoring")
			_adv_add(t, "attacking_fullbacks")
			_adv_add(t, "centering_targets")
			_adv_add(t, "gegenpress")
			t["style"] = "quick_counter"
		-1:
			_bump(t, "press", -1)
			_bump(t, "compact", 1)
			_adv_add(t, "anchoring")
		-2:
			_bump(t, "press", -2)
			_bump(t, "line", -2)
			_bump(t, "compact", 2)
			_adv_rm(t, "attacking_fullbacks")
			_adv_rm(t, "gegenpress")
			_adv_rm(t, "offside_trap")
			_adv_add(t, "anchoring")
			_adv_add(t, "deep_line")
			if st != "possession":
				t["style"] = "long_ball_counter"
		-3:
			_bump(t, "press", -3)
			_bump(t, "line", -3)
			_bump(t, "compact", 3)
			_adv_rm(t, "attacking_fullbacks")
			_adv_rm(t, "gegenpress")
			_adv_rm(t, "offside_trap")
			_adv_rm(t, "centering_targets")
			_adv_add(t, "anchoring")
			_adv_add(t, "deep_line")
			_adv_add(t, "swarm_box")
			t["style"] = "long_ball_counter"

static func _apply_fix(t: Dictionary, id_: String) -> void:
	match id_:
		"press_up":
			_bump(t, "press", 2)
		"exploit":
			_bump(t, "press", 1)
			_bump(t, "line", 1)
		"drop_line":
			_bump(t, "line", -2)
			_adv_rm(t, "offside_trap")
			_adv_add(t, "anchoring")
		"go_long":
			# Vượt tuyến pressing bằng đường chọc / chạy sau lưng (+ thủ môn phất dài nhiều hơn — Brain.roll_buildup)
			if String(t["style"]) == "possession" or String(t["style"]) == "out_wide":
				t["style"] = "quick_counter"
		"go_direct":
			if String(t["style"]) == "possession" or String(t["style"]) == "out_wide":
				t["style"] = "quick_counter"
		"false9":
			_adv_add(t, "false_nine")
		"rest":
			_bump(t, "press", -2)
			_adv_rm(t, "gegenpress")

## Sơ đồ theo tâm thế: ±2 lên / xuống 1–2 bậc tấn công, ±3 tới sơ đồ cực (3-4-3 / 5-3-2). Chỉ chọn sơ đồ đội hình hiện có
## đá hợp (độ hợp vị trí TB ≥ 0.86 và không kém sơ đồ gốc quá 0.06); thiếu người (thẻ đỏ) thì giữ nguyên.
static func _pick_fm(T: MTeam, men: int, base_fm: String, cards: Array) -> String:
	var cur := String(T.tac["fm"])
	if T.on_pitch().size() < 11:
		return cur
	if men > -2 and men < 2:
		return base_fm
	var r0 := float(ATT_RANK.get(base_fm, 3.0))
	var f0 := _fm_fit(cards, base_fm)
	var best := base_fm
	var bs := -INF
	for fm: String in Tac.FORMATION_ORDER:
		var r := float(ATT_RANK.get(fm, 3.0))
		var dr := r - r0 if men > 0 else r0 - r
		if dr < 1.0:
			continue
		var fit := _fm_fit(cards, fm)
		if fit < 0.86 or fit < f0 - 0.06:
			continue
		var s := fit * 4.0 + (dr * 0.4 if absi(men) == 3 else -absf(dr - 1.5) * 0.5)
		if fm == cur:
			s += 0.3
		if _cb_n(fm) == _cb_n(base_fm):
			s += 0.6 if absi(men) == 2 else 0.2
		if s > bs:
			bs = s
			best = fm
	return best

static func _cb_n(fm: String) -> int:
	var n := 0
	for sd: Dictionary in Tac.slots(fm):
		if String(sd["r"]) == "CB":
			n += 1
	return n

## Độ hợp vị trí TB của 10 cầu thủ ngoài sân khi xếp tự động vào sơ đồ fm.
static func _fm_fit(cards: Array, fm: String) -> float:
	var lu := Tac.auto_lineup(cards, fm)
	var sl: Array = Tac.slots(fm)
	var s := 0.0
	var n := 0
	for si in sl.size():
		var r := String(sl[si]["r"])
		if r == "GK":
			continue
		var ci := int(lu[si])
		if ci < 0:
			return 0.0
		s += Tac.fit(cards[ci], r)
		n += 1
	return s / maxf(1.0, float(n))

static func _pending_in(T: MTeam, p: MPlayer) -> MPlayer:
	for pr in T.pending:
		if pr[0] == p:
			return pr[1]
	return null

static func _taken(T: MTeam, b: MPlayer) -> bool:
	for pr in T.pending:
		if pr[1] == b:
			return true
	return false

## Thay người chiến thuật: dồn ép (55'+, thêm lần 2 từ 72') / bị dẫn lúc nghỉ → tiền đạo vào thay tiền vệ phòng ngự / hậu vệ
## biên điểm thấp; giữ tỉ số (70'+) → hậu vệ / tiền vệ phòng ngự vào thay tiền đạo. Trả mô tả cho bình luận ("" = không thay).
static func _tac_sub(m: Match, T: MTeam, men: int, minute: int, diff: int, ht: bool) -> String:
	if not T.auto_subs:
		return ""
	var F := T.ai_flags
	if mini(Cfg.SUBS_MAX, _sub_cap(minute)) - T.subs_used - T.pending.size() <= 0:
		return ""
	var na := int(F.get("tsub_att", 0))
	var att := (men >= 2 and minute >= 55 and na < (1 if minute < 72 else 2)) or (ht and diff < 0 and na == 0)
	var dfn := men <= -2 and minute >= 70 and int(F.get("tsub_def", 0)) < 1
	if not att and not dfn:
		return ""
	var cbs := 0
	for p: MPlayer in T.on_pitch():
		if p.role == "CB":
			cbs += 1
	var out: MPlayer = null
	var ov := INF
	for p: MPlayer in T.on_pitch():
		if p.is_gk or _pending_in(T, p) != null:
			continue
		var g := String(Tac.ROLE_GROUP.get(p.role, "MF"))
		var fw := g == "FW" or p.role == "AMF"
		var v := Ratings.live(m, p) + p.stamina / 100.0
		if att:
			if fw or (p.role == "CB" and cbs <= 2):
				continue
			if p.role == "DMF":
				v -= 0.5
			elif g == "DF" and p.role != "CB":
				v -= 0.25
		elif not fw:
			continue
		if v < ov:
			ov = v
			out = p
	if out == null:
		return ""
	var inn: MPlayer = null
	var iv := -INF
	for b: MPlayer in T.bench:
		if b.used or b.is_gk or _taken(T, b):
			continue
		var bp := String(b.d["pos"])
		var bg := String(Tac.ROLE_GROUP.get(bp, "MF"))
		if att and not (bg == "FW" or bp == "AMF"):
			continue
		if not att and not (bg == "DF" or bp == "DMF"):
			continue
		if float(b.ovr()) > iv:
			iv = float(b.ovr())
			inn = b
	if inn == null or iv < float(out.ovr()) - 8.0:
		return ""
	if not m.request_sub(T.idx, out, inn):
		return ""
	if att:
		F["tsub_att"] = na + 1
		return I18n.tf("tung thêm người tấn công %s vào thay %s", "brings on attacker %s for %s", [inn.short, out.short])
	F["tsub_def"] = int(F.get("tsub_def", 0)) + 1
	return I18n.tf("tung %s vào thay %s để chắc hàng thủ", "brings on %s for %s to shore up defense", [inn.short, out.short])

## Gọi sau khi người vào sân (bóng chết / giờ nghỉ): HLV vừa đổi sơ đồ / thay người chiến thuật → xếp lại cả đội theo sơ đồ
## hiện tại để người mới vào đá đúng vị trí sở trường.
static func after_subs(m: Match, T: MTeam) -> void:
	var F := T.ai_flags
	if not Cfg.AI_ADAPT or not F.has("relineup"):
		return
	F.erase("relineup")
	if T.on_pitch().size() < 11:
		return
	m.set_formation(T.idx, String(T.tac["fm"]), false, true)
