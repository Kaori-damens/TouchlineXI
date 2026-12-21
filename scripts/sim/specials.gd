class_name Specials
extends RefCounted

## ═══════════════════════════════════════════════════════════════════════════
## TUYỆT CHIÊU (đội Tsubasa Japan) — mỗi chiêu là 1 trait hook "sp_*" (traits.gd, nhóm "sp").
##  • Sút: Drive Shot (sp_drive, sút xa vồng rồi cắm xuống — ball.dip), Tiger Shot (sp_tiger, ~40 m/s, hất văng người chặn / TM),
##    Eagle Shot (sp_eagle, căng sệt sát cỏ) → shot() đổi cú sút trong Match.kick_shot.
##  • Golden Combi (sp_golden, cặp Tsubasa ⇄ Misaki): chuyền cho nhau gần như tuyệt đối (pass_err), 1-2 liên tục (Brain.on_pass /
##    Carrier._combo_mult2), hoàn thành A→B→A → băng chữ; sút khi người kia đứng ≤ 8 m = Twin Shot (2 người cùng sút, quỹ đạo lắc).
##    CHUỖI ban bật (hồi Cfg.SP_GC_CD): gc_open() cho 1 người chủ động mở ở 30–72 m → after_pass() đặt T.gc_goal 4–5 → Carrier ép
##    trả 1 chạm cho người kia (gc_partner(); người kia chạy zig-zag lên 8 m / ngang 8 m; đang sát bên thì dẫn chéo tách ra
##    "gc_wait"); bóng vàng: đối phương cắt ×Cfg.SP_GOLDEN_REACH tầm, người nhận chạm 1 dính 97% → đếm "×3 ×4 ×5" (fx "gcount")
##    → đủ số đường: gc_done() → sút luôn trong 28 m (Twin Shot nếu người kia ≤ 13 m).
##  • Skylab Hurricane (sp_skylab, 2 anh em Tachibana): setup() kéo 2 người đứng sát nhau trong vòng cấm khi đội chuẩn bị tạt;
##    check() mỗi bước: bóng bổng của đội bay tới → người sau nằm đạp người trước bay lên (air_t) → đánh đầu ở độ cao 3–5 m
##    (không ai với tới), bóng cắm xuống.
##  • SGGK (sp_sggk): gk_mod() — cú sút ngoài vòng cấm gần như không qua được. Face Block (sp_face) / Tiger Shot: block_p(),
##    on_block(). Razor Tackle (sp_razor): Match._duels / _slide.
## Trình diễn: Match.special() → fx "special" (băng chữ chéo màu chiêu + vòng sáng quanh người tung chiêu) + quay chậm
## Cfg.SP_SLOWMO trong Cfg.SP_SLOW_T giây (chỉ màn xem — kết quả trận không đổi) + vệt bóng màu theo ball.special.
## ═══════════════════════════════════════════════════════════════════════════

const COLORS := {
	"driveShot": Color("#ffb300"), "tigerShot": Color("#ff3d00"), "eagleShot": Color("#64b5f6"),
	"goldenCombi": Color("#ffd54f"), "twinShot": Color("#ff6ec7"), "skylabHurricane": Color("#26c6da"), "sggk": Color("#00e676"),
	"faceBlock": Color("#ff8a65"), "razorTackle": Color("#cfd8dc"),
	"fireShot": Color("#ff521b"), "tornadoShot": Color("#00bfa5"), "skywingShot": Color("#76ff03"),
	"miracleDrive": Color("#ffe500"), "levinShot": Color("#7c4dff"), "sliderShot": Color("#448aff"),
	"cannonShot": Color("#ff1744"), "spiralShot": Color("#ff9100"), "hayabusaShot": Color("#00e5ff"),
	"dragonCannon": Color("#ff2e63"),
	"eiffelAttack": Color("#2979ff"), "fullMetalPhantom": Color("#76ff03"), "sepakTakraw": Color("#ff9100"),
	"angelicGlide": Color("#fff59d"), "chokkakuFeint": Color("#40c4ff"), "diazDribble": Color("#4fc3f7"),
	"fieldPrince": Color("#ab47bc"),
	"powerBlock": Color("#78909c"), "rightAngleDef": Color("#2962ff"), "muayThaiDefense": Color("#ff6d00"),
	"workhorseIntercept": Color("#ffd600"),
	"phantomKeeper": Color("#00c853"), "goldenRightHand": Color("#ffc400"), "shutoDefense": Color("#ff4081"),
	"condorKeeper": Color("#1de9b6"),
	# Blue Lock Ego Weapons
	"blDirectShot": Color("#35FF91"), "blKaiserImpact": Color("#258AFF"), "blDestroyerShot": Color("#00DBB4"),
	"blDragonDrive": Color("#FF41AC"), "blKingsShot": Color("#FF253F"), "blPredatorEye": Color("#DC143C"),
	"blHeroCannon": Color("#FF7A18"), "blPantherSniper": Color("#F72C67"), "blGyroShot": Color("#AC76FF"),
	"blFiveVolley": Color("#E5ECFF"), "blPerfectKnuckle": Color("#FFD633"), "blAmbidexterity": Color("#E0E6EF"),
	"blRationalFinish": Color("#F5F9FF"),
	"blMonsterDribble": Color("#FFE52C"), "blGingaFreedom": Color("#40FF83"), "blZeroTrap": Color("#DDE7F4"),
	"blPantherSprint": Color("#FF336F"), "blGodspeed": Color("#A68BFF"), "blZombieDribble": Color("#B7E33A"),
	"blChameleonCopy": Color("#AE5BFF"),
	"blMetavision": Color("#36E6FF"), "blChemicalReaction": Color("#44FFCE"), "blPlanetHotline": Color("#FF79AB"),
	"blReflexPass": Color("#91E4FF"), "blMagicalPass": Color("#D878FF"), "blContrarianPass": Color("#FFCE46"),
	"blBeautifulDestruction": Color("#C94570"), "blShadowStep": Color("#9EE6B1"), "blTacticalBlueprint": Color("#E5C387"),
	"blDefensiveMeta": Color("#00D9C0"), "blSerpentBlock": Color("#7FE952"), "blAceEater": Color("#D8FF32"),
	"blWeaknessHunter": Color("#7659CD"), "blAerialDominance": Color("#E8C6FF"),
	"blWildReflex": Color("#8AFF5B"), "blScorpionSave": Color("#C1FF77"), "blLastInstinct": Color("#F1FFBE"),
	"blTwoGunVolley": Color("#50FFB1"), "blKaiserMagnus": Color("#367CFF"), "blBigBangDrive": Color("#FF28AC"),
	"blDestroyerFlow": Color("#00FFC6"),
}
# Màu vệt bóng theo ball.special
const TRAIL := {
	"drive": Color("#ffb300"), "tiger": Color("#ff3d00"), "eagle": Color("#90caf9"), "golden": Color("#ffd54f"),
	"twin": Color("#ff6ec7"), "skylab": Color("#4dd0e1"),
	"fire": Color("#ff6d00"), "tornado": Color("#1de9b6"), "skywing": Color("#b2ff59"),
	"miracle": Color("#fff176"), "levin": Color("#b388ff"), "slider": Color("#82b1ff"),
	"cannon": Color("#ff5252"), "spiral": Color("#ffab40"), "hayabusa": Color("#84ffff"),
	"dragon": Color("#ff6090"), "eiffel": Color("#448aff"), "fmp": Color("#b2ff59"),
	"sepak": Color("#ffab40"), "prince": Color("#ce93d8"),
	# Blue Lock trails
	"bl_direct": Color("#79FFBC"), "bl_kaiser": Color("#70D5FF"), "bl_destroyer": Color("#48FFE0"),
	"bl_dragon": Color("#FF8BD0"), "bl_king": Color("#FF665A"), "bl_hero": Color("#FFAF62"),
	"bl_sniper": Color("#FF91B5"), "bl_gyro": Color("#D6B4FF"), "bl_five": Color("#FFFFFF"),
	"bl_knuckle": Color("#FFF29D"), "bl_rational": Color("#BDEAFF"),
	"bl_chem": Color("#A6FFE8"), "bl_planet": Color("#FFBAD4"), "bl_reflex": Color("#D4F6FF"),
	"bl_magic": Color("#F0B7FF"), "bl_contra": Color("#FFF2A1"), "bl_sae": Color("#FF93BD"),
	"bl_plan": Color("#FFE8BB"), "bl_twogun": Color("#C0FFDE"), "bl_magnus": Color("#A1D9FF"),
	"bl_bigbang": Color("#FF9BE0"),
}

