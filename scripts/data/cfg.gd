class_name Cfg
extends RefCounted

## Mọi hằng số tune của engine. Để `static var` (không phải const) để tool sim ghi đè được.
## Đơn vị: mét, giây mô phỏng. Sân 105×68, gốc (0,0) góc trên-trái màn hình.

static var DT := 1.0 / 30.0             # 1 tick mô phỏng
static var HALF_SECONDS := 300.0        # 1 hiệp = 300 s mô phỏng (≈ 45' đồng hồ)
static var BALL_MODEL_VERSION := 2      # b2: banana ngang + khí động knuckle/rising/dipping
static var FLAIR := true                # Skill có động tác và bóng thật; replay cũ giữ cơ chế cũ
static var FLAIR_CAMERA := true         # Chỉ highlight: camera tiến nhẹ khi skill ở phạm vi hẹp
static var FLAIR_CLOSEUP := true        # Chỉ highlight: ô cận cảnh động tác / quỹ đạo bóng
static var FLAIR_SIG_CD := 125.0        # Hồi chiêu toàn sân (giây mô phỏng) giữa 2 pha Signature
static var FLAIR_PLAYER_CD := 90.0      # Hồi chiêu cá nhân (giây mô phỏng) cho thông báo skill
static var BRAIN_EVERY := 6             # đội tính lại đội hình mỗi 6 tick (0.2 s)

# ── Sân ──
const L := 105.0
const W := 68.0
const CY := 34.0
const GOAL_HALF := 3.66
const GOAL_H := 2.44
const BOX_D := 16.5
const BOX_HALF := 20.16
const SIX_D := 5.5
const SIX_HALF := 9.16
const PEN_D := 11.0

# ── Bóng ──
static var GRAVITY := 9.81
static var ROLL_DECEL := 1.9            # ma sát lăn của cỏ (m/s², hằng)
static var AIR_DRAG := 0.012            # cản không khí: gia tốc hãm = k·v² (bóng thật ≈ 0.013)
static var BOUNCE := 0.42               # nảy: giữ 42% vận tốc dọc
static var BOUNCE_KEEP := 0.7           # mỗi lần nảy cỏ hãm còn 70% vận tốc ngang
static var LAND_KEEP := 0.85            # bóng rơi êm xuống cỏ (không nảy) còn 85% vận tốc ngang
static var SPIN_DECAY := 0.35           # xoáy giảm dần theo thời gian (1/s)
static var SPIN_GROUND := 0.35          # bóng sệt cong ít hơn bóng bay
static var CONTROL_R := 0.95            # tầm khống chế bóng
static var HEAD_Z_MIN := 1.5
static var HEAD_Z_MAX := 2.75

# ── Cầu thủ ──
static var VMAX_BASE := 4.4             # tốc tối đa = base + spd×k
static var VMAX_K := 0.052
static var ACC_BASE := 3.0
static var ACC_K := 0.06
static var DRIBBLE_BASE := 0.70         # tốc dắt bóng = vmax × (base + dri×k)
static var DRIBBLE_K := 0.0022

# ── Tranh chấp ──
static var TACKLE_R := 1.7
static var TACKLE_RATE := 2.2           # lần thử/giây khi áp sát
static var TACKLE_BASE := 0.40
static var FOUL_BASE := 0.07

