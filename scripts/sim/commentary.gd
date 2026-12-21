class_name Commentary
extends RefCounted

## Bình luận chỉ đọc tình huống. Không dùng RNG của mô phỏng.
static func pick(m: Match, key: String, lines: Array, values: Array = []) -> String:
	var n := int(m.commentary_counts.get(key, posmod(m.seed, lines.size())))
	m.commentary_counts[key] = n + 1
	var line := String(lines[n % lines.size()])
	return line % values if not values.is_empty() else line

static func describe(m: Match, kind: String, text: String, p: MPlayer) -> String:
	if p == null:
		return text
	var name_ := p.short
	var en := I18n.is_en()
	if kind == "miss":
		if m.ball.shot_xg >= 0.35:
			return pick(m, "big_miss", ["%s misses a huge chance! Wide of the mark.", "Agony for %s! Clear opening goes begging.", "%s can't convert the golden chance, off target."] if en else ["%s bỏ lỡ cơ hội ngon ăn! Bóng đi ra ngoài.", "Đáng tiếc cho %s! Cơ hội rõ rệt nhưng dứt điểm không trúng đích.", "%s không tận dụng được cơ hội lớn, bóng chệch khung thành."], [name_])
		if m.ball.shot_dist >= 23.0:
			return pick(m, "long_miss", ["%s tries from range, off target.", "Long-range strike from %s sails wide.", "%s lets fly from outside the box without hitting the target."] if en else ["%s thử vận may từ xa, bóng ra ngoài.", "Cú sút xa của %s chưa tìm được khung thành.", "%s dứt điểm từ ngoài vòng cấm nhưng không trúng đích."], [name_])
		return pick(m, "miss", ["%s fires wide of the goal.", "Off target from %s.", "%s finishes the move but lacks accuracy.", "The effort from %s misses the target."] if en else ["%s dứt điểm chệch khung thành.", "Bóng đi ra ngoài sau cú dứt điểm của %s.", "%s kết thúc pha bóng nhưng chưa đủ chính xác.", "Cú dứt điểm của %s không trúng đích."], [name_])
	if kind == "offside":
		return pick(m, "offside", ["Offside! %s timed the run too early.", "Flag is up — %s caught offside.", "Move halted: %s strayed behind the back line."] if en else ["Việt vị! %s xuất phát quá sớm.", "Cờ đã phất, %s rơi vào thế việt vị.", "Pha lên bóng bị ngắt: %s đứng dưới hàng thủ khi bóng được chuyền."], [name_])
	if kind == "post":
		return pick(m, "post", ["WOODWORK! %s so close to scoring!", "The frame denies %s!", "Inches away! %s rattles the woodwork."] if en else ["DỘI KHUNG GỖ! %s suýt ghi bàn!", "Khung gỗ từ chối cú dứt điểm của %s!", "Quá sát! Bóng của %s tìm đến khung gỗ."], [name_])
	if kind == "save" and (text.contains("bắt dính cú") or text.contains("catches ")):
		var shooter := m.ball.kicker.short if m.ball.kicker != null else I18n.t("đối thủ", "opponent")
		var catch_idx := int(m.commentary_counts.get("catch", posmod(m.seed, 3))) % 3
		if en:
			return pick(m, "catch", ["%s catches %s's shot cleanly!", "%s holds on to deny %s.", "%s's strike is gathered safely by %s."], [shooter, name_] if catch_idx == 2 else [name_, shooter])
		return pick(m, "catch", ["%s bắt dính cú dứt điểm của %s!", "%s ôm gọn bóng, %s chưa thể ghi bàn.", "Cú sút của %s được %s bắt gọn."], [shooter, name_] if catch_idx == 2 else [name_, shooter])
	if kind == "save" and (text.contains("đẩy bóng cứu") or text.contains("parries the shot")):
		return pick(m, "parry", ["%s parries it away!", "%s makes the stop — ball still loose.", "Denied! %s pushes it clear."] if en else ["%s đẩy bóng cứu thua!", "%s cản được cú sút! Bóng vẫn còn trong cuộc.", "Chưa có bàn thắng! %s đẩy được bóng ra."], [name_])
	if kind == "save" and (text.contains("bay người đẩy cú") or text.contains("flies to parry")):
		var shooter := m.ball.kicker.short if m.ball.kicker != null else I18n.t("đối thủ", "opponent")
		return pick(m, "dive", ["%s flies across to tip %s's shot wide!", "Great save by %s to deny %s!", "%s dives full stretch to turn %s's shot behind!"] if en else ["%s bay người đẩy cú sút của %s ra ngoài!", "%s cứu thua! Cú sút của %s bị đẩy ra ngoài.", "%s tung người cản cú sút của %s, bóng ra ngoài!"], [name_, shooter])
	if kind == "gk" and (text.contains("bắt gọn quả bóng bổng") or text.contains("claim the high ball")):
		return pick(m, "claim", ["%s rises to claim the high ball.", "%s commands the box and gathers cleanly.", "High delivery claimed firmly by %s."] if en else ["%s bay lên bắt gọn quả bóng bổng.", "%s làm chủ không trung, bắt gọn bóng.", "Bóng bổng được %s bắt chắc trong tay."], [name_])
	if kind == "gk" and (text.contains("đấm bóng") or text.contains("punches the danger")):
		return pick(m, "punch", ["%s punches the ball clear!", "%s opts to punch away from danger.", "%s rises to punch clear under pressure!"] if en else ["%s đấm bóng giải nguy!", "%s chọn đấm bóng khỏi vùng nguy hiểm.", "%s bật lên đấm bóng, giải toả sức ép!"], [name_])
	if kind == "block" and (text.contains("vạch vôi") or text.contains("goal line")):
		return pick(m, "line_block", ["%s slides in for a goal-line clearance!", "Goal-line rescue! %s clears just in time!", "%s gets back to clear right off the line!"] if en else ["%s xoạc người phá bóng trên vạch vôi!", "Cứu nguy trên vạch vôi! %s xoạc phá bóng kịp lúc.", "%s lao về xoạc cứu bóng ngay trên vạch vôi!"], [name_])
	if kind == "goal":
		var T: MTeam = m.teams[p.team]
		if text.contains("PHẢN LƯỚI") or text.contains("OWN GOAL"):
			return text
		if int(p.st.get("g", 0)) == 3:
			text += " — HAT-TRICK!"
		elif T.score == m.teams[1 - p.team].score:
			text += I18n.t(" — Trận đấu trở lại vạch xuất phát!", " — Back all square!")
		elif T.score == m.teams[1 - p.team].score + 1:
			text += I18n.tf(" — %s vươn lên dẫn trước!", " — %s takes the lead!", [T.short])
	return text

