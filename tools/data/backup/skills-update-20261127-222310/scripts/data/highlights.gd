class_name Highlights
extends RefCounted

const WEIGHTS := {"goal": 100, "post": 85, "special": 75, "save": 60, "block": 55, "penalty": 65, "tactic": 30}

static func frame(m: Match) -> Dictionary:
	var players: Array = []
	for p: MPlayer in m.on:
		players.append([p.pos.x, p.pos.y, p.team, p.num])
	return {"players": players, "ball": [m.ball.pos.x, m.ball.pos.y]}

static func collect(m: Match) -> Array:
	var result: Array = []
	for e: Dictionary in m.events:
		var kind := String(e["kind"])
		if not WEIGHTS.has(kind):
			continue
		var t := float(e["t"])
		# Gom các sự kiện gần nhau thành một pha; bàn thắng được ưu tiên làm tiêu đề.
		var item: Dictionary = {}
		if not result.is_empty() and t - float(result[-1]["tg"]) < 5.0 and int(result[-1]["half"]) == int(e.get("half", 1)):
			item = result[-1]
			item["until"] = minf(m.time, t + 2.0)
		else:
			item = {"frm": maxf(0.0, t - 9.0), "until": minf(m.time, t + 2.0), "tg": t, "half": e.get("half", 1), "weight": -1}
			result.append(item)
		if int(WEIGHTS[kind]) > int(item["weight"]):
			item.merge({"title": e["text"], "min": e["min"], "kind": kind, "weight": WEIGHTS[kind], "frame": e.get("frame", {}), "tg": t}, true)
	return result

static func write_job(rec: Dictionary, items: Array, out_dir: String, replay: bool) -> String:
	DirAccess.make_dir_recursive_absolute(out_dir)
	var file := out_dir.path_join("job_%d.json" % Time.get_ticks_msec())
	var f := FileAccess.open(file, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string(JSON.stringify({"record": rec, "items": items, "out_dir": out_dir, "replay": replay, "audio": Cfg.CONTENT_AUDIO}, "\t"))
	return file
