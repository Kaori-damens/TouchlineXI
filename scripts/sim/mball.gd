class_name MBall
extends RefCounted

## Quả bóng: vị trí 2D + độ cao z. Khi có `owner` thì bóng đi theo người dắt (chạm bóng từng nhịp).
## Vật lý: sức cản không khí bậc 2 (cả khi bay lẫn khi lăn) + ma sát lăn của cỏ + cỏ hãm bóng mỗi lần nảy.

var pos := Vector2(Cfg.L * 0.5, Cfg.CY)
var z := 0.0
var vel := Vector2.ZERO
var vz := 0.0
var spin := 0.0                # độ xoáy (rad/s): hướng bay quay dần → bóng cong (+ = cong sang phải người sút)
var flair_tag := ""             # sombrero / nutmeg / loft_curve / trivela_pass
var flair_until := -99.0
var flair_sig := false
var flair_metric := ""
var curl_tag := ""             # "", "curl", "trivela" — để hiển thị / bình luận
var owner: MPlayer = null
var prev_pos := Vector2(Cfg.L * 0.5, Cfg.CY)
var prev_z := 0.0

# Dắt bóng: bóng lăn lên trước người dắt rồi được chạm lại
var touch_off := 0.5          # khoảng cách bóng trước mũi chân (m)
var touch_v := 0.0            # vận tốc bóng so với người dắt, dọc hướng mặt (m/s)

# Thông tin cú chạm cuối
var kind := ""                 # pass / through / lofted / cross / shot / header / clear / throw / loose / gk
var kicker: MPlayer = null
var intended: MPlayer = null
var last_touch: MPlayer = null
var kick_time := -99.0
var offside: Array = []        # cầu thủ cùng đội người chuyền đang việt vị lúc bóng đi
var shot_xg := 0.0
var shot_dist := 0.0
var freekick := false
var fk_tag := ""               # "", "under_wall", "dummy", "layoff" — kiểu bài đá phạt đang bay
var special := ""             # tuyệt chiêu đang mang: drive / tiger / eagle / golden / twin / skylab (Specials)
var dip := 0.0                # Drive Shot: trọng lực thêm khi bóng rơi
var knuckle := 0.0            # Lực khí động đổi hướng; không cần xoáy
var rising_lift := 0.0        # Lực nâng tăng theo thời gian của Rising Shot
var flight_age := 0.0
var flight_phase := 0.0
var flight_style := ""
var flight_origin := Vector2.ZERO
var flight_axis := Vector2.RIGHT
var flight_gk_pos := Vector2.ZERO
var target := Vector2.ZERO     # điểm đích dự kiến (chuyền/sút)
var pass_kind := ""            # loại đường chuyền đang chờ kết quả
var est_p := -1.0              # xác suất thành công AI ước tính (để hiệu chỉnh)
var calib_kind := ""           # nhãn hiệu chỉnh chi tiết (vd lofted_space)
var trap_broken := {}            # dữ liệu pha phá bẫy việt vị trên đường chuyền đang bay
var var_offside := {}            # snapshot việt vị sát nút (±0.6m) tại khoảnh khắc chuyền bóng

# Vệt bóng: vị trí các tick gần nhất khi bóng bay/lăn nhanh (view vẽ để thấy đường cong)
var hist := PackedVector3Array()

# Dự đoán quỹ đạo khi bóng tự do: mỗi 0.1 s một điểm (x, y, z), tối đa 4 s
var path := PackedVector3Array()
var path_dirty := true

static var _scratch: MBall

static func clear_scratch() -> void:
	_scratch = null

func is_free() -> bool:
	return owner == null

func speed() -> float:
	return vel.length()

func reset_aero() -> void:
	if flight_style == "dipping":
		dip = 0.0
	if flair_tag == flight_style and flight_style != "":
		flair_tag = ""
	if flight_style != "":
		flair_sig = false
		flair_metric = ""
	knuckle = 0.0
	rising_lift = 0.0
	flight_age = 0.0
	flight_phase = 0.0
	flight_style = ""

