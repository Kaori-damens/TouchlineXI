# T### — <Tên việc>

> Chép file này thành `T###.md`. Phần **Đặc tả** do Lead viết; phần **Kết quả** do người làm điền khi bàn giao.

## Đặc tả (Lead)
- **Giao cho**: Claude / Codex / Antigravity
- **Mục tiêu**: <1–3 câu: người dùng muốn thấy gì khác>
- **Tiêu chí xong**:
  - [ ] <điều kiện đo / nhìn thấy được>
  - [ ] Cổng kiểm tra qua (liệt kê lệnh bên dưới)
- **File được sửa**: `<đường dẫn>` (ngoài danh sách → `blocked`, hỏi Lead)
- **Không được đụng**: `<đường dẫn / cơ chế>`
- **Lệnh kiểm tra**:
  - `"C:/Godot/Godot_v4.7-stable_win64_console.exe" --headless --path . --script tools/check.gd`
  - <lệnh riêng của task>
- **Tài liệu nên đọc**: mục `<...>` trong CLAUDE.md
- **Đổi diễn biến trận cũ?**: có / không (Lead đoán trước; người làm xác nhận)

## Kết quả (người làm)
- **Branch / commit**: `agent/<ai>/T###` @ `<hash>`
- **Đã làm**: <gạch đầu dòng ngắn>
- **File đã sửa**: <danh sách thật, so với danh sách được phép>
- **Đã kiểm chứng** (dán dòng cuối output thật):
  - `tools/check.gd`: <...>
  - <lệnh khác>: <số đo trước → sau>
- **Chưa kiểm chứng / rủi ro**: <những gì chưa chạy, chưa nhìn ảnh, nghi ngờ>
- **Mã trận cũ đổi diễn biến?**: có / không — <vì sao>
- **Dòng File map đề xuất** (nếu có file `.gd` mới): `| path | chức năng |`
- **Đề xuất việc tiếp theo** (không tự làm): <...>
