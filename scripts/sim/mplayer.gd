class_name MPlayer
extends RefCounted

## Một cầu thủ trong trận (agent). Dữ liệu thẻ gốc ở `d`, chỉ số hiệu dụng ở `ev`.

enum { SHAPE, PRESS, CHASE, RECEIVE, RUN, CARRY, SET, MARK }

const PHYS := ["spd", "acc", "phy", "bal", "jmp", "sta"]

var d: Dictionary
var id := ""
var name := ""
var short := ""
var num := 0
var team := 0
var slot := -1
var role := "CF"
var ps := ""
var psd: Dictionary = {}
var is_gk := false
var on := false
var used := false              # đã ra sân ít nhất 1 lần (thay ra rồi không vào lại)
var subbed_off := false
var sent_off := false
var base := {}
var ev := {}                   # chỉ số hiệu dụng (sau thể lực, vị trí, trait điều kiện)
var fitm := 1.0
var traits: Array = []
var hooks := {}                # hook trait luôn bật
var cond_hooks := {}           # hook trait có điều kiện đang bật
var cond_on := {}              # trait điều kiện → đang bật?
var captain_bonus := 0.0

# ── Runtime ──
var pos := Vector2.ZERO
var prev := Vector2.ZERO
var vel := Vector2.ZERO
var face := Vector2.RIGHT
var target := Vector2.ZERO
var urg := 0.6
var mode := SHAPE
var shape_target := Vector2.ZERO
var shape_urg := 0.5
var shape_tag := ""            # nhãn hành vi (để overlay chiến thuật hiển thị)
var stamina := 100.0
var stun := 0.0
var kick_cd := 0.0
var tackle_cd := 0.0
var decide_cd := 0.0
var hold_t := 0.0
var have_t := 0.0              # thời gian giữ bóng từ lúc nhận
var got_from := ""             # id đồng đội vừa chuyền cho mình (chống chuyền qua lại A→B→A)
var got_t := -99.0
var claim_t := -99.0           # thủ môn: lần cuối hô "Keeper's!" ra đón bóng bổng
var pair_n := 0                # số lần đã chuyền qua lại liên tiếp với người đó (A→B→A = 1)
var run_t := 0.0
var run_cd := 0.0
var run_side := 0.0
var run_err := 0.0
var run_kind := ""             # kiểu chạy đang thực hiện: "" (sau lưng) / wall (1-2) / third (người thứ 3) / overlap / underlap
var run_spot := Vector2.ZERO   # đích chạy (khung đội) của các kiểu phối hợp
var bite_on := ""              # hậu vệ "cắn câu": id tiền đạo nghi binh đang bám theo
var bite_until := -99.0
var run_go_t := -99.0          # chạy phối hợp chỉ bắt đầu từ thời điểm này (canh nhịp sau người nghi binh)
var combo_kind := ""           # phối hợp đang chờ hoàn thành (nhận được bóng) — giữ sau khi hết chạy
var combo_t := -99.0
var combo_by := ""             # id người được kỳ vọng chuyền vào (rỗng = ai cũng được)
var wall_for := ""             # mình là "bức tường" cho người này (vừa chuyền cho mình rồi băng lên)
var wall_t := -99.0
var third_for := ""            # người thứ 3 đang băng xuống chờ mình nhả / chọc khe
var third_t := -99.0
var late_t := 0.0
var run_y := 999.0             # làn đích (khung đội, trục ngang) của pha chạy sau lưng — khe hở giữa 2 hậu vệ (999 = chưa chọn)
var short_t := 0.0
var mark_on: MPlayer = null    # phòng ngự: đối thủ mình đang theo / kèm (để lớp phân tích vẽ đường kèm người)
var mark_kind := ""            # "Theo người" (khu vực) / "Kèm người" / "Theo người chạy" / "Cắn câu"
var cover_for: MPlayer = null  # đang bọc lót cho đồng đội này
var def_base := Vector2.ZERO
var press_ban := -99.0         # bị thoát pressing: chưa được chọn áp sát lại tới thời điểm này
var mark_prev: MPlayer = null  # người kèm ở lần cập nhật trước (quán tính chọn người)
var mark_pt := Vector2.ZERO    # điểm kèm đã tính lần trước (lơ đễnh = giữ điểm cũ thêm 1 nhịp)   # vị trí nền trong khối phòng ngự (khung đội) trước khi kèm người             # đang "kéo về nhận" (đồng đội vừa chạy sau lưng → mình lùi về làm điểm chuyền)
var recv_point := Vector2.ZERO
var recv_eta := 0.0            # thời điểm (giây mô phỏng) bóng tới điểm nhận
var recv_hurry := false        # có đối thủ tranh → chạy hết tốc
var beat_t := -99.0            # lần cuối qua người thành công (rê liên tiếp khó hơn)
var fx_t := -99.0              # lần cuối hiện huy hiệu trait rê bóng
var flair := {}                 # Động tác hiện tại: kind/start/duration/dir/controlled/exit
var flair_cd_until := -99.0
var pid_tags: Array = []          # Archetype DNA siêu sao (PlayerID)
var pid_state: Dictionary = {}    # Trạng thái chuyển động Player ID đang chạy
var pid_cd := -99.0
var pid_dance_until := -99.0
var carry_tag := ""            # nhãn người cầm bóng: "Giữ nhịp" / "Quan sát" / "Ôm bóng"
var keypass_t := -99.0
var gk_anim := ""              # thủ môn: catch / parry / punch / claim / throw / kick
var gk_anim_t := -99.0
var dive_dir := Vector2.ZERO
var dive_t := 0.0
var wait := 0.0                # đang phản ứng (chưa kịp đổi hướng)
var dive_start := -99.0
var track_vel := Vector2.ZERO   # vận tốc của mục tiêu đang bám (pressing/kèm người)
var dive_for := -99.0          # kick_time của cú sút đang bay người cứu
var gk_hands := false
var hunt_until := -99.0
var cover_until := -99.0   # đang lùi che vạch vôi (Brain._cover_line)
var ground_t := 0.0            # đang nằm sân (xoạc / va nhau / ăn vạ): không chạy, không chạm bóng
var ground_kind := ""          # slide / collide / appeal
var ground_dir := Vector2.RIGHT
var collide_cd := 0.0
var jostle_with: MPlayer = null  # đối thủ đang tì đè / bị dùng tay cản lúc này
var jostle_role := ""            # "" / "barge" (hậu vệ tì đè) / "fend" (tay cản) / "shield" (che bóng) / "clash" (50-50)
var jostle_t := 0.0              # thời gian giữ thế tì đè liên tục
var jostle_adv := 0.0            # ưu thế (-1..1: dương = người rê dùng tay cản thắng thế, âm = hậu vệ tì đè ép được)
var arm_dir := Vector2.ZERO      # hướng giơ tay cản của người cầm bóng về phía hậu vệ
var arm_strength := 0.0          # lực tay cản (0..1)
var jostle_unbal := 0.0          # độ mất thăng bằng của người cầm bóng do bị tì đè (0..1)
var jostle_cd := 0.0             # thời gian hồi sau một pha thắng/thua tì đè
var air_t := 0.0               # Skylab: đang bay (giây còn lại) — view vẽ người bay lên cao air_h
var air_max := 0.0
var air_h := 0.0
var turned := true             # nhận bóng đã mở người (false = quay lưng, có người áp sau lưng — Cfg.HALF_TURN)
var recv_kind := ""            # lần nhận bóng gần nhất: "open" (mở người) / "back" (quay lưng) / "" (không xét)        # đang bứt tốc ép thủ môn ra khỏi vòng cấm (Cfg.GK_OUT_PRESS)
var carry_to := Vector2.ZERO
# ── Blue Lock Ego runtime state (tách biệt theo từng trận) ──
var character_id := ""
var is_master := false
var ego_active := false
var ego_value := 0.0
var ego_cd := {}
var flow_until := -99.0
var flow_cd_until := -99.0
var flow_count := 0
var flow_awakened := false
var flow_title := ""
var meta_target := Vector2.ZERO
var meta_next_eval := 0.0
var meta_fx_until := -99.0
var predator_until := -99.0
var copy_trait := ""
var copy_uses := 0
var ego_sprint_until := -99.0
var ego_sprint_mult := 1.0
var ego_sprint_acc := 1.0
var zombie_until := -99.0
var ace_target: MPlayer = null
var ace_next_eval := 0.0
var last_pass_from_mate := false
var ego_last_gain_t := -99.0
var yellow := 0
var sub_min := -1
var sub_enter_until := -99.0     # vừa vào sân từ đường biên (chạy nhanh vào vị trí + hiện nhãn ▲ VÀO)
var st := {}
var rating := 6.0
var vmax := 8.0
var accel := 7.0
var react := 0.22

