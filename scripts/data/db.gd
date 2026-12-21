class_name DB
extends RefCounted

## Đọc data/clubs.json (sinh bằng tools/data/build_clubs.py từ thẻ eFootball).

static var clubs: Array = []
static var _loaded := false

const STAT_NAMES := {
	"oaw": "Chạy chỗ tấn công", "bct": "Khống chế bóng", "dri": "Rê bóng", "tpo": "Giữ bóng chặt",
	"lpa": "Chuyền sệt", "lof": "Chuyền bổng", "fin": "Dứt điểm", "hea": "Đánh đầu",
	"spk": "Đá phạt", "cur": "Độ xoáy", "spd": "Tốc độ", "acc": "Tăng tốc",
	"kpw": "Lực sút", "jmp": "Bật nhảy", "phy": "Tì đè", "bal": "Thăng bằng",
	"sta": "Thể lực", "daw": "Đọc tình huống phòng ngự", "bwi": "Tranh bóng", "trb": "Lùi về phòng ngự",
	"agg": "Quyết liệt", "gaw": "TM: Chọn vị trí", "gca": "TM: Bắt bóng", "gcl": "TM: Phá bóng",
	"gre": "TM: Phản xạ", "gra": "TM: Tầm với",
}

const STAT_GROUPS := [
	["Tấn công", ["oaw", "fin", "hea", "kpw", "cur", "spk"]],
	["Kỹ thuật", ["bct", "dri", "tpo", "lpa", "lof"]],
	["Thể chất", ["spd", "acc", "phy", "bal", "jmp", "sta"]],
	["Phòng ngự", ["daw", "bwi", "trb", "agg"]],
	["Thủ môn", ["gaw", "gca", "gcl", "gre", "gra"]],
]

static func ensure() -> void:
	if _loaded:
		return
	var f := FileAccess.open("res://data/clubs.json", FileAccess.READ)
	if f == null:
		push_error("Không mở được data/clubs.json")
		return
	var d: Variant = JSON.parse_string(f.get_as_text())
	if d is Dictionary:
		clubs = (d as Dictionary)["clubs"]
	_loaded = true

static func club(key: String) -> Dictionary:
	ensure()
	for c in clubs:
		if String(c["key"]) == key:
			return c
	return {}

static func short_name(full: String) -> String:
	var parts := full.split(" ", false)
	if parts.size() <= 1:
		return full
	var last := parts[parts.size() - 1]
	if last == "Gaucho":
		return parts[parts.size() - 2]
	# Tiền tố họ kiểu Hà Lan / Bồ Đào Nha: "van Basten", "van der Sar", "de Jong"
	var i := parts.size() - 2
	while i >= 1 and ["van", "der", "de", "den", "da", "dos", "di"].has(parts[i]):
		i -= 1
	if i < parts.size() - 2:
		return " ".join(parts.slice(i + 1))
	# Tên kiểu "Vinicius Junior" / "De Jong": giữ 2 chữ cuối nếu chữ cuối ngắn
	if last.length() <= 3 or ["Junior", "Jr.", "Silva", "Santos"].has(last):
		return parts[parts.size() - 2] + " " + last
	return last
