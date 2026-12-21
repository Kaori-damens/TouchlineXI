class_name I18n
extends RefCounted

## Song ngữ Việt / Anh cho toàn bộ giao diện, thông báo sân và bình luận.
## Quy ước: tên kỹ thuật sút/chuyền/skill giữ nguyên Tiếng Anh ở cả hai chế độ.

static var lang := "vi"
const PREF_PATH := "user://lang.cfg"

static func is_en() -> bool:
	return lang == "en"

static func load_pref() -> void:
	if FileAccess.file_exists(PREF_PATH):
		var f := FileAccess.open(PREF_PATH, FileAccess.READ)
		if f != null:
			var code := f.get_as_text().strip_edges().to_lower()
			if code == "vi" or code == "en":
				lang = code

static func set_lang(code: String, save := true) -> void:
	lang = "en" if code.to_lower() == "en" else "vi"
	if save:
		var f := FileAccess.open(PREF_PATH, FileAccess.WRITE)
		if f != null:
			f.store_string(lang)

static func toggle() -> void:
	set_lang("en" if lang == "vi" else "vi", true)

static func t(vi: String, en: String) -> String:
	return en if lang == "en" else vi

static func tf(vi: String, en: String, args: Array) -> String:
	var tmpl := en if lang == "en" else vi
	return tmpl % args if not args.is_empty() else tmpl

const FX_MAP := {
	"bl_chem_ready": ["◆ Chemical Reaction · Số cặp trên sân (%d)", "◆ Chemical Reaction · Active pairs (%d)"],
	"bl_ego_meter": ["Năng lượng Ego", "Ego charge"],
	# Tranh chấp, lỗi & trọng tài
	"sliding_tackle": ["Xoạc bóng!", "Sliding tackle!"],
	"missed_slide": ["Xoạc hụt!", "Missed slide!"],
	"goal_line_clear": ["Phá bóng vạch vôi!", "Goal-line clearance!"],
	"last_ditch_slide": ["Xoạc cứu thua!", "Last-ditch slide!"],
	"appeal_foul": ["Đòi phạt!", "Appeals for a foul!"],
	"beat_2": ["Vượt 2 người!", "Beat 2 players!"],
	"press_beaten": ["Thoát pressing!", "Press beaten!"],
	"played_out_press": ["Thoát ép!", "Played out of the press!"],
	"tactical_foul": ["Phạm lỗi chiến thuật!", "Tactical foul!"],
	"advantage": ["Lợi thế!", "Advantage!"],
	"back_fk": ["Quay lại đá phạt", "Back for the free kick"],
	"penalty_banner": ["PHẠT ĐỀN!", "PENALTY!"],
	"red_card_banner": ["THẺ ĐỎ! %s", "RED CARD! %s"],
	"collision": ["Va chạm!", "Collision!"],
	"shoulder_barge": ["SHOULDER BARGE!", "SHOULDER BARGE!"],
	"arm_fend": ["ARM FEND!", "ARM FEND!"],
	"push_foul": ["Đẩy người!", "Push foul!"],
	"arm_foul": ["Lỗi dùng tay!", "Arm foul!"],
	"drafter_block": ["Chặn chui gầm!", "Drafter block!"],
	"blocked": ["Bị chặn!", "Blocked!"],
	"charged_down": ["Chặn phát bóng!", "Charged down!"],
	"blown_away": ["Bị hất văng!", "Blown away!"],
	# Thủ môn, khung thành & bàn thắng
	"gk_catch": ["BẮT DÍNH", "CAUGHT!"],
	"gk_parry": ["ĐẨY RA!", "PARRIED!"],
	"gk_claim": ["BẮT BÓNG BỔNG", "CLAIMED!"],
	"gk_punch": ["ĐẤM BÓNG!", "PUNCHED!"],
	"woodwork": ["DỘI KHUNG GỖ!", "WOODWORK!"],
	"goal_banner": ["VÀOOO!  %s %d - %d %s", "GOAL!  %s %d - %d %s"],
	"offside": ["VIỆT VỊ", "OFFSIDE"],
	# Tình huống cố định & nhịp trận
	"quick_throw": ["NÉM BIÊN NHANH", "QUICK THROW"],
	"quick_fk": ["ĐÁ PHẠT NHANH", "QUICK FREE KICK"],
	"short_corner": ["PHẠT GÓC NGẮN", "SHORT CORNER"],
	"time_wasting": ["Câu giờ!", "Time wasting!"],
	"counter_quick": ["⚡ PHẢN CÔNG NHANH — %s", "⚡ QUICK COUNTER — %s"],
	"counter_long": ["🚀 PHẢN CÔNG BÓNG DÀI — %s", "🚀 LONG BALL COUNTER — %s"],
	"gegenpress": ["🔥 GEGENPRESS — %s", "🔥 GEGENPRESS — %s"],
	"dummy_run": ["Chạy nghi binh!", "Dummy run!"],
	"dash_train": ["Chuyến tàu 5m50!", "Dash & Train!"],
	"far_knockdown": ["Trả ngược cột xa!", "Far-post knockdown!"],
	"trap_broken": ["BẪY VIỆT VỊ HỎNG!", "TRAP BROKEN!"],
	"onside": ["KHÔNG VIỆT VỊ!", "ONSIDE!"],
	# Câu hô trên sân
	"call_mine": ["Của tôi!", "Mine!"],
	"call_keeper": ["Thủ môn!", "Keeper's!"],
	"call_press": ["Áp sát!", "Press!"],
	"call_keeper_out": ["TM ra ngoài!", "Keeper's out!"],
	"call_cover_line": ["Bọc vạch vôi!", "Cover the line!"],
	"call_step_up": ["Dâng lên!", "Step up!"],
	# Phối hợp
	"combo_wall": ["1-2!", "1-2!"],
	"combo_third": ["Người thứ 3!", "Third man!"],
	"combo_overlap": ["Chồng biên!", "Overlap!"],
	"combo_underlap": ["Bó vào trong!", "Underlap!"],
	"combo_decoy": ["Nghi binh!", "Decoy run!"],
	"combo_rotation": ["Xoay cánh!", "Rotation!"],
}