static func color_of(tid: String) -> Color:
	return COLORS.get(tid, Color("#ffd54f"))

## Đồng đội cùng tuyệt chiêu cặp/nhóm (hook) đang trên sân, không nằm sân, gần p nhất.
static func nearest_partner(m: Match, p: MPlayer, hook: String) -> MPlayer:
	if not Cfg.SPECIALS or p.tv(hook) <= 0.0:
		return null
	var best: MPlayer = null
	var bd := INF
	for q: MPlayer in m.teams[p.team].on_pitch():
		if q != p and q.tv(hook) > 0.0 and q.ground_t <= 0.0:
			var d := p.pos.distance_to(q.pos)
			if d < bd:
				bd = d
				best = q
	return best

## Đồng đội cùng tuyệt chiêu cặp (hook) đang trên sân, không nằm sân.
static func partner(m: Match, p: MPlayer, hook: String) -> MPlayer:
	return nearest_partner(m, p, hook)

static func golden_pair(p: MPlayer, q: MPlayer) -> bool:
	return Cfg.SPECIALS and p != null and q != null and p != q and p.team == q.team and p.tv("sp_golden") > 0.0 and q.tv("sp_golden") > 0.0

## Tên / màu sắc / vệt bóng của cặp phối hợp đặc biệt (Golden Combi / Eiffel Attack / Full Metal Phantom).
static func combi_meta(p: MPlayer, mate: MPlayer) -> Dictionary:
	if p != null and mate != null and p.tv("sp_eiffel") > 0.0 and mate.tv("sp_eiffel") > 0.0:
		return {
			"tid": "eiffelAttack", "pass_title": "EIFFEL ATTACK!", "twin_title": "EIFFEL TWIN SHOT!",
			"look": "eiffelAttack", "twin_look": "eiffelAttack",
			"pass_trail": "eiffel", "twin_trail": "eiffel", "spd_add": 10.5, "kn": 1.35,
		}
	if p != null and mate != null and p.tv("sp_fmp") > 0.0 and mate.tv("sp_fmp") > 0.0:
		return {
			"tid": "fullMetalPhantom", "pass_title": "BRAZIL COMBI!", "twin_title": "FULL METAL PHANTOM!",
			"look": "fullMetalPhantom", "twin_look": "fullMetalPhantom",
			"pass_trail": "fmp", "twin_trail": "fmp", "spd_add": 12.0, "kn": 1.50,
		}
	return {
		"tid": "goldenCombi", "pass_title": "GOLDEN COMBI!", "twin_title": "TWIN SHOT!",
		"look": "goldenCombi", "twin_look": "twinShot",
		"pass_trail": "golden", "twin_trail": "twin", "spd_add": 10.5, "kn": 1.35,
	}

# ─── Sút ──────────────────────────────────────────────────────────────────────

