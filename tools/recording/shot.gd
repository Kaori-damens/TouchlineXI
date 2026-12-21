extends SceneTree

## ═══════════════════════════════════════════════════════════════════════════
## CHỤP MÀN HÌNH — soi giao diện + hành vi trận bằng mắt
## ═══════════════════════════════════════════════════════════════════════════
##   "/c/Godot/Godot_v4.7-stable_win64.exe" --path . --script tools/recording/shot.gd -- [ui] [home=barca away=inter] [at=20,40] [seq=30:2:6] [seed=1]
##   ui    : chụp menu, chiến thuật trước trận, overlay chỉ đạo, kết quả
##   flow [spect] [swap] : chạy trận bằng vòng lặp thật (spect = chế độ 2 HLV máy, swap = bấm đổi đội lúc nghỉ giữa hiệp)
##   at=   : chụp màn trận ở các giây mô phỏng
##   seq=  : bắt đầu:bước:số ảnh (chuỗi ảnh liên tiếp để xem 1 pha bóng)
##   half=180 : giây mô phỏng / hiệp (khớp probe / record)
##   spect seed=N : dựng trận theo đường chuẩn 2 HLV máy → cùng diễn biến với probe cùng seed (không có spect: dựng lại trên trận đã chạy vài khung → khác probe)
##   restart=goalkick:2 : tua tới lần thứ 2 có tình huống bóng chết loại đó (goalkick/throw/corner/fk…; gkhands = TM bắt bóng; call = có lời hô bóng; combo = phối hợp hoàn thành; dbg-<bộ đếm> = bộ đếm dbg tăng, vd dbg-combo_bite);
##            khi đó at=/seq= tính theo giây KỂ TỪ lúc bóng chết đó bắt đầu
## Bản CÓ cửa sổ (headless không có pixel). extends SceneTree, KHÔNG override _process.

const OUT := "res://shots"
var main: Main
var args := {}

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			var kv := a.split("=", true, 1)
			args[kv[0]] = kv[1]
		else:
			args[a] = "1"
	DirAccess.make_dir_recursive_absolute(OUT)
	if args.has("ballmodel"):
		Cfg.BALL_MODEL_VERSION = int(args["ballmodel"])
	if args.has("flair"):
		Cfg.FLAIR = args["flair"] != "0"
	if args.has("half"):
		Cfg.HALF_SECONDS = float(args["half"])   # khớp probe / record (half=180)
	main = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await _wait(3)
	main.home_coach = Coaches.valid(String(args.get("hcoach", "auto")))
	main.away_coach = Coaches.valid(String(args.get("acoach", "auto")))
	main.home_key = String(args.get("home", "barca"))
	main.away_key = String(args.get("away", "inter"))
	if args.has("flow"):
		await _flow()
		quit()
		return
	if args.has("spectate"):
		await _spectate()
		quit()
		return
	if args.has("ui"):
		await _shot("u0_menu")
		(main.screen as MenuScreen)._open_replays()
		await _wait(2)
		await _shot("u0b_replays")
		main.show_menu()
		await _wait(2)
		main.show_prematch()
		await _wait(2)
		var board := _find_board(main.screen)
		if board != null:
			board._on_click(main.m.teams[0].xi[9])
		await _shot("u1_prematch")
	elif args.has("spect") and args.has("seed"):
		# Đường chuẩn 2 HLV máy (= probe / record / "Xem lại"): setup(seed) rồi đá → cùng seed ra cùng trận với probe
		main.spectate = true
		main.show_prematch(int(args["seed"]))
		(main.screen as MatchScreen).paused = true
	else:
		main.show_prematch()
	if not args.has("spect"):
		await _wait(2)
		main.start_match_screen()
	await _wait(2)
	var ms: MatchScreen = main.screen
	ms.paused = true
	if args.has("seed") and not args.has("spect"):
		var hc := DB.club(main.home_key)
		var ac := DB.club(main.away_key)
		main.m.setup(hc, ac, hc["tac"], ac["tac"], [], [], int(args["seed"]))
	var times: Array = []
	if args.has("at"):
		for s in String(args["at"]).split(","):
			times.append(float(s))
	if args.has("seq"):
		var p := String(args["seq"]).split(":")
		for i in int(p[2]):
			times.append(float(p[0]) + float(p[1]) * i)
	if times.is_empty():
		times = [25.0]
	var t := 0.0
	if args.has("restart"):
		var rp := String(args["restart"]).split(":")
		var want := int(rp[1]) if rp.size() > 1 else 1
		var seen := 0
		var was := ""
		while main.m.phase != Match.FULLTIME:
			if main.m.phase == Match.HALFTIME:
				main.m.start_second_half()
				main.m.pause_request = ""
			main.m.step()
			t += Cfg.DT
			var k := String(main.m.restart.get("kind", "")) if main.m.phase == Match.DEAD else ""
			if rp[0] == "call":
				k = ""
				for f: Dictionary in main.m.fx:
					if String(f["kind"]) == "call" and float(f["age"]) < 0.05:
						k = "call"
			if rp[0].begins_with("dbg-"):
				# Bộ đếm dbg của trận tăng (vd dbg-combo_bite = hậu vệ cắn câu)
				var dk := rp[0].substr(4)
				var cnt := int(main.m.dbg.get(dk, 0))
				k = "dbg" if cnt > int(args.get("_dbgc", "0")) else ""
				args["_dbgc"] = str(cnt)
				if k == "dbg":
					was = ""
			if rp[0] == "combo":
				k = ""
				for f: Dictionary in main.m.fx:
					if String(f["kind"]) == "text" and ["1-2!", "Third man!", "Overlap!", "Underlap!", "Decoy run!", "Rotation!"].has(String(f["text"])) and float(f["age"]) < 0.05:
						k = "combo"
						print("    ", String(f["text"]))
			if rp[0] == "tactic":
				# HLV máy đổi chiến thuật (thẻ trên sân)
				k = ""
				for f: Dictionary in main.m.fx:
					if String(f["kind"]) == "tactic" and float(f["age"]) < 0.05:
						k = "tactic"
						print("    ", String(f["text"]))
			if rp[0] == "gkhands":
				var o := main.m.ball.owner
				k = "gkhands" if o != null and o.is_gk and o.gk_hands else ""
			if (k == rp[0] or (k == "dbg" and rp[0].begins_with("dbg-"))) and was != k:
				seen += 1
				print("  %s #%d lúc t=%.1f (%s) đội %s" % [k, seen, t, main.m.minute_str(), (main.m.teams[main.m.ball.owner.team if k == "gkhands" else int(main.m.restart["team"])].short if k != "call" and k != "combo" and k != "dbg" and k != "tactic" else "-")])
				if seen >= want:
					break
			was = k
		for i in times.size():
			times[i] = t + float(times[i])
	for target in times:
		while t < float(target):
			if main.m.phase == Match.HALFTIME:
				main.m.start_second_half()
				main.m.pause_request = ""
			main.m.step()
			t += Cfg.DT
		ms.pv.alpha = 1.0
		ms._update_hud()
		await _shot("m_%05.1f" % t)
	if args.has("ui"):
		ms._open_tactics()
		await _shot("u2_tactics_live")
		ms._close_tactics()
		while main.m.phase != Match.FULLTIME:
			if main.m.phase == Match.HALFTIME:
				main.m.start_second_half()
			main.m.step()
		main.show_result(main.m, 0)
		await _shot("u3_result")
		(main.screen as ResultScreen)._set_tab(1)
		await _shot("u4_analysis")
	quit()

