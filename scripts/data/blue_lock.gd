class_name BlueLock
extends RefCounted

## ═══════════════════════════════════════════════════════════════════════════
## BLUE LOCK — bảng cấu hình nhân vật, Flow, Chemical Reaction, Ego Clash,
## hình tượng hiệu ứng (motif) và danh sách kỹ năng được Chameleon Copy.
## Dùng character_id để tách biệt cùng một nhân vật giữa U-20 và NEL.
## ═══════════════════════════════════════════════════════════════════════════

const FLOW_PROFILES := {
	"isagi": {"title": "Puzzle Complete", "col": Color("#35FF91"), "motif": "puzzle", "desc": "Tối ưu chạy chỗ, đọc khe hở và mở khóa Two-Gun Volley."},
	"kaiser": {"title": "Emperor's Awakening", "col": Color("#258AFF"), "motif": "rose", "desc": "Khóa hành lang sút tuyệt đối, mở khóa Kaiser Impact Magnus."},
	"rin": {"title": "Destroyer Flow", "col": Color("#00DBB4"), "motif": "shards", "desc": "Cường hóa đối đầu trực tiếp và cú sút góc khó."},
	"shidou": {"title": "Explosion", "col": Color("#FF41AC"), "motif": "wings", "desc": "Mở rộng bản năng vô-lê và mở khóa Big Bang Drive."},
	"bachira": {"title": "Monster Awakening", "col": Color("#FFE52C"), "motif": "monster", "desc": "Giảm hình phạt rê dắt liên tiếp, giữ nhịp thoát người."},
	"nagi": {"title": "Creative Explosion", "col": Color("#E5ECFF"), "motif": "void_trap", "desc": "Khống chế phi lý và mở khóa Five-Stage Volley."},
	"barou": {"title": "King of the Field", "col": Color("#FF253F"), "motif": "crown", "desc": "Cường hóa Predator Eye và uy lực dứt điểm."},
	"chigiri": {"title": "Red Panther", "col": Color("#F72C67"), "motif": "speed_lines", "desc": "Duy trì tốc độ tối đa lâu hơn dọc hành lang trái."},
	"reo": {"title": "Perfect Chameleon", "col": Color("#AE5BFF"), "motif": "prism", "desc": "Sao chép kỹ thuật đối thủ với hiệu suất cao hơn."},
	"aiku": {"title": "Defensive Awakening", "col": Color("#7FE952"), "motif": "serpent", "desc": "Dự đoán điểm sút sớm hơn và khóa không chiến."},
	"gagamaru": {"title": "Wild Instinct", "col": Color("#8AFF5B"), "motif": "claws", "desc": "Mở khóa Last Instinct cho pha cứu thua 1-1."},
	"lorenzo": {"title": "Ace Eater Lockdown", "col": Color("#D8FF32"), "motif": "chains", "desc": "Bám dính át chủ bài đối phương và phản công Zombie Dribble."},
	"noa": {"title": "World Rational", "col": Color("#F5F9FF"), "motif": "star_gold", "desc": "Dứt điểm chuẩn xác tuyệt đối bằng cả hai chân."},
	"loki": {"title": "Godspeed Overdrive", "col": Color("#A68BFF"), "motif": "speed_lines", "desc": "Bứt tốc siêu thanh phá vỡ mọi bẫy việt vị."},
	"snuffy": {"title": "Grandmaster Plan", "col": Color("#E5C387"), "motif": "metavision", "desc": "Tổ chức lại toàn bộ cấu trúc chuyển trạng thái."},
	"prince": {"title": "Physical Perfection", "col": Color("#FFD633"), "motif": "star_gold", "desc": "Uy lực sút lắc xoáy và áp đảo thể chất."},
	"lavinho": {"title": "Ginga Carnival", "col": Color("#40FF83"), "motif": "monster", "desc": "Rê dắt tự do và xoay trở không giảm tốc."},
	"sae": {"title": "Beautiful Destruction", "col": Color("#C94570"), "motif": "metavision", "desc": "Đường chuyền xuyên nhiều tuyến cực sắc."},
	"charles": {"title": "Contrarian Genius", "col": Color("#FFCE46"), "motif": "prism", "desc": "Đọc và tung đường chuyền ngược kỳ vọng."},
	"hiori": {"title": "Silent Reflex", "col": Color("#91E4FF"), "motif": "metavision", "desc": "Chọc khe phản xạ đúng khoảnh khắc đồng đội bứt tốc."},
	"ness": {"title": "Blue Rose Magician", "col": Color("#D878FF"), "motif": "rose", "desc": "Phục vụ hành lang sút cho trung tâm tấn công."},
	"kurona": {"title": "Shark Orbit", "col": Color("#FF79AB"), "motif": "speed_lines", "desc": "Quỹ đạo ban bật liên hoàn cự ly ngắn."},
	"kunigami": {"title": "Wildcard Hero", "col": Color("#FF7A18"), "motif": "shards", "desc": "Cú đại bác song chân tầm xa."},
	"yukimiya": {"title": "Street Gyro", "col": Color("#AC76FF"), "motif": "prism", "desc": "Đột phá 1v1 và cú sút Gyro xoáy cắm."},
	"karasu": {"title": "Crow Assassin", "col": Color("#7659CD"), "motif": "shards", "desc": "Bắt bài điểm yếu cầu thủ giữ bóng."},
	"niko": {"title": "Watchtower Vision", "col": Color("#00D9C0"), "motif": "metavision", "desc": "Cắt bóng sớm theo hướng di chuyển dự kiến."},
	"aryu": {"title": "Glam Aerial", "col": Color("#E8C6FF"), "motif": "wings", "desc": "Thống trị tranh chấp bóng bổng."},
	"otoya": {"title": "Ninja Blindspot", "col": Color("#9EE6B1"), "motif": "speed_lines", "desc": "Lẻn vào điểm mù phía sau vai hậu vệ."},
}

