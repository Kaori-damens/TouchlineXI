# Bảng task

Luật đầy đủ ở `AGENTS.md`. Chỉ Lead (Claude) thêm / xoá dòng. Agent được giao chỉ sửa cột **Trạng thái**, **Branch**, **Ghi chú** của dòng mình.
Trạng thái: `todo` · `doing` · `review` · `changes` · `blocked` · `done`. File của các task đang `doing` không được trùng nhau.

| ID | Việc | Giao cho | Trạng thái | File được sửa | Branch | Reviewer | Ghi chú |
|---|---|---|---|---|---|---|---|
| T001 | Đo mốc nền: chạy bộ kiểm tra + `probe.gd mode=realism` 3 bộ seed, ghi báo cáo | Antigravity | todo | `.team/reports/T001_baseline.md` (chỉ file này) | agent/agy/T001 | Claude | Task thử quy trình. Xem phiếu `handoff/T001.md` |

## Đã xong

| ID | Việc | Ai làm | Merge ngày |
|---|---|---|---|
