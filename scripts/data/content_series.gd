class_name ContentSeries
extends RefCounted

## Tiến trình sản xuất series. Mỗi lịch đấu có seed và kết quả riêng, ghi nhận đúng một lần.
static var path := "user://content_series.json"

static func load_all() -> Array:
	if not FileAccess.file_exists(path):
		return []
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return []
	var data: Variant = JSON.parse_string(f.get_as_text())
	return data if data is Array else []

static func save_all(all: Array) -> bool:
	var temporary := path + ".tmp"
	var f := FileAccess.open(temporary, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(all, "\t"))
	f.flush()
	f.close()
	return DirAccess.rename_absolute(temporary, path) == OK

static func create(title_: String, mode: String, clubs: Array, coaches: Dictionary, half: float, seed_: int) -> Dictionary:
	var keys: Array = []
	for key in clubs:
		if not DB.club(String(key)).is_empty() and not keys.has(key):
			keys.append(key)
	if keys.size() < 2 or keys.size() > 8 or not ["league", "tour", "rematch"].has(mode):
		return {}
	var fixtures: Array = []
	if mode == "league":
		for i in keys.size():
			for j in range(i + 1, keys.size()):
				fixtures.append({"home": keys[i] if (i + j) % 2 == 0 else keys[j], "away": keys[j] if (i + j) % 2 == 0 else keys[i]})
	elif mode == "tour":
		for i in range(1, keys.size()):
			fixtures.append({"home": keys[0], "away": keys[i]})
	else:
		keys = [keys[0], keys[1]]
		fixtures = [{"home": keys[0], "away": keys[1]}, {"home": keys[1], "away": keys[0]}]
	for i in fixtures.size():
		fixtures[i]["seed"] = seed_ + i
	return {"id": "%d-%d" % [Time.get_unix_time_from_system(), Time.get_ticks_usec()], "title": title_.strip_edges() if title_.strip_edges() != "" else "Series mới",
		"mode": mode, "clubs": keys, "coaches": coaches.duplicate(), "half": half, "fixtures": fixtures}

static func next_index(series: Dictionary) -> int:
	for i in series.get("fixtures", []).size():
		if not (series["fixtures"][i] as Dictionary).has("score"):
			return i
	return -1

static func record(id: String, index: int, rec: Dictionary) -> bool:
	var all := load_all()
	for s: Dictionary in all:
		if String(s.get("id", "")) != id or index < 0 or index >= s["fixtures"].size():
			continue
		var f: Dictionary = s["fixtures"][index]
		if f.has("score") or String(f["home"]) != String(rec["home"]) or String(f["away"]) != String(rec["away"]) or int(f["seed"]) != int(rec["seed"]):
			return false
		f["score"] = rec["score"].duplicate()
		f["code"] = rec["code"]
		f["rec"] = rec.duplicate(true)
		return save_all(all)
	return false

static func standings(s: Dictionary) -> Array:
	var rows := {}
	for key in s["clubs"]:
		rows[key] = {"key": key, "played": 0, "win": 0, "draw": 0, "loss": 0, "gf": 0, "ga": 0, "pts": 0}
	for f: Dictionary in s["fixtures"]:
		if not f.has("score"):
			continue
		for t in 2:
			var r: Dictionary = rows[f["home"] if t == 0 else f["away"]]
			var a := int(f["score"][t])
			var b := int(f["score"][1 - t])
			r["played"] += 1
			r["gf"] += a
			r["ga"] += b
			r["win" if a > b else ("draw" if a == b else "loss")] += 1
			r["pts"] += 3 if a > b else (1 if a == b else 0)
	var result: Array = rows.values()
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		for k in ["pts", "gd", "gf"]:
			var av := int(a["gf"]) - int(a["ga"]) if k == "gd" else int(a[k])
			var bv := int(b["gf"]) - int(b["ga"]) if k == "gd" else int(b[k])
			if av != bv:
				return av > bv
		return String(a["key"]) < String(b["key"]))
	return result