const MOTIFS := {
	"isagi": {"motif": "puzzle", "col": Color("#35FF91"), "accent": Color("#36E6FF")},
	"kaiser": {"motif": "rose", "col": Color("#258AFF"), "accent": Color("#70D5FF")},
	"rin": {"motif": "shards", "col": Color("#00DBB4"), "accent": Color("#48FFE0")},
	"shidou": {"motif": "wings", "col": Color("#FF41AC"), "accent": Color("#FF8BD0")},
	"bachira": {"motif": "monster", "col": Color("#FFE52C"), "accent": Color("#1A1D24")},
	"nagi": {"motif": "void_trap", "col": Color("#E5ECFF"), "accent": Color("#9BC4FF")},
	"barou": {"motif": "crown", "col": Color("#FF253F"), "accent": Color("#181216")},
	"chigiri": {"motif": "speed_lines", "col": Color("#F72C67"), "accent": Color("#FF91B5")},
	"reo": {"motif": "prism", "col": Color("#AE5BFF"), "accent": Color("#E3B8FF")},
	"lorenzo": {"motif": "chains", "col": Color("#D8FF32"), "accent": Color("#B7E33A")},
	"aiku": {"motif": "serpent", "col": Color("#7FE952"), "accent": Color("#00D9C0")},
	"gagamaru": {"motif": "claws", "col": Color("#8AFF5B"), "accent": Color("#C1FF77")},
	"noa": {"motif": "star_gold", "col": Color("#F5F9FF"), "accent": Color("#FFD633")},
	"loki": {"motif": "star_gold", "col": Color("#A68BFF"), "accent": Color("#FFD633")},
	"snuffy": {"motif": "star_gold", "col": Color("#E5C387"), "accent": Color("#36E6FF")},
	"prince": {"motif": "star_gold", "col": Color("#FFD633"), "accent": Color("#FFF29D")},
	"lavinho": {"motif": "star_gold", "col": Color("#40FF83"), "accent": Color("#FFE52C")},
	"sae": {"motif": "metavision", "col": Color("#C94570"), "accent": Color("#FF93BD")},
	"charles": {"motif": "prism", "col": Color("#FFCE46"), "accent": Color("#FFF2A1")},
	"hiori": {"motif": "metavision", "col": Color("#91E4FF"), "accent": Color("#36E6FF")},
	"ness": {"motif": "rose", "col": Color("#D878FF"), "accent": Color("#F0B7FF")},
	"kurona": {"motif": "speed_lines", "col": Color("#FF79AB"), "accent": Color("#FFBAD4")},
	"kunigami": {"motif": "shards", "col": Color("#FF7A18"), "accent": Color("#FFAF62")},
	"yukimiya": {"motif": "prism", "col": Color("#AC76FF"), "accent": Color("#D6B4FF")},
	"karasu": {"motif": "shards", "col": Color("#7659CD"), "accent": Color("#B6A6FF")},
	"niko": {"motif": "metavision", "col": Color("#00D9C0"), "accent": Color("#36E6FF")},
	"aryu": {"motif": "wings", "col": Color("#E8C6FF"), "accent": Color("#FFFFFF")},
	"otoya": {"motif": "speed_lines", "col": Color("#9EE6B1"), "accent": Color("#35FF91")},
}

