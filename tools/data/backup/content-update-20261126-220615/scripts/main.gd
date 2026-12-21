class_name Main
extends Control

## Điều phối màn hình: Menu → Chiến thuật trước trận → Trận đấu → Kết quả.

var home_key := "barca"
var away_key := "inter"
var user := 0
var screen: Control = null
var m: Match = null
var tac_cache := {}          # club key → chiến thuật người chơi đã chỉnh
var spectate := false        # xem 2 HLV máy đấu nhau
var lineup_cache := {}       # club key → [id cầu thủ theo slot]

func _ready() -> void:
	theme = UIK.theme()
	DB.ensure()
	show_menu()

func _set_screen(c: Control) -> void:
	if screen != null:
		screen.queue_free()
	screen = c
	UIK.place(c, Vector2.ZERO, Vector2(1920, 1080))
	add_child(c)

func show_menu() -> void:
	var s := MenuScreen.new()
	_set_screen(s)
	s.setup(self)

## seed_ ≥ 0: dựng đúng trận đó (quay video / tìm trận); mặc định seed ngẫu nhiên.
func new_match(seed_ := -1) -> Match:
	var hc := DB.club(home_key)
	var ac := DB.club(away_key)
	var htac: Dictionary = tac_cache.get(home_key, hc["tac"])
	var lineup: Array = []
	if lineup_cache.has(home_key):
		var ids: Array = lineup_cache[home_key]
		var cards: Array = hc["players"]
		var fm_slots := Tac.slots(String(htac["fm"])).size()
		if ids.size() == fm_slots:
			for id_ in ids:
				for i in cards.size():
					if String(cards[i]["id"]) == String(id_):
						lineup.append(i)
		if lineup.size() != fm_slots:
			lineup = []
	m = Match.new()
	var sd := seed_ if seed_ >= 0 else randi() % 1000000000
	var htac0 := (htac as Dictionary).duplicate(true)
	m.setup(hc, ac, htac0.duplicate(true), (ac["tac"] as Dictionary).duplicate(true), lineup, [], sd)
	m.rec_setup = {"htac": htac0, "lineup": lineup.duplicate()}
	m.code = Replays.code_of(home_key, away_key, sd, Cfg.HALF_SECONDS, spectate)
	var U: MTeam = m.teams[user]
	if spectate:
		m.setup(hc, ac, (hc["tac"] as Dictionary).duplicate(true), (ac["tac"] as Dictionary).duplicate(true), [], [], sd)
		U = m.teams[user]
		U.human = false
		U.auto_subs = true
		U.auto_tactics = true
		return m
	U.human = true
	U.auto_subs = false
	U.auto_tactics = false
	# Bạn chỉ đạo: ghi thao tác để xem lại (thao tác ở màn trước trận đánh dấu "trước giao bóng")
	m.rec_on = true
	m.rec_pre = true
	return m

func show_prematch(seed_ := -1) -> void:
	if spectate:
		new_match(seed_)
		_start_spectate()
		return
	new_match(seed_)
	var s := Control.new()
	_set_screen(s)
	var bg := ColorRect.new()
	bg.color = UIK.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	s.add_child(bg)
	var T: MTeam = m.teams[user]
	var O: MTeam = m.teams[1 - user]
	var title := UIK.label("CHIẾN THUẬT TRƯỚC TRẬN — %s  vs  %s" % [T.name, O.name], 28, UIK.ACCENT, true)
	UIK.place(title, Vector2(20, 14), Vector2(1300, 44))
	s.add_child(title)
	var board := TacticsBoard.new()
	UIK.place(board, Vector2(0, 70), Vector2(1920, 1010))
	s.add_child(board)
	board.setup(m, user, false)
	var back := UIK.button("← Đổi đội", show_menu, UIK.PANEL2, 18)
	UIK.place(back, Vector2(1360, 12), Vector2(150, 48))
	s.add_child(back)
	var auto := CheckBox.new()
	auto.text = "Trợ lý tự thay người"
	auto.add_theme_font_size_override("font_size", 16)
	auto.toggled.connect(func(on: bool) -> void: m.user_cmd(user, "auto", [on]))
	UIK.place(auto, Vector2(1520, 18), Vector2(220, 34))
	s.add_child(auto)
	var go := UIK.button("VÀO TRẬN  ▶", start_match_screen, Color("#1d6b4f"), 22)
	UIK.place(go, Vector2(1740, 10), Vector2(170, 52))
	s.add_child(go)

func _start_spectate() -> void:
	# KHÔNG reset_kickoff: setup đã dàn giao bóng; dàn lần 2 thì não đội tính lại vị trí từ trí nhớ lần trước → trận khác
	# với cùng seed ở probe / record / "Xem lại" (đường chuẩn của trận 2 HLV máy = setup rồi đá luôn)
	var s := MatchScreen.new()
	_set_screen(s)
	s.spectate = true
	s.setup(self, m, user)

func start_match_screen() -> void:
	var T: MTeam = m.teams[user]
	tac_cache[home_key] = (T.tac as Dictionary).duplicate(true)
	var ids: Array = []
	for p in T.xi:
		ids.append((p as MPlayer).id if p != null else "")
	lineup_cache[home_key] = ids
	m.reset_kickoff()
	m.rec_pre = false
	var s := MatchScreen.new()
	_set_screen(s)
	s.setup(self, m, user)

## Xem lại 1 trận từ bản ghi (lịch sử) hoặc từ mã trận (Replays.parse). Màn trận chỉ xem (không chỉnh được).
## Trận bạn chỉ đạo: chạy lại đúng các thao tác đã ghi (cmds) theo tick → diễn biến y hệt.
func start_replay(rec: Dictionary) -> bool:
	var hc := DB.club(String(rec["home"]))
	var ac := DB.club(String(rec["away"]))
	if hc.is_empty() or ac.is_empty():
		return false
	home_key = String(rec["home"])
	away_key = String(rec["away"])
	Cfg.HALF_SECONDS = float(rec["half"])
	spectate = bool(rec["spectate"])
	var sd := int(rec["seed"])
	m = Match.new()
	var U: MTeam
	if spectate:
		m.setup(hc, ac, (hc["tac"] as Dictionary).duplicate(true), (ac["tac"] as Dictionary).duplicate(true), [], [], sd)
		U = m.teams[user]
		U.human = false
		U.auto_subs = true
		U.auto_tactics = true
	else:
		var htac: Dictionary = rec.get("htac", {})
		if htac.is_empty():
			htac = hc["tac"]
		var lu: Array = []
		for v in rec.get("lineup", []):
			lu.append(int(v))
		m.setup(hc, ac, htac.duplicate(true), (ac["tac"] as Dictionary).duplicate(true), lu, [], sd)
		U = m.teams[user]
		U.human = true
		U.auto_subs = false
		U.auto_tactics = false
		m.replay_log = rec.get("cmds", [])
	m.replay = true
	m.code = String(rec.get("code", Replays.code_of(home_key, away_key, sd, Cfg.HALF_SECONDS, spectate)))
	if not spectate:
		# Bạn chỉ đạo: thao tác trước trận rồi dàn giao bóng — đúng thứ tự trận gốc (start_match_screen)
		m.replay_pre()
		m.reset_kickoff()
	var s := MatchScreen.new()
	_set_screen(s)
	s.spectate = true
	s.setup(self, m, user)
	return true

func show_result(match_: Match, user_team: int) -> void:
	if not match_.replay and match_.code != "":
		Replays.save(Replays.record_of(self, match_))
	var s := ResultScreen.new()
	_set_screen(s)
	s.setup(self, match_, user_team)
