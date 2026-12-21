class_name Traits
extends RefCounted

## ═══════════════════════════════════════════════════════════════════════════
## TRAIT — đặc điểm cầu thủ. Mỗi trait = 1 bảng `hooks` {tên_hook: giá trị}.
## Engine hỏi `p.tr(hook)` (tổng giá trị mọi trait đang bật của cầu thủ) tại đúng
## điểm quyết định. Thêm trait mới = thêm 1 dòng ở đây, nếu cần cơ chế mới thì thêm
## 1 hook mới + 1 chỗ đọc trong engine (tìm "tr(\"" trong scripts/sim).
##
## Hiện dùng tạm 44 skill + 5 AI-style eFootball có sẵn trong data. Khi có bộ trait
## riêng: thay bảng DEFS (giữ nguyên tên hook).
##
## `cond` (tuỳ chọn): trait chỉ bật khi điều kiện đúng — "trailing" (đội đang thua),
## "subbed" (vào sân từ phút 60 trở đi). Engine cập nhật mỗi phút (MPlayer.refresh_traits).
## ═══════════════════════════════════════════════════════════════════════════

# Danh sách hook engine đang đọc (để UI/QA biết trait nào có cơ chế thật):
const HOOKS := {
	"takeon": "Tỉ lệ qua người", "first_touch": "Khống chế bước 1", "shield": "Che bóng khi bị áp sát",
	"one_touch": "Chuyền 1 chạm", "through": "Chọc khe", "lofted": "Chuyền dài", "low_loft": "Bóng bổng thấp",
	"cross": "Tạt", "nolook": "Chuyền giấu ý đồ", "ft_shot": "Sút 1 chạm", "long_shot": "Sút xa",
	"power_shot": "Lực sút", "curl": "Sút cứa lòng", "rising": "Sút căng bổng", "dip": "Sút vồng",
	"knuckle": "Sút không xoáy", "chip": "Sút bấm bóng", "acro": "Dứt điểm khó", "header": "Đánh đầu",
	"aerial": "Tranh chấp bóng bổng", "pen": "Sút phạt đền", "intercept": "Cắt bóng", "mark": "Bám người",
	"block": "Chặn cú sút", "slide": "Xoạc bóng", "trackback": "Lùi về phòng ngự", "clear_air": "Phá bóng bổng",
	"stat_all": "Mọi chỉ số", "captain": "Thủ lĩnh", "gamesman": "Ăn vạ / kiếm lỗi", "long_throw": "Ném biên xa",
	"gk_dist": "TM phát bóng", "gk_pen": "TM bắt phạt đền",
	"early_cross": "Tạt sớm", "incisive_run": "Xâm nhập", "mazing_run": "Dẫn bóng tốc độ",
	"long_ball_exp": "Ưa chuyền dài", "trickster": "Ưa rê dắt",
	"sp_drive": "Tuyệt chiêu Drive Shot", "sp_tiger": "Tuyệt chiêu Tiger Shot", "sp_eagle": "Tuyệt chiêu Eagle Shot",
	"sp_golden": "Tuyệt chiêu Golden Combi", "sp_skylab": "Tuyệt chiêu Skylab Hurricane", "sp_sggk": "Tuyệt chiêu SGGK",
	"sp_face": "Tuyệt chiêu Face Block", "sp_razor": "Tuyệt chiêu Razor Tackle",
	"sp_fire": "Tuyệt chiêu Fire Shot", "sp_tornado": "Tuyệt chiêu Tornado Shot", "sp_skywing": "Tuyệt chiêu Skywing Shot",
	"sp_miracle": "Tuyệt chiêu Miracle Drive", "sp_levin": "Tuyệt chiêu Levin Shot", "sp_slider": "Tuyệt chiêu Slider Shot",
	"sp_cannon": "Tuyệt chiêu Cannon Shot", "sp_spiral": "Tuyệt chiêu Spiral Shot", "sp_hayabusa": "Tuyệt chiêu Hayabusa Shot",
	"sp_dragon": "Tuyệt chiêu Dragon Cannon",
	"sp_eiffel": "Tuyệt chiêu Eiffel Attack", "sp_fmp": "Tuyệt chiêu Full Metal Phantom", "sp_sepak": "Tuyệt chiêu Sepak Takraw",
	"sp_glide": "Tuyệt chiêu rê bóng ảo", "sp_chokkaku": "Tuyệt chiêu Chokkaku Feint", "sp_diaz": "Tuyệt chiêu Backflip Dribble",
	"sp_prince": "Tuyệt chiêu Field Prince",
	"sp_pblock": "Tuyệt chiêu Power Block", "sp_gentile": "Tuyệt chiêu Right-Angle Defense", "sp_muay": "Tuyệt chiêu Muay Thai Defense",
	"sp_kaltz": "Tuyệt chiêu Workhorse Intercept",
	"sp_phantom": "Tuyệt chiêu Phantom Keeper", "sp_golden_hand": "Tuyệt chiêu Golden Right Hand", "sp_shuto": "Tuyệt chiêu Triangle Jump",
	"sp_condor": "Tuyệt chiêu Condor Save",
	"sp_bl_direct": "Blue Lock: Direct Shot", "sp_bl_kaiser": "Blue Lock: Kaiser Impact",
	"sp_bl_destroyer": "Blue Lock: Destroyer Shot", "sp_bl_dragon": "Blue Lock: Dragon Drive",
	"sp_bl_king": "Blue Lock: King's Shot", "sp_bl_predator": "Blue Lock: Predator Eye",
	"sp_bl_hero": "Blue Lock: Hero Cannon", "sp_bl_sniper": "Blue Lock: 44° Sniper",
	"sp_bl_gyro": "Blue Lock: Gyro Shot", "sp_bl_five": "Blue Lock: Five-Stage Volley",
	"sp_bl_knuckle": "Blue Lock: Perfect Knuckle", "sp_bl_ambi": "Blue Lock: Perfect Ambidexterity",
	"sp_bl_rational": "Blue Lock: Rational Finish",
	"sp_bl_monster": "Blue Lock: Monster Dribble", "sp_bl_ginga": "Blue Lock: Ginga Freedom",
	"sp_bl_trap": "Blue Lock: Zero Trap", "sp_bl_panther": "Blue Lock: Panther Sprint",
	"sp_bl_godspeed": "Blue Lock: Godspeed", "sp_bl_zombie": "Blue Lock: Zombie Dribble",
	"sp_bl_copy": "Blue Lock: Chameleon Copy",
	"sp_bl_meta": "Blue Lock: Metavision", "sp_bl_chem": "Blue Lock: Chemical Reaction",
	"sp_bl_planet": "Blue Lock: Planet Hotline", "sp_bl_reflex": "Blue Lock: Reflex Pass",
	"sp_bl_magic": "Blue Lock: Magical Pass", "sp_bl_contra": "Blue Lock: Contrarian Pass",
	"sp_bl_sae": "Blue Lock: Beautiful Destruction", "sp_bl_shadow": "Blue Lock: Shadow Step",
	"sp_bl_plan": "Blue Lock: Tactical Blueprint",
	"sp_bl_defmeta": "Blue Lock: Defensive Metavision", "sp_bl_serpent": "Blue Lock: Serpent Block",
	"sp_bl_ace": "Blue Lock: Ace Eater", "sp_bl_hunter": "Blue Lock: Weakness Hunter",
	"sp_bl_aerial": "Blue Lock: Aerial Dominance",
	"sp_bl_wild": "Blue Lock: Wild Reflex", "sp_bl_scorpion": "Blue Lock: Scorpion Save",
	"sp_bl_instinct": "Blue Lock: Last Instinct",
	"sp_bl_twogun": "Awakening: Two-Gun Volley", "sp_bl_magnus": "Awakening: Kaiser Impact Magnus",
	"sp_bl_bigbang": "Awakening: Big Bang Drive", "sp_bl_rinflow": "Awakening: Destroyer Flow",
}

