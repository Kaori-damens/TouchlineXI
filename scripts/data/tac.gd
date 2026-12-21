class_name Tac
extends RefCounted

## Dữ liệu chiến thuật: sơ đồ, lối chơi đội (eFootball Team Playstyle), chỉ dẫn nâng cao,
## playstyle cầu thủ (22 kiểu eFootball) và độ hợp vị trí.

# ─── Sơ đồ ────────────────────────────────────────────────────────────────────
# Mỗi slot: r = vai trò, d = độ sâu trong khối đội (0 = hàng thủ, 1 = hàng tiền đạo), l = ngang (-1 trái … 1 phải)
const FORMATIONS := {
	"433": {"name": "4-3-3", "slots": [
		{"r": "GK"},
		{"r": "LB", "d": 0.0, "l": -0.84}, {"r": "CB", "d": 0.0, "l": -0.3}, {"r": "CB", "d": 0.0, "l": 0.3}, {"r": "RB", "d": 0.0, "l": 0.84},
		{"r": "DMF", "d": 0.27, "l": 0.0}, {"r": "CMF", "d": 0.5, "l": -0.42}, {"r": "CMF", "d": 0.5, "l": 0.42},
		{"r": "LWF", "d": 0.92, "l": -0.78}, {"r": "CF", "d": 1.0, "l": 0.0}, {"r": "RWF", "d": 0.92, "l": 0.78}]},
	"4231": {"name": "4-2-3-1", "slots": [
		{"r": "GK"},
		{"r": "LB", "d": 0.0, "l": -0.84}, {"r": "CB", "d": 0.0, "l": -0.3}, {"r": "CB", "d": 0.0, "l": 0.3}, {"r": "RB", "d": 0.0, "l": 0.84},
		{"r": "DMF", "d": 0.27, "l": -0.26}, {"r": "DMF", "d": 0.27, "l": 0.26},
		{"r": "LMF", "d": 0.68, "l": -0.8}, {"r": "AMF", "d": 0.7, "l": 0.0}, {"r": "RMF", "d": 0.68, "l": 0.8},
		{"r": "CF", "d": 1.0, "l": 0.0}]},
	"442": {"name": "4-4-2", "slots": [
		{"r": "GK"},
		{"r": "LB", "d": 0.0, "l": -0.84}, {"r": "CB", "d": 0.0, "l": -0.3}, {"r": "CB", "d": 0.0, "l": 0.3}, {"r": "RB", "d": 0.0, "l": 0.84},
		{"r": "LMF", "d": 0.5, "l": -0.82}, {"r": "CMF", "d": 0.45, "l": -0.27}, {"r": "CMF", "d": 0.45, "l": 0.27}, {"r": "RMF", "d": 0.5, "l": 0.82},
		{"r": "CF", "d": 1.0, "l": -0.24}, {"r": "CF", "d": 1.0, "l": 0.24}]},
	"41212": {"name": "4-1-2-1-2", "slots": [
		{"r": "GK"},
		{"r": "LB", "d": 0.0, "l": -0.84}, {"r": "CB", "d": 0.0, "l": -0.3}, {"r": "CB", "d": 0.0, "l": 0.3}, {"r": "RB", "d": 0.0, "l": 0.84},
		{"r": "DMF", "d": 0.24, "l": 0.0}, {"r": "CMF", "d": 0.46, "l": -0.5}, {"r": "CMF", "d": 0.46, "l": 0.5},
		{"r": "AMF", "d": 0.7, "l": 0.0}, {"r": "CF", "d": 1.0, "l": -0.22}, {"r": "CF", "d": 1.0, "l": 0.22}]},
	"4141": {"name": "4-1-4-1", "slots": [
		{"r": "GK"},
		{"r": "LB", "d": 0.0, "l": -0.84}, {"r": "CB", "d": 0.0, "l": -0.3}, {"r": "CB", "d": 0.0, "l": 0.3}, {"r": "RB", "d": 0.0, "l": 0.84},
		{"r": "DMF", "d": 0.24, "l": 0.0},
		{"r": "LMF", "d": 0.58, "l": -0.82}, {"r": "CMF", "d": 0.55, "l": -0.28}, {"r": "CMF", "d": 0.55, "l": 0.28}, {"r": "RMF", "d": 0.58, "l": 0.82},
		{"r": "CF", "d": 1.0, "l": 0.0}]},
	"352": {"name": "3-5-2", "slots": [
		{"r": "GK"},
		{"r": "CB", "d": 0.0, "l": -0.52}, {"r": "CB", "d": 0.0, "l": 0.0}, {"r": "CB", "d": 0.0, "l": 0.52},
		{"r": "LWB", "d": 0.36, "l": -0.9}, {"r": "DMF", "d": 0.28, "l": 0.0}, {"r": "CMF", "d": 0.48, "l": -0.38},
		{"r": "CMF", "d": 0.48, "l": 0.38}, {"r": "RWB", "d": 0.36, "l": 0.9},
		{"r": "CF", "d": 1.0, "l": -0.22}, {"r": "CF", "d": 1.0, "l": 0.22}]},
	"343": {"name": "3-4-3", "slots": [
		{"r": "GK"},
		{"r": "CB", "d": 0.0, "l": -0.52}, {"r": "CB", "d": 0.0, "l": 0.0}, {"r": "CB", "d": 0.0, "l": 0.52},
		{"r": "LWB", "d": 0.4, "l": -0.9}, {"r": "CMF", "d": 0.38, "l": -0.26}, {"r": "CMF", "d": 0.38, "l": 0.26}, {"r": "RWB", "d": 0.4, "l": 0.9},
		{"r": "LWF", "d": 0.92, "l": -0.7}, {"r": "CF", "d": 1.0, "l": 0.0}, {"r": "RWF", "d": 0.92, "l": 0.7}]},
	"532": {"name": "5-3-2", "slots": [
		{"r": "GK"},
		{"r": "LWB", "d": 0.06, "l": -0.88}, {"r": "CB", "d": 0.0, "l": -0.46}, {"r": "CB", "d": 0.0, "l": 0.0},
		{"r": "CB", "d": 0.0, "l": 0.46}, {"r": "RWB", "d": 0.06, "l": 0.88},
		{"r": "CMF", "d": 0.45, "l": -0.44}, {"r": "DMF", "d": 0.38, "l": 0.0}, {"r": "CMF", "d": 0.45, "l": 0.44},
		{"r": "CF", "d": 1.0, "l": -0.22}, {"r": "CF", "d": 1.0, "l": 0.22}]},
}
const FORMATION_ORDER := ["433", "4231", "442", "41212", "4141", "352", "343", "532"]

