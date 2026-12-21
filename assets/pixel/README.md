# Nắp chai và hiệu ứng trận đấu

Mở `lineup.aseprite` để xem và chỉnh 12 mẫu đã ghép. Tắt lớp Backdrop để lấy nền trong suốt. Đây là bảng mẫu. Khi chơi, Godot ghép chân dung và số theo cầu thủ trên từng nắp.

## Chỉnh bản dùng trong game

| Tệp nguồn | Kích thước mỗi ô | Xuất PNG |
| --- | --- | --- |
| cap.aseprite | 26 × 26 | Bật lần lượt từng lớp kit, stripe, enamel và xuất theo tên lớp. Godot tô hai lớp trắng bằng màu đội. |
| faces.aseprite | 14 × 14 | faces.png gồm 12 cột, các lớp mặt, tóc và chi tiết được ghép lại |
| digits.aseprite | 4 × 6 | digits.png gồm 10 cột từ 0 đến 9 |
| props.aseprite | 12 × 12 | props.png gồm 12 cột, bốn khung bóng lăn ở đầu |
| effects.aseprite | 32 × 32 | effects.png gồm 6 cột và 28 hàng theo thứ tự tag. Mỗi khung dài 75 ms. |

Trong Aseprite, dùng **File → Export Sprite Sheet**, chọn **Rows**, đúng số cột, toàn bộ frame theo thứ tự timeline, tỉ lệ 100%, không trim, không padding và không gộp ô trùng. Giữ cả khung trắng trong suốt quanh nét vẽ để tâm hiệu ứng không bị lệch.

Hàng 1–14 gồm va chạm, xoay người, lửa, bứt tốc, trượt cỏ, choáng, sét, xung lực, ngắm đích, hào quang, cú sút đôi, vệt bóng, ăn mừng và liên kết. Hàng 15–28 là các biểu tượng kỹ năng. Chọn tag để xem riêng từng hoạt ảnh.

Sau khi xuất, mở lại Godot để nhập PNG. Nếu đổi thứ tự ô, cập nhật chỉ số trong `scripts/view/pixel_art.gd`. Cùng một mã cầu thủ luôn chọn một mẫu mặt, nhiều cầu thủ có thể dùng chung mẫu.
