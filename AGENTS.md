# AGENTS.md — Đội 3 agent làm chung Touchline XI

File này là luật chung cho **Claude Code, Codex và Antigravity** (đọc tự động hoặc qua CLAUDE.md / GEMINI.md).
Kiến thức về dự án (engine, file map, lệnh QA, bẫy đã gặp) nằm ở **`CLAUDE.md`**: đọc phần liên quan trước khi làm, không chép lại vào đây.
Người dùng (chủ dự án) là người quyết định cuối cùng. Viết tiếng Việt, chữ cái đầu dòng viết hoa.

## Role

| Agent | Role | Được làm | Không làm |
|---|---|---|---|
| **Claude Code** | **Lead** — kiến trúc, chia việc, review, merge | Viết đặc tả task trên `.team/board.md`; mặc định giữ lõi mô phỏng (`scripts/sim/*`, `scripts/data/cfg.gd`); giao file lõi cho Codex chỉ khi phiếu ghi rõ; review mọi diff; merge vào `main`; cập nhật `CLAUDE.md` (file map, mốc cân bằng, bẫy) | Merge khi cổng kiểm tra chưa qua |
| **Codex** | **Implementer** — làm task đã đặc tả rõ + reviewer thứ hai | UI (`scripts/ui/`, `scripts/view/`), tool Python (`tools/*.py`), tool kiểm tra `.gd` mới, tách file / refactor có ranh giới rõ, sửa lỗi có hướng dẫn tái hiện; review diff của Claude khi được giao | Sửa file ngoài danh sách của task; đổi cân bằng (`Cfg`, hằng số trong `scripts/sim`) khi task không yêu cầu; sửa `CLAUDE.md` / `AGENTS.md` |
| **Antigravity** | **QA / Playtest / Research** | Chạy bộ kiểm tra, `sim.gd` / `probe.gd` A/B, chụp màn `shot.gd` rồi xem ảnh; viết báo cáo vào `.team/reports/`; nghiên cứu tài liệu / dữ liệu cầu thủ khi được giao | Sửa code trong `scripts/` (báo lỗi để người khác sửa); sửa `data/clubs.json` bằng tay |

Agent nào thấy việc ngoài role của mình: ghi đề xuất vào cột "Ghi chú" trên board hoặc vào phiếu handoff, **không tự làm**.

## Quy trình 1 task

1. **Lead tạo task** trên `.team/board.md` + phiếu `.team/handoff/T###.md` (chép từ `_TEMPLATE.md`): mục tiêu, tiêu chí xong, **danh sách file được sửa**, lệnh kiểm tra.
2. **Nhận task**: agent được giao đổi trạng thái `todo → doing` và ghi branch. Chỉ nhận task có tên mình ở cột "Giao cho".
3. **Làm trong worktree / branch riêng** `agent/<claude|codex|agy>/T###` (Orca tự tạo worktree). Không làm thẳng trên `main`.
4. **Tự kiểm tra** bằng các lệnh ở mục "Cổng kiểm tra" và ghi KẾT QUẢ THẬT (dán dòng cuối output) vào phiếu.
5. **Bàn giao**: điền phần "Kết quả" của phiếu, đổi trạng thái → `review`. Tách rõ **Đã kiểm chứng** / **Chưa kiểm chứng**.
6. **Review chéo**: code của Codex → Claude review; code của Claude → Codex review (task lõi lớn) ; thay đổi hình / cân bằng → Antigravity playtest hoặc đo. Nhận xét ghi vào `.team/reviews/T###.md`.
7. **Merge**: chỉ Lead merge, chỉ khi cổng kiểm tra qua và review không còn mục "Phải sửa". Sau đó trạng thái → `done`.

Trạng thái hợp lệ: `todo` · `doing` · `review` · `changes` (review yêu cầu sửa) · `blocked` (ghi lý do) · `done`.

## Luật chống giẫm chân