static func pulse(m: Match, minute: int) -> void:
	if minute < 10 or minute > 90 or minute % 10 != 0:
		return
	var en := I18n.is_en()
	for t in 2:
		var T: MTeam = m.teams[t]
		var old: Array = m.commentary_window.get(t, [0, 0.0])
		var shots := int(T.stats["sh"]) - int(old[0])
		var xg := float(T.stats["xg"]) - float(old[1])
		m.commentary_window[t] = [int(T.stats["sh"]), float(T.stats["xg"])]
		if shots >= 3:
			m._ev("analysis", t, pick(m, "pressure", ["%s turning up the heat: %d shots in the last 10 mins.", "%s pressing relentlessly with %d efforts in 10 mins."] if en else ["%s tăng sức ép: %d cú sút trong 10 phút vừa qua.", "%s liên tục tìm cơ hội, đã dứt điểm %d lần trong 10 phút."], [T.short, shots]))
		elif xg >= 0.5:
			m._ev("analysis", t, I18n.tf("%s tạo %.2f xG trong 10 phút qua; hàng thủ đối phương cần cảnh giác.", "%s generated %.2f xG over the last 10 mins; defense on high alert.", [T.short, xg]))
		elif minute % 20 == 0:
			if shots == 0:
				m._ev("analysis", t, pick(m, "quiet", ["%s haven't registered a shot in the last 10 mins.", "A quiet spell for %s with no attempts in 10 mins.", "%s need a spark: zero shots in the last 10 mins."] if en else ["%s chưa có cú sút nào trong 10 phút vừa qua.", "10 phút qua, %s vẫn chưa tìm được cơ hội dứt điểm.", "%s cần tìm đường vào khung thành: 10 phút gần nhất chưa có cú sút."], [T.short]))
			else:
				m._ev("analysis", t, pick(m, "window", ["Last 10 mins: %s had %d shots (%.2f xG).", "%s registered %d shots totaling %.2f xG over 10 mins."] if en else ["10 phút vừa qua: %s có %d cú sút, tạo %.2f xG.", "%s có %d lần dứt điểm trong 10 phút, tổng chất lượng cơ hội %.2f xG."], [T.short, shots, xg]))
	if minute >= 80 and absi(m.teams[0].score - m.teams[1].score) <= 1:
		m._ev("analysis", -1, pick(m, "late", ["Still razor-close — one moment could decide everything.", "Tense closing stages with nothing separating the sides.", "Everything to play for going into the final minutes."] if en else ["Trận đấu vẫn rất sít sao. Một tình huống có thể quyết định tất cả.", "Những phút cuối căng thẳng, khoảng cách vẫn chỉ tối đa một bàn.", "Chưa thể nói trước điều gì khi hai đội vẫn bám sát nhau."]))
