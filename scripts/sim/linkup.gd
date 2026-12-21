class_name Linkup
extends RefCounted

## Link-up Play của thẻ HLV: ghép cặp Centerpiece ↔ Keyman theo playstyle + nhóm vị trí linh hoạt,
## khuếch đại chạy chỗ, chọn đường chuyền, sai số chuyền và pressing đúng kịch bản của từng HLV.

const POS_EQUIV := {
	"CF": ["CF", "SS"],
	"SS": ["SS", "CF", "AMF"],
	"LWF": ["LWF", "RWF", "LMF", "RMF"],
	"RWF": ["RWF", "LWF", "RMF", "LMF"],
	"LMF": ["LMF", "RMF", "LWF", "RWF"],
	"RMF": ["RMF", "LMF", "RWF", "LWF"],
	"AMF": ["AMF", "SS", "CMF"],
	"CMF": ["CMF", "DMF", "AMF"],
	"DMF": ["DMF", "CMF"],
	"LB": ["LB", "RB", "LWB", "RWB"],
	"RB": ["RB", "LB", "RWB", "LWB"],
	"LWB": ["LWB", "RWB", "LB", "RB"],
	"RWB": ["RWB", "LWB", "RB", "LB"],
	"CB": ["CB"],
	"GK": ["GK"],
}

const FAMILY_VI := {
	"over_top": "Chuyền bổng vượt tuyến",
	"diag_long": "Chuyền dài chuyển cánh chéo",
	"breakthrough": "Chọc khe xuyên tuyến",
	"cut_in": "Ban bật 1-2 cắt vào trong",
	"centring": "Dạt biên tạt / căng ngang sớm",
	"shadow": "Làm tường lùi sâu & băng khe",
	"press2": "Bộ đôi máy quét kẹp pressing",
}

const FAMILY_EN := {
	"over_top": "Over-the-Top Direct Ball",
	"diag_long": "Diagonal Long Switch",
	"breakthrough": "Line-Breaking Through Pass",
	"cut_in": "1-2 Cut-Inside Combination",
	"centring": "Wide Early Cross / Cutback",
	"shadow": "Deep Wall Link & Channel Run",
	"press2": "Two-Man Pressing Trap",
}

static func family_label(fam: String) -> String:
	if I18n.is_en():
		return String(FAMILY_EN.get(fam, ""))
	return String(FAMILY_VI.get(fam, ""))

static func role_score(role: String, allowed: Array) -> int:
	if allowed.has(role):
		return 2
	for req_v in allowed:
		var req := String(req_v)
		var grp: Array = POS_EQUIV.get(req, [req])
		if grp.has(role):
			return 1
	return 0

static func family_of(link_name: String) -> String:
	if link_name.begins_with("Over-the-Top"):
		return "over_top"
	if link_name.begins_with("Diagonal Long"):
		return "diag_long"
	if link_name.begins_with("Breakthrough"):
		return "breakthrough"
	if link_name.begins_with("1-2 Cut-in"):
		return "cut_in"
	if link_name.begins_with("Aggressive Centring"):
		return "centring"
	if link_name.begins_with("Shadow Link"):
		return "shadow"
	if link_name.begins_with("2-Man Press"):
		return "press2"
	return ""

static func _pick_player(players: Array, style: String, allowed: Array, exclude: MPlayer = null) -> MPlayer:
	var best: MPlayer = null
	var best_key := -1
	for p: MPlayer in players:
		if p == exclude or p.ps != style:
			continue
		var rs := role_score(p.role, allowed)
		if rs <= 0:
			continue
		var key := rs * 1000 + p.ovr()
		if key > best_key or (key == best_key and best != null and p.id < best.id):
			best_key = key
			best = p
	return best

static func refresh(T: MTeam) -> void:
	T.linkups = []
	if not Cfg.COACH_LINKUP:
		return
	var cid := String(T.tac.get("coach", "auto"))
	if not Coaches.is_card(cid):
		return
	var on_p := T.on_pitch()
	var defs: Array = Coaches.definition(cid).get("linkups", [])
	for lv in defs:
		var link: Dictionary = lv
		var cp_spec: Dictionary = link["centerpiece"]
		var km_spec: Dictionary = link["keyman"]
		var cp := _pick_player(on_p, String(cp_spec["style"]), cp_spec["positions"])
		var km := _pick_player(on_p, String(km_spec["style"]), km_spec["positions"], cp)
		if cp != null and km != null:
			var lname := String(link["name"])
			T.linkups.append({
				"id": int(link["id"]),
				"name": lname,
				"family": family_of(lname),
				"defensive": bool(link.get("defensive", false)),
				"cp": cp,
				"km": km,
			})