func setup(card: Dictionary, t: int) -> void:
	d = card
	id = String(card["id"])
	name = String(card["name"])
	short = String(card.get("short", DB.short_name(name)))
	character_id = String(card.get("character_id", ""))
	is_master = bool(card.get("is_master", false))
	team = t
	ps = String(card.get("style", ""))
	psd = Tac.PLAYSTYLES.get(ps, {})
	is_gk = String(card["pos"]) == "GK"
	base = (card["s"] as Dictionary).duplicate()
	traits = []
	for s in card.get("sk", []):
		traits.append(String(s))
	for s in card.get("ai", []):
		traits.append(String(s))
	hooks = {}
	for tid in traits:
		if not Traits.DEFS.has(tid):
			continue
		var td: Dictionary = Traits.DEFS[tid]
		if td.has("cond"):
			continue
		for h in td["hooks"]:
			hooks[h] = float(hooks.get(h, 0.0)) + float(td["hooks"][h])
	st = {"pas": 0, "pas_ok": 0, "sh": 0, "sh_on": 0, "g": 0, "a": 0, "tkl": 0, "tkl_ok": 0, "int": 0,
		"drb": 0, "drb_ok": 0, "fouls": 0, "saves": 0, "kp": 0, "min": 0.0, "blk": 0, "aer": 0}
	ego_active = false
	for hk in hooks:
		if String(hk).begins_with("sp_bl_"):
			ego_active = true
			break
	refresh()
	pid_tags = PlayerID.assign_tags(self)

