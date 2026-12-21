class_name Coaches
extends RefCounted

## Hồ sơ HLV dùng chung cho trận đơn, series, replay và công cụ quay.
const ORDER := ["auto", "bold", "pragmatic", "control"]
const DEFS := {
	"auto": {"name": "Bản sắc đội gốc", "desc": "Giữ chiến thuật và tính cách hiện có của đội.", "bold": 0.0},
	"bold": {"name": "Liều lĩnh", "desc": "Ép cao, đoạt bóng nhanh; chấp nhận khoảng trống sau lưng.", "bold": 0.65,
		"style": "quick_counter", "press": 8, "line": 8, "compact": 6, "width": 7, "adv": ["attacking_fullbacks", "gegenpress"]},
	"pragmatic": {"name": "Thực dụng", "desc": "Khối thấp, chờ phản công; bảo vệ lợi thế sớm hơn.", "bold": -0.65,
		"style": "long_ball_counter", "press": 4, "line": 3, "compact": 8, "width": 5, "adv": ["anchoring", "deep_line", "counter_target"]},
	"control": {"name": "Kiểm soát", "desc": "Chuyền ngắn, phối hợp và kéo giãn đối thủ; biết tăng tốc khi cần bàn.", "bold": 0.1,
		"style": "possession", "press": 6, "line": 6, "compact": 7, "width": 7, "adv": ["tiki_taka", "anchoring", "gegenpress"]},
}

const PROFILES := {
	"possession": {"bold": 0.1, "press": 6, "line": 6, "compact": 7, "width": 7, "adv": ["tiki_taka", "anchoring"]},
	"quick_counter": {"bold": 0.65, "press": 8, "line": 8, "compact": 6, "width": 7, "adv": ["attacking_fullbacks", "gegenpress"]},
	"long_ball_counter": {"bold": -0.65, "press": 4, "line": 3, "compact": 8, "width": 5, "adv": ["anchoring", "deep_line", "counter_target"]},
	"out_wide": {"bold": 0.25, "press": 6, "line": 6, "compact": 6, "width": 9, "adv": ["attacking_fullbacks"]},
	"long_ball": {"bold": -0.25, "press": 5, "line": 4, "compact": 7, "width": 5, "adv": ["counter_target"]}
}
static var _cards: Dictionary = {}
static var _loaded := false

static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://data/managers.json"))
	if not data is Array:
		push_error("Không đọc được bộ thẻ HLV")
		return
	for card: Dictionary in data:
		var d: Dictionary = card.duplicate(true)
		d.merge(PROFILES[d["style"]], true)
		d["desc"] = "Sở trường: " + String(Tac.STYLES[d["style"]]["vi"]) + ". Điều chỉnh đội hình và pressing theo diễn biến."
		_cards[d["id"]] = d

static func order() -> Array:
	_ensure()
	return ["auto"] + _cards.keys() + ["bold", "pragmatic", "control"]

static func is_card(id: String) -> bool:
	_ensure()
	return _cards.has(id)

static func exists(id: String) -> bool:
	return DEFS.has(id) or is_card(id)

static func definition(id: String) -> Dictionary:
	_ensure()
	return _cards[id] if _cards.has(id) else DEFS.get(id, DEFS["auto"])

static func style_title(id: String) -> String:
	var d := definition(id)
	return I18n.style_name(String(d["style"])) if d.has("style") else I18n.t("Theo bản sắc đội", "Club Identity")

static func valid(id: String) -> String:
	return id if exists(id) else "auto"

static func title(id: String) -> String:
	var vid := valid(id)
	match vid:
		"auto": return I18n.t("Bản sắc đội gốc", "Club Identity")
		"bold": return I18n.t("Liều lĩnh", "High-Risk Aggressor")
		"pragmatic": return I18n.t("Thực dụng", "Pragmatic Strategist")
		"control": return I18n.t("Kiểm soát", "Control Maestro")
	return String(definition(id)["name"])

static func desc(id: String) -> String:
	var vid := valid(id)
	match vid:
		"auto": return I18n.t("Giữ chiến thuật và tính cách hiện có của đội.", "Keeps the club's default tactics and identity.")
		"bold": return I18n.t("Ép cao, đoạt bóng nhanh; chấp nhận khoảng trống sau lưng.", "High press, aggressive ball recovery; accepts space behind the line.")
		"pragmatic": return I18n.t("Khối thấp, chờ phản công; bảo vệ lợi thế sớm hơn.", "Compact low block looking to counter; protects leads earlier.")
		"control": return I18n.t("Chuyền ngắn, phối hợp và kéo giãn đối thủ; biết tăng tốc khi cần bàn.", "Patient short passing to stretch the opponent; accelerates when chasing a goal.")
	var d := definition(id)
	if d.has("style"):
		return I18n.tf("Sở trường: %s. Điều chỉnh đội hình và pressing theo diễn biến.", "Specialty: %s. Adapts shape and pressing to match flow.", [I18n.style_name(String(d["style"]))])
	return String(d.get("desc", ""))

static func tactic(base: Dictionary, id: String) -> Dictionary:
	var t := base.duplicate(true)
	id = valid(id)
	t["coach"] = id
	if id != "auto":
		for k in ["style", "press", "line", "compact", "width", "adv"]:
			t[k] = definition(id)[k].duplicate() if k == "adv" else definition(id)[k]
	return t
