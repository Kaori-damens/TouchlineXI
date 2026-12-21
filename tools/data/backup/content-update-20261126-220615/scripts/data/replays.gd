class_name Replays
extends RefCounted

## Xem lại trận: mã trận + lịch sử trận gần đây (user://replays.json).
## Mã trận "TXI-<đội nhà>-<đội khách>-<seed>-<giây/hiệp>-<s|c>" (s = 2 HLV máy, c = bạn chỉ đạo đội nhà).
## Trận 2 HLV máy: chỉ cần mã là phát lại y hệt (trận tất định theo seed). Trận bạn chỉ đạo: cần nhật ký thao tác
## (Match.cmd_log — đổi chiến thuật / thay người theo tick) lưu trong lịch sử trên máy này.

const PATH := "user://replays.json"
const MAX_KEEP := 40

static func code_of(home: String, away: String, seed: int, half: float, spectate: bool) -> String:
	return "TXI-%s-%s-%d-%d-%s" % [home, away, seed, int(round(half)), "s" if spectate else "c"]

## Đọc mã → {home, away, seed, half, spectate}; rỗng nếu sai định dạng / không có đội.
static func parse(code: String) -> Dictionary:
	var parts := code.strip_edges().split("-")
	if parts.size() != 6 or parts[0] != "TXI" or not parts[3].is_valid_int() or not parts[4].is_valid_int():
		return {}
	if DB.club(parts[1]).is_empty() or DB.club(parts[2]).is_empty():
		return {}
	return {"code": code.strip_edges(), "home": parts[1], "away": parts[2], "seed": int(parts[3]), "half": float(parts[4]), "spectate": parts[5] != "c"}

static func load_all() -> Array:
	if not FileAccess.file_exists(PATH):
		return []
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return []
	var d: Variant = JSON.parse_string(f.get_as_text())
	return d if d is Array else []

static func find(code: String) -> Dictionary:
	for r in load_all():
		if String((r as Dictionary).get("code", "")) == code:
			return r
	return {}

## Lưu trận vừa đá vào đầu danh sách (trùng mã thì thay bản cũ), giữ tối đa MAX_KEEP trận.
static func save(rec: Dictionary) -> void:
	var all := load_all()
	for i in range(all.size() - 1, -1, -1):
		if String((all[i] as Dictionary).get("code", "")) == String(rec["code"]):
			all.remove_at(i)
	all.push_front(rec)
	while all.size() > MAX_KEEP:
		all.pop_back()
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(all))

## Bản ghi đầy đủ của 1 trận (để xem lại kể cả trận bạn chỉ đạo).
static func record_of(main: Main, m: Match) -> Dictionary:
	var H: MTeam = m.teams[0]
	var A: MTeam = m.teams[1]
	return {
		"code": m.code, "home": main.home_key, "away": main.away_key, "seed": m.seed, "half": Cfg.HALF_SECONDS,
		"spectate": main.spectate, "names": [H.name, A.name], "short": [H.short, A.short], "score": [H.score, A.score],
		"date": Time.get_datetime_string_from_system(false, true).substr(5, 11),
		"htac": m.rec_setup.get("htac", {}), "lineup": m.rec_setup.get("lineup", []), "cmds": m.cmd_log,
	}

static func copy(code: String) -> void:
	DisplayServer.clipboard_set(code)