- **Mỗi file chỉ một agent sửa tại một thời điểm.** Danh sách file của các task đang `doing` không được trùng nhau. Cần sửa thêm file ngoài danh sách → ghi vào phiếu, đặt `blocked`, chờ Lead.
- **Không agent nào tự merge, push, xoá branch của agent khác**, hay sửa phiếu / báo cáo của agent khác (chỉ được thêm nhận xét ở `.team/reviews/`).
- **Không sửa** `CLAUDE.md`, `AGENTS.md`, `.team/board.md` (trừ cột trạng thái / branch / ghi chú của task mình) — chỉ Lead.
- **Không ghi lịch sử / series thật** của người dùng (`user://replays.json`, `user://content_series.json`); test dùng dữ liệu cô lập như `tools/content_check.gd`.
- **Không xoá / ghi đè** `videos/`, `tools/data/backup/`, `data/clubs.json` khi task không ghi rõ.

## Luật kỹ thuật bắt buộc (tóm tắt từ CLAUDE.md)

- Logic trận thuần data ở `scripts/sim`; view chỉ đọc. Mọi thao tác người chơi lên đội đi qua `Match.user_cmd()` (nếu không, xem lại trận bị lệch).
- Đổi engine / cân bằng làm **mã trận cũ cho diễn biến khác** → ghi rõ trong phiếu.
- Kết luận A/B cân bằng phải đo **≥ 2–3 bộ seed** (`seed0=`); 12 trận một bộ dao động ±0.4 xG.
- File `.gd` mới → thêm 1 dòng vào File map của `CLAUDE.md` (Codex / Antigravity ghi dòng đề xuất vào phiếu, Lead chép vào).
- Có `class_name` mới, hoặc worktree mới tạo lần đầu → chạy import 1 lần trước tool headless (lệnh ở dưới).

## Cổng kiểm tra

Godot: `C:/Godot/Godot_v4.7-stable_win64_console.exe` (headless) · `C:/Godot/Godot_v4.7-stable_win64.exe` (có cửa sổ, để chụp màn). Chạy từ thư mục gốc của worktree.

| Khi nào | Lệnh |
|---|---|
| Worktree mới / có `class_name` mới | `"C:/Godot/Godot_v4.7-stable_win64_console.exe" --headless --path . --import` |
| **Luôn luôn** (lỗi biên dịch) | `"C:/Godot/Godot_v4.7-stable_win64_console.exe" --headless --path . --script tools/check.gd` |
| Đụng `scripts/sim` | `... --script tools/sim_rules_check.gd` và `... --script tools/sim.gd -- mode=batch n=6` (so với mốc trước) |
| Đụng replay / series / highlight / export | `... --script tools/content_check.gd` |
| Đụng skill / quỹ đạo bóng | `... --script tools/flair_check.gd` · `... --script tools/ball_styles_check.gd` |
| Đụng đội tuyển / dữ liệu | `... --script tools/nations_check.gd` |
| Đụng HUD / hiệu năng | `... --script tools/performance_check.gd` |
| Đổi hình / UI | `"C:/Godot/Godot_v4.7-stable_win64.exe" --path . --script tools/shot.gd -- ui` rồi **mở PNG trong `shots/` ra xem** |

Không ghi "đã kiểm tra" nếu chưa chạy. Lệnh lỗi / không chạy được → ghi nguyên văn lỗi vào phiếu.

## Văn phòng đội agent (giao diện theo dõi)

Nhấp đúp `team_office.bat` (hoặc `python -X utf8 tools/team_office/server.py`) → mở `http://127.0.0.1:8780/`: 3 bàn làm việc, bong bóng task đang làm, mũi tên giao việc / bàn giao / yêu cầu sửa / bị chặn, dòng hoạt động, bảng task theo trạng thái, bấm vào task để đọc phiếu + review. Chỉ ĐỌC `.team/` + git, tự làm mới mỗi 3 s — vì vậy giữ đúng định dạng bảng trong `board.md` và tiêu đề `# Review T### — A → B` trong review. `--team <thư mục>` để thử với dữ liệu mẫu.

## Gọi agent không cần giao diện (cho script điều phối sau này)

- Claude: `claude -p "<prompt>"`
- Codex: `codex exec --cd <worktree> "<prompt>"`
- Antigravity: `agy -p "<prompt>" --output-format json --add-dir <worktree>`

Prompt chuẩn khi giao việc: *"Đọc AGENTS.md và .team/handoff/T###.md, làm đúng task đó, bàn giao theo quy trình."*
