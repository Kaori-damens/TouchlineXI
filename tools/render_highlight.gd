extends SceneTree

## Render chính xác khoảng mô phỏng từ bản ghi; dùng chung cho preview và xuất clip.
func _initialize() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			args[kv[0]] = kv[1]
	var file := FileAccess.open(String(args.get("job", "")), FileAccess.READ)
	if file == null:
		quit(1)
		return
	var job: Dictionary = JSON.parse_string(file.get_as_text())
	var item: Dictionary = job["items"][int(args.get("index", 0))]
	var rec: Dictionary = job["record"]
	Cfg.CONTENT_AUDIO = bool(job.get("audio", true))
	Cfg.FLAIR_CAMERA = bool(job.get("flair_camera", true))
	Cfg.FLAIR_CLOSEUP = bool(job.get("flair_closeup", true))
	var main: Main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	# Cùng chế độ trình diễn với Xem trước: bật zoom/cận cảnh theo cấu hình job.
	main.preview_context = {"until": item["until"]}
	if not main.start_replay(rec):
		quit(2)
		return
	var screen: MatchScreen = main.screen
	screen.paused = true
	screen.set_process(false)
	screen.pv.show_tactics = false
	# Nút preview dành cho UI không xuất hiện trong video.
	for c in screen.get_children():
		if c is Button and (c as Button).text == "← Bàn dựng":
			c.hide()
	var m := main.m
	while m.time + Cfg.DT < float(item["frm"]) and m.phase != Match.FULLTIME:
		if m.phase == Match.HALFTIME:
			m.start_second_half()
			m.pause_request = ""
		m.step()
	m.pause_request = ""
	screen._update_hud()
	while m.time < float(item["until"]) and m.phase != Match.FULLTIME:
		if m.phase == Match.HALFTIME:
			m.start_second_half()
			m.pause_request = ""
		m.step()
		screen.pv.alpha = 1.0
		screen._update_hud()
		await process_frame
	quit()
