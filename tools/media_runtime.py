"""Đường dẫn công cụ media dùng chung, không cần cài imageio khi đã có tools/bin."""
import os
from pathlib import Path
import shutil

ROOT = Path(__file__).resolve().parents[1]
GODOT = os.environ.get("GODOT", r"C:\Godot\Godot_v4.7-stable_win64.exe")
_bundled = sorted((ROOT / "tools" / "bin").glob("ffmpeg*.exe"))
FF = str(_bundled[0]) if _bundled else shutil.which("ffmpeg")
if not FF:
    try:
        import imageio_ffmpeg
        FF = imageio_ffmpeg.get_ffmpeg_exe()
    except ImportError as exc:
        raise RuntimeError("Thiếu FFmpeg: đặt ffmpeg.exe vào tools/bin.") from exc
