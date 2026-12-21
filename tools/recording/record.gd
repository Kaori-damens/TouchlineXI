extends SceneTree

## ═══════════════════════════════════════════════════════════════════════════
## QUAY VIDEO 1 TRẬN CHẾ ĐỘ 2 HLV MÁY — Movie Maker của Godot, trận tất định theo seed
## ═══════════════════════════════════════════════════════════════════════════
##   "/c/Godot/Godot_v4.7-stable_win64.exe" --path . --resolution 1920x1080 --write-movie videos/raw/tran.avi --fixed-fps 60 --script tools/recording/record.gd -- home=arsenal away=mc seed=7 half=180 fps=60
##   half=  : giây mô phỏng / hiệp (180 = trận 6 phút, giống nút "6 phút" ở menu)
##   speed= : tốc độ trận (mặc định 1) · ht= giây dừng ở màn nghỉ giữa hiệp (5) · end= giây ở màn kết quả (6) · intro= giây trước giao bóng (1.5)
##   layer  : giữ lớp "Phân tích" khi quay (mặc định TẮT cho video sạch) · thêm `--resolution 1920x1080` để quay Full HD
##   dry    : chạy thử không quay (tua ×8), in diễn biến để đối chiếu với `probe.gd mode=pick` (cùng seed + half = cùng trận)
##   from= until= : chỉ quay 1 tình huống — tua tức thì (không ghi hình) tới giây mô phỏng `from`, quay tới `until` rồi dừng
##                  (giây mô phỏng lấy từ `probe.gd mode=tikipick` / `story`; trận đá đúng từng bước như trận gốc → cùng diễn biến)
## Tìm trận hay bằng `probe.gd mode=pick`. extends SceneTree, KHÔNG override _process.

var FPS := 30.0                  # khớp với --fixed-fps (truyền fps=60 khi quay 60 khung/giây)
var main: Main
var args := {}

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			var kv := a.split("=", true, 1)
			args[kv[0]] = kv[1]
		else:
			args[a] = "1"
	if args.has("ballmodel"):
		Cfg.BALL_MODEL_VERSION = int(args["ballmodel"])
	if args.has("flair"):
		Cfg.FLAIR = args["flair"] != "0"
	var dry := args.has("dry")
	FPS = float(args.get("fps", "30"))
	Cfg.HALF_SECONDS = float(args.get("half", "180"))
	main = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await _wait(3)
	main.home_key = String(args.get("home", "arsenal"))
	main.away_key = String(args.get("away", "mc"))
	main.home_coach = Coaches.valid(String(args.get("hcoach", "auto")))
	main.away_coach = Coaches.valid(String(args.get("acoach", "auto")))
	main.spectate = true
	# Chế độ 2 HLV máy, dựng đúng seed ngay từ đầu (mã trận trên màn = mã xem lại trong game)
	main.show_prematch(int(args.get("seed", "1")))
	await _wait(2)
	var ms: MatchScreen = main.screen
	ms.paused = true
	# Quay video: tắt lớp "Phân tích" (nhãn hành vi, vạch hàng thủ, mũi tên chạy chỗ) — giữ lại bằng layer=1
	if ms.pv.show_tactics and not args.has("layer"):
		ms._toggle_layer()
	# Chỉ quay 1 tình huống: tua tức thì trong 1 khung hình (không ghi hình đoạn tua) tới giây mô phỏng `from`
	if args.has("from"):
		var t0 := float(args["from"])
		while main.m.time < t0 and main.m.phase != Match.FULLTIME:
			if main.m.phase == Match.HALFTIME:
				main.m.start_second_half()
				main.m.pause_request = ""
			main.m.step()
		_sc_seen = main.m.teams[0].score + main.m.teams[1].score
	ms._update_hud()
	await _secs(float(args.get("intro", "1.5")), dry)
	ms._set_speed(8.0 if dry else float(args.get("speed", "1")))
	if args.has("until"):
		while main.m.time < float(args["until"]) and main.m.phase != Match.FULLTIME:
			await process_frame
			_goal_marks()
		await _secs(float(args.get("end", "1.5")), dry)
		quit()
		return
	# Nghỉ giữa hiệp: dừng ở bảng chiến thuật vài giây rồi bấm "Đá hiệp 2" (in mốc giây trong video của từng bàn → cắt clip)
	while ms.overlay == null:
		await process_frame
		_goal_marks()
	print("  nghỉ giữa hiệp: %s %d-%d %s" % [main.m.teams[0].short, main.m.teams[0].score, main.m.teams[1].score, main.m.teams[1].short])
	await _secs(float(args.get("ht", "5")), dry)
	for c in ms.overlay.get_children():
		if c is Button and (c as Button).text.contains("hiệp 2"):
			(c as Button).pressed.emit()
	while not (main.screen is ResultScreen):
		await process_frame
		if main.m != null:
			_goal_marks()
	var m := main.m
	print("  KẾT QUẢ: %s %d-%d %s" % [m.teams[0].short, m.teams[0].score, m.teams[1].score, m.teams[1].short])
	for e in m.events:
		if String(e["kind"]) == "goal":
			print("    %s %s  [%s]" % [String(e["min"]), String(e["text"]), String(e.get("dbg", ""))])
	await _secs(float(args.get("end", "6")), dry)
	quit()

var _sc_seen := -1
## Bàn mới → in mốc giây trong video (khung hình / FPS) + giây mô phỏng của trận để cắt clip tình huống bằng ffmpeg.
func _goal_marks() -> void:
	var sc: int = main.m.teams[0].score + main.m.teams[1].score
	if _sc_seen < 0:
		_sc_seen = sc
	if sc != _sc_seen:
		_sc_seen = sc
		print("  BÀN %s  video %.2f s · mô phỏng %.2f s · %d-%d" % [main.m.minute_str(), float(Engine.get_frames_drawn()) / FPS, main.m.time, main.m.teams[0].score, main.m.teams[1].score])

func _secs(s: float, dry: bool) -> void:
	await _wait(1 if dry else int(round(s * FPS)))

func _wait(n: int) -> void:
	for i in n:
		await process_frame
