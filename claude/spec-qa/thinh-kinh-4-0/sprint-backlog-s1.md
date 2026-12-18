# Sprint Backlog – Sprint 1 – Thỉnh Kinh 4.0

> **Trạng thái:** **PO (Nam) đã chốt Sprint 1 ngày 2026-12-16** (Goal + forecast 35đ + stretch UI-01). Developers vẫn xác nhận lượng việc và tách task ở Sprint Planning; nếu ước lại điểm thấy quá tải thì áp dụng "thứ tự cắt" ở mục 2 mà không đổi Goal.

## 0. Giả định (không có số liệu thật, cần bạn sửa nếu sai)
| Mục | Giả định | Ảnh hưởng |
|---|---|---|
| Độ dài sprint | 2 tuần (10 ngày làm việc) | Đổi thì co giãn forecast |
| Quy mô team / capacity | **Chưa biết** | Forecast dưới đây là *đề xuất*, team tự điều chỉnh theo capacity |
| Velocity lịch sử | **Không có** (sprint đầu) | Đừng coi 35 điểm là cam kết; đây là sprint hiệu chỉnh |
| Điểm story | Ước lượng của tôi, chưa Planning Poker | Team ước lại khi Planning |
| Ngày bắt đầu | PO quyết định | Chưa gắn ngày cụ thể |

## 1. Sprint Goal
> Trong sprint này chúng ta sẽ dựng **khung game dọc 9:16 chạy được**: đội placeholder tự đi, tự đánh quái, rơi Vàng, số bay lên trên nền parallax, **và biết chắc Spine 2D có chạy được trên Godot 4.7 hay không**, để PO thấy vòng lặp idle sống được và quyết hướng animation, đo bằng bản chạy được trên thiết bị/emulator dọc và kết luận Go/No-Go của spike Spine.

Vì sao goal này: (1) Core loop là nền cho mọi thứ khác; (2) rủi ro lớn nhất (Spine, R1 trong spec) cần biết sớm trước khi đầu tư art.

## 2. Forecast
### Dự báo (Forecast): 35 điểm
| PBI | Tên | Đ | Q chặn | Vì sao vào S1 |
|---|---|---|---|---|
| SPB-TEC-01 | Dự án Godot dọc 9:16 cho mobile | 3 | – | Nền cho mọi scene |
| SPB-TEC-02 | Cấu trúc thư mục + cấu hình data-driven | 3 | – | Mọi số cân bằng nằm trong config từ đầu |
| SPB-TEC-04 | Spike Spine 2D trong Godot 4.7 | 5 | **Q15** | Rủi ro cao nhất, cần Go/No-Go sớm |
| SPB-CORE-01 | Đội tự hành quân ngang | 5 | – | Loop cốt lõi |
| SPB-CORE-02 | Chiến đấu tự động theo vai trò | 8 | – | Loop cốt lõi, PBI lớn nhất |
| SPB-CORE-03 | Rơi Vàng và Công đức | 3 | Q1 (nhẹ) | Làm Vàng trước; Công đức để cờ cấu hình |
| SPB-CORE-04 | Chữ bay và số rút gọn (Object Pool) | 3 | – | Cảm giác "số nhảy lớn" (P2) |
| SPB-MAP-01 | Bản đồ cuộn ngang 3 lớp parallax | 5 | – | AC của CORE-01 cần nền cuộn |
| | **Tổng** | **35** | | |

### Mở rộng (Stretch), chỉ lấy nếu còn dư: 5 điểm
| PBI | Đ | Ghi chú |
|---|---|---|
| SPB-UI-01 Bố cục màn chính dọc | 5 | Không nằm trong forecast vì HUD tối thiểu tự dựng được cho demo |

### Thứ tự cắt khi quá tải (cắt từ dưới lên, giữ Goal)
1. Stretch UI-01 → 2. CORE-04 (chữ bay) giữ bản rút gọn không pool → 3. CORE-03 chỉ rơi Vàng, bỏ cờ Công đức.
**Không cắt:** TEC-01/02, TEC-04, CORE-01, CORE-02, MAP-01, vì thiếu là mất Goal.

