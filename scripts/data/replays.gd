class_name Replays
extends RefCounted

## Xem lại trận: mã trận + lịch sử trận gần đây (user://replays.json).
## Mã trận "TXI-<đội nhà>-<đội khách>-<seed>-<giây/hiệp>-<s|c>" (s = 2 HLV máy, c = bạn chỉ đạo đội nhà).
## Trận 2 HLV máy: chỉ cần mã là phát lại y hệt (trận tất định theo seed). Trận bạn chỉ đạo: cần nhật ký thao tác
## (Match.cmd_log — đổi chiến thuật / thay người theo tick) lưu trong lịch sử trên máy này.

static var path := "user://replays.json"
const MAX_KEEP := 40

static func code_of(home: String, away: String, seed: int, half: float, spectate: bool, hcoach := "auto", acoach := "auto") -> String:
	var code := "TXI-%s-%s-%d-%d-%s" % [home, away, seed, int(round(half)), "s" if spectate else "c"]
	if hcoach != "auto" or acoach != "auto":
		code += "-%s-%s" % [Coaches.valid(hcoach), Coaches.valid(acoach)]
	if Cfg.FLAIR:
		code += "-f1"
	if Cfg.FLAIR and Cfg.BALL_MODEL_VERSION >= 2:
		code += "-b2"
	return code + "-g4"

## Đọc mã → {home, away, seed, half, spectate}; rỗng nếu sai định dạng / không có đội.
static func parse(code: String) -> Dictionary:
	var parts := code.strip_edges().split("-")
	var gameplay_version := 1
	if parts.size() > 0 and parts[-1] in ["g2", "g3", "g4"]:
		gameplay_version = int(parts[-1].substr(1))
		parts.remove_at(parts.size() - 1)
	var ball_model := 1
	if parts.size() > 0 and parts[-1] == "b2":
		ball_model = 2
		parts.remove_at(parts.size() - 1)
	var flair := false
	if parts.size() > 0 and ["f0", "f1"].has(parts[-1]):
		flair = parts[-1] == "f1"
		parts.remove_at(parts.size() - 1)
	if (parts.size() != 6 and parts.size() != 8) or parts[0] != "TXI" or not parts[3].is_valid_int() or not parts[4].is_valid_int():
		return {}
	if DB.club(parts[1]).is_empty() or DB.club(parts[2]).is_empty():
		return {}
	if int(parts[3]) < 0 or int(parts[4]) <= 0 or not ["s", "c"].has(parts[5]):
		return {}
	if parts.size() == 8 and (not Coaches.exists(parts[6]) or not Coaches.exists(parts[7])):
		return {}
	return {"gameplay_version": gameplay_version, "gameplay_v2": gameplay_version >= 2, "ball_model": ball_model, "flair": flair, "hcoach": parts[6] if parts.size() == 8 else "auto", "acoach": parts[7] if parts.size() == 8 else "auto", "code": code.strip_edges(), "home": parts[1], "away": parts[2], "seed": int(parts[3]), "half": float(parts[4]), "spectate": parts[5] != "c"}

static func load_all() -> Array:
	if not FileAccess.file_exists(path):
		return []
	var f := FileAccess.open(path, FileAccess.READ)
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
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(all))

## Bản ghi đầy đủ của 1 trận (để xem lại kể cả trận bạn chỉ đạo).
static func record_of(main: Main, m: Match) -> Dictionary:
	var H: MTeam = m.teams[0]
	var A: MTeam = m.teams[1]
	return {
		"gameplay_version": m.gameplay_version, "gameplay_v2": m.gameplay_v2, "code": m.code, "home": main.home_key, "away": main.away_key, "seed": m.seed, "half": Cfg.HALF_SECONDS,
		"spectate": main.spectate, "names": [H.name, A.name], "short": [H.short, A.short], "score": [H.score, A.score],
		"date": Time.get_datetime_string_from_system(false, true).substr(5, 11),
		"hcoach": m.rec_setup.get("hcoach", "auto"), "acoach": m.rec_setup.get("acoach", "auto"), "duration": m.time, "flair": m.flair_enabled, "ball_model": m.ball_model_version,
		"series": m.rec_setup.get("series", {}),
		"atac": m.rec_setup.get("atac", {}), "highlights": Highlights.collect(m),
		"htac": m.rec_setup.get("htac", {}), "lineup": m.rec_setup.get("lineup", []), "cmds": m.cmd_log,
	}

static func copy(code: String) -> void:
	DisplayServer.clipboard_set(code)
