class_name StatCompare
extends RefCounted

## ═══════════════════════════════════════════════════════════════════════════
## SO SÁNH THỐNG KÊ 2 ĐỘI — dùng chung cho HUD trận, nghỉ giữa hiệp, màn kết quả.
##  • Mỗi chỉ số có chiều: cao tốt / thấp tốt (lỗi, thẻ, việt vị) / trung tính (hàng thủ cao-thấp là lối chơi).
##  • Bên trội: in đậm + màu đội; bên kia mờ đi; chênh lớn thêm ▲. Thanh 2 màu tỉ lệ bên dưới.
##  • `key_diffs()` tự viết 2–3 câu "Điểm khác biệt"; `leaders()` người dẫn đầu từng hạng mục.
## ═══════════════════════════════════════════════════════════════════════════

const HIGH := 1
const LOW := -1
const NEUTRAL := 0

## full = false: bộ gọn cho HUD trong trận.
static func rows(m: Match, full := true) -> Array:
	var H: MTeam = m.teams[0]
	var A: MTeam = m.teams[1]
	var h: Dictionary = H.stats
	var a: Dictionary = A.stats
	var tot := float(h["poss"]) + float(a["poss"])
	var ph := 100.0 * float(h["poss"]) / maxf(1.0, tot)
	var r: Array = []
	r.append(_row("poss", I18n.t("Kiểm soát bóng", "Possession"), ph, 100.0 - ph, "%d%%" % int(round(ph)), "%d%%" % int(round(100.0 - ph)), HIGH, 12.0))
	r.append(_row("sh", I18n.t("Sút (trúng đích)", "Shots (on target)"), float(h["sh"]), float(a["sh"]), "%d (%d)" % [h["sh"], h["sh_on"]], "%d (%d)" % [a["sh"], a["sh_on"]], HIGH, 3.0))
	r.append(_row("xg", "xG", float(h["xg"]), float(a["xg"]), "%.2f" % h["xg"], "%.2f" % a["xg"], HIGH, 0.35))
	r.append(_row("pas", I18n.t("Chuyền chính xác", "Pass Accuracy"), _acc(h, "pas"), _acc(a, "pas"), _cnt(h, "pas", full), _cnt(a, "pas", full), HIGH, 6.0))
	if full:
		r.append(_row("long", I18n.t("Chuyền dài thành công", "Long Passes"), float(h["long_ok"]), float(a["long_ok"]), _cnt(h, "long", true), _cnt(a, "long", true), HIGH, 4.0))
		r.append(_row("through", I18n.t("Chọc khe thành công", "Through Balls"), float(h["through_ok"]), float(a["through_ok"]), _cnt(h, "through", true), _cnt(a, "through", true), HIGH, 4.0))
		r.append(_row("cross", I18n.t("Tạt bóng trúng đích", "Crosses Completed"), float(h["cross_ok"]), float(a["cross_ok"]), _cnt(h, "cross", true), _cnt(a, "cross", true), HIGH, 2.0))
	r.append(_row("counters", I18n.t("Phản công", "Counters"), float(h["counters"]), float(a["counters"]), str(h["counters"]), str(a["counters"]), HIGH, 3.0))
	if full:
		r.append(_row("press", I18n.t("Đoạt bóng khi pressing", "Press Recoveries"), float(h["press_win"]), float(a["press_win"]), str(h["press_win"]), str(a["press_win"]), HIGH, 3.0))
		var dh := int(h["tkl"]) + int(h["int"])
		var da := int(a["tkl"]) + int(a["int"])
		r.append(_row("def", I18n.t("Tắc bóng / cắt bóng", "Tackles / Int"), float(dh), float(da), "%d / %d" % [h["tkl"], h["int"]], "%d / %d" % [a["tkl"], a["int"]], HIGH, 5.0))
		r.append(_row("drb", I18n.t("Qua người", "Dribbles"), float(h["drb_ok"]), float(a["drb_ok"]), str(h["drb_ok"]), str(a["drb_ok"]), HIGH, 3.0))
		var lh := float(h["line_sum"]) / maxf(1.0, float(h["line_n"]))
		var la := float(a["line_sum"]) / maxf(1.0, float(a["line_n"]))
		r.append(_row("line", I18n.t("Hàng thủ TB (m)", "Avg Def Line (m)"), lh, la, "%.0f" % lh, "%.0f" % la, NEUTRAL, 8.0))
	r.append(_row("corners", I18n.t("Phạt góc", "Corners"), float(h["corners"]), float(a["corners"]), str(h["corners"]), str(a["corners"]), HIGH, 3.0))
	r.append(_row("fouls", I18n.t("Phạm lỗi", "Fouls"), float(h["fouls"]), float(a["fouls"]), str(h["fouls"]), str(a["fouls"]), LOW, 3.0))
	if full:
		r.append(_row("yc", I18n.t("Thẻ vàng", "Yellow Cards"), float(h["yc"]), float(a["yc"]), str(h["yc"]), str(a["yc"]), LOW, 2.0))
	r.append(_row("off", I18n.t("Việt vị", "Offsides"), float(h["offsides"]), float(a["offsides"]), str(h["offsides"]), str(a["offsides"]), LOW, 2.0))
	if full:
		r.append(_row("saves", I18n.t("Cứu thua", "Saves"), float(h["saves"]), float(a["saves"]), str(h["saves"]), str(a["saves"]), HIGH, 3.0))
	return r

