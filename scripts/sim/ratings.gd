class_name Ratings
extends RefCounted

## Điểm trận kiểu eFootball/FIFA (thang 10). `live()` dùng cho HUD, `finalize()` lúc hết trận.

static func live(m: Match, p: MPlayer) -> float:
	var s: Dictionary = p.st
	var r := 6.0
	r += int(s["g"]) * 1.0 + int(s["a"]) * 0.6 + int(s["kp"]) * 0.15 + int(s["sh_on"]) * 0.1
	r += int(s["pas_ok"]) * 0.012 - (int(s["pas"]) - int(s["pas_ok"])) * 0.035
	r += int(s["tkl_ok"]) * 0.12 + int(s["int"]) * 0.08 + int(s["drb_ok"]) * 0.06 + int(s["blk"]) * 0.12
	r += int(s["saves"]) * 0.3 - int(s["fouls"]) * 0.1 - p.yellow * 0.3
	if p.sent_off:
		r -= 1.5
	var opp: MTeam = m.teams[1 - p.team]
	if p.is_gk:
		r -= opp.score * 0.3
	elif p.group() == "DF":
		r -= opp.score * 0.12
	return clampf(r, 3.0, 10.0)

static func finalize(m: Match, p: MPlayer) -> void:
	var r := live(m, p)
	var T: MTeam = m.teams[p.team]
	var O: MTeam = m.teams[1 - p.team]
	if T.score > O.score:
		r += 0.3
	elif T.score < O.score:
		r -= 0.2
	if O.score == 0 and float(p.st["min"]) >= 60.0 and (p.is_gk or p.group() == "DF"):
		r += 0.5
	p.rating = clampf(r, 3.0, 10.0)