### Khác với "S1" gợi ý trong backlog tổng, và lý do
| Thay đổi | Lý do |
|---|---|
| **Thêm** TEC-04 (Spine spike) | Bản gợi ý cũ bỏ sót dù spec ghi là rủi ro cao nhất |
| **Bỏ** TEC-03 (backend spike) → S2 | Q3 chưa trả lời; OFF chỉ làm từ S3 nên chưa cần ngay |
| **Hạ** UI-01 xuống stretch | Giảm tải từ 40 xuống 35 cho sprint chưa có velocity |
| CORE-05..07 vẫn ở S2 | Không cần cho Goal |

## 3. Các câu hỏi cần PO chốt **trước** Sprint Planning
| Q | Cần gì | Nếu chưa có |
|---|---|---|
| **Q15** | Có giấy phép Spine và chấp nhận runtime `spine-godot`? | TEC-04 chỉ làm được phần kiểm tra khả năng chạy bằng bản dùng thử/mẫu; kết luận có điều kiện |
| Q1 | Vàng vs Công đức | Dùng giả định: Vàng = nâng chỉ số; Công đức chỉ là cờ cấu hình, chưa dùng |
| Q11 | Bạch Long Mã đứng đội hay thú cưỡi | Dùng giả định: một thành viên đội (placeholder) |
| Q10 | Đủ 5 nhân vật ngay từ đầu? | Dùng giả định: đủ 5 |
Không còn câu hỏi nào chặn cứng ngoài Q15 (và Q15 chỉ giới hạn một PBI).

## 4. Tách task (gợi ý, Developers sẽ sửa)
### SPB-TEC-01 · Dự án dọc 9:16 (3đ)
- [ ] Đặt kích thước viewport 9:16 (đề xuất 720×1280), orientation portrait, stretch mode phù hợp
- [ ] Cấu hình xuất Android/iOS cơ bản (hoặc chỉ kiểm tra bằng emulator nếu chưa có thiết bị)
- [ ] Kiểm tra trên 3 tỉ lệ: 9:16, 19.5:9, 4:3 → UI không cắt phần quan trọng
- [ ] Ghi vào README cách chạy dự án

### SPB-TEC-02 · Cấu trúc + config (3đ)
- [ ] Tạo cây thư mục: `core/ characters/ enemies/ map/ ui/ audio/ data/ tools/`
- [ ] `data/game_config.json` (rơi vàng, giá nâng cấp, hệ số)
- [ ] Bộ nạp config có kiểm tra lỗi, rơi về mặc định khi file hỏng
- [ ] Autoload `Config` để mọi hệ thống đọc

### SPB-TEC-04 · Spike Spine (5đ)
- [ ] Tìm bản `spine-godot` tương thích Godot 4.7 (hoặc xác nhận chưa có)
- [ ] Nạp 1 skeleton mẫu, chạy animation, đổi skin/slot biểu cảm
- [ ] Đo FPS với 20 skeleton cùng lúc trên máy tầm trung/emulator, ghi số liệu
- [ ] **Đầu ra:** `docs/spine-spike.md` kết luận Go/No-Go + phương án dự phòng nếu No-Go
- *Timebox:* tối đa 2 ngày. Hết giờ chưa ra kết luận thì dừng và báo.

### SPB-CORE-01 · Hành quân (5đ)
- [ ] Scene đội hình (5 placeholder), trạng thái `Marching` / `Fighting`
- [ ] Di chuyển ngang liên tục, phát tín hiệu cuộn cho MAP
- [ ] Gặp quái thì dừng, hết quái thì đi tiếp

### SPB-CORE-02 · Chiến đấu tự động (8đ)
- [ ] Mô hình dữ liệu chỉ số tạm (HP, ATK, DEF) đọc từ config
- [ ] Hành vi theo vai trò: Tank hút đòn, DPS gây sát thương, Support hồi, Buff tăng chỉ số, Speed gây choáng (bản đơn giản)
- [ ] Quy tắc gục/hồi sinh nhẹ (không phạt nặng, hợp P1)
- [ ] Quái placeholder (1 loại) để chạy loop
- [ ] Vòng chiến đấu chạy 10 phút không lỗi