static func fx(key: String, args: Array = []) -> String:
	var pair: Array = FX_MAP.get(key, [key, key])
	var tmpl := String(pair[1] if lang == "en" else pair[0])
	return tmpl % args if not args.is_empty() else tmpl

const TAG_EN := {
	"Theo người": "Zonal",
	"Kèm người": "Man-Mark",
	"Theo người chạy": "Tracking",
	"Cắn câu": "Baited",
	"Bọc lót": "Covering",
	"Che vạch vôi": "Cover Line",
	"Pressing phát bóng": "Press GK",
	"Bước trễ!": "Late Step!",
	"Áp sát thận trọng": "Cautious Press",
	"Ép thủ môn": "Press GK",
	"Hỗ trợ": "Support",
	"Lao ra": "Rush Out",
	"Lùi về": "Drop Back",
	"Mở góc chuyền": "Open Lane",
	"Chặn đường": "Contain",
	"Ra đón bóng": "Claim Cross",
	"Ép chuyền về": "Press Backpass",
	"Ép sau lưng": "Press Back",
	"Ép biên": "Touchline Press",
	"Che đường chuyền": "Cover Shadow",
	"Dâng lên": "Push Up",
	"Chạy sau lưng": "Run Behind",
	"Chạy chéo vào khe": "Diagonal Gap",
	"Kéo về nhận": "Come Short",
	"Làm tường": "Wall Pass",
	"Chồng biên": "Overlap",
	"Bó vào trong": "Underlap",
	"Xoay vị trí": "Rotation",
	"Đỡ lưng": "Back Support",
	"Bọc lót giữa": "Central Cover",
	"Góc chuyền": "Pass Angle",
	"Lùi nhận": "Drop Receive",
	"Tách rộng": "Split Wide",
	"Mở biên": "Offer Wide",
	"Khép vào": "Tuck In",
	"Nhường biên": "Give Lane",
	"Băng vào khe": "Gap Run",
	"Cột gần": "Near Post",
	"Cột xa": "Far Post",
	"Mép vòng cấm": "Box Edge",
	"Giữa vòng cấm": "Central Box",
	"Sau cột xa": "Back Post",
	"Chờ người chạy": "Wait Run",
	"Giữ bóng góc cờ": "Corner Hold",
	"Giữ nhịp": "Tempo",
	"Mở người": "Half-Turn",
	"Ôm bóng": "Hold Ball",
	"Quan sát": "Scanning",
	"Quay lưng": "Back to Goal",
	"Đón bóng": "Receive",
	"Bứt tốc": "Sprint",
	"Khối thấp": "Low Block",
	"Khối giữa": "Mid Block",
	"Khối cao": "High Block",
	"Tì đè": "Shoulder Barge",
	"Tay cản": "Arm Shield",
	"Che bóng": "Shielding",
	"Tranh 50-50": "50-50 Duel",
}