static func active_links(T: MTeam) -> Array:
	return T.linkups if Cfg.COACH_LINKUP else []

static func is_member(T: MTeam, p: MPlayer) -> bool:
	if not Cfg.COACH_LINKUP or p == null:
		return false
	for lkv in T.linkups:
		var lk: Dictionary = lkv
		if lk["cp"] == p or lk["km"] == p:
			return true
	return false

static func find_family(T: MTeam, fam: String) -> Dictionary:
	if not Cfg.COACH_LINKUP:
		return {}
	for lkv in T.linkups:
		var lk: Dictionary = lkv
		if String(lk["family"]) == fam:
			return lk
	return {}

static func pair_for(T: MTeam, a: MPlayer, b: MPlayer) -> Dictionary:
	if not Cfg.COACH_LINKUP or a == null or b == null:
		return {}
	for lkv in T.linkups:
		var lk: Dictionary = lkv
		var cp: MPlayer = lk["cp"]
		var km: MPlayer = lk["km"]
		if cp == a and km == b:
			return lk
		var fam := String(lk["family"])
		if ["cut_in", "shadow", "press2"].has(fam) and cp == b and km == a:
			return lk
	return {}

static func run_mult(T: MTeam, carrier: MPlayer, runner: MPlayer) -> float:
	var lk := pair_for(T, carrier, runner)
	if lk.is_empty():
		return 1.0
	match String(lk["family"]):
		"over_top", "breakthrough":
			return 2.2
		"shadow":
			return 2.0
		"diag_long":
			return 1.7
		"cut_in":
			return 1.4
	return 1.0

static func pass_bonus(T: MTeam, p: MPlayer, q: MPlayer, pass_kind: String, to_space: bool, diag_y := 0.0) -> Dictionary:
	var out := {"mult": 1.0, "err_k": 1.0, "link": {}}
	var lk := pair_for(T, p, q)
	if lk.is_empty() or bool(lk["defensive"]):
		return out
	var fam := String(lk["family"])
	match fam:
		"over_top":
			if pass_kind == "lofted" and to_space:
				return {"mult": 1.48, "err_k": 0.80, "link": lk}
		"diag_long":
			if (pass_kind == "lofted" or pass_kind == "pass") and diag_y >= 14.0:
				return {"mult": 1.42, "err_k": 0.82, "link": lk}
		"breakthrough":
			if pass_kind == "through":
				return {"mult": 1.45, "err_k": 0.80, "link": lk}
		"cut_in":
			if pass_kind == "pass" or pass_kind == "through":
				return {"mult": 1.38, "err_k": 0.85, "link": lk}
		"centring":
			if (pass_kind == "cross" or pass_kind == "cutback") and lk["cp"] == p:
				return {"mult": 1.45, "err_k": 0.80, "link": lk}
		"shadow":
			if pass_kind == "pass" or pass_kind == "through":
				return {"mult": 1.40, "err_k": 0.84, "link": lk}
	return out

static func on_trigger(m: Match, p: MPlayer, q: MPlayer, link: Dictionary) -> void:
	if link.is_empty() or not Cfg.COACH_LINKUP:
		return
	var T: MTeam = m.teams[p.team]
	var fam := String(link["family"])
	var lname := String(link["name"])
	T.stats["linkups"] = int(T.stats.get("linkups", 0)) + 1
	m.dbgc("linkup_" + fam)
	if m.time >= T.linkup_fx_until:
		T.linkup_fx_until = m.time + 4.5
		m.fx.append({"kind": "linkup", "a": p, "b": q, "text": lname, "team": p.team, "life": 2.0, "age": 0.0})
	if m.time >= T.linkup_ev_until:
		T.linkup_ev_until = m.time + 18.0
		m._ev("combo", p.team, "🔗 Link-up %s: %s phối hợp cùng %s!" % [lname, p.short, q.short], p)

