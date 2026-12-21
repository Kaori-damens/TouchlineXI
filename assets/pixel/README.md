# Cầu thủ và hiệu ứng trận đấu

Mở `lineup.aseprite` để xem các ví dụ. Mỗi cầu thủ là một hình tròn màu đội với số pixel ở giữa. Godot tự chọn màu chữ theo độ sáng của áo.

## Chỉnh bản dùng trong game

| Tệp nguồn | Kích thước mỗi ô | Xuất PNG |
| --- | --- | --- |
| marker.aseprite | 24 × 24 | marker.png gồm hình tròn trắng và viền tối, được tô theo màu đội trong game |
| digits.aseprite | 6 × 10 | digits.png gồm 10 cột từ 0 đến 9 |
| props.aseprite | 12 × 12 | props.png gồm 12 cột, bốn khung bóng lăn ở đầu |
| effects.aseprite | 32 × 32 | effects.png gồm 6 cột và 28 hàng theo thứ tự tag. Mỗi khung dài 75 ms. |

Trong Aseprite, dùng **File → Export Sprite Sheet**, chọn **Rows**, đúng số cột, toàn bộ frame theo thứ tự timeline, tỉ lệ 100%, không trim, không padding và không gộp ô trùng. Giữ cả khung trắng trong suốt quanh nét vẽ để tâm hiệu ứng không bị lệch.

Hàng 1–14 gồm va chạm, xoay người, lửa, bứt tốc, trượt cỏ, choáng, sét, xung lực, ngắm đích, hào quang, cú sút đôi, vệt bóng, ăn mừng và liên kết. Hàng 15–28 là các biểu tượng kỹ năng. Chọn tag để xem riêng từng hoạt ảnh.

Sau khi xuất, mở lại Godot để nhập PNG. Nếu đổi thứ tự ô, cập nhật chỉ số trong `scripts/view/pixel_art.gd`.
