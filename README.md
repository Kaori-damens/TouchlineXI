# Touchline XI

Game mô phỏng bóng đá trên Godot 4.7. Bạn có thể quản lý đội hình, xem trận đấu, điều chỉnh chiến thuật và xuất các pha nổi bật thành video.

## Chạy game trên Windows

1. Mở [project.godot](project.godot) bằng Godot 4.7 để nhập tài nguyên sau khi tải dự án lần đầu.
2. Nhấn **F5** để chơi. Nếu Godot nằm ở `C:\Godot\Godot_v4.7-stable_win64.exe`, bạn cũng có thể mở [play.bat](play.bat).

Game dùng sẵn [dữ liệu đội bóng](data/clubs.json) và [huấn luyện viên](data/managers.json). Python 3 chỉ cần cho các công cụ Python và [bảng công việc](team_office.bat). Chức năng xuất MP4 dùng FFmpeg đi kèm trong [tools/bin](tools/bin).

## Tìm tệp theo công việc

| Công việc | Thư mục |
| --- | --- |
| Mở cảnh chính | [scenes](scenes) |
| Sửa dữ liệu và mô phỏng | [scripts/data](scripts/data) · [scripts/sim](scripts/sim) |
| Sửa giao diện và hiển thị trận đấu | [scripts/ui](scripts/ui) · [scripts/view](scripts/view) |
| Tìm ảnh, biểu tượng và bản phác thảo | [assets](assets) |
| Xem ghi chú và mã trận | [Trận hay](docs/Trận%20hay.txt) |
| Xem phân công và báo cáo | [.team](.team) · [tools/team_office](tools/team_office) |

## Đường dẫn công cụ

Với lệnh cũ dạng `tools/<tên tệp>` trong tài liệu hoặc phiếu công việc, giữ nguyên tham số và chọn thư mục theo bảng sau.

| Tệp | Thư mục hiện tại |
| --- | --- |
| `check.gd`, `*_check.gd` | [tools/checks](tools/checks) |
| `sim.gd`, `probe.gd`, `*_showcase.gd` | [tools/simulation](tools/simulation) |
| `shot.gd`, `record.gd`, `render_highlight.gd`, `make_clips.py`, `make_reel.py`, `media_runtime.py` | [tools/recording](tools/recording) |
| `build_clubs.py`, dữ liệu thẻ và các script tạo đội | [tools/data](tools/data) |

Chạy các lệnh PowerShell sau từ thư mục gốc dự án. Bước nhập tài nguyên cần thiết trên bản tải mới hoặc sau khi thêm lớp Godot.

```powershell
$godot = 'C:\Godot\Godot_v4.7-stable_win64_console.exe'
& $godot --headless --path . --import
& $godot --headless --path . --script tools/checks/check.gd
& $godot --headless --path . --script tools/checks/sim_rules_check.gd
& $godot --headless --path . --script tools/simulation/sim.gd -- mode=batch n=6
& $godot --headless --path . --script tools/checks/content_check.gd
& $godot --path . --script tools/recording/shot.gd -- ui
```

## Video và bản sao lưu

Git bỏ qua `videos/`, `shots/` và `test-output/`. Hãy sao lưu riêng các tệp cần giữ trước khi chuyển máy. Trên bản tải mới, tạo thư mục đích trước khi quay bằng `--write-movie`.

| Thư mục trong `videos/` | Nội dung |
| --- | --- |
| `raw/` · `matches/` | Bản quay AVI gốc và trận đấu MP4 |
| `previews/` · `trailers/` | Bản xem thử, video 3D và trailer |
| `hl/` · `golden_combi/` | Clip highlight và bộ clip riêng |
| `exports/` | Các lần xuất từ bàn dựng, gồm clip, phụ đề, thông số và nhật ký |

[tools/data/backup](tools/data/backup) giữ các bản sao theo thời điểm. Khi sửa game, dùng mã hiện hành trong `scripts/` và dữ liệu trong `data/`. Các đường dẫn trong bản sao phản ánh cấu trúc tại thời điểm lưu.