## Mô phỏng vật lý bóng tự do 1 bước.
func integrate(dt: float) -> void:
	if z > 0.001 or vz > 0.0:
		flight_age += dt
		# Bay: cản không khí ∝ v² (giảm cả vận tốc ngang lẫn dọc), rồi trọng lực
		var sp := sqrt(vel.length_squared() + vz * vz)
		var k := maxf(0.0, 1.0 - Cfg.AIR_DRAG * sp * dt)
		vel *= k
		vz = vz * k - Cfg.GRAVITY * (1.0 + (dip if vz < 0.0 else 0.0)) * dt
		if rising_lift > 0.0:
			vz += rising_lift * (0.45 + 0.95 * smoothstep(0.14, 0.52, flight_age)) * dt
		if knuckle > 0.0 and vel.length() > 8.0:
			var envelope := smoothstep(0.08, 0.3, flight_age)
			var wave := sin(flight_age * 13.0 + flight_phase) + 0.6 * sin(flight_age * 23.0 + flight_phase * 0.7)
			vel += vel.normalized().orthogonal() * wave * 18.0 * knuckle * envelope * dt
			vz += sin(flight_age * 18.0 + flight_phase) * 2.8 * knuckle * envelope * dt
		# Hiệu ứng Magnus: bóng xoáy đổi hướng dần (giữ nguyên độ lớn vận tốc)
		if spin != 0.0:
			vel = vel.rotated(spin * dt)
			spin *= 1.0 - Cfg.SPIN_DECAY * dt
		pos += vel * dt
		z += vz * dt
		if z <= 0.0:
			z = 0.0
			if vz < -2.0:
				vz = -vz * Cfg.BOUNCE
				vel *= Cfg.BOUNCE_KEEP
			else:
				vz = 0.0
				vel *= Cfg.LAND_KEEP
			spin *= 0.4
			dip = 0.0
			reset_aero()
	else:
		# Lăn: ma sát cỏ (hằng) + cản không khí (∝ v²)
		var s := vel.length()
		if s > 0.0001:
			var ns := maxf(0.0, s - (Cfg.ROLL_DECEL + Cfg.AIR_DRAG * s * s) * dt)
			vel = vel * (ns / s)
			if spin != 0.0:
				# Bóng sệt xoáy cong ít hơn (ma sát cỏ ăn xoáy nhanh)
				vel = vel.rotated(spin * Cfg.SPIN_GROUND * dt)
				spin *= 1.0 - Cfg.SPIN_DECAY * 2.0 * dt
			pos += vel * dt
		else:
			vel = Vector2.ZERO
			spin = 0.0

## Tính lại quỹ đạo dự kiến (gọi khi bóng tự do, mỗi 3 tick).
func rebuild_path(spin_scale := 1.0, dip_scale := 1.0) -> void:
	path.clear()
	if _scratch == null:
		_scratch = MBall.new()
	var b := _scratch
	b.pos = pos
	b.z = z
	b.vel = vel
	b.vz = vz
	b.spin = spin * spin_scale
	b.dip = dip * dip_scale
	b.knuckle = knuckle
	b.rising_lift = rising_lift
	b.flight_age = flight_age
	b.flight_phase = flight_phase
	b.flight_style = flight_style
	var dt := Cfg.DT
	var steps_per := int(round(0.1 / dt))
	path.append(Vector3(b.pos.x, b.pos.y, b.z))
	for i in 40:
		for k in steps_per:
			b.integrate(dt)
		path.append(Vector3(b.pos.x, b.pos.y, b.z))
	path_dirty = false

# ─── Bóng sệt: nghiệm chính xác của dv/dt = −(a + k·v²) ───────────────────────

## Thời gian bóng sệt lăn hết quãng d với vận tốc đầu v0. -1 nếu không tới.
static func ground_time(d: float, v0: float) -> float:
	var a := Cfg.ROLL_DECEL
	var k := Cfg.AIR_DRAG
	var ve2 := ((a + k * v0 * v0) * exp(-2.0 * k * d) - a) / k
	if ve2 < 0.0:
		return -1.0
	var c := sqrt(k / a)
	return (atan(v0 * c) - atan(sqrt(ve2) * c)) / sqrt(a * k)

## Vận tốc còn lại khi bóng sệt lăn được quãng d.
static func ground_speed_at(d: float, v0: float) -> float:
	var a := Cfg.ROLL_DECEL
	var k := Cfg.AIR_DRAG
	var ve2 := ((a + k * v0 * v0) * exp(-2.0 * k * d) - a) / k
	return sqrt(maxf(0.0, ve2))

