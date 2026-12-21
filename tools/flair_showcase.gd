extends SceneTree

## Pha mẫu dùng cùng API/vật lý skill thật. -- visual chụp ảnh; --write-movie ... quay bộ minh hoạ.
const CASES := ["sombrero", "doubleTouch", "marseilleTurn", "nutmeg", "heel", "loft_curve", "chest", "outside", "volley", "bicycle", "flipFlap", "scissorsFeint"]
var main: Main
var visual := false
var failures := 0
var current: Match
var actor: MPlayer
var defender: MPlayer
var receiver: MPlayer

func expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
	else:
		print("PASS: ", message)

func fixture(kind: String) -> Match:
	var m := Match.new()
	m.setup(DB.club("bra"), DB.club("ned"), DB.club("bra")["tac"], DB.club("ned")["tac"], [], [], 41)
	m.phase = Match.PLAY
	m.pause_request = ""
	m.time = 15.0
	m.clock = 1200.0
	m.fx.clear()
	m.events.clear()
	actor = m.teams[0].xi[8]
	defender = m.teams[1].xi[1]
	receiver = m.teams[0].xi[9]
	for p: MPlayer in m.on:
		p.pos = Vector2(10 + p.num * 1.5, 5 if p.team == 0 else 63)
		p.prev = p.pos
		p.vel = Vector2.ZERO
		p.flair.clear()
		p.stun = 0.0
		p.kick_cd = 0.0
		p.decide_cd = 10.0
	actor.pos = Vector2(57, 34)
	actor.face = Vector2.RIGHT
	actor.vel = Vector2(2, 0)
	for stat in ["dri", "bct", "cur", "lof", "fin"]:
		actor.base[stat] = 95
	for id in ["sombrero", "doubleTouch", "marseilleTurn", "hellTrick", "weightedPass", "acrobaticFinishing", "firstTimeShot"]:
		if not actor.traits.has(id):
			actor.traits.append(id)
	actor.hooks["acro"] = 0.3
	actor.hooks["ft_shot"] = 0.25
	actor.refresh()
	defender.pos = Vector2(59, 34)
	defender.stun = 0.8
	receiver.pos = Vector2(90, 23)
	receiver.vel = Vector2(2, 0)
	var gk: MPlayer = m.teams[1].gk()
	gk.pos = Vector2(102, 34)
	m.on = [actor, defender, receiver, gk]
	for p: MPlayer in m.on:
		p.prev = p.pos
		p.target = p.pos
	m.ball.owner = actor
	m.ball.pos = actor.pos + actor.face * 0.5
	m.ball.prev_pos = m.ball.pos
	m.ball.z = 0.0
	m.ball.vel = actor.vel
	m.poss_team = actor.team
	if kind == "heel":
		defender.pos = Vector2(80, 45)
		receiver.pos = Vector2(48, 35)
		m.kick_ground(actor, receiver.pos, 13.0, "pass", receiver)
	elif kind == "loft_curve":
		actor.pos = Vector2(36, 45)
		actor.prev = actor.pos
		m.ball.pos = actor.pos + actor.face * 0.5
		m.ball.prev_pos = m.ball.pos
		defender.pos = Vector2(60, 34)
		receiver.pos = Vector2(83, 20)
		m.kick_lofted(actor, receiver.pos, 2.5, "lofted", receiver)
	elif kind == "chest" or kind == "outside":
		defender.pos = Vector2(75, 50)
		m.ball.owner = null
		m.ball.kicker = receiver
		m.ball.kind = "lofted"
		m.ball.z = 1.3 if kind == "chest" else 0.6
		m.ball.vz = -2.0
		m.ball.vel = Vector2(15, 0)
		m._take_possession(actor)
	elif kind == "volley" or kind == "bicycle":
		actor.pos = Vector2(88, 34)
		actor.prev = actor.pos
		actor.face = Vector2.LEFT if kind == "bicycle" else Vector2.RIGHT
		actor.vel = Vector2.ZERO
		defender.pos = Vector2(77, 50)
		m.ball.pos = actor.pos + Vector2(0.35, 0)
		m.ball.prev_pos = m.ball.pos
		m.ball.z = 1.7 if kind == "bicycle" else 0.9
		m.ball.prev_z = m.ball.z
		m.ball.kicker = receiver
		m.ball.kind = "cross"
		expect(Flair.aerial_kind(m, actor) == kind, "Ngữ cảnh chọn đúng " + kind)
		m.kick_shot(actor, kind)
	else:
		expect(Flair.start_takeon(m, actor, defender, kind), "Khởi động " + kind)
	return m

func scenario_step(m: Match) -> void:
	if m.phase != Match.PLAY:
		return
	m.tick += 1
	m.time += Cfg.DT
	m.ball.prev_pos = m.ball.pos
	m.ball.prev_z = m.ball.z
	for p: MPlayer in m.on:
		p.prev = p.pos
		p.kick_cd -= Cfg.DT
		Flair.player_step(m, p)
		m._move(p, Cfg.DT)
	m._ball_step(Cfg.DT)
	m._step_fx(Cfg.DT)

func _initialize() -> void:
	visual = OS.get_cmdline_user_args().has("visual")
	DB.ensure()
	Cfg.CONTENT_AUDIO = true
	Cfg.HALF_SECONDS = 120
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var movie := OS.get_cmdline_args().has("--write-movie")
	for kind in CASES:
		current = fixture(kind)
		var screen := MatchScreen.new()
		main.m = current
		main.spectate = true
		main._set_screen(screen)
		screen.spectate = true
		screen.setup(main, current, 0)
		screen.paused = true
		screen.set_process(false)
		screen.pv.show_tactics = false
		var frames := 90 if kind == "loft_curve" else 60
		var peak := 0.0
		for i in frames:
			scenario_step(current)
			peak = maxf(peak, current.ball.z)
			screen.pv.alpha = 1.0
			if visual or movie:
				screen._update_hud()
				await process_frame
				if visual and i in [7, 17, 30, 43]:
					await RenderingServer.frame_post_draw
					DirAccess.make_dir_recursive_absolute("res://shots/flair")
					root.get_texture().get_image().save_png("res://shots/flair/%s_%02d.png" % [kind, i])
		if kind == "sombrero":
			expect(peak > 2.0, "Sombrero nhả bóng và bay cao thật (%.2f m)" % peak)
		if kind == "loft_curve":
			expect(peak > 3.0 and (int(current.dbg.get("flair_loft_curve", 0)) > 0 or int(current.dbg.get("ballstyle_banana_loft", 0)) > 0), "Bóng chuyền có độ cao và độ cong thật")
		if kind == "volley" or kind == "bicycle":
			expect(int(current.teams[0].stats["sh"]) == 1, "Dứt điểm trên không tính đúng một cú sút")
		await process_frame
	expect(Cfg.SP_SLOWMO == 1.0, "Không tự bật slow motion")
	print("FLAIR SHOWCASE: ", failures, " lỗi")
	quit(0 if failures == 0 else 1)
