extends SceneTree

## Các pha dàn dựng để so đường bóng, dùng API thật. visual chụp; --write-movie quay demo.
const CASES := ["banana_pass", "banana_loft", "knuckle", "rising", "dipping", "finesse", "trivela"]
var main: Main
var visual := false

func setup_case(style: String) -> Match:
	var m := Match.new()
	m.setup(DB.club("mc"), DB.club("ned"), DB.club("mc")["tac"], DB.club("ned")["tac"], [], [], 13)
	m.phase = Match.PLAY
	m.time = 20.0
	m.clock = 1800
	m.fx.clear()
	m.events.clear()
	var p: MPlayer = m.teams[0].xi[8]
	for q: MPlayer in m.teams[0].on_pitch():
		if q.name.to_lower().contains("bruyne"):
			p = q
	var receiver: MPlayer = m.teams[0].xi[9]
	var gk: MPlayer = m.teams[1].gk()
	for q: MPlayer in m.on:
		q.pos = Vector2(15 + q.num, 5 if q.team == 0 else 63)
		q.prev = q.pos
		q.target = q.pos
		q.vel = Vector2.ZERO
		q.stun = 0.0
		q.kick_cd = 0.0
	p.pos = Vector2(40, 38) if style.begins_with("banana") else (Vector2(83, 34) if ["finesse", "trivela"].has(style) else Vector2(78, 34))
	p.prev = p.pos
	p.target = p.pos
	p.face = Vector2.RIGHT
	for key in ["lpa", "lof", "cur", "fin", "kpw"]:
		p.base[key] = 95
	p.hooks["knuckle"] = 0
	p.hooks["rising"] = 0
	p.hooks["dip"] = 0
	p.hooks["curl"] = 0.2
	p.hooks["long_shot"] = 0.25
	p.have_t = 1.0
	p.d = p.d.duplicate(true)
	p.d["foot"] = "R" if style == "trivela" else "L"
	p.refresh()
	receiver.pos = Vector2(83, 38)
	receiver.prev = receiver.pos
	receiver.target = receiver.pos
	gk.pos = Vector2(103, 36)
	gk.prev = gk.pos
	gk.target = gk.pos
	gk.kick_cd = 10.0 # Pha mẫu chỉ so quỹ đạo, không diễn tả kết quả thủ môn cứu.
	m.on = [p, receiver, gk]
	m.ball.owner = p
	m.ball.pos = p.pos + Vector2(0.5, 0)
	m.ball.prev_pos = m.ball.pos
	m.poss_team = 0
	Cfg.FORCE_CURL = 1 if ["finesse", "trivela"].has(style) else 0
	if style == "banana_pass":
		m.kick_ground(p, receiver.pos, 27.0, "through", receiver, 0, -1.0)
	elif style == "banana_loft":
		m.kick_lofted(p, receiver.pos, 2.4, "lofted", receiver, 0.0, 0.0)
	else:
		m.kick_shot(p, "shot", -1.0, style)
	print("DEMO ", style, " → ", m.ball.flight_style, " spin=", m.ball.spin, " vz=", m.ball.vz)
	return m

func _initialize() -> void:
	visual = OS.get_cmdline_user_args().has("visual")
	var movie := OS.get_cmdline_args().has("--write-movie")
	DB.ensure()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	for style in CASES:
		var m := setup_case(style)
		main.m = m
		main.spectate = true
		var screen := MatchScreen.new()
		main._set_screen(screen)
		screen.spectate = true
		screen.setup(main, m, 0)
		screen.paused = true
		screen.set_process(false)
		screen.pv.show_tactics = false
		for i in 90:
			if m.phase == Match.PLAY:
				m.time += Cfg.DT
				m.tick += 1
				m.ball.prev_pos = m.ball.pos
				m.ball.prev_z = m.ball.z
				if style.begins_with("banana"):
					var receiver: MPlayer = m.on[1]
					receiver.prev = receiver.pos
					receiver.kick_cd -= Cfg.DT
					if m.ball.owner != receiver:
						if m.tick % 3 == 0:
							m._update_chase()
						m._player_ai(receiver, Cfg.DT)
					elif not receiver.flair.is_empty():
						Flair.player_step(m, receiver)
					m._move(receiver, Cfg.DT)
				m._ball_step(Cfg.DT)
				m._step_fx(Cfg.DT)
				screen.pv.alpha = 1.0
			if visual or movie:
				screen._update_hud()
				await process_frame
				if visual and i in [7, 13, 20, 30, 45, 60]:
					await RenderingServer.frame_post_draw
					DirAccess.make_dir_recursive_absolute("res://shots/ballstyles")
					root.get_texture().get_image().save_png("res://shots/ballstyles/%s_%02d.png" % [style, i])
		await process_frame
	print("BALL STYLES SHOWCASE: xong")
	quit()