# ─── Lối chơi đội (Team Playstyle) ────────────────────────────────────────────
# risk     : hệ số phạt khi mất bóng (cao = an toàn)        tempo  : giây suy nghĩ của người cầm bóng
# short/lofted/through/cross/carry : nhân giá trị từng loại hành động
# retain   : điểm thưởng giữ bóng                           support: khoảng cách đồng đội hỗ trợ (m)
# run      : tần suất chạy chỗ sau lưng                     engage : vạch bắt đầu pressing (m tính từ khung thành mình)
# counter  : "" / "quick" / "long" — kiểu phản công khi đoạt bóng
# behind   : thiên hướng phất bóng vào khoảng trống sau lưng hàng thủ
const STYLES := {
	"possession": {"vi": "Kiểm soát bóng", "en": "Possession Game",
		"desc": "Chuyền ngắn kiên nhẫn, đồng đội áp sát tạo tam giác, hạn chế chuyền dài. Mất bóng là pressing lại.",
		"risk": 1.7, "tempo": 0.36, "short": 1.12, "lofted": 0.6, "through": 0.8, "cross": 0.85, "wide": 1.0,
		"carry": 0.85, "retain": 0.006, "support": 10.5, "run": 0.55, "engage": 80.0, "behind": 0.25, "counter": "", "shot": 0.85,
		"width_add": 0.0, "line_add": 1.0},
	"quick_counter": {"vi": "Phản công nhanh", "en": "Quick Counter",
		"desc": "Pressing tầm cao, đoạt bóng là lao lên tức thì bằng chuyền chọc khe và tốc độ.",
		"risk": 1.0, "tempo": 0.26, "short": 1.0, "lofted": 0.9, "through": 1.05, "cross": 1.0, "wide": 1.0,
		"carry": 1.05, "retain": 0.002, "support": 14.0, "run": 1.25, "engage": 104.0, "behind": 0.55, "counter": "quick", "shot": 1.05,
		"width_add": 0.0, "line_add": 1.0},
	"long_ball_counter": {"vi": "Phản công bóng dài", "en": "Long Ball Counter",
		"desc": "Lùi sâu chờ đối thủ dâng lên, đoạt bóng là phất dài ngay vào khoảng trống sau lưng hàng thủ.",
		"risk": 1.2, "tempo": 0.3, "short": 0.95, "lofted": 1.12, "through": 0.95, "cross": 1.0, "wide": 1.0,
		"carry": 1.0, "retain": 0.002, "support": 16.0, "run": 1.1, "engage": 48.0, "behind": 0.85, "counter": "long", "shot": 1.05,
		"width_add": 0.0, "line_add": -2.0},
	"out_wide": {"vi": "Tấn công biên", "en": "Out Wide",
		"desc": "Kéo giãn đội hình, đưa bóng ra hai cánh rồi tạt vào vòng cấm.",
		"risk": 1.25, "tempo": 0.34, "short": 1.0, "lofted": 0.95, "through": 0.8, "cross": 3.2, "wide": 1.4,
		"carry": 1.05, "retain": 0.004, "support": 14.0, "run": 0.85, "engage": 70.0, "behind": 0.35, "counter": "", "shot": 0.95,
		"width_add": 2.0, "line_add": 0.0},
	"long_ball": {"vi": "Bóng dài", "en": "Long Ball",
		"desc": "Bỏ qua tuyến giữa, phất thẳng lên tiền đạo mục tiêu và tranh bóng hai.",
		"risk": 1.1, "tempo": 0.3, "short": 0.82, "lofted": 1.9, "through": 0.9, "cross": 1.4, "wide": 1.0,
		"carry": 0.95, "retain": 0.002, "support": 16.0, "run": 0.9, "engage": 62.0, "behind": 0.8, "counter": "", "shot": 1.05,
		"width_add": 0.0, "line_add": -1.0},
}
const STYLE_ORDER := ["possession", "quick_counter", "long_ball_counter", "out_wide", "long_ball"]

