extends MainLoop

## Nạp mọi script để bắt lỗi biên dịch (import không báo hết).
##   "/c/Godot/Godot_v4.7-stable_win64_console.exe" --headless --path . --script tools/checks/check.gd

func _initialize() -> void:
	var bad := 0
	for dir in ["res://scripts/data", "res://scripts/sim", "res://scripts/view", "res://scripts/ui", "res://scripts"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				var s: Script = load(dir + "/" + f)
				if s == null or not s.can_instantiate():
					print("LỖI: ", dir + "/" + f)
					bad += 1
	print("check xong, lỗi: ", bad)

func _process(_d: float) -> bool:
	return true