## Đổi cú sút theo tuyệt chiêu người sút. sx = {spd, err, aim_z, sp, dip, knuckle, lift, id} — sửa tại chỗ; id = ball.special sau khi sút.
static func shot(m: Match, p: MPlayer, kind: String, dist: float, sx: Dictionary) -> void:
	if not Cfg.SPECIALS:
		return
	if kind == "header":
		if m.sky_now:
			if p.tv("sp_sepak") > 0.0:
				# Sepak Takraw: phóng cầu mây 3–5 m cắm thẳng xuống
				sx["spd"] = float(sx["spd"]) + 11.5
				sx["err"] = float(sx["err"]) * 0.58
				sx["aim_z"] = m.rng.randf_range(0.25, 1.35)
				sx["id"] = "sepak"
			else:
				# Skylab: đánh đầu từ 3–5 m cắm thẳng xuống
				sx["spd"] = float(sx["spd"]) + 11.0
				sx["err"] = float(sx["err"]) * 0.6
				sx["aim_z"] = m.rng.randf_range(0.25, 1.4)
				sx["id"] = "skylab"
			return
		if dist <= 18.0 and (p.tv("sp_miracle") > 0.0 or p.tv("sp_diaz") > 0.0) and m.rng.randf() < 0.5:
			var is_mir := p.tv("sp_miracle") > 0.0
			sx["spd"] = float(sx["spd"]) + 7.0
			sx["err"] = float(sx["err"]) * 0.6
			sx["dip"] = 0.6
			sx["id"] = "miracle"
			m.special(p, "miracleDrive" if is_mir else "diazDribble", "MIRACLE OVERHEAD!" if is_mir else "OVERHEAD KICK!", null, 18.0)
		return
	if Ego.shot(m, p, kind, dist, sx):
		return
	if kind == "volley" or kind == "bicycle":
		if p.tv("sp_miracle") > 0.0 and dist <= 24.0:
			sx["spd"] = float(sx["spd"]) + 8.0
			sx["err"] = float(sx["err"]) * 0.5
			sx["dip"] = 0.8
			sx["id"] = "miracle"
			m.special(p, "miracleDrive", "MIRACLE OVERHEAD!", null, 14.0)
		elif p.tv("sp_diaz") > 0.0 and dist <= 22.0:
			sx["spd"] = float(sx["spd"]) + 7.5
			sx["err"] = float(sx["err"]) * 0.55
			sx["id"] = "drive"
			m.special(p, "diazDribble", "BACKFLIP VOLLEY!", null, 14.0)
		elif p.tv("sp_hayabusa") > 0.0 and dist <= 26.0:
			sx["spd"] = float(sx["spd"]) + 6.5
			sx["err"] = float(sx["err"]) * 0.62
			sx["aim_z"] = m.rng.randf_range(0.35, 1.05)
			sx["id"] = "hayabusa"
			m.special(p, "hayabusaShot", "HAYABUSA VOLLEY!", null, 10.0)
		return
	if kind != "shot":
		return
	# Twin Shot / Eiffel Twin Shot / Full Metal Phantom: cặp đứng CẠNH NHAU cùng sút
	var mate := partner(m, p, "sp_golden")
	var gcd := gc_done(m, p)
	if gcd:
		(m.teams[p.team] as MTeam).gc_goal = 0
	var twin_dist := 3.0 if gcd else 2.6
	if mate != null and mate.pos.distance_to(p.pos) <= twin_dist and dist <= 28.0:
		var cm := combi_meta(p, mate)
		var gdir := (m.goal_pos(p.team) - p.pos).normalized()
		var side_s := 1.0 if gdir.cross(mate.pos - p.pos) >= 0.0 else -1.0
		if mate.pos.distance_to(p.pos) > 1.35:
			mate.pos = mate.pos.lerp(p.pos + gdir.orthogonal() * side_s * 1.15, 0.65)
		mate.face = gdir
		mate.vel = gdir * 3.5
		mate.kick_cd = 0.45
		sx["spd"] = float(sx["spd"]) + float(cm["spd_add"])
		sx["err"] = float(sx["err"]) * 0.55
		sx["aim_z"] = m.rng.randf_range(0.55, 1.85)
		sx["sp"] = (1.0 if m.rng.randf() < 0.5 else -1.0) * m.rng.randf_range(0.45, 0.85)
		sx["dip"] = m.rng.randf_range(0.45, 0.95)
		sx["knuckle"] = float(cm["kn"])
		sx["id"] = String(cm["twin_trail"])
		m.fx.append({"kind": "twin_impact", "pos": m.ball.pos, "p": p, "mate": mate, "dir": gdir, "team": p.team, "life": 0.75, "age": 0.0})
		m.special(p, String(cm["tid"]), String(cm["twin_title"]), mate, 0.0, String(cm["twin_look"]))
		return
	if p.tv("sp_fire") > 0.0 and dist >= 12.0 and dist <= 34.0:
		sx["spd"] = float(sx["spd"]) + 9.0
		sx["err"] = float(sx["err"]) * 0.78
		sx["aim_z"] = m.rng.randf_range(0.5, 1.65)
		sx["sp"] = 0.0
		sx["dip"] = 0.35
		sx["id"] = "fire"
		m.special(p, "fireShot", "FIRE SHOT!")
		return
	if p.tv("sp_tiger") > 0.0 and dist >= 10.0 and dist <= 32.0:
		sx["spd"] = float(sx["spd"]) + 8.5
		sx["err"] = float(sx["err"]) * 1.15   # lực khủng, kém chính xác hơn chút
		sx["aim_z"] = m.rng.randf_range(0.45, 1.5)
		sx["sp"] = 0.0
		sx["id"] = "tiger"
		m.special(p, "tigerShot", "TIGER SHOT!")
		return
	if p.tv("sp_levin") > 0.0 and dist >= 14.0 and dist <= 36.0:
		sx["spd"] = float(sx["spd"]) + 8.5
		sx["err"] = float(sx["err"]) * 0.72
		sx["aim_z"] = m.rng.randf_range(0.7, 1.85)
		sx["sp"] = 0.0
		sx["dip"] = 0.35
		sx["knuckle"] = 1.55
		sx["id"] = "levin"
		m.special(p, "levinShot", "LEVIN SHOT!")
		return
	if p.tv("sp_miracle") > 0.0 and dist >= 15.0 and dist <= 38.0:
		sx["spd"] = float(sx["spd"]) + 5.5
		sx["err"] = float(sx["err"]) * 0.42
		sx["aim_z"] = m.rng.randf_range(1.1, 2.0)
		sx["sp"] = (1.0 if m.rng.randf() < 0.5 else -1.0) * m.rng.randf_range(0.85, 1.25)
		sx["dip"] = 2.4
		sx["id"] = "miracle"
		m.special(p, "miracleDrive", "MIRACLE DRIVE!")
		return
	if p.tv("sp_skywing") > 0.0 and dist >= 14.0 and dist <= 35.0:
		sx["spd"] = float(sx["spd"]) + 6.8
		sx["err"] = float(sx["err"]) * 0.62
		sx["aim_z"] = m.rng.randf_range(1.9, 2.28)
		sx["sp"] = 0.0
		sx["lift"] = 14.5
		sx["id"] = "skywing"
		m.special(p, "skywingShot", "SKYWING SHOT!")
		return
	if p.tv("sp_tornado") > 0.0 and dist >= 13.0 and dist <= 34.0:
		sx["spd"] = float(sx["spd"]) + 7.8
		sx["err"] = float(sx["err"]) * 0.80
		sx["aim_z"] = m.rng.randf_range(0.6, 1.75)
		sx["sp"] = (1.0 if m.rng.randf() < 0.5 else -1.0) * m.rng.randf_range(0.75, 1.15)
		sx["dip"] = 0.55
		sx["id"] = "tornado"
		m.special(p, "tornadoShot", "TORNADO SHOT!")
		return
	if p.tv("sp_spiral") > 0.0 and dist >= 14.0 and dist <= 36.0:
		sx["spd"] = float(sx["spd"]) + 7.2
		sx["err"] = float(sx["err"]) * 0.62
		sx["aim_z"] = m.rng.randf_range(0.8, 1.9)
		sx["sp"] = (1.0 if m.rng.randf() < 0.5 else -1.0) * m.rng.randf_range(0.75, 1.05)
		sx["knuckle"] = 1.25
		sx["id"] = "spiral"
		m.special(p, "spiralShot", "SPIRAL SHOT!")
		return
	if p.tv("sp_slider") > 0.0 and dist >= 15.0 and dist <= 36.0:
		sx["spd"] = float(sx["spd"]) + 4.5
		sx["err"] = float(sx["err"]) * 0.48
		sx["aim_z"] = m.rng.randf_range(0.9, 1.9)
		sx["sp"] = (1.0 if m.rng.randf() < 0.5 else -1.0) * m.rng.randf_range(1.15, 1.45)
		sx["dip"] = 1.25
		sx["id"] = "slider"
		m.special(p, "sliderShot", "SLIDER SHOT!")
		return
	if p.tv("sp_dragon") > 0.0 and dist >= 17.0 and dist <= 38.0:
		sx["spd"] = float(sx["spd"]) + 8.0
		sx["err"] = float(sx["err"]) * 0.65
		sx["aim_z"] = m.rng.randf_range(0.5, 1.7)
		sx["sp"] = 0.0
		sx["knuckle"] = 1.15
		sx["id"] = "dragon"
		m.special(p, "dragonCannon", "DRAGON SHOT!")
		return
	if p.tv("sp_drive") > 0.0 and dist >= 17.0 and dist <= 40.0:
		sx["spd"] = float(sx["spd"]) + 3.0
		sx["err"] = float(sx["err"]) * 0.45
		sx["aim_z"] = m.rng.randf_range(1.3, 2.1)
		sx["sp"] = 0.0
		sx["dip"] = Cfg.SP_DRIVE_DIP
		sx["id"] = "drive"
		m.special(p, "driveShot", "DRIVE SHOT!")
		return
	if p.tv("sp_cannon") > 0.0 and dist >= 11.0 and dist <= 30.0:
		sx["spd"] = float(sx["spd"]) + 7.5
		sx["err"] = float(sx["err"]) * 0.92
		sx["aim_z"] = m.rng.randf_range(0.45, 1.6)
		sx["sp"] = (1.0 if m.rng.randf() < 0.5 else -1.0) * 0.65
		sx["id"] = "cannon"
		m.special(p, "cannonShot", "CANNON SHOT!")
		return
	if p.tv("sp_hayabusa") > 0.0 and dist >= 10.0 and dist <= 28.0:
		sx["spd"] = float(sx["spd"]) + 6.2
		sx["err"] = float(sx["err"]) * 0.68
		sx["aim_z"] = m.rng.randf_range(0.30, 0.95)
		sx["sp"] = 0.0
		sx["id"] = "hayabusa"
		m.special(p, "hayabusaShot", "HAYABUSA SHOT!")
		return
	if p.tv("sp_eagle") > 0.0 and dist >= 15.0 and dist <= 32.0:
		sx["spd"] = float(sx["spd"]) + 5.0
		sx["err"] = float(sx["err"]) * 0.85
		sx["aim_z"] = 0.22
		sx["sp"] = 0.0
		sx["id"] = "eagle"
		m.special(p, "eagleShot", "EAGLE SHOT!")