const CHEM_PAIRS := [
	{"a": "isagi", "b": "hiori", "name": "Reflex Connection", "col": Color("#91E4FF")},
	{"a": "isagi", "b": "kurona", "name": "Planet Hotline", "col": Color("#FF79AB")},
	{"a": "kaiser", "b": "ness", "name": "Blue Rose", "col": Color("#70D5FF")},
	{"a": "rin", "b": "charles", "name": "Destructive Route", "col": Color("#00DBB4")},
	{"a": "shidou", "b": "charles", "name": "Demonic Link", "col": Color("#FF41AC")},
	{"a": "nagi", "b": "reo", "name": "Perfect Partner", "col": Color("#AE5BFF")},
	{"a": "bachira", "b": "otoya", "name": "Monster Shadow", "col": Color("#FFE52C")},
	{"a": "sae", "b": "shidou", "name": "Beautiful Explosion", "col": Color("#C94570")},
	{"a": "snuffy", "b": "barou", "name": "King's Route", "col": Color("#E5C387")},
	{"a": "isagi", "b": "bachira", "name": "Monster Vision", "col": Color("#35FF91")},
	{"a": "isagi", "b": "nagi", "name": "Direct Trap", "col": Color("#9BC4FF")},
]

const CLASH_PAIRS := [
	{"a": "isagi", "b": "rin", "title": "VISION VS DESTRUCTION"},
	{"a": "isagi", "b": "kaiser", "title": "EMPEROR RIVALRY"},
	{"a": "kaiser", "b": "lorenzo", "title": "EMPEROR VS ACE EATER"},
	{"a": "barou", "b": "isagi", "title": "KING VS EGOIST"},
	{"a": "bachira", "b": "chigiri", "title": "MONSTER VS PANTHER"},
	{"a": "shidou", "b": "gagamaru", "title": "EXPLOSION VS INSTINCT"},
	{"a": "isagi", "b": "Tsubasa", "title": "METAVISION VS DREAM"},
	{"a": "kaiser", "b": "Wakabayashi", "title": "KAISER IMPACT VS SGGK"},
	{"a": "aiku", "b": "Schneider", "title": "SERPENT VS FIRE"},
	{"a": "rin", "b": "Diaz", "title": "DESTROYER VS GENIUS"},
	{"a": "noa", "b": "Rivaul", "title": "MASTER VS HAWK"},
	{"a": "loki", "b": "Natureza", "title": "GODSPEED VS KING"},
]

const COPYABLE_TRAITS := [
	"blDirectShot",
	"blGyroShot",
	"blZeroTrap",
	"blMonsterDribble",
	"blReflexPass",
	"blSerpentBlock",
	"blHeroCannon",
]

static func char_key(p: MPlayer) -> String:
	if p == null:
		return ""
	return p.character_id if p.character_id != "" else p.short

static func flow_profile(p: MPlayer) -> Dictionary:
	var ck := char_key(p)
	if FLOW_PROFILES.has(ck):
		return FLOW_PROFILES[ck]
	return {"title": "Ego Awakened", "col": Color("#36E6FF"), "motif": "metavision", "desc": "Trạng thái tập trung cao độ Blue Lock."}

static func motif_of(p: MPlayer) -> Dictionary:
	var ck := char_key(p)
	if MOTIFS.has(ck):
		return MOTIFS[ck]
	return {"motif": "metavision", "col": Color("#36E6FF"), "accent": Color("#35FF91")}

static func chem_pair(p: MPlayer, q: MPlayer) -> Dictionary:
	if p == null or q == null or p == q or p.team != q.team:
		return {}
	var ka := char_key(p)
	var kb := char_key(q)
	if ka == "" or kb == "":
		return {}
	for cp: Dictionary in CHEM_PAIRS:
		var a := String(cp["a"])
		var b := String(cp["b"])
		if (ka == a and kb == b) or (ka == b and kb == a):
			return cp
	return {}

static func active_chem_pairs(T: MTeam) -> Array:
	var out: Array = []
	if T == null or T.anime_series != "blue_lock":
		return out
	var ps := T.on_pitch()
	var seen := {}
	for i in ps.size():
		var p: MPlayer = ps[i]
		for j in range(i + 1, ps.size()):
			var q: MPlayer = ps[j]
			var cp := chem_pair(p, q)
			if cp.is_empty():
				continue
			var k := String(cp["name"])
			if seen.has(k):
				continue
			seen[k] = true
			out.append({"name": k, "a": p, "b": q, "col": cp["col"]})
	return out

static func clash_pair(p: MPlayer, q: MPlayer) -> Dictionary:
	if p == null or q == null or p == q or p.team == q.team:
		return {}
	var ka := char_key(p)
	var kb := char_key(q)
	for cl: Dictionary in CLASH_PAIRS:
		var a := String(cl["a"])
		var b := String(cl["b"])
		if (ka == a and kb == b) or (ka == b and kb == a):
			return cl
	return {}