# ── Thể lực ── (mất / PHÚT ĐỒNG HỒ = (BASE + SPRINT×effort²) × hệ số chỉ số Thể lực) — không phụ thuộc độ dài trận
static var STA_BASE := 0.6
static var STA_SPRINT := 2.0
static var STA_HALFTIME := 10.0
# Pressing tốn sức: đang áp sát trừ thêm STA_PRESS / phút đồng hồ (gegenpress thêm STA_GEGEN) × hệ số chỉ số Thể lực.
# HLV máy thấy đội đuối (TB < PRESS_TIRED_AVG) mà đang ép ≥ 7 → hạ pressing, bỏ gegenpress.
static var PRESS_COST := true          # QA: false = pressing không tốn thêm sức (để so)
static var STA_PRESS := 1.5
static var STA_GEGEN := 0.6
static var PRESS_TIRED_AVG := 52.0
# HLV máy thích nghi: mỗi ~5 phút (và 1–2 phút sau mỗi bàn) đọc trận → TÂM THẾ theo tỉ số + thời gian (−3 tử thủ … +3 tất tay:
# pressing / hàng thủ / chỉ dẫn / lối chơi / sơ đồ / thay người chiến thuật) + PHẢN ỨNG theo số liệu 10 phút gần nhất (bị cầm bóng
# → pressing đòi bóng, bị ép mất bóng → phất dài, bị phản công → hạ hàng thủ, cầm bóng bế tắc → đánh biên, đuối → giữ sức).
# Tâm thế cũng chỉnh người cầm bóng (dồn ép = chuyền mạo hiểm, nhanh; giữ tỉ số = an toàn, chậm nhịp).
# Ép thủ môn ra khỏi vòng cấm: ngoài vòng cấm TM không được dùng tay → 1–2 tiền đạo gần nhất BỨT TỐC (×GK_HUNT_BURST tốc tối đa)
# lao thẳng vào điểm TM chạm bóng (chặn cú phá), người thứ 2 chặn giữa TM và khung thành trống chờ bóng bật ra; TM phá / chuyền
# khi bị đứng chắn sát trước mặt (< 1.8 m) có thể bị chặn bóng bật ra ("Charged down!").
# Hậu vệ phá bóng thay vì ôm bóng tới khi ra biên: ở 1/3 sân nhà được phá khi bị áp sát / giữ bóng > 1.2 s mà đối thủ trong 8 m /
# bị dồn sát biên hoặc vạch cuối (< 5 m) mà đối thủ trong 6 m (kẹt càng lâu càng muốn phá); che bóng không lùi ra phía đường biên
# (trước đây lùi xa người áp sát 1.5 m mỗi nhịp → tự đưa bóng ra ngoài, có pha ôm bóng ở góc sân 14 s rồi mất phạt góc).
# Khối đội (low / mid / high block): vạch hàng thủ khi bóng ở giữa sân H = BLOCK_H_MIN…BLOCK_H_MAX m theo thanh Hàng thủ (+ lối chơi,
# Lùi sâu −5, Bẫy việt vị +4) — H < 28 khối thấp · < 40 khối giữa · còn lại khối cao. KHÔNG bóng: cả khối trượt theo bóng (độ dốc
# BLOCK_SLOPE, cao nhất H + 8), tiền đạo lùi sát khối (khối thấp dẫn trước 3 m, khối cao 9 m để dẫn pressing). CÓ bóng: hàng thủ
# dâng theo hàng công (đội dài tối đa 46…36 m theo Hàng thủ, trung vệ lên tới 44…62 m), cách bóng ≥ 10 m. Trễ vạch > 5 m → "Dâng lên".
# Số đo cũ: vạch hàng thủ đi theo bóng độ dốc 0.31, đội dài 39–49 m khi phòng ngự, tiền đạo đứng 52 m khi bóng sát vòng cấm nhà.
# Pressing theo tín hiệu: đối thủ chuyền về phía sau ở phần sân nhà / nhận bóng QUAY LƯNG có người áp sau lưng / bị dồn sát biên dọc
# → đội phòng ngự "nhảy" pressing 2–3 người (nhãn "Ép chuyền về" / "Ép sau lưng" / "Ép biên"), urg tối đa ~2.5 s, hô "Press!".
# Pressing < 4 không nhảy; khối thấp chỉ nhảy khi bóng trong tầm vạch bắt đầu pressing + 25 m.
# Hàng thủ đỡ người cầm bóng khi triển khai ở phần sân nhà (trước đây trung vệ bị loại khỏi nhóm hỗ trợ → đứng yên ở vị trí nền):
# hậu vệ biên cầm bóng → trung vệ cùng cánh "Đỡ lưng" (lùi chéo vào trong làm điểm chuyền về), trung vệ kia "Bọc lót giữa",
# tiền vệ trụ "Góc chuyền" chếch vào trong, hậu vệ biên bên kia "Khép vào"; trung vệ cầm bóng → trung vệ kia "Tách rộng", hậu vệ
# biên cùng cánh "Mở biên", tiền vệ trụ "Lùi nhận". Mọi đồng đội trong 30 m: đường chuyền tới mình bị đối thủ che → dịch ngang
# 3.5 m "Mở góc chuyền" (cầu thủ luôn nhích tìm góc như ngoài đời).
static var BACK_SUPPORT := true
# Việt vị thật hơn (trước ~0.2 / trận, thực tế ~3–4): tiền đạo bám vạch nhích tới / lui quanh vạch, lúc cao nhất lố tới
# OFFSIDE_DRIFT m (người nhạy bén tấn công thấp lố nhiều hơn); người chuyền nhìn vạch sai tới OFFSIDE_MISJ m (tầm nhìn + chuyền dài kém
# thì sai nhiều) → có khi chuyền cho người đang đứng việt vị.
# Phạt góc / tạt / đánh đầu thật hơn (trước: phạt góc ~0.5 / trận, tạt ~4, bàn đánh đầu 2–5%): TM đẩy bóng qua vạch cuối (cứu càng khó
# càng hay đẩy ra), hậu vệ đánh đầu / phá bóng bị ép trong vòng cấm nhà ~35% sượt chéo ra phía cột cờ góc, hậu vệ trong vòng cấm bật
# cao + vươn xa hơn phá bóng tạt, thắng không chiến +7, hậu vệ đứng trước người tạt (≤ 3 m) chặn được đường tạt (bóng bật ra),
# phương án tạt ở biên 1/3 cuối được chấm cao hơn ×CROSS_K.
static var SETPIECE_REAL := true
# Phạm lỗi chiến thuật: đối thủ đang phản công / vừa vượt qua mình ở khu giữa sân (30–75 m tính từ khung thành mình, ngoài vòng cấm)
# mà phía sau còn ≤ 4 đồng đội cản → hậu vệ kéo người dừng pha bóng ("Tactical foul!", ~85% thẻ vàng, không lợi thế); người đã có thẻ
# vàng không dám. Tranh chấp không chiến ≤ 3 s sau phạt góc / đá phạt: người tấn công đẩy người ~7% (đội phòng ngự đá phạt),
# hậu vệ ôm người trong vòng cấm ~2% (phạt đền).
static var TACTICAL_FOUL := true
# Cầu thủ chạy cánh trống ở biên 1/3 cuối (user: "Beckham trống mà không ai chuyền — tạt vào là đã"): giá trị điểm nhận bóng trước đây
# chỉ theo khoảng cách tới khung thành → biên bị chấm rất thấp. Giờ người nhận ở biên 1/3 cuối (≥ 62 m, |y| ≥ 16) càng trống (đối thủ
# gần nhất 4 → 12 m) càng được tính thêm giá trị 1 quả tạt sắp tới (đồng đội trong vòng cấm, khả năng tạt, lối chơi) — chuyền ngắn + chuyển cánh.
static var WIDE_FREE := true
static var CROSS_K := 1.6
# Xoạc bóng / va nhau / ăn vạ (user: hậu vệ xịn biết xoạc, ít phạm lỗi; xoạc hụt / va nhau thì mất vị trí như Kaká 2007 qua 3 người MU;
# tuyến trên ăn vạ không kịp lui về). Xoạc: người cầm bóng đã vượt qua / lao vào vùng nguy hiểm (< 35 m), tầm 1.4–SLIDE_R m; độ giỏi
# xoạc = Ball Winning + kỹ năng Sliding Tackle → xoạc nhiều hơn, thành công hơn, ít lỗi hơn (xoạc từ sau lưng dễ lỗi + thẻ). Trúng →
# bóng bật ra, nằm 0.8 s; hụt → nằm sân 1.3–1.7 s mất vị trí. Va nhau: 2 đồng đội cùng lao vào người cầm bóng đâm vào nhau → cả 2 ngã.
# Ăn vạ: cầu thủ tuyến trên bị cướp bóng ~12% (+ Gamesmanship) nằm sân đòi phạt 1.6–2.8 s, đôi khi thẻ vàng.
static var SLIDE_REAL := true
static var SLIDE_R := 2.9
static var SLIDE_RATE := 1.1
static var DEF_COLLIDE := true
static var APPEAL := true
# Xoạc cản cú sút khi TM đã rời khung thành (> 7 m): hậu vệ với thêm 1.1 + 0.5·kỹ năng xoạc m tới đường bóng (bóng thấp < 1.3 m),
# trúng → bóng bật ra 2 bên ("Goal-line clearance!" / "Last-ditch slide!"), trúng hay hụt đều nằm sân
static var SLIDE_BLOCK := true
# TM rời khung thành + bóng trong 40 m: 1 người gần nhất (không pressing / đuổi bóng) bứt tốc lùi về che vạch vôi trên đường bóng → khung
static var COVER_LINE := true
# Người xoạc giỏi (kỹ năng ≥ 0.9) xoạc trúng: 45% bóng tới chân đồng đội gần (≤ 18 m, trống ≥ 3 m) → phản công kiểu Maldini / Nesta
static var SLIDE_KEEP := true
# Tuyệt chiêu (đội anime Tsubasa Japan — scripts/sim/specials.gd). Quay chậm chỉ ở màn xem (kết quả trận không đổi).
static var SPECIALS := true
static var CONTENT_AUDIO := true  # Âm thanh sân khi xem và xuất video
static var SP_SLOWMO := 1.0        # Giữ tốc độ phát đã chọn khi tung tuyệt chiêu (tắt quay chậm)
static var SP_SLOW_T := 1.3        # số giây mô phỏng phát chậm
static var SP_GC_CD := 24.0        # Golden Combi: chuỗi ban bật 4–5 đường (ép chuyền qua lại) cách nhau ≥ N giây mô phỏng
static var SP_GOLDEN_REACH := 0.35 # Đường chuyền Golden Combi: tầm cắt bóng của đối phương ×
static var SP_GOLDEN_PAIR_CLOSE := true  # Cặp Golden Combi (Misaki ⇄ Tsubasa): Misaki chủ động bám gần Tsubasa khi đội cầm bóng
static var SP_GOLDEN_SHOWCASE := false   # Chế độ trình diễn (cheat nhẹ cho quay video): mở chuỗi dễ hơn, hồi chiêu ngắn
static var SP_DRIVE_DIP := 2.2     # Drive Shot: trọng lực thêm ×(1 + dip) khi bóng đang rơi → vồng cao rồi cắm xuống
static var SP_RAZOR_R := 2.2       # Razor Tackle: tầm xoạc thêm (m)
# Blue Lock Ego System (scripts/sim/ego.gd + scripts/data/blue_lock.gd)
static var BL_EGO := true
static var BL_METAVISION := true
static var BL_CHEMISTRY := true
static var BL_FLOW := true
static var BL_AWAKENING := true
static var BL_STAR_CHANGE := true
static var BL_FX := true
static var BL_FLOW_DUR := 19.0
static var BL_FLOW_CD := 90.0
static var BL_STAR_DUR_K := 0.10   # 10% thời lượng trận (24s / 36s / 60s)
static var OFFSIDE_REAL := true
# Sau khi bị thổi việt vị: đội phạm lỗi lùi về dàn lại đội hình như khi bóng ở vạch OFFSIDE_BACK_X m (không đứng chờ trước khung thành
# đối phương — user thấy đối phương đá phạt nhanh rồi phản công vào đội hình đang dâng cao), ai còn xa vị trí > 8 m chạy nhanh về.
static var OFFSIDE_BACK := true
static var OFFSIDE_BACK_X := 40.0
static var OFFSIDE_DRIFT := 1.8
static var OFFSIDE_MISJ := 2.2
static var PRESS_TRIG := true
# Tiền đạo che đường chuyền: đối thủ triển khai ở phần sân nhà → tiền đạo không áp sát đứng trên đường chuyền từ người cầm bóng tới
# tiền vệ trụ / trung tâm gần nhất (≤ 40% quãng, ≤ 12 m từ bóng); xa vị trí khối quá 8 m thì chỉ dịch ngang che (giữ khối).
static var COVER_SHADOW := true
# Đón bóng nửa xoay người: nhận đường chuyền từ phía sau mà không ai áp sau lưng (4 m phía khung thành đối phương) → mở người nhìn lên,
# quyết định nhanh hơn (×0.75); bị áp sau lưng → QUAY LƯNG: còn hậu vệ dính sau lưng (≤ 3.5 m, tối đa 2.5 s, chưa dẫn bóng xoay
# người) thì mọi phương án lên phía trước bị trừ điểm → hay nhả bóng về / che bóng.
static var HALF_TURN := true
# Câu giờ: đội đang dẫn ở tâm thế giữ tỉ số / tử thủ (HLV máy) hoặc dẫn từ phút 80 → bóng chết của đội đó chuẩn bị lâu ×2
# (không ném biên / đá phạt nhanh), có bóng ở 1/3 cuối thì dắt về góc cờ + ôm bóng; trọng tài bù thêm thời gian bị câu (≤ 3').
static var TIME_WASTE := true
# Lợi thế sân nhà: đội nhà (teams[0]) +HOME_ADV vào mọi chỉ số hiệu dụng.
static var HOME_ADV := 2.5           # 1.5 chỉ được ~+0.1 bàn (thực tế ~+0.2–0.3)
static var BLOCKS := true              # QA: false = khối kiểu cũ (để so)
static var BLOCK_H_MIN := 20.0
static var BLOCK_H_MAX := 50.0
static var BLOCK_SLOPE := 0.45
static var DEF_CLEAR := true           # QA: false = như cũ (để so)
static var GK_OUT_PRESS := true        # QA: false = như cũ (để so)
static var GK_HUNT_R := 32.0
static var GK_HUNT_BURST := 1.06
static var AI_ADAPT := true            # QA: false = HLV máy kiểu cũ (3 luật 1 lần / trận, để so)
static var AI_EVAL_EVERY := 5
static var AI_FIXES := true            # QA: false = tắt phản ứng theo số liệu (chỉ tâm thế)
static var AI_CARRIER := true          # QA: false = tâm thế không chỉnh người cầm bóng
static var AI_SUBCAP := true           # QA: false = không dàn lượt thay theo mốc phút
# Pressing để lộ khoảng trống: bị thoát pressing → người áp sát quanh đó mất nhịp xoay người + không được áp sát lại 1.5 s,
# đội vừa thoát được phản công nhanh 5 s (khai thác khoảng trống sau lưng đội đang dâng ép).
static var PRESS_GAP := true           # QA: false = thoát pressing không mở phản công (để so)
# Thể lực ảnh hưởng kỹ thuật rõ hơn: chỉ số kỹ thuật / đọc trận giảm tới 16% khi kiệt sức (cũ 10%), sai số chuyền / sút ×2,
# khống chế hỏng nhiều gấp đôi khi đuối.
static var TIRED_TECH := true          # QA: false = tác động thể lực lên kỹ thuật kiểu cũ (để so)
# Đuối sức: bắt đầu dưới TIRED_AT, nặng nhất khi còn TIRED_AT − TIRED_SPAN (cộng THÊM vào mức giảm chỉ số thể chất)
static var FATIGUE := true             # QA: false = tắt tác động đuối sức (so A/B)
static var TIRED_AT := 55.0
static var TIRED_SPAN := 30.0
static var TIRED_VMAX := 0.10          # tốc tối đa −10% khi đuối hẳn
static var TIRED_ACC := 0.15           # tăng tốc −15%
static var TIRED_REACT := 0.06         # phản ứng chậm thêm (s)
static var TIRED_ERR := 0.4            # sai số chuyền / sút / đỡ bóng tăng tới +40%