## Hệ số utility sút của người có tuyệt chiêu ở cự ly chiêu phát huy (Carrier.decide).
static func shot_mult(p: MPlayer, gdist: float) -> float:
	if not Cfg.SPECIALS:
		return 1.0
	if p.tv("sp_miracle") > 0.0 and gdist >= 15.0 and gdist <= 36.0:
		return 2.4
	if p.tv("sp_drive") > 0.0 and gdist >= 17.0 and gdist <= 32.0:
		return 2.6
	if p.tv("sp_dragon") > 0.0 and gdist >= 17.0 and gdist <= 36.0:
		return 2.2
	if p.tv("sp_levin") > 0.0 and gdist >= 14.0 and gdist <= 34.0:
		return 2.1
	if p.tv("sp_spiral") > 0.0 and gdist >= 14.0 and gdist <= 34.0:
		return 2.1
	if p.tv("sp_slider") > 0.0 and gdist >= 15.0 and gdist <= 34.0:
		return 2.1
	if p.tv("sp_skywing") > 0.0 and gdist >= 14.0 and gdist <= 33.0:
		return 2.0
	if p.tv("sp_fire") > 0.0 and gdist >= 12.0 and gdist <= 32.0:
		return 1.8
	if p.tv("sp_tornado") > 0.0 and gdist >= 13.0 and gdist <= 32.0:
		return 1.75
	if p.tv("sp_hayabusa") > 0.0 and gdist >= 10.0 and gdist <= 26.0:
		return 1.6
	if p.tv("sp_cannon") > 0.0 and gdist >= 11.0 and gdist <= 28.0:
		return 1.5
	if p.tv("sp_tiger") > 0.0 and gdist >= 10.0 and gdist <= 28.0:
		return 1.35
	if p.tv("sp_eagle") > 0.0 and gdist >= 16.0 and gdist <= 28.0:
		return 2.2
	if p.ego_active:
		return Ego.shot_mult(p, gdist)
	return 1.0

## Đồng đội Golden Combi đã áp sát vai kề vai (≤ 2.6–3.0 m) trong cự ly dứt điểm để tung Twin Shot cùng lúc.
static func twin_ready(m: Match, p: MPlayer, gdist: float) -> MPlayer:
	if not Cfg.SPECIALS or p.tv("sp_golden") <= 0.0 or gdist > 28.0:
		return null
	var mate := partner(m, p, "sp_golden")
	if mate == null:
		return null
	var max_d := 3.0 if gc_done(m, p) else 2.6
	return mate if mate.pos.distance_to(p.pos) <= max_d else null

## Sau chuỗi Golden Combi: nếu người cùng cặp đang lao sát lại (2.6–8.5 m) và chưa bị ép chặt, nán 1 nhịp để sút Twin Shot cùng nhau.
static func twin_waiting(m: Match, p: MPlayer, gdist: float, press: float) -> bool:
	if not Cfg.SPECIALS or p.tv("sp_golden") <= 0.0 or gdist > 28.0 or press > 0.58 or p.have_t >= 0.85:
		return false
	if not gc_done(m, p):
		return false
	var mate := partner(m, p, "sp_golden")
	if mate == null:
		return false
	var d := mate.pos.distance_to(p.pos)
	return d > 2.6 and d <= 8.5

## Tuyệt chiêu sút xa (Drive 17–40 m / Eagle 16–30 m, áp lực < 0.55): mỗi lần xét 50% / 45% chọn sút, cách lần trước ≥ 8 s.
static func wants_shot(m: Match, p: MPlayer, gdist: float, press: float) -> bool:
	if not Cfg.SPECIALS:
		return false
	if Ego.wants_shot(m, p, gdist, press):
		return true
	# Đang đứng vai kề vai sẵn sàng sút đôi Twin Shot
	if twin_ready(m, p, gdist) != null:
		if gc_done(m, p) or (press < 0.55 and m.rng.randf() < (0.78 if Cfg.SP_GOLDEN_SHOWCASE else 0.58)):
			m.dbgc("sp_twin_want")
			return true
	# Kết thúc chuỗi Golden Combi trong 28 m: nán nửa nhịp nếu đồng đội đang áp sát để Twin Shot, ngược lại dứt điểm luôn
	if gdist <= 28.0 and gc_done(m, p):
		if twin_waiting(m, p, gdist, press):
			return false
		m.dbgc("sp_gc_shot")
		return true
	if press > 0.55:
		return false
	var tid := ""
	var pr := 0.0
	if p.tv("sp_fire") > 0.0 and gdist >= 15.0 and gdist <= 32.0:
		tid = "fireShot"
		pr = 0.46
	elif p.tv("sp_levin") > 0.0 and gdist >= 16.0 and gdist <= 34.0:
		tid = "levinShot"
		pr = 0.48
	elif p.tv("sp_miracle") > 0.0 and gdist >= 16.0 and gdist <= 36.0:
		tid = "miracleDrive"
		pr = 0.50
	elif p.tv("sp_skywing") > 0.0 and gdist >= 16.0 and gdist <= 33.0:
		tid = "skywingShot"
		pr = 0.46
	elif p.tv("sp_tornado") > 0.0 and gdist >= 15.0 and gdist <= 32.0:
		tid = "tornadoShot"
		pr = 0.44
	elif p.tv("sp_spiral") > 0.0 and gdist >= 16.0 and gdist <= 34.0:
		tid = "spiralShot"
		pr = 0.48
	elif p.tv("sp_slider") > 0.0 and gdist >= 16.0 and gdist <= 34.0:
		tid = "sliderShot"
		pr = 0.46
	elif p.tv("sp_dragon") > 0.0 and gdist >= 18.0 and gdist <= 36.0:
		tid = "dragonCannon"
		pr = 0.46
	elif p.tv("sp_drive") > 0.0 and gdist >= 17.0 and gdist <= 40.0:
		tid = "driveShot"
		pr = 0.5
	elif p.tv("sp_cannon") > 0.0 and gdist >= 14.0 and gdist <= 28.0:
		tid = "cannonShot"
		pr = 0.40
	elif p.tv("sp_hayabusa") > 0.0 and gdist >= 13.0 and gdist <= 26.0:
		tid = "hayabusaShot"
		pr = 0.42
	elif p.tv("sp_eagle") > 0.0 and gdist >= 16.0 and gdist <= 30.0:
		tid = "eagleShot"
		pr = 0.45
	if tid == "" or m.time - float(m.sp_last.get("%s|%s" % [p.id, tid], -99.0)) < 8.0:
		return false
	return m.rng.randf() < pr

## Tầm với thêm cho thủ môn có tuyệt chiêu (Match.gk_reach).
static func gk_reach_bonus(p: MPlayer) -> float:
	if not Cfg.SPECIALS:
		return 0.0
	if p.tv("sp_phantom") > 0.0:
		return 0.28
	if p.tv("sp_golden_hand") > 0.0:
		return 0.24
	if p.tv("sp_shuto") > 0.0:
		return 0.34 if p.dive_t > 0.0 else 0.10
	if p.tv("sp_condor") > 0.0:
		return 0.22
	return 0.0