func _find_board(n: Node) -> TacticsBoard:
	if n is TacticsBoard:
		return n
	for c in n.get_children():
		var r := _find_board(c)
		if r != null:
			return r
	return null

func _wait(n: int) -> void:
	for i in n:
		await process_frame

func _shot(name: String) -> void:
	await _wait(3)
	var img := get_root().get_texture().get_image()
	img.save_png(OUT + "/" + name + ".png")
	print("  chụp ", name, "  ", main.m.minute_str() if main.m else "", "  ")


## flow : chạy trận bằng vòng lặp THẬT (MatchScreen._process, ×8, hiệp 30 s) → nghỉ giữa hiệp → bấm "Đá hiệp 2" → kết quả
func _flow() -> void:
	Cfg.HALF_SECONDS = 30.0
	if args.has("spect"):
		# Chế độ xem 2 HLV máy: vào thẳng trận
		main.spectate = true
		main.show_prematch()
		await _wait(2)
	else:
		main.show_prematch()
		await _wait(2)
		main.start_match_screen()
		await _wait(2)
	var ms: MatchScreen = main.screen
	ms._set_speed(8.0)
	var frames := 0
	while ms.overlay == null and frames < 3000:
		await process_frame
		frames += 1
	print("  nghỉ giữa hiệp sau ", frames, " khung, phút ", main.m.minute_str(), " pha ", main.m.phase)
	await _shot("f1_halftime")
	if args.has("swap"):
		# Bấm "⇄ Xem đội …" lúc nghỉ giữa hiệp (trước đây làm trận treo)
		ms._switch_view()
		await _wait(3)
		ms._switch_view()
		await _wait(3)
		print("  đã đổi đội 2 lần lúc nghỉ — pha ", main.m.phase)
	var btn: Button = null
	for c in ms.overlay.get_children():
		if c is Button and (c as Button).text.contains("hiệp 2"):
			btn = c
	print("  nút hiệp 2: ", btn != null)
	if btn != null:
		btn.pressed.emit()
	frames = 0
	while not (main.screen is ResultScreen) and frames < 4000:
		await process_frame
		frames += 1
	print("  kết quả sau ", frames, " khung: ", main.screen is ResultScreen, "  tỉ số ", main.m.teams[0].score, "-", main.m.teams[1].score)
	await _shot("f2_result")


## spectate : chế độ xem 2 HLV máy — menu, trận, bảng chiến thuật chỉ xem (2 đội)
func _spectate() -> void:
	main.spectate = true
	main.show_menu()
	await _wait(2)
	await _shot("s0_menu")
	main.show_prematch()
	await _wait(2)
	var ms: MatchScreen = main.screen
	ms.paused = true
	var t := 0.0
	while t < 40.0:
		main.m.step()
		t += Cfg.DT
	ms._update_hud()
	await _shot("s1_match")
	ms._open_tactics()
	await _shot("s2_tactics_home")
	ms._switch_view()
	await _shot("s3_tactics_away")