static func tag(s: String) -> String:
	if lang != "en" or s == "":
		return s
	return String(TAG_EN.get(s, s))

const STYLE_DESC_EN := {
	"possession": "Patient short passing with close support triangles and fewer long balls. Counter-press immediately after losing possession.",
	"quick_counter": "High pressing block; upon regaining the ball, attack vertically with through balls and pace.",
	"long_ball_counter": "Sit deep to absorb pressure, then launch early long balls into space behind the defense.",
	"out_wide": "Stretch the pitch horizontally, move the ball to wide channels, and deliver crosses into the box.",
	"long_ball": "Bypass midfield with direct aerial passes to the target forward and fight for second balls.",
}

static func style_name(id: String) -> String:
	if not Tac.STYLES.has(id):
		return id
	var d: Dictionary = Tac.STYLES[id]
	return String(d["en"] if lang == "en" else d["vi"])

static func style_desc(id: String) -> String:
	if not Tac.STYLES.has(id):
		return ""
	if lang == "en":
		return String(STYLE_DESC_EN.get(id, String(Tac.STYLES[id]["desc"])))
	return String(Tac.STYLES[id]["desc"])

const ADV_EN := {
	"tiki_taka": ["Tiki-Taka", "Teammates close in tightly on the carrier and favor quick one-touch passing."],
	"false_nine": ["False Nine", "Centre-forward drops deep to pull centre-backs out while wingers cut inside."],
	"attacking_fullbacks": ["Attacking Full-backs", "Both full-backs push up beside the wide midfielders in possession."],
	"anchoring": ["Anchoring", "Defensive midfielder stays anchored in front of the back line without venturing forward."],
	"centering_targets": ["Centering Targets", "Extra attackers attack the box when the ball goes wide, increasing crosses."],
	"gegenpress": ["Gegenpress", "When possession is lost, the 3 nearest players swarm the ball for 4 seconds."],
	"counter_target": ["Counter Target", "One forward stays high without tracking back to spearhead counter-attacks."],
	"deep_line": ["Deep Defensive Line", "Back line sits deeper to protect against balls in behind."],
	"man_marking": ["Tight Man Marking", "Best defensive reader sticks closely to the most dangerous opponent."],
	"tight_marking": ["Tight Pressing", "Tighter close-down: more interceptions, higher risk of fouls or getting turned."],
	"offside_trap": ["Offside Trap", "Back line pushes up in unison to catch attackers offside."],
	"swarm_box": ["Swarm the Box", "Under heavy pressure, the whole team collapses into the penalty area."],
}

static func adv_name(id: String) -> String:
	if lang == "en" and ADV_EN.has(id):
		return String((ADV_EN[id] as Array)[0])
	return String((Tac.ADV[id] as Dictionary)["vi"]) if Tac.ADV.has(id) else id

static func adv_desc(id: String) -> String:
	if lang == "en" and ADV_EN.has(id):
		return String((ADV_EN[id] as Array)[1])
	return String((Tac.ADV[id] as Dictionary)["desc"]) if Tac.ADV.has(id) else ""

const SLIDER_EN := {
	"line": ["Defensive Line", "Low: sit deep vs balls in behind · High: squeeze up, riskier against through balls"],
	"compact": ["Compactness", "Distance from back line to front line; higher = tighter vertical block"],
	"width": ["Attacking Width", "Higher = hug touchlines to stretch the opposition"],
	"press": ["Pressing", "Intensity & number of pressers closing down the carrier (costs stamina)"],
}

static func slider_name(id: String, vi_fallback := "") -> String:
	if lang == "en" and SLIDER_EN.has(id):
		return String((SLIDER_EN[id] as Array)[0])
	if vi_fallback != "":
		return vi_fallback
	for s in Tac.SLIDERS:
		if String(s[0]) == id:
			return String(s[1])
	return id

static func slider_desc(id: String, vi_fallback := "") -> String:
	if lang == "en" and SLIDER_EN.has(id):
		return String((SLIDER_EN[id] as Array)[1])
	if vi_fallback != "":
		return vi_fallback
	for s in Tac.SLIDERS:
		if String(s[0]) == id:
			return String(s[2])
	return ""

