class_name MTeam
extends RefCounted

## Một đội trong trận: đội hình, chiến thuật, trạng thái pha, thống kê.

var idx := 0
var club: Dictionary
var name := ""
var short := ""
var c1 := Color.WHITE
var c2 := Color.BLACK
var tac: Dictionary
var squad: Array = []          # MPlayer (cả đội)
var xi: Array = []             # MPlayer hoặc null theo slot
var bench: Array = []          # MPlayer dự bị
var dir := 1                   # +1 tấn công sang phải (x tăng)
var score := 0
var subs_used := 0
var pending: Array = []        # [[ra, vào], ...] — thực hiện khi bóng chết
var human := false
var auto_subs := true          # trợ lý tự thay người
var auto_tactics := true       # trợ lý tự đổi chiến thuật
var ai_flags := {}
var mentality := 0             # tâm thế HLV máy: −3 tử thủ … 0 cân bằng … +3 tất tay (Manager, Cfg.AI_ADAPT)
var trig_until := -99.0        # pressing theo tín hiệu: còn hiệu lực tới (Cfg.PRESS_TRIG)
var trig_kind := ""            # back (chuyền về) / back_to_goal (quay lưng) / line (sát biên)
var trig_on: MPlayer = null    # đối thủ là mục tiêu
var trig_called := -99.0
var waste_sec := 0.0           # giây mô phỏng đã câu giờ (trọng tài bù)

# ── Pha ──
var regain_t := -99.0
var lost_t := -99.0
var counter_until := -99.0
var counter_kind := ""
var rot_side := 0.0            # xoay vị trí cánh đang diễn ra ở cánh nào (±1, khung đội)
var rot_start := -99.0
var rot_until := -99.0
var rot_cd_until := -99.0
var bu_plan := "short"         # triển khai từ thủ môn: short (trung vệ tách rộng, chuyền ngắn) / long (dâng người, phất dài)
var gegen_until := -99.0
var last_banner_t := -99.0

# ── Đội hình (hệ toạ độ của đội: f = mét tính từ khung thành mình) ──
var line_f := 30.0
var block_len := 30.0
var att_line_f := 30.0
var fwd_f := 80.0
var opp_line_f := 52.5
var engage_f := 70.0
var engaged := false
var pressers: Array = []
var counter_man: MPlayer = null
var golden_n := 0                # Golden Combi: số đường chuyền liên tiếp giữa cặp (Specials.on_receive)
var golden_t := -99.0
var gc_goal := 0                 # Golden Combi: chuỗi ép ban bật đang chạy — số đường chuyền cần đạt (4–5), 0 = không
var gc_last := -99.0             # lúc bắt đầu chuỗi gần nhất (hồi Cfg.SP_GC_CD)
var man_marks := {}            # MPlayer hậu vệ → MPlayer đối thủ
var linkups: Array = []          # Link-up HLV đang kích hoạt trên sân: [{id, name, family, defensive, cp, km}]
var linkup_fx_until := -99.0     # hồi chiêu hiệu ứng tia tím trên sân
var linkup_ev_until := -99.0     # hồi chiêu log bình luận Link-up
var trap_until := -99.0          # hạn pha dâng bẫy việt vị đồng loạt ("Step up!")
var trap_cd_until := -99.0       # hồi chiêu kích hoạt bẫy việt vị chủ động
var trap_line_f := 0.0           # tuyến f hàng thủ đang đồng loạt dâng bẫy
var trap_lagger: MPlayer = null  # hậu vệ bước trễ 0.3-0.5s dễ phá bẫy
var trap_lag_until := -99.0      # mốc thời gian hết nhịp bước trễ
var trap_fx_cd := -99.0          # hồi chiêu callout bẫy việt vị
# ── Blue Lock team state ──
var anime_series := ""
var chem_a: MPlayer = null
var chem_b: MPlayer = null
var chem_until := -99.0
var chem_name := ""
var blueprint_until := -99.0
var star_change_used := false
var star_master: MPlayer = null
var star_replaced: MPlayer = null
var star_until := -99.0
var star_slot := -1

var stats := {}

func setup(c: Dictionary, t: int, tactic: Dictionary) -> void:
	club = c
	idx = t
	name = String(c["name"])
	short = String(c["short"])
	c1 = Color(String(c["c1"]))
	c2 = Color(String(c["c2"]))
	anime_series = String(c.get("anime_series", "tsubasa" if bool(c.get("anime", false)) else ""))
	tac = Coaches.tactic(tactic, String(tactic.get("coach", "auto")))
	stats = {"poss": 0.0, "sh": 0, "sh_on": 0, "xg": 0.0, "pas": 0, "pas_ok": 0, "long": 0, "long_ok": 0,
		"through": 0, "through_ok": 0, "cross": 0, "cross_ok": 0, "tkl": 0, "int": 0, "fouls": 0, "yc": 0, "rc": 0,
		"corners": 0, "offsides": 0, "counters": 0, "saves": 0, "drb_ok": 0, "press_win": 0, "line_sum": 0.0, "line_n": 0,
		"gk_catch": 0, "gk_parry": 0, "gk_punch": 0, "gk_claim": 0, "gk_fumble": 0, "gk_throw": 0, "gk_kick": 0,
		"throws": 0, "throws_ok": 0, "throws_quick": 0, "throws_long": 0, "linkups": 0}

func style() -> Dictionary:
	return Tac.STYLES[String(tac["style"])]

func has_adv(id_: String) -> bool:
	return (tac["adv"] as Array).has(id_)

func on_pitch() -> Array:
	var r: Array = []
	for p in xi:
		if p != null:
			r.append(p)
	return r

func gk() -> MPlayer:
	if xi.size() > 0 and xi[0] != null:
		return xi[0]
	return null

func slot_def(i: int) -> Dictionary:
	return Tac.slots(String(tac["fm"]))[i]

func counter_active(now: float) -> bool:
	return now < counter_until

func gegen_active(now: float) -> bool:
	return now < gegen_until

func avg_stamina() -> float:
	var s := 0.0
	var n := 0
	for p: MPlayer in on_pitch():
		s += p.stamina
		n += 1
	return s / maxf(1.0, n)