func tv(h: String) -> float:
	return float(hooks.get(h, 0.0)) + float(cond_hooks.get(h, 0.0))

func is_flow(now: float) -> bool:
	return now < flow_until

func has_ego_hook(h: String) -> bool:
	if tv(h) > 0.0:
		return true
	if copy_trait != "" and copy_uses > 0 and Traits.DEFS.has(copy_trait):
		return float((Traits.DEFS[copy_trait]["hooks"] as Dictionary).get(h, 0.0)) > 0.0
	return false

func has_trait(id_: String) -> bool:
	return traits.has(id_)

func ovr() -> int:
	return int(d.get("ovr", 70))

## Bật/tắt trait điều kiện. Trả về danh sách trait vừa bật (để báo hiệu).
func refresh_traits(trailing: bool, minute: float) -> Array:
	var newly: Array = []
	cond_hooks = {}
	for tid in traits:
		if not Traits.DEFS.has(tid):
			continue
		var td: Dictionary = Traits.DEFS[tid]
		if not td.has("cond"):
			continue
		var c := String(td["cond"])
		var on_now := false
		if c == "trailing":
			on_now = trailing
		elif c == "subbed":
			on_now = sub_min >= 60
		if on_now:
			for h in td["hooks"]:
				cond_hooks[h] = float(cond_hooks.get(h, 0.0)) + float(td["hooks"][h])
			if not bool(cond_on.get(tid, false)):
				newly.append(tid)
		cond_on[tid] = on_now
	return newly