# ─── Chỉ dẫn nâng cao (tối đa 2 tấn công + 2 phòng ngự, như eFootball) ─────────
const ADV := {
	"tiki_taka": {"side": "att", "vi": "Tiki-Taka", "desc": "Đồng đội áp sát người cầm bóng, ưu tiên chuyền 1 chạm."},
	"false_nine": {"side": "att", "vi": "Số 9 ảo", "desc": "Tiền đạo cắm lùi sâu kéo trung vệ ra, cầu thủ chạy cánh xâm nhập trung lộ."},
	"attacking_fullbacks": {"side": "att", "vi": "Hậu vệ biên dâng cao", "desc": "Hai hậu vệ biên lên ngang tiền vệ cánh khi tấn công."},
	"anchoring": {"side": "att", "vi": "Neo giữ", "desc": "Tiền vệ phòng ngự luôn đứng trước hàng thủ, không dâng lên."},
	"centering_targets": {"side": "att", "vi": "Dồn vòng cấm", "desc": "Bóng ở biên là thêm người xâm nhập vòng cấm, tạt nhiều hơn."},
	"gegenpress": {"side": "def", "vi": "Gegenpress", "desc": "Mất bóng là 3 người gần nhất lao vào đoạt lại ngay trong 4 giây."},
	"counter_target": {"side": "def", "vi": "Chốt phản công", "desc": "1 tiền đạo không về phòng ngự, đứng chờ để phản công."},
	"deep_line": {"side": "def", "vi": "Lùi sâu", "desc": "Hàng thủ đứng thấp hơn, chống bóng vào khoảng trống sau lưng."},
	"man_marking": {"side": "def", "vi": "Kèm người", "desc": "Hậu vệ đọc trận tốt nhất bám chặt cầu thủ tấn công nguy hiểm nhất."},
	"tight_marking": {"side": "def", "vi": "Áp sát", "desc": "Theo người sát: cắt bóng nhiều nhưng dễ phạm lỗi, dễ bị xoay người."},
	"offside_trap": {"side": "def", "vi": "Bẫy việt vị", "desc": "Hàng thủ dâng đồng loạt, bám vạch cao để bắt việt vị."},
	"swarm_box": {"side": "def", "vi": "Bịt vòng cấm", "desc": "Bị ép sâu là toàn đội lùi về bịt kín vòng cấm."},
}
const ADV_ORDER := ["tiki_taka", "false_nine", "attacking_fullbacks", "anchoring", "centering_targets",
	"gegenpress", "counter_target", "deep_line", "man_marking", "tight_marking", "offside_trap", "swarm_box"]