static func _pick_card_in_slots(cards: Array, xi_idx: Array, sl: Array, style: String, allowed: Array, excl_idx := -1) -> Dictionary:
	var best_idx := -1
	var best_role := ""
	var best_key := -1
	for si in mini(xi_idx.size(), sl.size()):
		var ci := int(xi_idx[si])
		if ci < 0 or ci >= cards.size() or ci == excl_idx:
			continue
		var c: Dictionary = cards[ci]
		if String(c.get("style", "")) != style:
			continue
		var role := String((sl[si] as Dictionary)["r"])
		var rs := role_score(role, allowed)
		if rs <= 0:
			continue
		var key := rs * 1000 + int(c.get("ovr", 70))
		if key > best_key or (key == best_key and best_idx >= 0 and String(c["id"]) < String((cards[best_idx] as Dictionary)["id"])):
			best_key = key
			best_idx = ci
			best_role = role
	return {"idx": best_idx, "role": best_role}

static func _pick_card_in_squad(cards: Array, style: String, allowed: Array, excl_idx := -1) -> Dictionary:
	var best_idx := -1
	var best_role := ""
	var best_key := -1
	for ci in cards.size():
		if ci == excl_idx:
			continue
		var c: Dictionary = cards[ci]
		if String(c.get("style", "")) != style:
			continue
		var roles: Array = [String(c["pos"])]
		for sp in c.get("pos2", []):
			roles.append(String(sp))
		var top_rs := 0
		var top_r := ""
		for rv in roles:
			var r := String(rv)
			var rs := role_score(r, allowed)
			if rs > top_rs:
				top_rs = rs
				top_r = r
		if top_rs <= 0:
			continue
		var key := top_rs * 1000 + int(c.get("ovr", 70))
		if key > best_key or (key == best_key and best_idx >= 0 and String(c["id"]) < String((cards[best_idx] as Dictionary)["id"])):
			best_key = key
			best_idx = ci
			best_role = top_r
	return {"idx": best_idx, "role": best_role}

## Xem trước khả năng kích hoạt Link-up trên thẻ HLV với đội đang chọn (chỉ đọc, không sửa club).
static func preview_for_club(coach_id: String, club: Dictionary) -> Array:
	if not Coaches.is_card(coach_id) or club.is_empty():
		return []
	var cards: Array = club.get("players", [])
	var tac: Dictionary = club.get("tac", {})
	var fm := String(tac.get("fm", "433"))
	var sl: Array = Tac.slots(fm)
	var xi_idx: Array = []
	if club.has("xi"):
		for id_ in club["xi"]:
			for i in cards.size():
				if String((cards[i] as Dictionary)["id"]) == String(id_):
					xi_idx.append(i)
	if xi_idx.size() != sl.size():
		xi_idx = Tac.auto_lineup(cards, fm)
	var out: Array = []
	for lv in Coaches.definition(coach_id).get("linkups", []):
		var link: Dictionary = lv
		var lname := String(link["name"])
		var cp_spec: Dictionary = link["centerpiece"]
		var km_spec: Dictionary = link["keyman"]
		var cp_xi := _pick_card_in_slots(cards, xi_idx, sl, String(cp_spec["style"]), cp_spec["positions"])
		var km_xi := _pick_card_in_slots(cards, xi_idx, sl, String(km_spec["style"]), km_spec["positions"], int(cp_xi["idx"]))
		var entry := {"name": lname, "family": family_of(lname), "defensive": bool(link.get("defensive", false)), "status": "missing"}
		if int(cp_xi["idx"]) >= 0 and int(km_xi["idx"]) >= 0:
			var c_cp: Dictionary = cards[int(cp_xi["idx"])]
			var c_km: Dictionary = cards[int(km_xi["idx"])]
			entry["status"] = "active"
			entry["cp_name"] = DB.short_name(String(c_cp["name"]))
			entry["cp_role"] = String(cp_xi["role"])
			entry["km_name"] = DB.short_name(String(c_km["name"]))
			entry["km_role"] = String(km_xi["role"])
		else:
			var cp_sq := _pick_card_in_squad(cards, String(cp_spec["style"]), cp_spec["positions"])
			var km_sq := _pick_card_in_squad(cards, String(km_spec["style"]), km_spec["positions"], int(cp_sq["idx"]))
			if int(cp_sq["idx"]) >= 0 and int(km_sq["idx"]) >= 0:
				var c_cp2: Dictionary = cards[int(cp_sq["idx"])]
				var c_km2: Dictionary = cards[int(km_sq["idx"])]
				entry["status"] = "bench"
				entry["cp_name"] = DB.short_name(String(c_cp2["name"]))
				entry["cp_role"] = String(cp_sq["role"])
				entry["km_name"] = DB.short_name(String(c_km2["name"]))
				entry["km_role"] = String(km_sq["role"])
		out.append(entry)
	return out
