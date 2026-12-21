class_name HighlightExport
extends Node

## Worker xuất từng clip bằng Movie Maker, sau đó FFmpeg ghép MP4. Không chặn UI.
var worker: Thread
var result := {}
var status := ""

static func ffmpeg_path() -> String:
	var dir := ProjectSettings.globalize_path("res://tools/bin")
	if DirAccess.dir_exists_absolute(dir):
		for f in DirAccess.get_files_at(dir):
			if f.begins_with("ffmpeg") and f.ends_with(".exe"):
				return dir.path_join(f)
	return ""

func start(job_path: String) -> bool:
	if worker != null or ffmpeg_path() == "":
		return false
	worker = Thread.new()
	status = "Đang render các clip. Có thể mất vài phút..."
	var args := {"job": job_path, "root": ProjectSettings.globalize_path("res://"), "godot": OS.get_executable_path(), "ffmpeg": ffmpeg_path()}
	return worker.start(_run.bind(args)) == OK

func _process(_dt: float) -> void:
	if worker != null and not worker.is_alive():
		result = worker.wait_to_finish()
		worker = null
		status = String(result.get("message", "Đã kết thúc xuất video."))

func _exit_tree() -> void:
	if worker != null:
		worker.wait_to_finish()

func _run(args: Dictionary) -> Dictionary:
	var f := FileAccess.open(args["job"], FileAccess.READ)
	if f == null:
		return {"message": "Không đọc được cấu hình xuất video."}
	var job: Dictionary = JSON.parse_string(f.get_as_text())
	var out_dir := String(job["out_dir"])
	var rendered: Array = []
	var log_lines: Array = []
	for i in job["items"].size():
		var base := out_dir.path_join("clip_%02d" % (i + 1))
		var avi := base + ".avi"
		var mp4 := base + ".mp4"
		var output: Array = []
		var exit_code := OS.execute(args["godot"], PackedStringArray(["--path", args["root"], "--resolution", "1600x900", "--write-movie", avi, "--fixed-fps", "30", "--script", "tools/recording/render_highlight.gd", "--", "job=" + String(args["job"]), "index=" + str(i)]), output, true)
		log_lines.append("Render %d (%d): %s" % [i + 1, exit_code, "\n".join(output)])
		if exit_code != 0 or not FileAccess.file_exists(avi):
			return _fail(out_dir, log_lines, "Không render được clip %d." % (i + 1))
		output.clear()
		var item: Dictionary = job["items"][i]
		var caption := base + "_caption.txt"
		var cap := FileAccess.open(caption, FileAccess.WRITE)
		if cap == null:
			return _fail(out_dir, log_lines, "Không ghi được phụ đề.")
		cap.store_string(String(item["title"]))
		cap.close()
		var cap_filter := caption.replace("\\", "/").replace(":", "\\:").replace("'", "\\'")
		var normal := "scale=in_range=pc:out_range=tv,format=yuv420p,drawtext=fontfile='C\\:/Windows/Fonts/arialbd.ttf':textfile='%s':expansion=none:fontsize=27:fontcolor=white:box=1:boxcolor=black@0.6:boxborderw=8:x=(w-tw)/2:y=100:enable='lt(t,4)'" % cap_filter
		var cmd := PackedStringArray(["-y", "-loglevel", "error", "-i", avi])
		if bool(job.get("replay", false)):
			var a := maxf(0.0, float(item["tg"]) - float(item["frm"]) - 3.0)
			var b := maxf(a + 0.1, float(item["tg"]) - float(item["frm"]) + 1.0)
			var filter_ := "[0:v]%s,split=2[m][r];[r]trim=start=%.3f:end=%.3f,setpts=2*(PTS-STARTPTS),drawtext=fontfile='C\\:/Windows/Fonts/arialbd.ttf':text='REPLAY 0.5x':fontsize=28:fontcolor=white:box=1:boxcolor=black@0.6:x=30:y=h-70[slow];[m][slow]concat=n=2:v=1:a=0[v]" % [normal, a, b]
			cmd.append_array(PackedStringArray(["-filter_complex", filter_, "-map", "[v]"]))
		else:
			cmd.append_array(PackedStringArray(["-vf", normal]))
			cmd.append_array(PackedStringArray(["-map", "0:v:0"]))
		if bool(job.get("audio", true)):
			cmd.append_array(PackedStringArray(["-map", "0:a?", "-c:a", "aac", "-af", "apad", "-shortest"]))
		else:
			cmd.append("-an")
		cmd.append_array(PackedStringArray(["-c:v", "libx264", "-preset", "fast", "-crf", "19", "-r", "30", "-fps_mode", "cfr", "-pix_fmt", "yuv420p", "-movflags", "+faststart", mp4]))
		exit_code = OS.execute(args["ffmpeg"], cmd, output, true)
		log_lines.append("Encode %d (%d): %s" % [i + 1, exit_code, "\n".join(output)])
		if exit_code != 0 or not FileAccess.file_exists(mp4):
			return _fail(out_dir, log_lines, "Không mã hoá được clip %d. File AVI được giữ lại." % (i + 1))
		rendered.append(mp4)
		DirAccess.remove_absolute(avi)
		DirAccess.remove_absolute(avi.get_basename() + ".wav")
	var concat_path := out_dir.path_join("concat.txt")
	var concat := FileAccess.open(concat_path, FileAccess.WRITE)
	if concat == null:
		return _fail(out_dir, log_lines, "Không ghi được danh sách ghép video.")
	for mp4 in rendered:
		concat.store_line("file '%s'" % String(mp4).get_file())
	concat.close()
	var output: Array = []
	var reel := out_dir.path_join("tong_hop.mp4")
	var exit_code := OS.execute(args["ffmpeg"], PackedStringArray(["-y", "-loglevel", "error", "-f", "concat", "-safe", "0", "-i", concat_path, "-c", "copy", "-movflags", "+faststart", reel]), output, true)
	log_lines.append("Concat (%d): %s" % [exit_code, "\n".join(output)])
	if exit_code != 0:
		return _fail(out_dir, log_lines, "Các clip đã xuất, nhưng ghép tổng hợp thất bại.")
	_write_log(out_dir, log_lines)
	return {"ok": true, "message": "Đã xuất %d clip và tong_hop.mp4 tại %s" % [rendered.size(), out_dir], "path": out_dir}

func _fail(dir: String, lines: Array, message: String) -> Dictionary:
	_write_log(dir, lines)
	return {"ok": false, "message": message + " Xem export.log trong thư mục xuất.", "path": dir}

func _write_log(dir: String, lines: Array) -> void:
	var f := FileAccess.open(dir.path_join("export.log"), FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(lines))
