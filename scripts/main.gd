class_name Main
extends Control

## Điều phối màn hình: Menu → Chiến thuật trước trận → Trận đấu → Kết quả.

var home_key := "barca"
var away_key := "inter"
var user := 0
var screen: Control = null
var m: Match = null
var tac_cache := {}          # club key → chiến thuật người chơi đã chỉnh
var home_coach := "auto"
var away_coach := "auto"
var active_series := {}
var preview_context := {}
var spectate := true        # xem 2 HLV máy đấu nhau
var lineup_cache := {}       # club key → [id cầu thủ theo slot]

func _ready() -> void:
	I18n.load_pref()
	theme = UIK.theme()
	DB.ensure()
	show_menu()

func _dispose_match() -> void:
	if m != null and not m.disposed and m != preview_context.get("m", null):
		m.dispose()

func _exit_tree() -> void:
	_dispose_match()
	m = null

func _set_screen(c: Control) -> void:
	if screen != null:
		screen.set_process(false)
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
	_dispose_match()
	m = Match.new()
	var sd := seed_ if seed_ >= 0 else randi() % 1000000000
	var htac0 := Coaches.tactic(hc["tac"], home_coach) if spectate else Coaches.tactic(htac, home_coach)
	var atac0 := Coaches.tactic(ac["tac"], away_coach)
	m.setup(hc, ac, htac0.duplicate(true), atac0.duplicate(true), [] if spectate else lineup, [], sd)
	m.rec_setup = {"htac": htac0.duplicate(true), "atac": atac0.duplicate(true), "lineup": lineup.duplicate(), "hcoach": home_coach, "acoach": away_coach}
	m.rec_setup["series"] = active_series.duplicate(true)
	if not active_series.is_empty():
		m._ev("series", -1, I18n.tf("%s — Tập %d", "%s — Ep. %d", [active_series["title"], int(active_series["index"]) + 1]))
	m.code = Replays.code_of(home_key, away_key, sd, Cfg.HALF_SECONDS, spectate, home_coach, away_coach)
	var U: MTeam = m.teams[user]
	if spectate:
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
	var title := UIK.label(I18n.tf("CHIẾN THUẬT TRƯỚC TRẬN — %s  vs  %s", "PRE-MATCH TACTICS — %s  vs  %s", [T.name, O.name]), 28, UIK.ACCENT, true)
	UIK.place(title, Vector2(20, 14), Vector2(1300, 44))
	s.add_child(title)
	var board := TacticsBoard.new()
	UIK.place(board, Vector2(0, 70), Vector2(1920, 1010))
	s.add_child(board)
	board.setup(m, user, false)
	var back := UIK.button(I18n.t("← Đổi đội", "← Change Teams"), show_menu, UIK.PANEL2, 18)
	UIK.place(back, Vector2(1340, 12), Vector2(170, 48))
	s.add_child(back)
	var auto := CheckBox.new()
	auto.text = I18n.t("Trợ lý tự thay người", "Assistant Auto-Subs")
	auto.add_theme_font_size_override("font_size", 16)
	auto.toggled.connect(func(on: bool) -> void: m.user_cmd(user, "auto", [on]))
	UIK.place(auto, Vector2(1520, 18), Vector2(215, 34))
	s.add_child(auto)
	var go := UIK.button(I18n.t("VÀO TRẬN  ▶", "KICK OFF  ▶"), start_match_screen, Color("#1d6b4f"), 22)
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
	_dispose_match()
	m = Match.new()
	var U: MTeam
	if spectate:
		var ht: Dictionary = rec.get("htac", {})
		var at: Dictionary = rec.get("atac", {})
		if ht.is_empty():
			ht = Coaches.tactic(hc["tac"], String(rec.get("hcoach", "auto")))
		if at.is_empty():
			at = Coaches.tactic(ac["tac"], String(rec.get("acoach", "auto")))
		m.setup(hc, ac, ht.duplicate(true), at.duplicate(true), [], [], sd)
		U = m.teams[user]
		U.human = false
		U.auto_subs = true
		U.auto_tactics = true
	else:
		var htac: Dictionary = rec.get("htac", {})
		if htac.is_empty():
			htac = Coaches.tactic(hc["tac"], String(rec.get("hcoach", "auto")))
		var lu: Array = []
		for v in rec.get("lineup", []):
			lu.append(int(v))
		var atac: Dictionary = rec.get("atac", {})
		if atac.is_empty():
			atac = Coaches.tactic(ac["tac"], String(rec.get("acoach", "auto")))
		m.setup(hc, ac, htac.duplicate(true), atac.duplicate(true), lu, [], sd)
		U = m.teams[user]
		U.human = true
		U.auto_subs = false
		U.auto_tactics = false
		m.replay_log = rec.get("cmds", [])
	m.rec_setup = {"htac": rec.get("htac", {}).duplicate(true), "atac": rec.get("atac", {}).duplicate(true), "hcoach": rec.get("hcoach", "auto"), "acoach": rec.get("acoach", "auto")}
	m.flair_enabled = bool(rec.get("flair", false))
	m.ball_model_version = int(rec.get("ball_model", 1))
	var old_code := String(rec.get("code", ""))
	var fallback := 2 if bool(rec.get("gameplay_v2", old_code.ends_with("-g2"))) else 1
	if old_code.ends_with("-g3") or old_code.ends_with("-g4"):
		fallback = int(old_code.right(1))
	m.gameplay_version = int(rec.get("gameplay_version", fallback))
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
	if match_ == null or match_.disposed:
		return
	match_.pause_request = ""
	if not match_.replay and match_.code != "":
		var rec := Replays.record_of(self, match_)
		Replays.save(rec)
		if not active_series.is_empty():
			if not ContentSeries.record(String(active_series["id"]), int(active_series["index"]), rec):
				push_warning("Không lưu được kết quả series hoặc tập này đã được ghi nhận.")
			active_series.clear()
	var s := ResultScreen.new()
	_set_screen(s)
	s.setup(self, match_, user_team)

func show_series() -> void:
	active_series.clear()
	var s := SeriesScreen.new()
	_set_screen(s)
	s.setup(self)

func play_episode(series: Dictionary) -> void:
	var i := ContentSeries.next_index(series)
	if i < 0:
		return
	var f: Dictionary = series["fixtures"][i]
	home_key = String(f["home"])
	away_key = String(f["away"])
	home_coach = String(series["coaches"].get(home_key, "auto"))
	away_coach = String(series["coaches"].get(away_key, "auto"))
	Cfg.HALF_SECONDS = float(series["half"])
	spectate = true
	active_series = {"id": series["id"], "index": i, "title": series["title"]}
	show_prematch(int(f["seed"]))

func show_highlights(rec: Dictionary, items: Array) -> void:
	var s := HighlightDesk.new()
	_set_screen(s)
	s.setup(self, rec, items)

func preview_highlight(rec: Dictionary, item: Dictionary, items: Array) -> void:
	preview_context = {"rec": rec, "items": items, "until": item["until"]}
	if not start_replay(rec):
		preview_context.clear()
		show_highlights(rec, items)
		return
	var ms: MatchScreen = screen
	ms.paused = true
	while m.time + Cfg.DT < float(item["frm"]) and m.phase != Match.FULLTIME:
		if m.phase == Match.HALFTIME:
			m.start_second_half()
			m.pause_request = ""
		m.step()
	m.pause_request = ""
	ms.acc = 0.0
	ms._update_hud()
	ms.paused = false

func end_preview() -> void:
	var ctx := preview_context.duplicate(true)
	preview_context.clear()
	show_highlights(ctx["rec"], ctx["items"])