## Thủ môn đối mặt cú sút: cộng vào xác suất cứu (x) và bắt dính (y).
static func gk_mod(m: Match, gk: MPlayer) -> Vector2:
	if not Cfg.SPECIALS:
		return Vector2.ZERO
	var ps := 0.0
	var pc := 0.0
	match m.ball.special:
		"tiger":
			ps -= 0.08
			pc -= 0.6
		"fire":
			ps -= 0.14
			pc -= 0.55
		"tornado":
			ps -= 0.16
			pc -= 0.45
		"skywing":
			ps -= 0.18
			pc -= 0.35
		"miracle":
			ps -= 0.22
			pc -= 0.30
		"levin":
			ps -= 0.17
			pc -= 0.62
		"slider":
			ps -= 0.18
			pc -= 0.25
		"cannon":
			ps -= 0.11
			pc -= 0.50
		"spiral":
			ps -= 0.18
			pc -= 0.42
		"hayabusa":
			ps -= 0.12
			pc -= 0.28
		"dragon":
			ps -= 0.17
			pc -= 0.48
		"drive":
			ps -= 0.2
			pc -= 0.15
		"eagle":
			ps -= 0.07
			pc -= 0.35
		"twin":
			ps -= 0.24
			pc -= 0.45
		"eiffel":
			ps -= 0.23
			pc -= 0.45
		"fmp":
			ps -= 0.26
			pc -= 0.52
		"skylab":
			ps -= 0.15
		"sepak":
			ps -= 0.16
			pc -= 0.15
		"bl_kaiser":
			ps -= 0.16
			pc -= 0.42
		"bl_magnus":
			ps -= 0.24
			pc -= 0.46
		"bl_twogun":
			ps -= 0.22
			pc -= 0.40
		"bl_bigbang":
			ps -= 0.23
			pc -= 0.45
		"bl_five":
			ps -= 0.22
			pc -= 0.35
		"bl_dragon":
			ps -= 0.18
			pc -= 0.38
		"bl_king":
			ps -= 0.14
			pc -= 0.38
		"bl_destroyer":
			ps -= 0.15
			pc -= 0.30
		"bl_knuckle":
			ps -= 0.16
			pc -= 0.44
		"bl_hero":
			ps -= 0.13
			pc -= 0.42
		"bl_sniper":
			ps -= 0.15
			pc -= 0.25
		"bl_gyro":
			ps -= 0.16
			pc -= 0.28
		"bl_direct":
			ps -= 0.12
			pc -= 0.22
		"bl_rational":
			ps -= 0.14
			pc -= 0.25
	var em := Ego.gk_mod(m, gk)
	ps += em.x
	pc += em.y
	if gk.tv("sp_sggk") > 0.0 and m.ball.shot_dist > Cfg.BOX_D:
		ps += 0.3
		pc += 0.25
	if gk.tv("sp_phantom") > 0.0:
		if ps < 0.0:
			ps *= 0.5
		ps += 0.16
		pc += 0.28
	elif gk.tv("sp_golden_hand") > 0.0:
		ps += (0.22 if m.ball.shot_dist <= 22.0 else 0.14)
		pc += 0.12
	elif gk.tv("sp_shuto") > 0.0:
		ps += (0.18 if (m.ball.z > 1.25 or m.ball.kind == "header" or m.ball.special != "") else 0.10)
		pc -= 0.05
	elif gk.tv("sp_condor") > 0.0:
		ps += 0.16
		pc += 0.16
	return Vector2(ps, pc)

## Thủ môn vừa cứu: hiện băng chữ cho các tuyệt chiêu thủ môn khi cản phá khó / siêu sút.
static func on_save(m: Match, gk: MPlayer, r: float) -> void:
	if not Cfg.SPECIALS:
		return
	Ego.on_save(m, gk)
	if gk.tv("sp_sggk") > 0.0 and m.ball.shot_dist > Cfg.BOX_D:
		if m.ball.special != "" or r > 0.55:
			m.special(gk, "sggk", "SGGK!", null, 18.0)
		else:
			m._trait_fx(gk, "sggk", true)
	elif gk.tv("sp_phantom") > 0.0 and (m.ball.special != "" or r > 0.50):
		m.special(gk, "phantomKeeper", "PHANTOM CATCH!", null, 18.0)
	elif gk.tv("sp_golden_hand") > 0.0 and (m.ball.special != "" or r > 0.50):
		m.special(gk, "goldenRightHand", "GOLDEN RIGHT HAND!", null, 18.0)
	elif gk.tv("sp_shuto") > 0.0 and (m.ball.special != "" or r > 0.50):
		m.special(gk, "shutoDefense", "TRIANGLE JUMP!", null, 18.0)
	elif gk.tv("sp_condor") > 0.0 and (m.ball.special != "" or r > 0.50):
		m.special(gk, "condorKeeper", "CONDOR SAVE!", null, 18.0)

## Thủ môn bắt gọn bóng: Condor Keeper lập tức phát động phản công nhanh.
static func on_gk_catch(m: Match, gk: MPlayer) -> void:
	if Cfg.SPECIALS and gk.tv("sp_condor") > 0.0:
		var T: MTeam = m.teams[gk.team]
		T.counter_until = maxf(T.counter_until, m.time + 5.0)
		T.counter_kind = "quick"
		gk.decide_cd = minf(gk.decide_cd, 0.75)

## Thủ môn không cứu được: Tiger / Fire / Levin Shot hất văng thủ môn theo bóng (Phantom Keeper kháng).
static func on_beaten(m: Match, gk: MPlayer) -> void:
	if Cfg.SPECIALS and ["tiger", "fire", "levin"].has(m.ball.special) and gk.tv("sp_phantom") <= 0.0:
		_blow(m, gk, 1.2)

static func _blow(m: Match, q: MPlayer, t: float) -> void:
	q.ground_t = t
	q.ground_kind = "blown"
	q.ground_dir = m.ball.vel.normalized() if m.ball.vel.length() > 0.1 else q.face
	q.vel = q.ground_dir * 7.0
	m._fx("text", I18n.fx("blown_away"), q.pos, q.team)
	m.dbgc("sp_blown")

# ─── Chặn sút / Cắt bóng / Rê bóng / Tranh chấp ───────────────────────────────

## Tầm cắt đường chuyền thêm (Field Prince / Workhorse Intercept).
static func intercept_reach(p: MPlayer) -> float:
	if not Cfg.SPECIALS:
		return 0.0
	return (0.35 if p.tv("sp_prince") > 0.0 else 0.0) + (0.45 if p.tv("sp_kaltz") > 0.0 else 0.0) + Ego.intercept_reach(p)

## Tầm với thêm khi chặn cú sút (Face Block / Muay Thai / Power Block / Dragon Cannon / Serpent Block).
static func block_reach(p: MPlayer) -> float:
	if not Cfg.SPECIALS:
		return 0.0
	var r := Ego.block_reach(p)
	if p.tv("sp_face") > 0.0:
		r = maxf(r, 0.9)
	if p.tv("sp_muay") > 0.0:
		r = maxf(r, 0.75)
	if p.tv("sp_pblock") > 0.0:
		r = maxf(r, 0.65)
	if p.tv("sp_dragon") > 0.0:
		r = maxf(r, 0.55)
	return r

## Xác suất chặn: cộng theo trait phòng ngự đặc biệt, phạt theo siêu sút uy lực.
static func block_p(m: Match, q: MPlayer, pb: float) -> float:
	if not Cfg.SPECIALS:
		return pb
	pb = Ego.block_mod(m, q, pb)
	if q.tv("sp_face") > 0.0:
		pb += 0.30
	if q.tv("sp_muay") > 0.0:
		pb += 0.28
	if q.tv("sp_pblock") > 0.0:
		pb += 0.25
	if q.tv("sp_dragon") > 0.0:
		pb += 0.22
	var strong_def := q.tv("sp_pblock") > 0.0 or q.tv("sp_muay") > 0.0
	if ["tiger", "fire", "levin", "dragon"].has(m.ball.special) and not strong_def and q.tv("sp_dragon") <= 0.0:
		pb *= 0.55
	elif ["twin", "eiffel", "fmp"].has(m.ball.special) and not strong_def:
		pb *= 0.70
	return pb