static func _row(key: String, name: String, va: float, vb: float, sa: String, sb: String, dir: int, gap: float) -> Dictionary:
	var d := {"key": key, "name": name, "a": va, "b": vb, "sa": sa, "sb": sb, "dir": dir, "gap": gap, "win": -1, "big": false}
	if dir != NEUTRAL and absf(va - vb) > 0.0001:
		var hi_side := 0 if va > vb else 1
		d["win"] = hi_side if dir == HIGH else 1 - hi_side
		# Chênh lớn: vượt ngưỡng tuyệt đối + gấp ≥ 1.6 lần (kiểm soát bóng / % chuyền chỉ xét ngưỡng)
		var hi := maxf(va, vb)
		var lo := minf(va, vb)
		var ratio_ok := key == "poss" or key == "pas" or hi >= 1.6 * maxf(lo, gap * 0.5)
		d["big"] = absf(va - vb) >= gap and ratio_ok
	return d

static func _acc(s: Dictionary, k: String) -> float:
	var n := int(s[k])
	return 100.0 * float(s[k + "_ok"]) / float(n) if n > 0 else 0.0

static func _cnt(s: Dictionary, k: String, pct: bool) -> String:
	var n := int(s[k])
	var ok := int(s[k + "_ok"])
	if n == 0:
		return "0"
	if pct:
		return "%d/%d (%d%%)" % [ok, n, int(100.0 * ok / n)]
	return "%d/%d" % [ok, n]

## Màu chữ đội đọc được trên nền tối.
static func team_col(T: MTeam) -> Color:
	return T.c1.lightened(0.45) if T.c1.get_luminance() < 0.45 else T.c1

## 2–3 câu "Điểm khác biệt" từ các chỉ số chênh nhất (đã vượt ngưỡng).
static func key_diffs(m: Match, max_n := 3) -> Array:
	var W := {"poss": 1.0, "sh": 1.0, "xg": 1.4, "pas": 0.8, "long": 0.7, "through": 0.8, "cross": 0.7, "counters": 1.0, "press": 0.9,
		"def": 0.6, "drb": 0.7, "line": 0.7, "corners": 0.6, "fouls": 0.5, "yc": 0.4, "off": 0.4, "saves": 0.8}
	var cands: Array = []
	for d: Dictionary in rows(m, true):
		var gap := absf(float(d["a"]) - float(d["b"]))
		if gap < float(d["gap"]):
			continue
		if int(d["dir"]) != NEUTRAL and not bool(d["big"]) and String(d["key"]) != "xg":
			continue
		cands.append([gap / float(d["gap"]) * float(W.get(String(d["key"]), 0.5)), d])
	cands.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) > float(y[0]))
	var out: Array = []
	for i in mini(max_n, cands.size()):
		out.append(_sentence(m, cands[i][1]))
	return out