## Tính lại chỉ số hiệu dụng (gọi ~1 lần/giây).
func refresh() -> void:
	var fat := clampf(stamina / 65.0, 0.0, 1.0)
	var phys_m := 0.8 + 0.2 * fat
	var tech_m := (0.84 + 0.16 * fat) if Cfg.TIRED_TECH else (0.9 + 0.1 * fat)
	var pos_m := lerpf(0.86, 1.0, clampf((fitm - 0.6) / 0.4, 0.0, 1.0))
	var add := float(cond_hooks.get("stat_all", 0.0)) + captain_bonus + (Cfg.HOME_ADV if team == 0 else 0.0)
	for k in base:
		var v := float(base[k]) + add
		if PHYS.has(k):
			v *= phys_m
		else:
			v *= tech_m
			if not is_gk:
				v *= pos_m
		ev[k] = v
	vmax = Cfg.VMAX_BASE + float(ev["spd"]) * Cfg.VMAX_K
	accel = Cfg.ACC_BASE + float(ev["acc"]) * Cfg.ACC_K
	react = 0.3 - float(ev["daw"]) * 0.0012 if not is_gk else 0.26 - float(ev["gre"]) * 0.0011
	# Đuối sức: chậm hẳn đi (thấy rõ ở 15 phút cuối → lý do để thay người)
	var td := tired()
	vmax *= 1.0 - Cfg.TIRED_VMAX * td
	accel *= 1.0 - Cfg.TIRED_ACC * td
	react += Cfg.TIRED_REACT * td

## Mức đuối sức 0..1 (0 = còn sung, 1 = kiệt sức). Thủ môn chịu nhẹ hơn.
func tired() -> float:
	if not Cfg.FATIGUE:
		return 0.0
	var t := clampf((Cfg.TIRED_AT - stamina) / Cfg.TIRED_SPAN, 0.0, 1.0)
	return t * 0.4 if is_gk else t

func e(k: String) -> float:
	return float(ev.get(k, 50.0))

## Thời gian chạy tới điểm cách `dist` mét (xuất phát gần như đứng yên).
func time_to(dist: float) -> float:
	if dist <= 0.0:
		return 0.0
	var ramp := vmax * vmax / (2.0 * accel)
	if dist < ramp:
		return sqrt(2.0 * dist / accel)
	return dist / vmax + vmax / (2.0 * accel)

## Như time_to nhưng TÍNH ĐÀ hiện tại theo hướng `dirv` (đã chuẩn hoá): đang chạy cùng hướng không phải tăng tốc lại từ 0;
## chạy ngang / ngược hướng mất thêm thời gian phanh + đổi hướng (khớp giới hạn gia tốc trong Match._move).
func time_to_v(dist: float, dirv: Vector2) -> float:
	if dist <= 0.0:
		return 0.0
	var v0 := vel.dot(dirv)
	var side := absf(vel.cross(dirv))
	var pen := side / (accel * 1.6) * 0.5
	if v0 < 0.0:
		pen += -v0 / (accel * 1.6)
		v0 = 0.0
	v0 = minf(v0, vmax)
	var d_ramp := (vmax * vmax - v0 * v0) / (2.0 * accel)
	if dist < d_ramp:
		return (-v0 + sqrt(v0 * v0 + 2.0 * accel * dist)) / accel + pen
	return (vmax - v0) / accel + (dist - d_ramp) / vmax + pen

func dribble_speed() -> float:
	return vmax * (Cfg.DRIBBLE_BASE + e("dri") * Cfg.DRIBBLE_K)

func group() -> String:
	return String(Tac.ROLE_GROUP.get(role, "MF"))

func ps_val(k: String) -> float:
	return float(psd.get(k, 0.0))

func clear_jostle() -> void:
	jostle_with = null
	jostle_role = ""
	jostle_t = 0.0
	jostle_adv = 0.0
	arm_dir = Vector2.ZERO
	arm_strength = 0.0