## Đã chặn được (sau _deflect): Dragon Cannon phản đòn; Muay / Power Block kháng hất văng; Tiger / Fire / Levin hất văng; Face Block.
static func on_block(m: Match, q: MPlayer, was: String) -> void:
	if not Cfg.SPECIALS:
		return
	Ego.on_block(m, q)
	if q.tv("sp_dragon") > 0.0:
		var aim := m.goal_pos(q.team) + Vector2(0.0, m.rng.randf_range(-2.6, 2.6))
		var dist := q.pos.distance_to(aim)
		var spd := 34.0
		if dist <= 58.0:
			spd = 36.0
			var aim_z := m.rng.randf_range(0.6, 1.8)
			m.ball.kind = "shot"
			m.ball.vz = clampf(MBall.solve_vz(spd, dist, maxf(0.25, m.ball.z), aim_z), 1.5, 14.0)
			m.ball.shot_dist = dist
			m.ball.shot_xg = maxf(0.05, m.shot_xg(q, q.pos, 0.2))
			var opp_gk: MPlayer = (m.teams[1 - q.team] as MTeam).gk()
			if opp_gk != null:
				opp_gk.mode = MPlayer.SHAPE
				m.shot_gk = opp_gk
				opp_gk.dive_t = 0.0
		else:
			m.ball.kind = "lofted"
			m.ball.vz = 8.5
		m.ball.vel = (aim - q.pos).normalized() * spd
		m.ball.kicker = q
		m.ball.last_touch = q
		m.ball.offside = []
		m.ball.intended = null
		m.ball.special = "dragon"
		m.ball.knuckle = 1.15
		m.ball.flight_phase = BallStyles.shot_phase(m, q)
		m.ball.flight_age = 0.0
		m.ball.path_dirty = true
		q.kick_cd = 0.55
		m.special(q, "dragonCannon", "DRAGON CANNON!", null, 16.0)
		return
	if q.tv("sp_muay") > 0.0:
		m.ball.vel *= 1.35
		m.special(q, "muayThaiDefense", "MUAY THAI BLOCK!", null, 18.0)
		return
	if q.tv("sp_pblock") > 0.0:
		m.ball.vel *= 0.65
		if q.tv("sp_gentile") > 0.0:
			m.special(q, "rightAngleDef", "RIGHT-ANGLE DEFENSE!", null, 18.0)
		else:
			m.special(q, "powerBlock", "POWER BLOCK!", null, 18.0)
		return
	if ["tiger", "fire", "levin"].has(was):
		m.ball.vel *= 1.6
		_blow(m, q, 1.3)
		return
	if q.tv("sp_face") > 0.0:
		q.ground_t = 1.6
		q.ground_kind = "face"
		q.ground_dir = -q.face
		m.ball.vz = 4.5
		m.special(q, "faceBlock", "FACE BLOCK!", null, 20.0)

## Không chặn được Tiger / Fire / Levin Shot: vẫn bị cú sút hất văng (trừ Power Block / Muay Thai).
static func on_block_fail(m: Match, q: MPlayer) -> void:
	if Cfg.SPECIALS and ["tiger", "fire", "levin"].has(m.ball.special) and q.tv("sp_pblock") <= 0.0 and q.tv("sp_muay") <= 0.0:
		_blow(m, q, 1.0)

## Điều chỉnh tranh chấp rê bóng / phòng ngự theo tuyệt chiêu (Duels.tackle).
static func dribble_mod(m: Match, o: MPlayer, c: MPlayer) -> Dictionary:
	var out := {"pw_delta": 0.0, "chain_mult": 1.0}
	if not Cfg.SPECIALS:
		return out
	if c.tv("sp_glide") > 0.0:
		out["pw_delta"] = float(out["pw_delta"]) - 0.14
		out["chain_mult"] = 0.45
	if o.tv("sp_pblock") > 0.0 or o.tv("sp_muay") > 0.0:
		out["pw_delta"] = float(out["pw_delta"]) + 0.10
	if o.tv("sp_kaltz") > 0.0:
		out["pw_delta"] = float(out["pw_delta"]) + 0.08
	if m.has_bluelock:
		var res := {"pw": float(out["pw_delta"])}
		Ego.dribble_mod(m, o, c, res)
		out["pw_delta"] = float(res["pw"])
		if c.tv("sp_bl_monster") > 0.0:
			out["chain_mult"] = minf(float(out["chain_mult"]), 0.60 if not c.is_flow(m.time) else 0.35)
	return out

## Rê bóng vượt qua thành công bằng tuyệt chiêu (Angelic Glide / Chokkaku Feint / Backflip Dribble).
static func on_dribble_win(m: Match, c: MPlayer, o: MPlayer) -> void:
	if not Cfg.SPECIALS:
		return
	Ego.on_dribble_win(m, c, o)
	if c.tv("sp_glide") <= 0.0:
		return
	c.vel += c.face * 1.6
	o.stun = maxf(o.stun, 1.05)
	var tid := "angelicGlide"
	var title := "ANGELIC GLIDE!"
	if c.tv("sp_chokkaku") > 0.0:
		tid = "chokkakuFeint"
		title = "CHOKKAKU FEINT!"
	elif c.tv("sp_diaz") > 0.0:
		tid = "diazDribble"
		title = "BACKFLIP DRIBBLE!"
	m.special(c, tid, title, null, 22.0)

## Hậu vệ thắng tranh chấp: Muay Thai Defense hất văng đối thủ nằm sân.
static func on_tackle_win(m: Match, o: MPlayer, c: MPlayer) -> void:
	if not Cfg.SPECIALS:
		return
	Ego.on_tackle_win(m, o, c)
	if o.tv("sp_muay") <= 0.0:
		return
	c.ground_t = 1.0
	c.ground_kind = "blown"
	c.ground_dir = (c.pos - o.pos).normalized() if c.pos.distance_to(o.pos) > 0.05 else -c.face
	c.vel = c.ground_dir * 5.0
	m.special(o, "muayThaiDefense", "MUAY THAI TACKLE!", null, 24.0)

# ─── Golden Combi / Eiffel Attack / Full Metal Phantom / Field Prince ────────

## Hệ số sai số đường chuyền giữa cặp phối hợp hoặc chọc khe/bổng của Field Prince.
static func pass_err(p: MPlayer, q: MPlayer, kind := "") -> float:
	if golden_pair(p, q):
		return 0.35
	if Cfg.SPECIALS and p.tv("sp_prince") > 0.0 and (kind == "through" or kind == "lofted"):
		return 0.60
	return Ego.pass_err(p, q, kind)

## Thưởng utility khi chuyền cho người cùng cặp.
static func pass_mult(p: MPlayer, q: MPlayer) -> float:
	if golden_pair(p, q):
		return 1.6
	return Ego.pass_mult(p, q)

## Sau khi chuyền: gắn vệt màu cho đường chuyền của cặp (Golden / Eiffel / FMP) hoặc Field Prince.
static func after_pass(m: Match, p: MPlayer, q: MPlayer, kind := "") -> void:
	if not Cfg.SPECIALS:
		return
	if not golden_pair(p, q):
		Ego.after_pass(m, p, q, kind)
		if p.tv("sp_prince") > 0.0 and (kind == "through" or kind == "lofted") and q != null and m.tf(p.team, q.pos).x > 55.0:
			m.ball.special = "prince"
			m.special(p, "fieldPrince", "FIELD PRINCE!", q, 24.0)
		return
	var cm := combi_meta(p, q)
	m.ball.special = String(cm["pass_trail"])
	m.dbgc("sp_golden_pass")
	var T: MTeam = m.teams[p.team]
	if T.golden_n >= 1 and m.time - T.golden_t < 6.0:
		return
	T.gc_goal = 0
	var pf := m.tf(p.team, p.pos)
	var gc_cd := 8.0 if Cfg.SP_GOLDEN_SHOWCASE else Cfg.SP_GC_CD
	var x0 := 22.0 if Cfg.SP_GOLDEN_SHOWCASE else 26.0
	var x1 := 82.0 if Cfg.SP_GOLDEN_SHOWCASE else 78.0
	if m.time - T.gc_last > gc_cd and pf.x > x0 and pf.x < x1:
		T.gc_goal = (5 if m.rng.randf() < 0.7 else 4) if Cfg.SP_GOLDEN_SHOWCASE else (4 if m.rng.randf() < 0.5 else 5)
		T.gc_last = m.time
		m.dbgc("sp_gc_start")