# ── Dứt điểm ──
static var SHOT_ERR_BASE := 3.4         # độ lệch góc cơ bản (độ)
static var SHOT_ERR_FIN := 0.09         # + (100 - fin) × k
static var SHOT_ERR_DIST := 0.1         # + khoảng cách × k
static var SHOT_ERR_PRESS := 4.0        # + áp lực × k
static var GK_REACH_BASE := 1.05
static var GK_DIVE_K := 0.018
static var XG_SHOOT_MIN := 0.025
static var BUILDUP := true             # QA: false = tắt triển khai từ TM (đội hình tách rộng, chờ phát bóng, pressing phát bóng) để đo A/B
static var SPREAD := true              # QA: false = tắt giãn đội hình hỗ trợ ở sân nhà + chống chuyền qua lại + thưởng chuyển cánh
static var CALLS := true               # QA: false = tắt "hô bóng" (1 người nhận phần bóng lỏng, người 2 bọc lót, pressing chặn đường chuyền, TM hô)
static var COMBO_MASK := 127           # QA: bật từng phần phối hợp — 1 = 1-2 · 2 = người thứ 3 · 4 = chồng biên · 8 = chạy chỗ đọc người cầm bóng · 16 = chạy tiếp khi bóng đang bay · 32 = xoay vị trí cánh · 64 = chạy nghi binh
static var COMBOS := true              # QA: false = tắt phối hợp (1-2, người thứ 3, chồng biên/bó vào trong, chạy chỗ đọc người cầm bóng)
static var READ_FLIGHT := true         # QA: false = hậu vệ không đọc đường bóng bổng / chọc khe vượt tuyến (đứng chờ bóng bay qua)
# Chạy chỗ đa dạng: chạy vào khe hở giữa các hậu vệ (không lao thẳng ra vạch), chia vùng vòng cấm khi tạt
# (cột gần / cột xa / giữa / mép vòng cấm / sau cột xa), 1 người chạy sau lưng thì 1 người kéo về nhận, tách điểm đến ≥ RUN_SEP m.
# Ban bật: đội Tiki-taka / Kiểm soát chuyền 1 chạm ở giữa sân + phần sân đối phương (không "giữ nhịp" khi có người hỗ trợ trống),
# đường chuyền cho người đang chạy phối hợp (1-2 / người thứ 3 / chồng biên / băng vào khe) được ưu tiên rõ hơn, ai cũng tìm người thứ 3.
# Phòng ngự nâng cấp: theo người chạy sau lưng / băng muộn (người rảnh gần nhất bám phía khung thành), bọc lót khi hậu vệ
# bước ra áp sát / bị kéo dạt (hậu vệ kế bên lấp chỗ, hàng thủ dịch ngang dây chuyền), 1 người chắn sau lưng người áp sát.
# Đón bóng: ước lượng thời gian tới điểm đón TÍNH ĐÀ đang chạy (cùng hướng nhanh hơn, ngang / ngược mất thời gian phanh +
# đổi hướng), chừa biên an toàn RECV_SLACK s, người nhận chọc khe / bóng bổng / tạt luôn bứt tốc, chuyền vào chân thì
# chạy tới đón bóng (không đi bộ chờ), người nhận chỉ định vươn chân thêm RECV_REACH m với bóng sệt.
# Chuyền đúng nhịp: chuyền sệt vào chân người đang chạy nhắm theo thời gian bóng bay thật (đón trước tối đa PASS_LEAD_MAX m),
# lực chuyền theo tốc độ lúc tới chân (~7–10 m/s, chuyền ngắn nhẹ hơn; đang bị ép thì chuyền mạnh như cũ), chọc khe theo hướng
# người đang chạy, người nhận chỉ chậm lại đỡ bóng khi chạy NGƯỢC chiều bóng (đón trong đà chạy thì giữ tốc).
# Hậu vệ biên chủ động: tấn công — bóng cùng cánh + cánh ôm biên → vào half-space sau bóng làm điểm chuyền chéo ("Hỗ trợ trong"),
# bóng ở cánh kia → hậu vệ biên không phải kiểu dâng biên bó vào giữa ("Bó vào giữa"), bó vào trong (underlap) nhiều hơn;
# chuyển trạng thái — vừa mất bóng mà cách vị trí phòng ngự > 10 m → nước rút về; phòng ngự — bóng ở cánh mình phần sân nhà →
# ưu tiên lên áp sát tiền đạo cánh (trung vệ bọc lót), kèm sát hơn.
static var FB_ACTIVE := true           # QA: false = hậu vệ biên kiểu cũ (để so)
static var PASS_LEAD := true           # QA: false = nhắm / lực chuyền kiểu cũ (để so)
static var PASS_LEAD_MAX := 10.0
static var RECV_FIX := true            # QA: false = đón bóng kiểu cũ (để so)
static var RECV_SLACK := 0.0          # biên an toàn khi chọn điểm đón (0.1 làm chọc khe 69→64%, phất bổng 36→30% — chọn điểm xa hơn)
static var RECV_REACH := 0.3
static var RECV_EST := true            # QA: ước lượng thời gian tính đà (time_to_v) trong _intercept
# Kèm người có dự đoán: nhìn trước theo vận tốc đối thủ 0.15–0.7 s (theo đọc trận daw), người đọc tốt đoán được hướng chạy chỗ;
# khoảng cách kèm theo vùng (sát gần khung thành / gần bóng, lỏng khi xa), luôn phía khung thành + nghiêng về bóng; quán tính
# chọn người (giữ người đang kèm, ưu tiên người chạy chỗ / gần khung thành); bám người chạy nhanh (không đi bộ); thỉnh thoảng lơ đễnh.
static var DEF_PREDICT := true         # QA: false = kèm người kiểu cũ (để so)
static var DEF_COVER := true           # QA: false = phòng ngự kiểu cũ (để so)
static var QUICK_COMBO := true         # QA: false = nhịp + thưởng phối hợp kiểu cũ (để so)
static var TRUE_ONETOUCH := true       # QA: false = bỏ chuyền 1 chạm tức thì & sút sệt 1 chạm khi chạm bóng
static var CUTBACK := true             # QA: false = bỏ căng ngang sệt tuyến 2 (cutback)
static var FIRST_TOUCH_DIR := true     # QA: false = bỏ đỡ bóng bước 1 có hướng thoát áp sát
static var COACH_LINKUP := true        # QA: false = tắt cơ chế Link-up Play của thẻ HLV
static var OFFSIDE_TRAP_ACTIVE := true # QA: false = tắt cơ chế bẫy việt vị chủ động & phá bẫy việt vị
static var VAR_CHECK := true           # QA: false = tắt hệ thống VAR (việt vị bàn thắng / penalty sát vạch / thẻ đỏ trực tiếp)
static var VAR_MAX_PER_MATCH := 2      # tối đa số lần VAR kiểm tra trong 1 trận
static var VAR_OFFSIDE_MARGIN := 0.60  # biên độ lệch sát nút quanh vạch việt vị (±m) giữ cờ chờ hết pha
static var VAR_PEN_MARGIN := 1.20      # biên độ quanh mép vòng cấm 16m50 (±m) để check Penalty hay đá phạt ngoài
static var YELLOW_CAUTION := true      # QA: cầu thủ có 1 thẻ vàng chơi thận trọng hơn (rút chân, giảm xoạc, nhường pressing, HLV thay sớm)
static var SETPIECE_PRO := true        # QA: bài dàn xếp bóng chết kiểu eFootball/FCO do HLV tự chọn (đá phạt 2 người, nhảy rào, chui gầm rào, Trivela FK, 5 bài phạt góc)
static var PLAYER_ID := true           # QA: Player ID ngầm theo phong cách siêu sao (đua tốc vòng biên, nổ ga R9, nhảy múa Ronaldinho, cắt vào cứa lòng Robben, rê hẹp La Pausa)
static var PHYSICAL_DUEL := true       # QA: hệ thống tì đè phòng ngự, dùng tay cản / che bóng khi rê và tranh 50-50
static var JOSTLE_R := 2.05            # bán kính bắt đầu va chạm tì đè / giơ tay cản (m)
static var FEND_MIN_DIST := 1.28       # cự ly giữ tay cản tối đa (m) đẩy hậu vệ ra xa bóng
static var BARGE_WIN_T := 0.42         # thời gian tì đè liên tục (s) trước khi phân định thắng thua pha va chạm
static var RUN_SPREAD := true          # QA: false = chạy chỗ kiểu cũ (để so)
static var RUN_SEP := 6.0
static var CLEAN_1V1 := true           # QA: false = tắt cải thiện dứt điểm đối mặt thủ môn (chọn góc theo độ chính xác, bình tĩnh, dẫn vào gần)
static var FORCE_CURL := 0             # QA: 1 = ép mọi cú sút 13–26 m thành cứa lòng, -1 = cấm