# ─── Thanh trượt ──────────────────────────────────────────────────────────────
const SLIDERS := [
	["line", "Hàng thủ", "Thấp: lùi sâu chống khoảng trống sau lưng · Cao: dâng ép, dễ bị chọc khe"],
	["compact", "Độ bó", "Khoảng cách hàng thủ ↔ hàng công; cao = đội hình bó gọn, hẹp"],
	["width", "Bề rộng tấn công", "Cao = dạt biên kéo giãn đối thủ"],
	["press", "Pressing", "Cường độ & số người áp sát người cầm bóng (tốn thể lực)"],
]

# ─── Playstyle cầu thủ (tên gốc eFootball) ────────────────────────────────────
# run: chạy sau lưng · box: bám vòng cấm · drop: lùi nhận bóng · wide: dạt biên · inside: bó vào trung lộ
# late: băng muộn vào vòng cấm · hole: đứng khe giữa 2 tuyến · space: tìm khoảng trống · overlap: dâng biên
# def: mức lùi về phòng ngự (0-1) · press: thêm áp sát · carry: thích dắt bóng
const PLAYSTYLES := {
	"Goal Poacher": {"vi": "Săn bàn", "desc": "Đứng sát vạch việt vị, liên tục chạy sau lưng hàng thủ.",
		"run": 1.0, "box": 0.6, "def": 0.15},
	"Fox In The Box": {"vi": "Cáo vòng cấm", "desc": "Luôn lảng vảng trong vòng cấm chờ bóng.",
		"run": 0.35, "box": 1.0, "def": 0.1},
	"Target Man": {"vi": "Tiền đạo mục tiêu", "desc": "Làm tường, nhận bóng dài và tì đè cho đồng đội băng lên.",
		"run": 0.15, "target": 1.0, "box": 0.5, "def": 0.25},
	"Deep-Lying Forward": {"vi": "Tiền đạo lùi sâu", "desc": "Lùi về giữa sân nhận bóng, làm cầu nối.",
		"run": 0.3, "drop": 1.0, "def": 0.35},
	"Dummy Runner": {"vi": "Chạy chỗ nghi binh", "desc": "Chạy chỗ liên tục kéo hậu vệ đi, mở khoảng trống cho đồng đội.",
		"run": 1.3, "decoy": 1.0, "def": 0.3},
	"Prolific Winger": {"vi": "Cánh săn bàn", "desc": "Đá cánh nhưng bó vào trong dứt điểm khi bóng tới 1/3 cuối.",
		"run": 0.75, "inside": 0.6, "def": 0.3},
	"Roaming Flank": {"vi": "Cánh tự do", "desc": "Rời biên di chuyển vào khe trung lộ (half-space).",
		"run": 0.5, "inside": 1.0, "def": 0.35},
	"Cross Specialist": {"vi": "Chuyên tạt", "desc": "Bám sát đường biên, tạt sớm và chính xác.",
		"run": 0.3, "wide": 1.0, "def": 0.45},
	"Classic No. 10": {"vi": "Số 10 cổ điển", "desc": "Đứng khe giữa hàng tiền vệ và hậu vệ đối thủ, ít phòng ngự.",
		"run": 0.1, "hole": 1.0, "def": 0.1},
	"Creative Playmaker": {"vi": "Kiến thiết sáng tạo", "desc": "Liên tục tìm khoảng trống để nhận bóng và chọc khe.",
		"run": 0.35, "space": 1.0, "def": 0.45},
	"Hole Player": {"vi": "Băng cắt khoảng trống", "desc": "Tiền vệ băng muộn vào vòng cấm khi đội tấn công.",
		"run": 0.55, "late": 1.0, "def": 0.6},
	"Box To Box": {"vi": "Con thoi", "desc": "Hoạt động khắp sân, công thủ toàn diện.",
		"run": 0.35, "btb": 1.0, "def": 0.85},
	"Orchestrator": {"vi": "Nhạc trưởng lùi sâu", "desc": "Lùi sát trung vệ để phát động, điều tiết nhịp độ.",
		"run": 0.0, "deep_pm": 1.0, "def": 0.6},
	"Anchor Man": {"vi": "Mỏ neo", "desc": "Đứng trước hàng thủ che chắn, không bao giờ dâng cao.",
		"run": 0.0, "anchor": 1.0, "def": 1.0},
	"Destroyer": {"vi": "Máy quét", "desc": "Lao vào tranh chấp, pressing quyết liệt người cầm bóng.",
		"run": 0.0, "press": 1.0, "def": 1.0},
	"Build Up": {"vi": "Trung vệ phát động", "desc": "Dạt rộng nhận bóng từ thủ môn, dẫn bóng lên khi có khoảng trống.",
		"run": 0.0, "buildup": 1.0, "def": 1.0, "carry": 0.6},
	"Extra Frontman": {"vi": "Trung vệ dâng cao", "desc": "Trung vệ dâng lên tham gia tấn công muộn.",
		"run": 0.2, "extra": 1.0, "def": 0.9},
	"Offensive Wingback": {"vi": "Biên tấn công", "desc": "Liên tục dâng cao chồng biên khi đội tấn công.",
		"run": 0.4, "overlap": 1.0, "def": 0.6},
	"Defensive Full-back": {"vi": "Biên phòng ngự", "desc": "Ở lại phía sau, khép vào thành hàng 3 khi đội tấn công.",
		"run": 0.0, "stay": 1.0, "def": 1.0},
	"Full-back Finisher": {"vi": "Biên dứt điểm", "desc": "Dâng cao rồi băng vào vòng cấm ở cột xa.",
		"run": 0.5, "overlap": 0.8, "fbf": 1.0, "def": 0.55},
	"Offensive Goalkeeper": {"vi": "Thủ môn quét", "desc": "Đứng cao, lao ra phá bóng chọc khe, phát động sớm.",
		"sweeper": 1.0},
	"Defensive Goalkeeper": {"vi": "Thủ môn bám vạch", "desc": "Bám vạch vôi, phản xạ cản phá tốt hơn trên đường biên ngang.",
		"line_gk": 1.0},
}