## Nhận bóng: A→B→A trong 6 s → băng chữ cặp (Golden / Eiffel / Brazil Combi); Workhorse Intercept cắt bóng mở phản công nhanh.
static func on_receive(m: Match, p: MPlayer, from_mate: bool) -> void:
	if not Cfg.SPECIALS:
		return
	var T: MTeam = m.teams[p.team]
	if not from_mate and p.tv("sp_kaltz") > 0.0:
		T.counter_until = maxf(T.counter_until, m.time + 3.5)
		T.counter_kind = "quick"
		p.stamina = minf(100.0, p.stamina + 5.0)
		m.special(p, "workhorseIntercept", "WORKHORSE INTERCEPT!", null, 22.0)
	if from_mate and golden_pair(m.ball.kicker, p):
		var cm := combi_meta(m.ball.kicker, p)
		T.golden_n = T.golden_n + 1 if m.time - T.golden_t < 6.0 else 1
		T.golden_t = m.time
		if T.golden_n == 2:
			m.special(p, String(cm["tid"]), String(cm["pass_title"]), m.ball.kicker, 20.0, String(cm["look"]))
		elif T.golden_n >= 3 and T.gc_goal > 0:
			m.fx.append({"kind": "gcount", "text": "×%d" % T.golden_n, "col": color_of(String(cm["look"])).lightened(0.3), "p": p, "pos": p.pos, "team": p.team, "life": 1.3, "age": 0.0})
		if T.gc_goal > 0 and T.golden_n == T.gc_goal:
			m.dbgc("sp_gc_full")
			m._ev("special", p.team, "★ %s ×%d — %s ⇄ %s" % [String(cm["pass_title"]).trim_suffix("!"), T.golden_n, m.ball.kicker.short, p.short], p)
		return
	T.golden_n = 0
	T.gc_goal = 0
	var O: MTeam = m.teams[1 - p.team]
	O.golden_n = 0
	O.gc_goal = 0

## Chuỗi Golden Combi đang chạy, p vừa nhận từ người cùng cặp và chưa đủ số đường → trả về người cùng cặp (Carrier ép chuyền 1 chạm).
static func gc_partner(m: Match, p: MPlayer) -> MPlayer:
	if not Cfg.SPECIALS or p.tv("sp_golden") <= 0.0:
		return null
	var T: MTeam = m.teams[p.team]
	if T.gc_goal <= 0 or T.golden_n < 1 or T.golden_n >= T.gc_goal or m.time - T.golden_t > 6.0:
		return null
	var q := partner(m, p, "sp_golden")
	if q == null or p.got_from != q.id:
		return null
	return q

## Mở chuỗi: 1 người trong cặp cầm bóng ở 30–72 m (hết hồi Cfg.SP_GC_CD), người kia cách 6–28 m, không bị ép quá → 40% mỗi lần
## quyết định chủ động chuyền cho người kia (đường đầu của chuỗi; after_pass bắt đầu đếm).
static func gc_open(m: Match, p: MPlayer, press: float) -> MPlayer:
	var max_press := 0.85 if Cfg.SP_GOLDEN_SHOWCASE else 0.72
	if not Cfg.SPECIALS or p.tv("sp_golden") <= 0.0 or press > max_press:
		return null
	var T: MTeam = m.teams[p.team]
	var gc_cd := 8.0 if Cfg.SP_GOLDEN_SHOWCASE else Cfg.SP_GC_CD
	if m.time - T.gc_last <= gc_cd:
		return null
	var pf := m.tf(p.team, p.pos)
	var x0 := 22.0 if Cfg.SP_GOLDEN_SHOWCASE else 26.0
	var x1 := 82.0 if Cfg.SP_GOLDEN_SHOWCASE else 76.0
	if pf.x < x0 or pf.x > x1:
		return null
	var q := partner(m, p, "sp_golden")
	if q == null:
		return null
	var d := q.pos.distance_to(p.pos)
	var d_min := 4.5 if Cfg.SP_GOLDEN_SHOWCASE else 5.0
	var d_max := 32.0 if Cfg.SP_GOLDEN_SHOWCASE else 30.0
	if d < d_min or d > d_max:
		return null
	var open_p := 0.90 if Cfg.SP_GOLDEN_SHOWCASE else 0.55
	return q if m.rng.randf() < open_p else null

## Vừa hoàn thành chuỗi (đủ 4–5 đường, ≤ 3 s trước) → người đang cầm bóng dứt điểm ngay (Twin Shot nếu người kia ≤ 13 m).
static func gc_done(m: Match, p: MPlayer) -> bool:
	if not Cfg.SPECIALS or p.tv("sp_golden") <= 0.0:
		return false
	var T: MTeam = m.teams[p.team]
	return T.gc_goal > 0 and T.golden_n >= T.gc_goal and m.time - T.golden_t < 3.0

## Một người trong cặp cầm bóng ở phần sân đối phương → người kia áp sát hỗ trợ: giữa sân chạy chéo lên trước 7 m (nhận 1-2),
## 1/3 cuối đứng cạnh 4.5 m (Twin Shot).
static func golden_support(m: Match, T: MTeam) -> void:
	var c := m.ball.owner
	if not Cfg.SPECIALS or c == null or c.team != T.idx:
		return
	var cf := m.tf(T.idx, c.pos)
	var q := partner(m, c, "sp_golden")
	if q != null:
		if q.mode == MPlayer.CHASE or q.mode == MPlayer.RECEIVE or q.mode == MPlayer.RUN:
			return
		var min_x := 32.0 if Cfg.SP_GOLDEN_PAIR_CLOSE else 52.0
		if cf.x < min_x:
			return
		# Khi đã hoàn thành chuỗi hoặc ở sát khu dứt điểm: lao sát vai kề vai cạnh người cầm bóng để tung Twin Shot cùng lúc
		if gc_done(m, c) or (cf.x > 74.0 and T.gc_goal == 0 and q.pos.distance_to(c.pos) <= 10.0):
			var gdir := (m.goal_pos(T.idx) - c.pos).normalized()
			var side_v := gdir.orthogonal() * (1.0 if gdir.cross(q.pos - c.pos) >= 0.0 else -1.0)
			q.shape_target = c.pos + side_v * 1.15
			q.shape_urg = 1.0
			q.shape_tag = "Twin Shot!"
			return
		var qf := m.tf(T.idx, q.pos)
		var side := -signf(cf.y) if absf(cf.y) > 3.0 else (signf(qf.y - cf.y) if absf(qf.y - cf.y) > 0.5 else 1.0)
		var near := cf.x > 74.0
		var tx := minf(cf.x + (2.5 if near else 5.8), m.offside_line_f(T.idx) - 0.5)
		var ty := clampf(cf.y + side * (4.2 if near else 5.8), -28.0, 28.0)
		q.shape_target = m.wf(T.idx, tx, ty)
		q.shape_urg = 0.98
		q.shape_tag = "Golden Combi"
		return
	# Khi đồng đội khác cầm bóng (từ ≥ 30 m): nếu bật Cfg.SP_GOLDEN_PAIR_CLOSE thì Misaki chủ động bám gần Tsubasa để sẵn sàng 1-2
	if not Cfg.SP_GOLDEN_PAIR_CLOSE or cf.x < 30.0:
		return
	var a: MPlayer = null
	var b: MPlayer = null
	for p: MPlayer in T.on_pitch():
		if p.tv("sp_golden") > 0.0 and p.ground_t <= 0.0:
			if a == null:
				a = p
			elif b == null:
				b = p
				break
	if a == null or b == null:
		return
	var a_is_anchor := (a.tv("sp_drive") > 0.0 or a.tv("sp_miracle") > 0.0 or a.tv("sp_slider") > 0.0)
	var b_is_anchor := (b.tv("sp_drive") > 0.0 or b.tv("sp_miracle") > 0.0 or b.tv("sp_slider") > 0.0)
	var anchor: MPlayer = a if (a_is_anchor and not b_is_anchor) or (a_is_anchor == b_is_anchor and a.ovr() >= b.ovr()) else b
	var shadow: MPlayer = b if anchor == a else a
	if shadow.mode == MPlayer.CHASE or shadow.mode == MPlayer.RECEIVE or shadow.mode == MPlayer.RUN:
		return
	var max_sep := 8.5 if Cfg.SP_GOLDEN_SHOWCASE else 10.5
	if shadow.pos.distance_to(anchor.pos) <= max_sep:
		return
	var af := m.tf(T.idx, anchor.pos)
	var side_a := -signf(af.y) if absf(af.y) > 3.0 else 1.0
	var tx_a := clampf(af.x + (2.5 if af.x > 74.0 else 4.0), 30.0, m.offside_line_f(T.idx) - 0.8)
	var ty_a := clampf(af.y + side_a * (5.2 if Cfg.SP_GOLDEN_SHOWCASE else 6.5), -28.0, 28.0)
	var tgt_w := m.wf(T.idx, tx_a, ty_a)
	shadow.shape_target = shadow.shape_target.lerp(tgt_w, 0.82) if shadow.shape_target.length() > 1.0 else tgt_w
	shadow.shape_urg = maxf(shadow.shape_urg, 0.90)
	shadow.shape_tag = String(combi_meta(anchor, shadow)["pass_title"]).trim_suffix("!")