const DEFS := {
	# ── Rê dắt ──
	"doubleTouch": {"vi": "Double Touch", "cat": "drb", "desc": "Chạm bóng 2 lần đổi hướng qua người.", "hooks": {"takeon": 0.04}},
	"flipFlap": {"vi": "Flip Flap", "cat": "drb", "desc": "Đảo chân đánh lừa hậu vệ.", "hooks": {"takeon": 0.04}},
	"cutBehindTurn": {"vi": "Cut Behind & Turn", "cat": "drb", "desc": "Đổi hướng sau chân trụ — xoay người thoát pressing.", "hooks": {"shield": 0.05, "takeon": 0.02}},
	"stepOnSkillControl": {"vi": "Step On Skill Control", "cat": "drb", "desc": "Đặt gầm giày khống chế — chạm bước 1 tốt khi bị áp sát.", "hooks": {"first_touch": 0.08}},
	"hellTrick": {"vi": "Heel Trick", "cat": "drb", "desc": "Đánh gót qua người.", "hooks": {"takeon": 0.03}},
	"scissorsFeint": {"vi": "Scissors Feint", "cat": "drb", "desc": "Đảo chân kéo hậu vệ lệch trọng tâm.", "hooks": {"takeon": 0.03}},
	"marseilleTurn": {"vi": "Marseille Turn", "cat": "drb", "desc": "Xoay compa che bóng.", "hooks": {"shield": 0.06}},
	"crossOverTurn": {"vi": "Cross Over Turn", "cat": "drb", "desc": "Đổi hướng gắt sang bên.", "hooks": {"takeon": 0.03}},
	"scotchMove": {"vi": "Scotch Move", "cat": "drb", "desc": "Giả sút rồi kéo bóng.", "hooks": {"takeon": 0.03}},
	"sombrero": {"vi": "Sombrero", "cat": "drb", "desc": "Hất bóng qua đầu hậu vệ.", "hooks": {"takeon": 0.04}},
	"rabona": {"vi": "Rabona", "cat": "drb", "desc": "Sút/chuyền bằng chân trụ vắt chéo — tạt đẹp hơn từ chân nghịch.", "hooks": {"cross": 0.03}},
	# ── Chuyền ──
	"oneTouchPass": {"vi": "One-touch Pass", "cat": "pas", "desc": "Chuyền 1 chạm nhanh và chính xác.", "hooks": {"one_touch": 1.0}},
	"throughPassing": {"vi": "Through Passing", "cat": "pas", "desc": "Chọc khe chính xác, ưu tiên đường chuyền vào khoảng trống.", "hooks": {"through": 0.12}},
	"weightedPass": {"vi": "Weighted Pass", "cat": "pas", "desc": "Chuyền bổng xoáy ngược rơi trúng chân đồng đội.", "hooks": {"lofted": 0.10}},
	"lowLoftedPass": {"vi": "Low Lofted Pass", "cat": "pas", "desc": "Chuyền bổng quỹ đạo thấp, bóng tới nhanh hơn.", "hooks": {"low_loft": 1.0}},
	"pinpointCrossing": {"vi": "Pinpoint Crossing", "cat": "pas", "desc": "Tạt bóng chính xác vào điểm nóng.", "hooks": {"cross": 0.14}},
	"noLookPass": {"vi": "No Look Pass", "cat": "pas", "desc": "Chuyền không nhìn — hậu vệ đọc chậm hơn.", "hooks": {"nolook": 0.25}},
	"longThrow": {"vi": "Long Throw", "cat": "pas", "desc": "Ném biên xa vào thẳng vòng cấm.", "hooks": {"long_throw": 1.0}},
	# ── Dứt điểm ──
	"firstTimeShot": {"vi": "First-time Shot", "cat": "sho", "desc": "Dứt điểm 1 chạm chính xác.", "hooks": {"ft_shot": 0.25}},
	"longRangeShooting": {"vi": "Long Range Shooting", "cat": "sho", "desc": "Sút xa chính xác, thích sút từ ngoài vòng cấm.", "hooks": {"long_shot": 0.25}},
	"longRangeDrive": {"vi": "Long Range Drive", "cat": "sho", "desc": "Sút xa cực mạnh.", "hooks": {"power_shot": 2.5, "long_shot": 0.08}},
	"outsideCurler": {"vi": "Outside Curler", "cat": "sho", "desc": "Sút má ngoài vòng cung — góc hẹp vẫn nguy hiểm.", "hooks": {"curl": 0.2}},
	"risingShots": {"vi": "Rising Shots", "cat": "sho", "desc": "Cú sút căng bay lên góc cao, thủ môn khó với.", "hooks": {"rising": 1.0}},
	"dippingShot": {"vi": "Dipping Shot", "cat": "sho", "desc": "Bóng sút xa cắm xuống đột ngột.", "hooks": {"dip": 1.0}},
	"knuckleShot": {"vi": "Knuckle Shot", "cat": "sho", "desc": "Sút không xoáy — thủ môn khó bắt dính.", "hooks": {"knuckle": 1.0}},
	"chipShotControl": {"vi": "Chip Shot Control", "cat": "sho", "desc": "Lốp bóng qua thủ môn băng ra.", "hooks": {"chip": 1.0}},
	"acrobaticFinishing": {"vi": "Acrobatic Finishing", "cat": "sho", "desc": "Dứt điểm tư thế khó (bóng bổng/vô lê) vẫn chính xác.", "hooks": {"acro": 0.3}},
	"heading": {"vi": "Heading", "cat": "sho", "desc": "Đánh đầu chính xác và mạnh hơn.", "hooks": {"header": 0.25}},
	"penaltySpecialist": {"vi": "Penalty Specialist", "cat": "sho", "desc": "Đá phạt đền chắc chắn.", "hooks": {"pen": 0.2}},
	# ── Phòng ngự ──
	"aerialSuperiority": {"vi": "Aerial Superiority", "cat": "def", "desc": "Thắng tranh chấp bóng bổng.", "hooks": {"aerial": 10.0}},
	"interception": {"vi": "Interception", "cat": "def", "desc": "Đọc đường chuyền, tầm cắt bóng rộng hơn.", "hooks": {"intercept": 0.35}},
	"manMarking": {"vi": "Man Marking", "cat": "def", "desc": "Bám người dai dẳng.", "hooks": {"mark": 0.2}},
	"blocker": {"vi": "Blocker", "cat": "def", "desc": "Lao người chặn cú sút / đường chuyền.", "hooks": {"block": 0.18}},
	"slidingTackle": {"vi": "Sliding Tackle", "cat": "def", "desc": "Xoạc bóng tầm xa.", "hooks": {"slide": 0.6}},
	"trackBack": {"vi": "Track Back", "cat": "def", "desc": "Chăm chỉ lùi về hỗ trợ phòng ngự.", "hooks": {"trackback": 0.35}},
	"acrobaticClear": {"vi": "Acrobatic Clear", "cat": "def", "desc": "Phá bóng bổng bằng tư thế khó.", "hooks": {"clear_air": 0.25}},
	# ── Tinh thần ──
	"fightingSpirit": {"vi": "Fighting Spirit", "cat": "men", "desc": "Đội bị dẫn → mọi chỉ số +4.", "hooks": {"stat_all": 4.0}, "cond": "trailing"},
	"superSub": {"vi": "Super-sub", "cat": "men", "desc": "Vào sân từ phút 60 → mọi chỉ số +5.", "hooks": {"stat_all": 5.0}, "cond": "subbed"},
	"captaincy": {"vi": "Captaincy", "cat": "men", "desc": "Đồng đội trên sân +1 mọi chỉ số.", "hooks": {"captain": 1.0}},
	"gamesmanship": {"vi": "Gamesmanship", "cat": "men", "desc": "Khéo kiếm lỗi khi bị tranh chấp.", "hooks": {"gamesman": 0.08}},
	# ── Thủ môn ──
	"gkLongThrow": {"vi": "GK Long Throw", "cat": "gk", "desc": "Ném bóng xa phát động phản công.", "hooks": {"gk_dist": 0.15}},
	"gkLowPunt": {"vi": "GK Low Punt", "cat": "gk", "desc": "Phát bóng tầm thấp nhanh.", "hooks": {"gk_dist": 0.1}},
	"gkHighPunt": {"vi": "GK High Punt", "cat": "gk", "desc": "Phát bóng bổng rất xa.", "hooks": {"gk_dist": 0.1}},
	"gkPenaltySaver": {"vi": "GK Penalty Saver", "cat": "gk", "desc": "Đọc hướng sút phạt đền.", "hooks": {"gk_pen": 0.2}},
	# ── AI playing style ──
	"earlyCross": {"vi": "Early Cross", "cat": "ai", "desc": "Tạt sớm từ 2/3 sân.", "hooks": {"early_cross": 1.0}},
	"incisiveRun": {"vi": "Incisive Run", "cat": "ai", "desc": "Liên tục xâm nhập vòng cấm.", "hooks": {"incisive_run": 1.0}},
	"mazingRun": {"vi": "Mazing Run", "cat": "ai", "desc": "Thích dẫn bóng tốc độ xuyên phòng tuyến.", "hooks": {"mazing_run": 1.0}},
	"longBallExpert": {"vi": "Long Ball Expert", "cat": "ai", "desc": "Ưa chuyền dài vượt tuyến.", "hooks": {"long_ball_exp": 1.0}},
	"trickster": {"vi": "Trickster", "cat": "ai", "desc": "Ưa rê dắt, qua người.", "hooks": {"trickster": 1.0}},
	# ── Tuyệt chiêu (đội Tsubasa Japan — scripts/sim/specials.gd) ──
	"driveShot": {"vi": "Drive Shot", "cat": "sp", "desc": "Sút xa 17–40 m: bóng vồng cao rồi cắm xuống đột ngột, thủ môn đọc sai quỹ đạo.", "hooks": {"sp_drive": 1.0, "long_shot": 0.1}},
	"tigerShot": {"vi": "Tiger Shot", "cat": "sp", "desc": "Cú sút cực mạnh ~40 m/s: người chặn bị hất văng, thủ môn gần như chỉ đẩy được.", "hooks": {"sp_tiger": 1.0}},
	"eagleShot": {"vi": "Eagle Shot", "cat": "sp", "desc": "Sút xa căng sệt sát mặt cỏ — thủ môn khó bắt dính.", "hooks": {"sp_eagle": 1.0}},
	"goldenCombi": {"vi": "Golden Combi", "cat": "sp", "desc": "Cặp Tsubasa ⇄ Misaki: chuyền cho nhau gần như tuyệt đối, 1-2 liên tục; sút khi người kia đứng cạnh = Twin Shot.", "hooks": {"sp_golden": 1.0}},
	"skylabHurricane": {"vi": "Skylab Hurricane", "cat": "sp", "desc": "Cặp song sinh: 1 người nằm đạp người kia bay lên 4–5 m đánh đầu bóng bổng trong vòng cấm.", "hooks": {"sp_skylab": 1.0}},
	"sggk": {"vi": "SGGK", "cat": "sp", "desc": "Super Great Goalkeeper: cú sút ngoài vòng cấm gần như không thể qua.", "hooks": {"sp_sggk": 1.0}},
	"faceBlock": {"vi": "Face Block", "cat": "sp", "desc": "Lao mặt chặn cú sút — tầm chặn rộng hơn, nằm sân một lúc.", "hooks": {"sp_face": 1.0, "block": 0.1}},
	"razorTackle": {"vi": "Razor Tackle", "cat": "sp", "desc": "Kamisori Tackle: xoạc từ rất xa, sắc như dao cạo, ít phạm lỗi.", "hooks": {"sp_razor": 1.0, "slide": 0.6}},
	"fireShot": {"vi": "Fire Shot", "cat": "sp", "desc": "Cú sút rực lửa 12–34 m cực mạnh và chuẩn hơn Tiger Shot, hất văng người chặn và thủ môn.", "hooks": {"sp_fire": 1.0, "power_shot": 2.0}},
	"tornadoShot": {"vi": "Tornado Shot", "cat": "sp", "desc": "Xoay lốc tung cú sút 13–34 m cực căng, vừa xoáy ngang vừa cắm xuống.", "hooks": {"sp_tornado": 1.0, "curl": 0.15}},
	"skywingShot": {"vi": "Skywing Shot", "cat": "sp", "desc": "Miết mũi giày mặt cỏ đưa bóng vọt mạnh lên góc cao khung thành (rising lift).", "hooks": {"sp_skywing": 1.0, "rising": 1.0}},
	"miracleDrive": {"vi": "Miracle Drive", "cat": "sp", "desc": "Sút xa 15–38 m xoáy gắt rồi cắm bất ngờ; bóng bổng / vô-lê biến thành Miracle Overhead.", "hooks": {"sp_miracle": 1.0, "long_shot": 0.15, "acro": 0.25}},
	"levinShot": {"vi": "Levin Shot", "cat": "sp", "desc": "Cú sút lắc xoáy dữ dội 14–36 m tốc độ khủng, hất văng hậu vệ và phá tay thủ môn.", "hooks": {"sp_levin": 1.0, "knuckle": 1.0}},
	"sliderShot": {"vi": "Slider Shot", "cat": "sp", "desc": "Sút xa 15–36 m uốn cong rộng rồi trượt gắt xuống góc xa khung thành.", "hooks": {"sp_slider": 1.0, "curl": 0.2}},
	"cannonShot": {"vi": "Cannon Shot", "cat": "sp", "desc": "Đại bác xoáy 11–30 m uy lực lớn, thủ môn rất khó bắt dính.", "hooks": {"sp_cannon": 1.0, "power_shot": 1.8}},
	"spiralShot": {"vi": "Spiral Shot", "cat": "sp", "desc": "Cú sút xoắn ốc 14–36 m vừa xoáy ngang vừa lắc đột ngột ở cuối quỹ đạo.", "hooks": {"sp_spiral": 1.0, "knuckle": 0.8}},
	"hayabusaShot": {"vi": "Hayabusa Shot", "cat": "sp", "desc": "Cú sút chớp nhoáng 10–28 m (cả vô-lê & sút 1 chạm), căng thấp cực nhanh.", "hooks": {"sp_hayabusa": 1.0, "ft_shot": 0.2}},
	"dragonCannon": {"vi": "Dragon Cannon", "cat": "sp", "desc": "Phản đòn cú sút đối thủ bằng đại bác rồng bắn ngược về khung thành địch; cũng tung Dragon Shot từ 17–38 m.", "hooks": {"sp_dragon": 1.0, "block": 0.15}},
	"eiffelAttack": {"vi": "Eiffel Attack", "cat": "sp", "desc": "Cặp phối hợp kiểu Pháp 1-2 liên hoàn cực chuẩn; đứng cạnh dứt điểm = Eiffel Twin Shot.", "hooks": {"sp_golden": 1.0, "sp_eiffel": 1.0}},
	"fullMetalPhantom": {"vi": "Full Metal Phantom", "cat": "sp", "desc": "Cặp siêu sao Brazil ban bật 1-2 tốc độ ánh sáng; kết thúc bằng cú sút đôi Full Metal Phantom.", "hooks": {"sp_golden": 1.0, "sp_fmp": 1.0}},
	"sepakTakraw": {"vi": "Sepak Takraw", "cat": "sp", "desc": "Anh em Konsawatt bật phóng cầu mây 3–5 m trên không dứt điểm cắm xuống.", "hooks": {"sp_skylab": 1.0, "sp_sepak": 1.0}},
	"angelicGlide": {"vi": "Angelic Glide", "cat": "sp", "desc": "Lướt bóng siêu ảo qua hậu vệ, giữ đà khi rê liên tiếp và làm đối thủ choáng lâu hơn.", "hooks": {"sp_glide": 1.0, "takeon": 0.06}},
	"chokkakuFeint": {"vi": "Chokkaku Feint", "cat": "sp", "desc": "Đổi hướng vuông góc tốc độ cao qua người rồi bứt tốc bỏ lại hậu vệ.", "hooks": {"sp_glide": 1.0, "sp_chokkaku": 1.0, "takeon": 0.05}},
	"diazDribble": {"vi": "Backflip Dribble", "cat": "sp", "desc": "Rê bóng nhào lộn vượt hàng thủ kiểu Maradona và tăng uy lực cú vô-lê / ngả bàn đèn.", "hooks": {"sp_glide": 1.0, "sp_diaz": 1.0, "takeon": 0.05, "acro": 0.25}},
	"fieldPrince": {"vi": "Field Prince", "cat": "sp", "desc": "Nhạc trưởng thiên tài: chọc khe & chuyền dài cực sắc (hậu vệ khó cắt) kèm tầm đọc cắt bóng rộng hơn.", "hooks": {"sp_prince": 1.0, "through": 0.12, "intercept": 0.2}},
	"powerBlock": {"vi": "Power Block", "cat": "sp", "desc": "Bức tường thép: tầm và tỉ lệ chặn sút cao, không bị hất văng trước Tiger / Fire / Levin Shot.", "hooks": {"sp_pblock": 1.0, "block": 0.15}},
	"rightAngleDef": {"vi": "Right-Angle Defense", "cat": "sp", "desc": "Nghệ thuật phòng ngự Ý: chặn đứng siêu sút không bật ngửa, kèm chặt và đoạt bóng chuẩn xác.", "hooks": {"sp_pblock": 1.0, "sp_gentile": 1.0, "block": 0.15, "mark": 0.15}},
	"muayThaiDefense": {"vi": "Muay Thai Defense", "cat": "sp", "desc": "Phòng ngự Muay Thái: chặn đứng cú sút uy lực và vào bóng thắng hất văng đối thủ nằm sân.", "hooks": {"sp_muay": 1.0, "block": 0.18}},
	"workhorseIntercept": {"vi": "Workhorse Intercept", "cat": "sp", "desc": "Cỗ máy cày giữa sân: tầm cắt bóng rộng, cắt bóng lập tức mở phản công nhanh và hồi nhẹ thể lực.", "hooks": {"sp_kaltz": 1.0, "intercept": 0.25}},
	"phantomKeeper": {"vi": "Phantom Keeper", "cat": "sp", "desc": "Thủ môn khổng lồ: tăng tầm với, bắt dính chắc và giảm mạnh uy lực các siêu sút, không bị hất văng.", "hooks": {"sp_phantom": 1.0}},
	"goldenRightHand": {"vi": "Golden Right Hand", "cat": "sp", "desc": "Bàn tay vàng nước Ý: tăng tầm với và phản xạ cản phá xuất thần cả tầm gần lẫn tầm trung.", "hooks": {"sp_golden_hand": 1.0}},
	"shutoDefense": {"vi": "Triangle Jump", "cat": "sp", "desc": "Thủ môn Karate đạp cột dọc tăng mạnh tầm bay người cứu bóng góc cao và đấm bóng cực xa.", "hooks": {"sp_shuto": 1.0}},
	"condorKeeper": {"vi": "Condor Save", "cat": "sp", "desc": "Thủ môn đại bàng Mexico: bay người cứu thua xuất thần, bắt bóng lập tức phát động phản công nhanh.", "hooks": {"sp_condor": 1.0}},
	# ── Blue Lock: Ego Weapons — Sút / Dứt điểm ──
	"blDirectShot": {"vi": "Direct Shot", "cat": "sp", "desc": "Dứt điểm 1 chạm cực chuẩn ngay khi nhận chuyền trong vùng 6–19 m.", "hooks": {"sp_bl_direct": 1.0}},
	"blKaiserImpact": {"vi": "Kaiser Impact", "cat": "sp", "desc": "Vung chân nhanh nhất thế giới: cú sút căng thấp 11–27 m khi hành lang sạch.", "hooks": {"sp_bl_kaiser": 1.0}},
	"blDestroyerShot": {"vi": "Destroyer Shot", "cat": "sp", "desc": "Cú sút xoáy ngang sắc lạnh 13–29 m, bùng nổ sau khi vượt đối thủ hoặc vào Flow.", "hooks": {"sp_bl_destroyer": 1.0}},
	"blDragonDrive": {"vi": "Dragon Drive", "cat": "sp", "desc": "Vô-lê / ngả bàn đèn bản năng trong vùng 4–17 m với quỹ đạo cắm dữ dội.", "hooks": {"sp_bl_dragon": 1.0}},
	"blKingsShot": {"vi": "King's Shot", "cat": "sp", "desc": "Cú sút uy lực của Nhà Vua 9–26 m, tăng mạnh độ sát thương sau Predator Eye.", "hooks": {"sp_bl_king": 1.0}},
	"blPredatorEye": {"vi": "Predator Eye", "cat": "sp", "desc": "Rình khe hở 0.35s trước khi ra chân, làm thủ môn đọc chậm hơn khi bị che mắt.", "hooks": {"sp_bl_predator": 1.0}},
	"blHeroCannon": {"vi": "Hero Cannon", "cat": "sp", "desc": "Đại bác tầm xa 16–31 m uy lực khủng khiếp từ chân thuận.", "hooks": {"sp_bl_hero": 1.0}},
	"blPantherSniper": {"vi": "44° Sniper", "cat": "sp", "desc": "Bẻ góc 44° từ hành lang trái (16–22 m) cứa lòng vào góc xa khung thành.", "hooks": {"sp_bl_sniper": 1.0}},
	"blGyroShot": {"vi": "Gyro Shot", "cat": "sp", "desc": "Cú sút xoáy con quay kết hợp cắm xuống đột ngột từ 15–29 m.", "hooks": {"sp_bl_gyro": 1.0}},
	"blFiveVolley": {"vi": "Five-Stage Volley", "cat": "sp", "desc": "Khi vào Flow: khống chế giả trên không rồi tung cú vô-lê đánh lừa hoàn toàn.", "hooks": {"sp_bl_five": 1.0}},
	"blPerfectKnuckle": {"vi": "Perfect Knuckle", "cat": "sp", "desc": "Cú sút lắc không xoáy hoàn hảo của Master Striker từ 18–32 m.", "hooks": {"sp_bl_knuckle": 1.0}},
	"blAmbidexterity": {"vi": "Perfect Ambidexterity", "cat": "sp", "desc": "Nội tại song chân hoàn hảo: giảm mạnh sai số khi sút bằng chân nghịch.", "hooks": {"sp_bl_ambi": 1.0}},
	"blRationalFinish": {"vi": "Rational Finish", "cat": "sp", "desc": "Dứt điểm hợp lý tuyệt đối 7–23 m khi cơ hội rõ ràng (xG cao).", "hooks": {"sp_bl_rational": 1.0}},
	# ── Blue Lock: Ego Weapons — Rê dắt / Khống chế ──
	"blMonsterDribble": {"vi": "Monster Dribble", "cat": "sp", "desc": "Điệu rê bản năng quái thú: giảm mạnh tỉ lệ bị tắc và hình phạt rê liên tiếp.", "hooks": {"sp_bl_monster": 1.0}},
	"blGingaFreedom": {"vi": "Ginga Freedom", "cat": "sp", "desc": "Khiêu vũ Ginga tự do: qua người không giảm tốc và giữ hướng bứt phá.", "hooks": {"sp_bl_ginga": 1.0}},
	"blZeroTrap": {"vi": "Zero Trap", "cat": "sp", "desc": "Triệt tiêu 70% hình phạt khống chế bóng nhanh/cao và xử lý bước tiếp theo sớm hơn.", "hooks": {"sp_bl_trap": 1.0}},
	"blPantherSprint": {"vi": "Panther Sprint", "cat": "sp", "desc": "Bứt tốc xé gió ×1.10 trong 2.5s khi có khoảng trống ≥ 8 m phía trước.", "hooks": {"sp_bl_panther": 1.0}},
	"blGodspeed": {"vi": "Godspeed", "cat": "sp", "desc": "Tốc độ siêu thanh ×1.14 / gia tốc ×1.22 trong 2.0s để phá vỡ hàng thủ.", "hooks": {"sp_bl_godspeed": 1.0}},
	"blZombieDribble": {"vi": "Zombie Dribble", "cat": "sp", "desc": "Sau khi đoạt bóng, tăng khả năng thoát pressing và che bóng trong 3s.", "hooks": {"sp_bl_zombie": 1.0}},
	"blChameleonCopy": {"vi": "Chameleon Copy", "cat": "sp", "desc": "Sao chép 1 vũ khí kỹ thuật hợp lệ vừa thấy trên sân với hiệu suất 75%.", "hooks": {"sp_bl_copy": 1.0}},
	# ── Blue Lock: Ego Weapons — Kiến tạo / Metavision / Phối hợp ──
	"blMetavision": {"vi": "Metavision", "cat": "sp", "desc": "Quét toàn sân mỗi 0.4s: đọc trước khe hở 28–35 m và quyết định nhanh hơn 15%.", "hooks": {"sp_bl_meta": 1.0}},
	"blChemicalReaction": {"vi": "Chemical Reaction", "cat": "sp", "desc": "Phản ứng hóa học với đồng đội tương thích: tăng ưu tiên phối hợp và giảm sai số chuyền.", "hooks": {"sp_bl_chem": 1.0}},
	"blPlanetHotline": {"vi": "Planet Hotline", "cat": "sp", "desc": "Bám quanh vệ tinh Isagi trong cự ly 6–13 m để ban bật 1 chạm thần tốc.", "hooks": {"sp_bl_planet": 1.0}},
	"blReflexPass": {"vi": "Reflex Pass", "cat": "sp", "desc": "Chọc khe phản xạ đúng nhịp bứt tốc của đồng đội (err ×0.70).", "hooks": {"sp_bl_reflex": 1.0}},
	"blMagicalPass": {"vi": "Magical Pass", "cat": "sp", "desc": "Đường chuyền ma thuật mở hành lang dứt điểm cho Kaiser (err ×0.68).", "hooks": {"sp_bl_magic": 1.0}},
	"blContrarianPass": {"vi": "Contrarian Pass", "cat": "sp", "desc": "Ưu tiên đường chuyền ngược kỳ vọng xuyên thẳng hàng phòng ngự.", "hooks": {"sp_bl_contra": 1.0}},
	"blBeautifulDestruction": {"vi": "Beautiful Destruction", "cat": "sp", "desc": "Đường chuyền xuyên nhiều tuyến sắc lẹm kiểu Itoshi Sae (err ×0.58).", "hooks": {"sp_bl_sae": 1.0}},
	"blShadowStep": {"vi": "Shadow Step", "cat": "sp", "desc": "Ẩn mình sau vai hậu vệ, tăng ưu tiên chạy vào điểm mù.", "hooks": {"sp_bl_shadow": 1.0}},
	"blTacticalBlueprint": {"vi": "Tactical Blueprint", "cat": "sp", "desc": "Khi đội đoạt lại bóng, kích hoạt 6s bài chuyển trạng thái mẫu mực.", "hooks": {"sp_bl_plan": 1.0}},
	# ── Blue Lock: Ego Weapons — Phòng ngự ──
	"blDefensiveMeta": {"vi": "Defensive Metavision", "cat": "sp", "desc": "Đọc trước hướng chuyền & người chạy, +0.30 m tầm cắt bóng.", "hooks": {"sp_bl_defmeta": 1.0}},
	"blSerpentBlock": {"vi": "Serpent Block", "cat": "sp", "desc": "Phản xạ chắn sút hình rắn: +0.30 m tầm chắn và +12% tỉ lệ chặn.", "hooks": {"sp_bl_serpent": 1.0}},
	"blAceEater": {"vi": "Ace Eater", "cat": "sp", "desc": "Khóa chặt cầu thủ nguy hiểm nhất đối thủ, +10% tỉ lệ đoạt bóng trực tiếp.", "hooks": {"sp_bl_ace": 1.0}},
	"blWeaknessHunter": {"vi": "Weakness Hunter", "cat": "sp", "desc": "Trừng phạt đối thủ quay lưng, đuối sức hoặc khống chế lỗi (+8% đoạt bóng).", "hooks": {"sp_bl_hunter": 1.0}},
	"blAerialDominance": {"vi": "Aerial Dominance", "cat": "sp", "desc": "Thống trị không chiến (+6 điểm tranh chấp bóng bổng khi đón đúng điểm rơi).", "hooks": {"sp_bl_aerial": 1.0}},
	# ── Blue Lock: Ego Weapons — Thủ môn ──
	"blWildReflex": {"vi": "Wild Reflex", "cat": "sp", "desc": "Bản năng hoang dã trong 12 m: +14% cứu thua cận thành (dễ đẩy bóng bật ra).", "hooks": {"sp_bl_wild": 1.0}},
	"blScorpionSave": {"vi": "Scorpion Save", "cat": "sp", "desc": "Pha cứu thua bọ cạp phản xạ cực nhanh trong tư thế mất đà.", "hooks": {"sp_bl_scorpion": 1.0}},
	"blLastInstinct": {"vi": "Last Instinct", "cat": "sp", "desc": "Trong Flow: +18% cứu thua đối mặt 1 lần duy nhất mỗi lần nhập tâm.", "hooks": {"sp_bl_instinct": 1.0}},
	# ── Blue Lock: Awakening (trong Flow) ──
	"blTwoGunVolley": {"vi": "Two-Gun Volley", "cat": "sp", "desc": "Awakening (Flow): giả sút đổi chân vô-lê đánh lừa hoàn toàn trong 17 m.", "hooks": {"sp_bl_twogun": 1.0}},
	"blKaiserMagnus": {"vi": "Kaiser Impact Magnus", "cat": "sp", "desc": "Awakening (Flow): siêu sút căng kết hợp độ xoáy ngang hủy diệt.", "hooks": {"sp_bl_magnus": 1.0}},
	"blBigBangDrive": {"vi": "Big Bang Drive", "cat": "sp", "desc": "Awakening (Flow): cú ngả bàn đèn nổ tung không trung ở khoảng cách khó.", "hooks": {"sp_bl_bigbang": 1.0}},
	"blDestroyerFlow": {"vi": "Destroyer Flow", "cat": "sp", "desc": "Awakening (Flow): ưu tiên đối đầu 1v1 và trừng phạt tư thế phòng ngự.", "hooks": {"sp_bl_rinflow": 1.0}},
}

const CAT_NAMES := {"drb": "Rê dắt", "pas": "Chuyền", "sho": "Dứt điểm", "def": "Phòng ngự", "men": "Tinh thần", "gk": "Thủ môn", "ai": "Phong cách AI", "sp": "Tuyệt chiêu"}

static func name_of(id: String) -> String:
	if DEFS.has(id):
		return String(DEFS[id]["vi"])
	return id

static func desc_of(id: String) -> String:
	if DEFS.has(id):
		return String(DEFS[id]["desc"])
	return "(Chưa có cơ chế)"