static func _sentence(m: Match, d: Dictionary) -> String:
	var key := String(d["key"])
	var hi := 0 if float(d["a"]) >= float(d["b"]) else 1     # bên có giá trị cao hơn
	var X: MTeam = m.teams[hi]
	var Y: MTeam = m.teams[1 - hi]
	var vx := float(d["a"]) if hi == 0 else float(d["b"])
	var vy := float(d["b"]) if hi == 0 else float(d["a"])
	match key:
		"poss":
			return I18n.tf("%s %s (%d%% – %d%%)", "%s %s (%d%% – %d%%)", [X.short, I18n.t("cầm bóng áp đảo" if vx - vy >= 24.0 else "cầm bóng nhiều hơn", "dominated possession" if vx - vy >= 24.0 else "held more possession"), int(round(vx)), int(round(vy))])
		"sh":
			var sh_s := I18n.tf("dứt điểm nhiều gấp %.1f lần", "took %.1f× as many shots", [vx / maxf(1.0, vy)]) if vx >= 2.0 * maxf(1.0, vy) else I18n.t("dứt điểm nhiều hơn", "outshot opponent")
			return I18n.tf("%s %s (%d – %d cú)", "%s %s (%d – %d)", [X.short, sh_s, int(vx), int(vy)])
		"xg":
			return I18n.tf("%s tạo cơ hội chất lượng hơn (xG %.2f – %.2f)", "%s created better chances (%.2f – %.2f xG)", [X.short, vx, vy])
		"pas":
			return I18n.tf("%s chuyền chính xác hơn (%d%% – %d%%)", "%s passed more accurately (%d%% – %d%%)", [X.short, int(round(vx)), int(round(vy))])
		"long":
			return I18n.tf("%s đánh bóng dài hiệu quả (%d – %d quả tới chân)", "%s connected more long passes (%d – %d)", [X.short, int(vx), int(vy)])
		"through":
			return I18n.tf("%s chọc khe xé hàng thủ (%d – %d đường thành công)", "%s carved openings with through balls (%d – %d)", [X.short, int(vx), int(vy)])
		"cross":
			return I18n.tf("%s khai thác biên, tạt trúng đích %d quả (%s %d)", "%s worked the flanks with %d accurate crosses (%s %d)", [X.short, int(vx), Y.short, int(vy)])
		"counters":
			return I18n.tf("%s phản công %d lần, %s chỉ %d", "%s launched %d counters vs %s's %d", [X.short, int(vx), Y.short, int(vy)])
		"press":
			return I18n.tf("%s pressing đoạt bóng %d lần (%s %d)", "%s won %d high press turnovers (%s %d)", [X.short, int(vx), Y.short, int(vy)])
		"def":
			return I18n.tf("%s tranh chấp phòng ngự nhiều hơn (%d – %d pha tắc/cắt)", "%s won more defensive duels (%d – %d tackles/int)", [X.short, int(vx), int(vy)])
		"drb":
			return I18n.tf("%s qua người %d lần (%s %d)", "%s completed %d dribbles (%s %d)", [X.short, int(vx), Y.short, int(vy)])
		"line":
			return I18n.tf("%s dâng hàng thủ cao (%d m so với %d m)", "%s held a higher line (%d m vs %d m)", [X.short, int(round(vx)), int(round(vy))])
		"corners":
			return I18n.tf("%s ép sân với %d quả phạt góc (%s %d)", "%s earned %d corners (%s %d)", [X.short, int(vx), Y.short, int(vy)])
		"fouls":
			return I18n.tf("%s phạm lỗi nhiều (%d – %d)", "%s committed more fouls (%d – %d)", [X.short, int(vx), int(vy)])
		"yc":
			return I18n.tf("%s nhận %d thẻ vàng (%s %d)", "%s picked up %d yellow cards (%s %d)", [X.short, int(vx), Y.short, int(vy)])
		"off":
			return I18n.tf("%s dính bẫy việt vị %d lần (%s %d)", "%s was caught offside %d times (%s %d)", [X.short, int(vx), Y.short, int(vy)])
		"saves":
			return I18n.tf("Thủ môn %s phải cứu thua %d lần (%s %d)", "%s goalkeeper made %d saves (%s %d)", [X.short, int(vx), Y.short, int(vy)])
	return I18n.tf("%s vượt trội ở %s (%s – %s)", "%s led in %s (%s – %s)", [X.short, String(d["name"]).to_lower(), str(vx), str(vy)])