const PS_DESC_EN := {
	"Goal Poacher": "Sits on the offside shoulder and constantly makes runs behind the defense.",
	"Fox In The Box": "Lurks inside the penalty box waiting for service.",
	"Target Man": "Holds up long balls and lays off for runners.",
	"Deep-Lying Forward": "Drops into midfield to link play.",
	"Dummy Runner": "Makes decoy runs to drag defenders out of space.",
	"Prolific Winger": "Starts wide and cuts inside to finish in the final third.",
	"Roaming Flank": "Drifts off the touchline into the central half-spaces.",
	"Cross Specialist": "Hugs the touchline to deliver early, pinpoint crosses.",
	"Classic No. 10": "Occupies the pockets between midfield and defense with minimal tracking back.",
	"Creative Playmaker": "Finds open pockets to orchestrate and slip through passes.",
	"Hole Player": "Midfielder who times late runs into the penalty area.",
	"Box To Box": "Covers the entire pitch, contributing both defensively and in attack.",
	"Orchestrator": "Drops near centre-backs to dictate tempo and distribute.",
	"Anchor Man": "Screens in front of the back four and holds position.",
	"Destroyer": "Aggressively steps out to win duels and press the carrier.",
	"Build Up": "Splits wide from goal kicks and carries forward into open space.",
	"Extra Frontman": "Centre-back who joins attacks late.",
	"Offensive Wingback": "Repeatedly overlaps down the flank in possession.",
	"Defensive Full-back": "Holds deep and tucks in to form a back three.",
	"Full-back Finisher": "Pushes forward and attacks the far post inside the box.",
	"Offensive Goalkeeper": "Plays high to sweep through balls and launch quick distributions.",
	"Defensive Goalkeeper": "Holds the goal line with sharper close-range shot-stopping reflexes.",
}

static func playstyle_name(ps: String) -> String:
	if ps == "":
		return ""
	if lang == "en" or not Tac.PLAYSTYLES.has(ps):
		return ps
	return String((Tac.PLAYSTYLES[ps] as Dictionary).get("vi", ps))

static func playstyle_desc(ps: String) -> String:
	if lang == "en":
		return String(PS_DESC_EN.get(ps, ""))
	if Tac.PLAYSTYLES.has(ps):
		return String((Tac.PLAYSTYLES[ps] as Dictionary).get("desc", ""))
	return ""

const STAT_EN := {
	"oaw": "Offensive Awareness", "bct": "Ball Control", "dri": "Dribbling", "tpo": "Tight Possession",
	"lpa": "Low Pass", "lof": "Lofted Pass", "fin": "Finishing", "hea": "Heading",
	"spk": "Set Piece Taking", "cur": "Curl", "spd": "Speed", "acc": "Acceleration",
	"kpw": "Kicking Power", "jmp": "Jump", "phy": "Physical Contact", "bal": "Balance",
	"sta": "Stamina", "daw": "Defensive Awareness", "bwi": "Ball Winning", "trb": "Defensive Engagement",
	"agg": "Aggression", "gaw": "GK Awareness", "gca": "GK Catching", "gcl": "GK Clearing",
	"gre": "GK Reflexes", "gra": "GK Reach",
}

static func stat_name(k: String) -> String:
	if lang == "en":
		return String(STAT_EN.get(k, k))
	return String(DB.STAT_NAMES.get(k, k))

const GROUP_EN := {
	"Tấn công": "Attacking",
	"Kỹ thuật": "Technical",
	"Thể chất": "Physical",
	"Phòng ngự": "Defending",
	"Thủ môn": "Goalkeeping",
}

static func group_name(vi_g: String) -> String:
	if lang == "en":
		return String(GROUP_EN.get(vi_g, vi_g))
	return vi_g

static func mentality_name(v: int) -> String:
	if lang == "en":
		return String({-3: "Park the Bus", -2: "Protect Lead", -1: "Cautious", 0: "Balanced", 1: "Push Forward", 2: "Attacking", 3: "All-Out Attack"}.get(v, "Balanced"))
	return String({-3: "Tử thủ", -2: "Giữ tỉ số", -1: "Thận trọng", 0: "Cân bằng", 1: "Dồn lên", 2: "Đẩy cao đội hình", 3: "Tất tay"}.get(v, "Cân bằng"))