# ─── Độ hợp vị trí ────────────────────────────────────────────────────────────
const ROLE_FIT := {
	"GK": {"GK": 1.0},
	"CB": {"CB": 1.0, "DMF": 0.78, "LB": 0.72, "RB": 0.72},
	"LB": {"LB": 1.0, "LMF": 0.8, "RB": 0.78, "CB": 0.72},
	"RB": {"RB": 1.0, "RMF": 0.8, "LB": 0.78, "CB": 0.72},
	"LWB": {"LB": 0.97, "LMF": 0.95, "RB": 0.72, "LWF": 0.78, "RMF": 0.72},
	"RWB": {"RB": 0.97, "RMF": 0.95, "LB": 0.72, "RWF": 0.78, "LMF": 0.72},
	"DMF": {"DMF": 1.0, "CMF": 0.9, "CB": 0.76},
	"CMF": {"CMF": 1.0, "DMF": 0.9, "AMF": 0.88},
	"LMF": {"LMF": 1.0, "LWF": 0.93, "LB": 0.76, "CMF": 0.78, "RMF": 0.82},
	"RMF": {"RMF": 1.0, "RWF": 0.93, "RB": 0.76, "CMF": 0.78, "LMF": 0.82},
	"AMF": {"AMF": 1.0, "SS": 0.92, "CMF": 0.88, "CF": 0.8},
	"LWF": {"LWF": 1.0, "LMF": 0.93, "RWF": 0.86, "SS": 0.8, "CF": 0.8},
	"RWF": {"RWF": 1.0, "RMF": 0.93, "LWF": 0.86, "SS": 0.8, "CF": 0.8},
	"SS": {"SS": 1.0, "CF": 0.92, "AMF": 0.92},
	"CF": {"CF": 1.0, "SS": 0.92, "LWF": 0.78, "RWF": 0.78, "AMF": 0.76},
}
const ROLE_GROUP := {"GK": "GK", "CB": "DF", "LB": "DF", "RB": "DF", "LWB": "DF", "RWB": "DF",
	"DMF": "MF", "CMF": "MF", "LMF": "MF", "RMF": "MF", "AMF": "MF",
	"LWF": "FW", "RWF": "FW", "SS": "FW", "CF": "FW"}