## Người dẫn đầu từng hạng mục (cả 2 đội): [tên hạng mục, cầu thủ, giá trị hiển thị].
static func leaders(m: Match) -> Array:
	var cats := [
		[I18n.t("Ghi bàn", "Goals"), "g", 1],
		[I18n.t("Kiến tạo", "Assists"), "a", 1],
		[I18n.t("Sút", "Shots"), "sh", 2],
		[I18n.t("Chuyền thành công", "Passes Completed"), "pas_ok", 10],
		[I18n.t("Đường chuyền quyết định", "Key Passes"), "kp", 1],
		[I18n.t("Qua người", "Dribbles"), "drb_ok", 1],
		[I18n.t("Tắc bóng", "Tackles"), "tkl", 2],
		[I18n.t("Cắt bóng", "Interceptions"), "int", 2],
		[I18n.t("Không chiến", "Aerials Won"), "aer", 2],
		[I18n.t("Cứu thua", "Saves"), "saves", 1],
	]
	var out: Array = []
	for cdef in cats:
		var best: MPlayer = null
		var bv := 0.0
		for T: MTeam in m.teams:
			for p: MPlayer in T.squad:
				if not p.used:
					continue
				var v := float(p.st.get(String(cdef[1]), 0))
				if v > bv or (best != null and v == bv and v > 0.0 and p.rating > best.rating):
					bv = v
					best = p
		if best != null and bv >= float(cdef[2]):
			out.append([String(cdef[0]), best, int(bv)])
	return out


## Một dòng so sánh: giá trị trái · tên chỉ số · giá trị phải + thanh 2 màu bên dưới.
class Row extends Control:
	var d: Dictionary = {}
	var ca := Color.WHITE
	var cb := Color.WHITE
	var fs := 15
	var name_w := 150.0
	func _init(sz: Vector2, font_size := 15, nw := 150.0) -> void:
		custom_minimum_size = sz
		fs = font_size
		name_w = nw
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func set_data(data: Dictionary, col_a: Color, col_b: Color) -> void:
		d = data
		ca = col_a
		cb = col_b
		queue_redraw()
	func _draw() -> void:
		if d.is_empty():
			return
		var font := ThemeDB.fallback_font
		var fb := UIK.bold()
		var w := size.x
		var side_w := (w - name_w) * 0.5
		var base_y := float(fs) - 1.0
		var win := int(d["win"])
		var big := bool(d["big"])
		for s in 2:
			var txt := String(d["sa"] if s == 0 else d["sb"])
			var col := ca if s == 0 else cb
			var f: Font = font
			if win == s:
				f = fb
				if big:
					txt = ("▲ " + txt) if s == 0 else (txt + " ▲")
			elif win == 1 - s:
				col = UIK.DIM
			else:
				col = UIK.TEXT
			if s == 0:
				draw_string(f, Vector2(0, base_y), txt, HORIZONTAL_ALIGNMENT_RIGHT, side_w - 6.0, fs, col)
			else:
				draw_string(f, Vector2(side_w + name_w + 6.0, base_y), txt, HORIZONTAL_ALIGNMENT_LEFT, side_w - 6.0, fs, col)
		draw_string(font, Vector2(side_w, base_y), String(d["name"]), HORIZONTAL_ALIGNMENT_CENTER, name_w, fs - 2, UIK.DIM)
		# Thanh 2 màu: tỉ lệ giá trị 2 bên (chỉ số thấp-tốt vẫn vẽ theo số thật)
		var va := maxf(0.0, float(d["a"]))
		var vb := maxf(0.0, float(d["b"]))
		var tot := va + vb
		var by := size.y - 4.0
		var bw := w - 16.0
		draw_rect(Rect2(8, by, bw, 3), Color(1, 1, 1, 0.07))
		if tot > 0.0:
			var fa := va / tot
			var ka := ca if win != 1 else ca.darkened(0.45)
			var kb := cb if win != 0 else cb.darkened(0.45)
			if win == -1:
				ka = ca.darkened(0.2)
				kb = cb.darkened(0.2)
			draw_rect(Rect2(8, by, bw * fa - 1.0, 3), ka)
			draw_rect(Rect2(8 + bw * fa + 1.0, by, bw * (1.0 - fa) - 1.0, 3), kb)