# ─── Skylab Hurricane / Sepak Takraw ──────────────────────────────────────────

## Đội T đang tấn công, bóng ở biên 1/3 cuối (sắp tạt) hoặc đang có bóng bổng của đội bay vào vòng cấm → 2 người gần điểm hẹn
## nhất đứng sát nhau trong vòng cấm (chạy mượt cho cả 2 anh em Tachibana lẫn 3 anh em Konsawatt).
static func skylab_setup(m: Match, T: MTeam) -> void:
	if not Cfg.SPECIALS:
		return
	var cands: Array = []
	for p: MPlayer in T.on_pitch():
		if p.tv("sp_skylab") > 0.0 and p.ground_t <= 0.0 and m.ball.owner != p:
			cands.append(p)
	if cands.size() < 2:
		return
	var bt := m.tf(T.idx, m.ball.pos)
	var flying := m.ball.owner == null and m.ball.kicker != null and m.ball.kicker.team == T.idx and (m.ball.kind == "cross" or m.ball.kind == "lofted")
	if not flying and not (bt.x > 66.0 and absf(bt.y) > 11.0):
		return
	var anchor := Vector2(95.5, -signf(bt.y) * 1.5)
	if flying:
		var tg := m.tf(T.idx, m.ball.target)
		if tg.x < 84.0:
			return
		anchor = Vector2(clampf(tg.x, 88.0, 99.0), clampf(tg.y, -14.0, 14.0))
	var aw := m.wf(T.idx, anchor.x, anchor.y)
	cands.sort_custom(func(x: MPlayer, y: MPlayer) -> bool: return x.pos.distance_to(aw) < y.pos.distance_to(aw))
	var fl: MPlayer = cands[0]
	var lc: MPlayer = cands[1]
	var tag := "Sepak" if fl.tv("sp_sepak") > 0.0 else "Skylab"
	for pr in [[fl, anchor], [lc, anchor + Vector2(-2.2, 0.0)]]:
		var q: MPlayer = pr[0]
		if q.mode == MPlayer.CHASE or q.mode == MPlayer.RECEIVE:
			continue
		var at: Vector2 = pr[1]
		q.shape_target = m.wf(T.idx, at.x, at.y)
		q.shape_urg = 1.0
		q.shape_tag = tag
		if q.mode != MPlayer.RUN:
			q.mode = MPlayer.SHAPE

## Mỗi bước: bóng bổng của đội đang bay tới gần người bay, đồng đội sát bên → phóng (air_t), rồi đánh đầu khi bóng tới.
static func skylab_check(m: Match) -> void:
	if not Cfg.SPECIALS:
		return
	var b := m.ball
	# Đang bay: chờ bóng tới tầm rồi đánh đầu
	if not m.sky.is_empty():
		var f: MPlayer = m.sky["f"]
		if b.owner != null or float(m.sky["kt"]) != b.kick_time or f.air_t <= 0.0:
			if b.owner == null and float(m.sky["kt"]) == b.kick_time:
				m.dbgc("sp_skylab_miss")
			m.sky = {}
			return
		if b.pos.distance_to(f.pos) < 3.0 and b.z > 1.0 and b.z < 6.5:
			var lc: MPlayer = m.sky["l"]
			m.sky = {}
			if f.tv("sp_sepak") > 0.0:
				m.special(f, "sepakTakraw", "SEPAK TAKRAW!", lc)
			else:
				m.special(f, "skylabHurricane", "SKYLAB HURRICANE!", lc)
			m._resolve_pass(f)
			b.last_touch = f
			f.st["aer"] += 1
			m.sky_now = true
			m.kick_shot(f, "header")
			m.sky_now = false
			m.dbgc("sp_skylab_hit")
		return
	if b.owner != null or b.kicker == null or not (b.kind == "cross" or b.kind == "lofted") or b.z < 1.4:
		return
	if m.sky_kt == b.kick_time:
		return
	var T: MTeam = m.teams[b.kicker.team]
	var bf := m.tf(T.idx, b.pos)
	if bf.x < 80.0 or absf(bf.y) > 24.0:
		return
	# Chỉ đội có cặp Skylab / Sepak Takraw mới dựng lại quỹ đạo (không đổi diễn biến trận của đội khác)
	var has := false
	for q: MPlayer in T.on_pitch():
		if q.tv("sp_skylab") > 0.0:
			has = true
			break
	if not has:
		return
	if b.path_dirty:
		b.rebuild_path()
	for f: MPlayer in T.on_pitch():
		if f.tv("sp_skylab") <= 0.0 or f.ground_t > 0.0 or f.stun > 0.0 or b.offside.has(f):
			continue
		var l := nearest_partner(m, f, "sp_skylab")
		if l == null or l.stun > 0.0 or l.pos.distance_to(f.pos) > 5.0:
			continue
		# Người đứng sau (xa bóng hơn) là bệ phóng
		if l.pos.distance_to(b.pos) < f.pos.distance_to(b.pos):
			continue
		# Quỹ đạo dự đoán đi qua tầm với của người bay ở độ cao 1.6–5.5 m trong ≤ 1.2 s
		var hit := -1
		var hp := Vector3.ZERO
		for k in range(1, mini(13, b.path.size())):
			var pt: Vector3 = b.path[k]
			if pt.z < 1.6 or pt.z > 5.5:
				continue
			if Vector2(pt.x, pt.y).distance_to(f.pos) < 1.8 + f.vmax * float(k) * 0.1 * 0.5:
				hit = k
				hp = pt
				break
		if hit < 0:
			continue
		m.sky_kt = b.kick_time
		if m.rng.randf() > 0.85:
			return
		var tt := float(hit) * 0.1 + 0.3
		f.air_t = tt
		f.air_max = tt
		f.air_h = clampf(hp.z + 0.5, 2.6, 5.4)
		l.ground_t = 1.5
		l.ground_kind = "skylab"
		l.ground_dir = (f.pos - l.pos).normalized()
		l.vel = Vector2.ZERO
		m.sky = {"f": f, "l": l, "kt": b.kick_time}
		m._fx("text", "Sepak!" if f.tv("sp_sepak") > 0.0 else "Skylab!", f.pos, f.team)
		m.dbgc("sp_skylab_launch")
		return

## Phạt góc: 2 anh em đứng sát nhau giữa vòng cấm, lệch về cột xa (người trước ~9.5 m trước khung, người sau lùi 2.2 m).
static func skylab_corner(m: Match, A: MTeam, taker: MPlayer, bpos: Vector2) -> void:
	if not Cfg.SPECIALS:
		return
	var tw: Array = []
	for p: MPlayer in A.on_pitch():
		if p.tv("sp_skylab") > 0.0 and p != taker:
			tw.append(p)
	if tw.size() < 2:
		return
	var bf := m.tf(A.idx, bpos)
	var ys := -signf(bf.y) * 1.5
	var f: MPlayer = tw[0]
	var l: MPlayer = tw[1]
	f.target = m.wf(A.idx, 95.5, ys)
	l.target = m.wf(A.idx, 93.3, ys)
	f.shape_tag = "Skylab"
	l.shape_tag = "Skylab"