static func fit(p: Dictionary, role: String) -> float:
	var tab: Dictionary = ROLE_FIT.get(role, {})
	var best := float(tab.get(String(p["pos"]), 0.5))
	for a in p["alt"]:
		var k := 0.98 if int(a[1]) >= 2 else 0.9
		best = maxf(best, float(tab.get(String(a[0]), 0.5)) * k)
	return best

static func default_tac() -> Dictionary:
	return {"fm": "433", "style": "possession", "adv": [], "line": 5, "compact": 5, "width": 5, "press": 5}

static func slots(fm: String) -> Array:
	return FORMATIONS[fm]["slots"]

## Xếp đội hình tự động: trả mảng 11 chỉ số cầu thủ trong `players` theo thứ tự slot.
static func auto_lineup(players: Array, fm: String, exclude: Array = []) -> Array:
	var sl: Array = slots(fm)
	var res: Array = []
	res.resize(sl.size())
	res.fill(-1)
	var used := {}
	for e in exclude:
		used[e] = true
	# Slot khó tìm người trước
	var order: Array = range(sl.size())
	order.sort_custom(func(a: int, b: int) -> bool:
		return _cands(players, String(sl[a]["r"])) < _cands(players, String(sl[b]["r"])))
	for si in order:
		var role := String(sl[si]["r"])
		var best := -1
		var bv := -1.0
		for i in players.size():
			if used.has(i):
				continue
			var v := _score(players[i], role)
			if v > bv:
				bv = v
				best = i
		res[si] = best
		if best >= 0:
			used[best] = true
	# Cải thiện bằng đổi chỗ từng cặp
	var improved := true
	var guard := 0
	while improved and guard < 6:
		improved = false
		guard += 1
		for a in sl.size():
			for b in range(a + 1, sl.size()):
				if res[a] < 0 and res[b] < 0:
					continue
				var ra := String(sl[a]["r"])
				var rb := String(sl[b]["r"])
				if (res[a] < 0 and rb == "GK") or (res[b] < 0 and ra == "GK"):
					continue
				var cur := (_score(players[res[a]], ra) if res[a] >= 0 else 0.0) + (_score(players[res[b]], rb) if res[b] >= 0 else 0.0)
				var sw := (_score(players[res[b]], ra) if res[b] >= 0 else 0.0) + (_score(players[res[a]], rb) if res[a] >= 0 else 0.0)
				if sw > cur + 0.01:
					var t: int = res[a]
					res[a] = res[b]
					res[b] = t
					improved = true
		# Thử thay bằng người ngoài
		for a in sl.size():
			var ra := String(sl[a]["r"])
			for i in players.size():
				if used.has(i):
					continue
				var cur_s := _score(players[res[a]], ra) if res[a] >= 0 else -1.0
				if _score(players[i], ra) > cur_s + 0.01:
					if res[a] >= 0:
						used.erase(res[a])
					res[a] = i
					used[i] = true
					improved = true
	return res

static func _score(p: Dictionary, role: String) -> float:
	var f := fit(p, role)
	return float(p["ovr"]) * pow(f, 3.0)

static func _cands(players: Array, role: String) -> int:
	var n := 0
	for p in players:
		if fit(p, role) >= 0.95:
			n += 1
	return n