## Vận tốc đầu cần để bóng sệt tới quãng d sau thời gian t (chia đôi).
static func ground_v0_for(d: float, t: float) -> float:
	var lo := sqrt(2.0 * Cfg.ROLL_DECEL * d) + 0.05
	var hi := 40.0
	for i in 22:
		var mid := (lo + hi) * 0.5
		var tm := ground_time(d, mid)
		if tm < 0.0 or tm > t:
			lo = mid
		else:
			hi = mid
	return hi

# ─── Bóng xoáy: tìm hướng đá ban đầu để đường cong kết thúc đúng đích ─────────

## Mô phỏng tới khi bóng đi xa `reach` mét (hoặc hết `tmax` / dừng). Trả vị trí cuối.
static func curve_end(org: Vector2, z0: float, v: Vector2, vv: float, sp: float, reach: float, tmax: float) -> Vector2:
	if _scratch == null:
		_scratch = MBall.new()
	var b := _scratch
	b.reset_aero()
	b.pos = org
	b.z = z0
	b.vel = v
	b.vz = vv
	b.spin = sp
	var t := 0.0
	var last := org
	while t < tmax:
		b.integrate(Cfg.DT)
		t += Cfg.DT
		if b.pos.distance_to(org) >= reach:
			var a := last.distance_to(org)
			var f := (reach - a) / maxf(b.pos.distance_to(org) - a, 0.0001)
			return last.lerp(b.pos, clampf(f, 0.0, 1.0))
		last = b.pos
		if b.vel.length() < 0.05 and b.z <= 0.0:
			break
	return b.pos

## Hướng ban đầu (vector đơn vị) để bóng xoáy `sp` kết thúc tại `tgt`.
static func bend_dir(org: Vector2, tgt: Vector2, speed_h: float, vv: float, z0: float, sp: float, tmax: float) -> Vector2:
	var d := org.distance_to(tgt)
	var dir := (tgt - org) / maxf(d, 0.01)
	if sp == 0.0:
		return dir
	for it in 4:
		var endp := curve_end(org, z0, dir * speed_h, vv, sp, d, tmax)
		var err := (endp - org).angle_to(tgt - org)
		dir = dir.rotated(err)
	return dir

## Kiểm tra quỹ đạo bóng (tới quãng `reach` hoặc hết `tmax`) có đi ra ngoài biên / tiến sát mép sân quá mức hay không.
static func path_in_bounds(org: Vector2, z0: float, v: Vector2, vv: float, sp: float, reach: float, tmax: float, margin := 0.35) -> bool:
	if _scratch == null:
		_scratch = MBall.new()
	var b := _scratch
	b.reset_aero()
	b.pos = org
	b.z = z0
	b.vel = v
	b.vz = vv
	b.spin = sp
	var min_x := minf(margin, org.x)
	var max_x := maxf(Cfg.L - margin, org.x)
	var min_y := minf(margin, org.y)
	var max_y := maxf(Cfg.W - margin, org.y)
	var t := 0.0
	while t < tmax:
		b.integrate(Cfg.DT)
		t += Cfg.DT
		if b.pos.x <= 0.0 or b.pos.x >= Cfg.L or b.pos.y <= 0.0 or b.pos.y >= Cfg.W:
			return false
		if b.pos.x < min_x or b.pos.x > max_x or b.pos.y < min_y or b.pos.y > max_y:
			return false
		if b.pos.distance_to(org) >= reach or (b.vel.length() < 0.05 and b.z <= 0.0):
			break
	return true

## Độ xoáy cần để đường cong phình ra `bulge` mét ở giữa quãng `d` (bay với tốc ngang trung bình v_avg).
static func spin_for_bulge(bulge: float, d: float, v_avg: float) -> float:
	# Cung tròn: độ võng s = d²/(8R) → R = d²/(8s); tốc độ quay hướng = v/R
	return v_avg * 8.0 * bulge / maxf(d * d, 1.0)

# ─── Bóng bổng: giải vận tốc đầu có tính sức cản ──────────────────────────────

## Vận tốc ngang + dọc để bóng bay quãng `dist` trong `T` giây, tới độ cao `z_end`.
static func solve_launch(dist: float, T: float, z0: float, z_end: float) -> Vector2:
	var vh := dist / T
	var vv := (z_end - z0 + 0.5 * Cfg.GRAVITY * T * T) / T
	for it in 5:
		var r := _fly(vh, vv, z0, T)
		vh *= dist / maxf(r.x, 0.1)
		vv += (z_end - r.y) / T * 1.15
	return Vector2(vh, vv)