# ── Luật ──
static var SUBS_MAX := 5
static var DEAD_THROW := 2.2
static var DEAD_CORNER := 4.0
static var DEAD_GOALKICK := 2.8
static var GK_SET_MAX := 3.5           # phát bóng lên: chờ thêm tối đa (s) cho đối thủ rời vòng cấm + đồng đội vào vị trí
static var DEAD_FREEKICK := 4.0
# Dàn xếp bóng chết: chờ 2 đội vào vị trí (tối đa thêm SET_MAX_EXTRA s) → còi (phạt góc / đá phạt / penalty / giao bóng) → SET_WHISTLE s → đá.
# Pha cố ý đá nhanh (ném biên nhanh, đá phạt nhanh) không chờ.
# Luật lợi thế: người bị phạm lỗi còn giữ được bóng + pha bóng có lợi (phản công / phần sân đối phương không bị vây) → đá tiếp
# ("Advantage!"), mất bóng trong ADV_WINDOW s thì quay lại thổi phạt đúng chỗ cũ. Thẻ vẫn ghi ngay.
static var ADVANTAGE := true           # QA: false = phạm lỗi nào cũng thổi
static var ADV_WINDOW := 2.5
# Phạt thường xa khung thành (< FK_FLOW_X m tính từ khung thành mình của đội được hưởng): đặt bóng đá luôn, không dàn xếp / còi.
static var FK_FLOW := true             # QA: false = mọi quả phạt đều dàn xếp + còi
static var FK_FLOW_X := 65.0
static var DEAD_FK_FLOW := 1.8
static var SET_SLOW := true            # QA: false = về nhịp cũ (đá ngay khi hết thời gian, không chờ dàn xếp / còi)
static var SET_MAX_EXTRA := 3.0
static var SET_WHISTLE := 0.7
static var DEAD_GOAL := 3.8
static var DEAD_KICKOFF := 1.4
