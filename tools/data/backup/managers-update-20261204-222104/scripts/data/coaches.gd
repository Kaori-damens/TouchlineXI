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

static func valid(id: String) -> String:
	return id if DEFS.has(id) else "auto"

static func title(id: String) -> String:
	return String(DEFS[valid(id)]["name"])

static func tactic(base: Dictionary, id: String) -> Dictionary:
	var t := base.duplicate(true)
	id = valid(id)
	t["coach"] = id
	if id != "auto":
		for k in ["style", "press", "line", "compact", "width", "adv"]:
			t[k] = DEFS[id][k].duplicate() if k == "adv" else DEFS[id][k]
	return t