## Vận tốc dọc để bóng sút đi với vận tốc ngang `vh` tới quãng `dist` ở độ cao `z_target`.
## Như solve_vz nhưng có dip (Drive Shot): dò vz bằng chia đôi trên quỹ đạo mô phỏng (cản + trọng lực tăng khi rơi).
static func solve_vz_dip(vh: float, dist: float, z0: float, z_target: float, dp: float) -> float:
	var lo := -3.0
	var hi := 26.0
	for it in 24:
		var mid := (lo + hi) * 0.5
		if _z_at(vh, mid, z0, dist, dp) < z_target:
			lo = mid
		else:
			hi = mid
	return (lo + hi) * 0.5

## Giải độ cao bằng đúng bộ tích phân dùng khi đá, kể cả lực nâng và knuckle.
static func solve_vz_motion(vh: float, dist: float, z0: float, target_z: float, dp: float, kn: float, lift: float, phase_: float) -> float:
	var lo := 0.05
	var hi := 24.0
	for _i in 20:
		var mid := (lo + hi) * 0.5
		var b := MBall.new()
		b.z = z0
		b.pos = Vector2.ZERO
		b.vel = Vector2(vh, 0)
		b.vz = mid
		b.dip = dp
		b.knuckle = kn
		b.rising_lift = lift
		b.flight_phase = phase_
		var height := z0
		for _tick in 180:
			var previous_x := b.pos.x
			var previous_z := b.z
			b.integrate(Cfg.DT)
			height = b.z
			if b.pos.x >= dist:
				height = lerpf(previous_z, b.z, clampf((dist - previous_x) / maxf(0.001, b.pos.x - previous_x), 0, 1))
				break
		if height < target_z:
			lo = mid
		else:
			hi = mid
	return (lo + hi) * 0.5

static func _z_at(vh: float, vv: float, z0: float, dist: float, dp: float) -> float:
	var x := 0.0
	var z := z0
	var v := vh
	var w := vv
	var dt := Cfg.DT
	for i in 600:
		var sp := sqrt(v * v + w * w)
		var k := maxf(0.0, 1.0 - Cfg.AIR_DRAG * sp * dt)
		v *= k
		w = w * k - Cfg.GRAVITY * (1.0 + (dp if w < 0.0 else 0.0)) * dt
		x += v * dt
		z += w * dt
		if x >= dist:
			return z
		if z < 0.0:
			return -1.0 - (dist - x)
	return -50.0

static func solve_vz(vh: float, dist: float, z0: float, z_target: float) -> float:
	var T := dist / vh
	var vv := (z_target - z0 + 0.5 * Cfg.GRAVITY * T * T) / T
	for it in 4:
		var z_at := _height_at(vh, vv, z0, dist)
		vv += (z_target - z_at) / maxf(T, 0.2) * 1.1
	return vv

## Bay thử (không nảy): trả (quãng ngang, độ cao) sau thời gian T.
static func _fly(vh: float, vv: float, z0: float, T: float) -> Vector2:
	var dt := Cfg.DT
	var x := 0.0
	var zz := z0
	var t := 0.0
	while t < T - dt * 0.5:
		var sp := sqrt(vh * vh + vv * vv)
		var k := maxf(0.0, 1.0 - Cfg.AIR_DRAG * sp * dt)
		vh *= k
		vv = vv * k - Cfg.GRAVITY * dt
		x += vh * dt
		zz += vv * dt
		t += dt
	return Vector2(x, zz)

## Bay thử: độ cao khi đi được quãng ngang `dist`.
static func _height_at(vh: float, vv: float, z0: float, dist: float) -> float:
	var dt := Cfg.DT
	var x := 0.0
	var zz := z0
	for i in 400:
		var sp := sqrt(vh * vh + vv * vv)
		var k := maxf(0.0, 1.0 - Cfg.AIR_DRAG * sp * dt)
		vh *= k
		vv = vv * k - Cfg.GRAVITY * dt
		var nx := x + vh * dt
		var nz := zz + vv * dt
		if nx >= dist:
			var f := (dist - x) / maxf(nx - x, 0.0001)
			return lerpf(zz, nz, f)
		x = nx
		zz = nz
	return zz