### SPB-CORE-03 · Rơi Vàng (3đ)
- [ ] Quái chết sinh vàng rơi và cộng vào ví
- [ ] Lượng rơi đọc từ `game_config`
- [ ] Cờ cấu hình Công đức (chưa dùng)

### SPB-CORE-04 · Chữ bay + số rút gọn (3đ)
- [ ] Object Pool cho label sát thương/vàng
- [ ] Hàm rút gọn số K/M/B và test giá trị biên (999, 1000, 1.000.000…)
- [ ] Kiểm tra không rò node sau 10 phút

### SPB-MAP-01 · Parallax 3 lớp (5đ)
- [ ] 3 lớp nền placeholder, tốc độ cuộn khác nhau
- [ ] Vòng lặp liền mạch, không khe hở
- [ ] Nhận tín hiệu cuộn từ CORE-01

## 5. Definition of Done (đề xuất cho dự án game này)
Một PBI chỉ "Done" khi **tất cả** đúng:
1. Toàn bộ acceptance criteria của PBI thoả, đã tự kiểm.
2. Chạy được trên Godot 4.7 không lỗi, không cảnh báo mới trong console.
3. Chạy được ở khung dọc 9:16 (emulator hoặc thiết bị).
4. Mọi con số cân bằng nằm trong `data/`, không hard-code.
5. Có Object Pool cho thứ sinh/huỷ liên tục (quái, chữ bay, tiền).
6. Không dùng màu `#000000` cho outline; tên file asset đúng quy ước.
7. Code đã review (ít nhất 1 người khác đọc).
8. Test tự động hoặc kịch bản kiểm thử được viết cho phần logic thuần (rút gọn số, công thức, config).
9. Tích hợp vào nhánh chính và **demo được** ở Sprint Review.
10. Dự án đã khởi tạo git (hiện chưa có), thay đổi được commit.
*PBI nội dung (art/âm) bổ sung: đúng chuẩn định dạng ở spec; DoD này sẽ tiến hoá dần.*

## 6. Rủi ro và trở ngại
| # | Mô tả | Ảnh hưởng | Chủ sở hữu | Hành động |
|---|---|---|---|---|
| I1 | Dự án **chưa có git** | Không có lịch sử/review/CI; DoD mục 10 vi phạm ngay | Developers | Ngày 1: `git init`, commit gốc (PO đồng ý trước) |
| I2 | Q15 chưa trả lời | TEC-04 kết luận có điều kiện | PO | Trả lời trước Planning |
| I3 | Spine có thể No-Go | Hướng animation đổi | Developers + PO | Có phương án dự phòng ngay trong spike |
| I4 | Chưa rõ capacity/velocity | Forecast có thể lệch | SM + team | Chấp nhận sprint đầu là hiệu chỉnh; đo velocity thật |
| I5 | Placeholder art không do ai chịu trách nhiệm | Sprint bị chặn chờ art | PO | Cho phép placeholder (Q14), Artist không chặn S1 |

## 7. Khuyến nghị nghi thức
- **Sprint Planning (≤4h cho sprint 2 tuần):** 30' PO trình Goal & trả lời câu hỏi → 60' Developers ước lại điểm & chọn PBI → 90' tách task, kiểm capacity → 20' chốt Goal. Kết thúc khi có Goal + Sprint Backlog.
- **Daily Scrum:** 15', walk the board từ phải sang trái, hỏi "hôm nay có đạt Sprint Goal không?".
- **Giữa sprint (ngày 5):** kiểm tra kết luận Spine; nếu No-Go thì PO quyết hướng thay thế, **không** tự thêm PBI mới vào sprint.
- **Sprint Review:** demo bản chạy trên thiết bị, kết luận Spine, thu phản hồi cảm giác chiến đấu.
- **Retro:** hiệu chỉnh velocity thật, xem quy trình art/placeholder có ổn không.

## 8. Chỉ số theo dõi sprint này
- Điểm Done / Forecast (35) và Sprint Goal có đạt không (có/không).
- Burn-up theo ngày.
- Số bug S1/S2 mở khi kết thúc sprint (QA chạy ở bước kế).
- FPS đo được ở TEC-04 và CORE-02 (ghi số thật, không đoán).
