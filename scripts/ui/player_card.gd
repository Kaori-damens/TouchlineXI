class_name PlayerCard
extends PanelContainer

## Thẻ chi tiết cầu thủ: chỉ số theo nhóm, playstyle (+ ý nghĩa trong engine), trait, thể lực/điểm trận.

var box: VBoxContainer

func _init() -> void:
	add_theme_stylebox_override("panel", UIK.sbox(UIK.PANEL, UIK.LINE, 10, 1, 14))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(sc)
	box = UIK.vbox(6)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(box)
	mouse_filter = Control.MOUSE_FILTER_STOP

func clear() -> void:
	for c in box.get_children():
		c.queue_free()

func show_none(msg := "") -> void:
	clear()
	box.add_child(UIK.wrap_label(msg if msg != "" else I18n.t("Bấm vào một cầu thủ để xem chi tiết", "Click a player to inspect details"), 17, UIK.DIM, 860))

func show_player(p: MPlayer, m: Match, in_match: bool) -> void:
	clear()
	var d := p.d
	var head := UIK.hbox(10)
	head.add_child(UIK.label("#%d" % p.num, 24, UIK.DIM, true))
	head.add_child(UIK.label(p.name, 24, UIK.TEXT, true))
	var pos_txt := String(d["pos"])
	if p.slot >= 0 and p.role != pos_txt:
		pos_txt += " → " + p.role
	head.add_child(UIK.label(pos_txt, 18, UIK.fit_color(p.fitm) if p.slot >= 0 else UIK.DIM, true))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	head.add_child(UIK.label("OVR %d" % int(d["ovr"]), 22, UIK.GOLD, true))
	box.add_child(head)
	if p.is_master:
		box.add_child(_badge("👑 MASTER STRIKER", Color("#FFD633")))
	var foot_txt := I18n.t("trái", "Left") if String(d.get("foot", "R")) == "L" else I18n.t("phải", "Right")
	var meta := I18n.tf("%d tuổi · %dcm · chân %s · chân nghịch %d/4", "Age %d · %dcm · %s foot · Weak Foot %d/4", [int(d.get("age", 25)), int(d.get("h", 180)), foot_txt, int(d.get("wfa", 1)) + 1])
	if bool(d.get("loan", false)):
		meta += I18n.t(" · (bổ sung)", " · (loan)")
	box.add_child(UIK.label(meta, 15, UIK.DIM))
	if p.slot >= 0 and p.fitm < 0.95:
		box.add_child(UIK.label(I18n.tf("⚠ Đá trái sở trường (độ hợp %d%%) — chỉ số kỹ thuật giảm", "⚠ Out of position (%d%% fit) — technical stats reduced", [int(p.fitm * 100.0)]), 15, UIK.ORANGE))
	# Playstyle
	if p.ps != "":
		var row := UIK.hbox(8)
		row.add_child(UIK.label("Playstyle:", 17, UIK.DIM))
		row.add_child(UIK.label("%s" % I18n.playstyle_name(p.ps), 17, UIK.ACCENT, true))
		if not I18n.is_en():
			row.add_child(UIK.label("(%s)" % p.ps, 15, UIK.DIM))
		box.add_child(row)
		var pdesc := I18n.playstyle_desc(p.ps)
		if pdesc != "":
			box.add_child(UIK.wrap_label(pdesc, 15, UIK.TEXT, 560))
	# Trong trận
	if in_match and p.used:
		if p.ego_active and is_instance_valid(m) and not m.disposed:
			var charge := clampf(p.ego_value / 100.0, 0.0, 1.0)
			var neon := Color("#36E6FF").lerp(Color("#35FF91"), charge)
			var meter := UIK.hbox(8)
			meter.tooltip_text = I18n.fx("bl_ego_meter")
			meter.add_child(UIK.label("EGO", 15, neon, true))
			meter.add_child(UIK.Bar.new(charge, neon, Vector2(140, 10)))
			meter.add_child(UIK.label("%d / 100" % roundi(charge * 100.0), 15, neon, true))
			if p.is_flow(m.time):
				meter.add_child(_badge("◆ FLOW: " + p.flow_title, BlueLock.flow_profile(p)["col"]))
			box.add_child(meter)
			if p.copy_trait != "" and p.copy_uses > 0:
				box.add_child(_badge("◆ Chameleon: " + Traits.name_of(p.copy_trait), Color("#D6B4FF")))
		var r := UIK.hbox(10)
		r.add_child(UIK.label(I18n.t("Thể lực", "Stamina"), 16, UIK.DIM))
		r.add_child(UIK.Bar.new(p.stamina / 100.0, UIK.sta_color(p.stamina), Vector2(140, 12)))
		r.add_child(UIK.label("%d" % int(p.stamina), 16, UIK.sta_color(p.stamina), true))
		r.add_child(UIK.label(I18n.t("   Điểm", "   Rating"), 16, UIK.DIM))
		var rt := Ratings.live(m, p)
		r.add_child(UIK.label("%.1f" % rt, 18, UIK.rating_color(rt), true))
		box.add_child(r)
		# Đuối sức: nói rõ thể lực đang làm hỏng gì (chỉ số giảm thì xem cột +/- đỏ bên dưới)
		var td := p.tired()
		if td > 0.05:
			var errk := 1.0 + Cfg.TIRED_ERR * td * (2.0 if Cfg.TIRED_TECH else 1.0)
			box.add_child(UIK.label(I18n.tf("🥵 Đuối sức: chuyền / sút lệch nhiều hơn ×%.2f · đỡ bóng hỏng +%d%% · tốc tối đa −%d%% · tăng tốc −%d%%", "🥵 Fatigued: pass/shot error ×%.2f · miscontrol +%d%% · top speed −%d%% · accel −%d%%", [
				errk, int(round(100.0 * (0.1 if Cfg.TIRED_TECH else 0.05) * td)), int(round(100.0 * Cfg.TIRED_VMAX * td)), int(round(100.0 * Cfg.TIRED_ACC * td))]), 14, UIK.ORANGE))
		var s: Dictionary = p.st
		box.add_child(UIK.label(I18n.tf("Chuyền %d/%d · Sút %d (%d trúng) · Bàn %d · Kiến tạo %d · Qua người %d/%d · Tắc %d · Cắt %d", "Passes %d/%d · Shots %d (%d on) · G %d · A %d · Dribbles %d/%d · Tkl %d · Int %d", [
			s["pas_ok"], s["pas"], s["sh"], s["sh_on"], s["g"], s["a"], s["drb_ok"], s["drb"], s["tkl_ok"], s["int"]]), 15, UIK.TEXT))
	# Chỉ số
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 4)
	for g in DB.STAT_GROUPS:
		var gname := String(g[0])
		if gname == "Thủ môn" and not p.is_gk:
			continue
		if gname == "Phòng ngự" and p.is_gk:
			continue
		var col := UIK.vbox(2)
		col.add_child(UIK.label(I18n.group_name(gname), 15, UIK.BLUE, true))
		for k in g[1]:
			var key := String(k)
			var base := float(p.base[key])
			var eff := float(p.ev.get(key, base)) if in_match else base
			var rr := UIK.hbox(6)
			var nl := UIK.label(I18n.stat_name(key), 14, UIK.TEXT)
			nl.custom_minimum_size.x = 168
			rr.add_child(nl)
			rr.add_child(UIK.Bar.new(eff / 100.0, UIK.stat_color(eff), Vector2(70, 8)))
			var vl := UIK.label("%d" % int(round(eff)), 14, UIK.stat_color(eff), true)
			vl.custom_minimum_size.x = 26
			rr.add_child(vl)
			if in_match and absf(eff - base) >= 1.0:
				rr.add_child(UIK.label(("%+d" % int(round(eff - base))), 12, UIK.RED if eff < base else UIK.ACCENT))
			col.add_child(rr)
		grid.add_child(col)
	box.add_child(grid)
	# Trait
	if not p.traits.is_empty():
		box.add_child(UIK.label("Trait (%d)" % p.traits.size(), 16, UIK.PURPLE, true))
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 6)
		flow.add_theme_constant_override("v_separation", 6)
		var tfx: Dictionary = p.st.get("tfx", {})
		for tid in p.traits:
			var id_ := String(tid)
			var known := Traits.DEFS.has(id_)
			var bl := id_.begins_with("bl")
			var is_sp := bl or (known and String(Traits.DEFS[id_].get("cat", "")) == "sp")
			var txt := ("◆ " if bl else ("★ " if is_sp else "")) + Traits.name_of(id_)
			if tfx.has(id_):
				txt += "  ×%d" % int(tfx[id_])
			var active := bool(p.cond_on.get(id_, false))
			var txt_col := Color("#fff3c4") if is_sp else (UIK.TEXT if known else UIK.DIM)
			if bl:
				txt_col = Specials.color_of(id_).lightened(0.65)
			var chip := UIK.label(" " + txt + " ", 14, txt_col, is_sp)
			var cc := UIK.PANEL2
			var bd := UIK.PURPLE if active else UIK.LINE
			var bw := 1
			if is_sp:
				var spc := Specials.color_of(id_)
				cc = spc.darkened(0.72)
				bd = spc
				bw = 2
			elif known:
				cc = Color("#2a2350") if not active else Color("#4b2a7a")
			var pc := PanelContainer.new()
			pc.add_theme_stylebox_override("panel", UIK.sbox(cc, bd, 6, bw, 4))
			pc.add_child(chip)
			pc.tooltip_text = "%s\n%s" % [Traits.name_of(id_), Traits.desc_of(id_)]
			pc.mouse_filter = Control.MOUSE_FILTER_STOP
			flow.add_child(pc)
		box.add_child(flow)

func _badge(title: String, col: Color) -> Label:
	var badge := UIK.label(title, 14, col.lightened(0.25), true)
	badge.add_theme_stylebox_override("normal", UIK.sbox(col.darkened(0.85), col, 6, 1, 6))
	badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return badge
