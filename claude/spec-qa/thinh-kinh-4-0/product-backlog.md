# Product Backlog – Thỉnh Kinh 4.0 (MVP)

- **Product Goal (đề xuất):** Trong MVP, người chơi mới mở game là thấy đội Tây Du chạy–đánh–rơi vàng tự động, nâng cấp được trong 3 phút đầu, nhận thưởng khi offline và sang nhà bạn bắt tiểu yêu, mượt 60 FPS trên máy tầm trung.
- **Nguồn:** [spec.md](spec.md) · **Hiện trạng code:** trống (chỉ `project.godot`) → mọi PBI đang ở trạng thái **Chưa làm**.
- **Ưu tiên:** MoSCoW (M/S/C/W) · **Điểm:** Fibonacci (tương đối, để team điều chỉnh khi Planning) · **DoR gợi ý:** AC rõ, không còn câu hỏi mở chặn.
- **Dấu ⚠:** PBI có câu hỏi mở (Q#) ảnh hưởng AC – cần PO chốt trước khi làm.

## 0. Tổng quan Feature → Module

| Feature | Module | Số PBI | Điểm | Ưu tiên chủ đạo |
|---|---|---|---|---|
| F10 Nền tảng & pipeline | TEC | 5 | 21 | M (làm đầu tiên) |
| F1 Core Idle Loop | CORE | 7 | 34 | M |
| F3 Nhân vật | CHR | 6 | 32 | M |
| F4 Kẻ địch | ENM | 4 | 18 | M |
| F5 Môi trường | MAP | 3 | 11 | M/S |
| F6 Giao diện | UI | 6 | 24 | M |
| F2 Offline | OFF | 4 | 18 | M |
| F7 Âm thanh | AUD | 6 | 19 | M/S |
| F9 Onboarding | ONB | 2 | 8 | M |
| F8 Cộng đồng | SOC | 5 | 31 | S |
| **Tổng** | 10 | **48** | **216** | |

## 1. Bản đồ phụ thuộc module (file chính dự kiến)
| Module | Phụ thuộc | File/thư mục chính dự kiến (Godot) |
|---|---|---|
| TEC | – | `project.godot`, `res://core/`, `res://data/game_config.json`, `res://tools/` |
| CORE | TEC | `res://core/battle/`, `res://core/economy/`, `res://core/save/` |
| CHR | TEC, CORE | `res://characters/`, `res://data/characters.json` |
| ENM | CORE | `res://enemies/`, `res://data/enemies.json` |
| MAP | TEC | `res://map/` (parallax scene) |
| UI | TEC, CORE, CHR | `res://ui/` |
| OFF | TEC (backend), CORE | `res://core/offline/`, `res://backend/` |
| AUD | TEC | `res://audio/`, `res://core/audio_manager.gd` |
| ONB | CORE, UI, CHR | `res://onboarding/` |
| SOC | TEC (backend), ENM, CORE | `res://social/`, `res://backend/` |

## 2. Thứ tự làm đề xuất (Sprint gợi ý, 2 tuần/sprint)
| Sprint | Mục tiêu gợi ý | PBI chính |
|---|---|---|
| S1 | "Khung chạy được": dự án dọc, loop chiến đấu thô với placeholder, spike Spine (chi tiết: [sprint-backlog-s1.md](sprint-backlog-s1.md); forecast 35đ, stretch UI-01) | TEC-01, 02, 04(spike Spine); CORE-01..04; MAP-01; (stretch UI-01) |
| S2 | Nâng cấp, lưu, nhân vật & kẻ địch thật, spike backend | TEC-03(spike backend); CORE-05..07; CHR-01..03; ENM-01, 03; UI-01 (nếu chưa làm), 02, 04, 06; AUD-01 |
| S3 | Boss, offline, onboarding | ENM-02, 04; OFF-01..04; ONB-01..02; CHR-04..06; AUD-02, 03 |
| S4 | Cộng đồng + hoàn thiện nội dung | SOC-01..05; UI-03, 05; AUD-04..06; MAP-02, 03; TEC-05 |

---

## F10 – Nền tảng & pipeline (TEC)

### SPB-TEC-01 · Thiết lập dự án Godot dọc 9:16 cho mobile · M · 3đ
Là Developer, tôi muốn project cấu hình đúng màn dọc 9:16, để mọi scene dựng đúng khung từ đầu.
- **Given** mở project **When** chạy **Then** cửa sổ/khung chạy ở 9:16 (vd. 1080×1920 hoặc 720×1280), orientation = portrait, stretch phù hợp mobile.
- **Given** thiết bị tỉ lệ khác (19.5:9, 4:3) **When** chạy **Then** UI không bị cắt mất phần quan trọng.
- Phụ thuộc: – · *Ghi chú:* hiện `project.godot` chưa đặt kích thước/orientation.

### SPB-TEC-02 · Cấu trúc thư mục + cấu hình cân bằng data-driven · M · 3đ
Là Developer, tôi muốn thư mục chuẩn và file cấu hình số liệu, để GD chỉnh cân bằng không cần sửa code.
- **Given** đổi giá trị trong `game_config.json` **When** chạy lại **Then** chỉ số/giá nâng cấp/tỉ lệ rơi thay đổi theo, không cần build lại script.
- **Given** file cấu hình sai định dạng **When** khởi động **Then** báo lỗi rõ và dùng giá trị mặc định, không crash.

### SPB-TEC-03 · Spike backend tối thiểu (thời gian máy chủ, định danh) · M · 5đ ⚠Q3
Là Developer, tôi muốn xác nhận dịch vụ backend, để các tính năng OFF/SOC có nền tảng.
- **Given** thiết bị có mạng **When** gọi API thời gian **Then** nhận timestamp máy chủ (UTC) với sai số ≤2 giây so với chuẩn.
- **Given** lần đầu mở game **When** khởi tạo **Then** có ID người chơi ổn định qua các lần mở.
- **Đầu ra:** tài liệu quyết định (dịch vụ, chi phí, lược đồ dữ liệu) + demo gọi thành công.

### SPB-TEC-04 · Spike hiển thị Spine 2D trong Godot 4.7 · M · 5đ ⚠Q15
Là Developer, tôi muốn kiểm chứng chạy được Spine 2D, để quyết định kỹ thuật animation.
- **Given** 1 skeleton Spine mẫu **When** nạp vào scene Godot 4.7 (Mobile renderer) **Then** chạy được animation, đổi được skin/slot biểu cảm.
- **Given** 20 skeleton cùng lúc **When** chạy trên máy tầm trung **Then** đo và ghi FPS; nếu <60 FPS nêu phương án dự phòng.
- **Đầu ra:** kết luận Go/No-Go; nếu No-Go → PBI thay thế (AnimationPlayer/cut-out).

### SPB-TEC-05 · Công cụ kiểm tra quy ước tên file asset · S · 5đ
Là Artist/Dev, tôi muốn script tự báo file sai quy ước `[Loại]_[Tên]_[TrạngThái]_[Phiên bản]`, để pipeline gọn.
- **Given** thư mục asset **When** chạy tool **Then** liệt kê file sai quy ước (vd. `ngokhong_idle.psd`) kèm gợi ý tên đúng.
- **Given** tất cả đúng **When** chạy **Then** trả kết quả pass, exit code 0.

---

## F1 – Core Idle Loop (CORE)

### SPB-CORE-01 · Đội hình tự hành quân ngang · M · 5đ
Là người chơi, tôi muốn đội tự đi, để không cần thao tác.
- **Given** vào màn chơi **When** không có quái **Then** đội di chuyển liên tục sang phải, nền cuộn theo.
- **Given** gặp quái **When** tới tầm **Then** đội dừng/chuyển trạng thái chiến đấu.
- **Given** đang combat **When** hết quái **Then** đội tự tiếp tục đi.

### SPB-CORE-02 · Chiến đấu tự động theo vai trò · M · 8đ
Là người chơi, tôi muốn đội tự đánh, để treo máy vẫn tiến bộ.
- **Given** đội gặp quái **When** combat **Then** mỗi nhân vật tự đánh theo vai trò (Tank hút đòn, DPS gây sát thương, Support hồi, Buff tăng chỉ số, Speed gây choáng).
- **Given** HP nhân vật về 0 **When** còn đồng đội **Then** nhân vật gục, trận tiếp tục.
- **Given** cả đội gục **When** xảy ra **Then** đội hồi sinh nhẹ nhàng (không phạt nặng, hợp trụ cột P1) và quay lại đánh.

### SPB-CORE-03 · Rơi Vàng và Công đức · M · 3đ ⚠Q1
Là người chơi, tôi muốn quái chết rơi tiền, để thấy tiến triển.
- **Given** quái chết **When** hạ gục **Then** rơi Vàng (và Công đức theo cấu hình) và tự cộng vào ví.
- **Given** giá trị rơi cấu hình trong `game_config` **When** đổi **Then** lượng rơi đổi theo.

### SPB-CORE-04 · Chữ bay & số lớn rút gọn · M · 3đ
Là người chơi, tôi muốn thấy số nhảy lớn, để thấy "đã tay".
- **Given** nhân vật gây sát thương **When** đánh trúng **Then** hiện chữ số bay lên và biến mất, dùng Object Pool.
- **Given** giá trị ≥1.000 **When** hiển thị **Then** rút gọn (K, M, B…) đúng, không tràn khung.

### SPB-CORE-05 · Nâng cấp chỉ số nhân vật bằng Công đức · M · 8đ (sửa 2026-12-17, trước 5đ/Vàng)
Là người chơi, tôi muốn dùng Công đức nâng cấp hero, để mạnh dần. Chi tiết: [task-brief-nang-cap-hero-cong-duc.md](task-brief-nang-cap-hero-cong-duc.md); số liệu: [bang-can-bang-hero-enemy-v0.1.md](bang-can-bang-hero-enemy-v0.1.md).
- **Given** đủ Công đức và Lv < 50 **When** bấm nâng cấp **Then** trừ tiền, +1 cấp (tăng HP/ATK/DEF), giá lần sau tăng theo công thức.
- **Given** không đủ Công đức **When** bấm **Then** nút bị vô hiệu/hiển thị phản hồi rõ, không trừ tiền.
- **Given** nâng cấp xong **When** quay lại combat **Then** chỉ số mới được áp dụng ngay.
- **Given** chế độ x10/MAX **When** không đủ cho cả cụm **Then** nâng tối đa số cấp mua được.

### SPB-CORE-06 · Tiến trình màn và gặp Boss · M · 5đ ⚠Q7
Là người chơi, tôi muốn có đích tiến tới, để có động lực.
- **Given** hạ đủ số quái theo màn **When** đạt ngưỡng **Then** Boss xuất hiện.
- **Given** thắng Boss **When** kết thúc **Then** mở màn kế/lặp màn với độ khó tăng.
- **Given** thua Boss **When** cả đội gục **Then** quay lại màn thường, có thể thử lại.

### SPB-CORE-07 · Lưu / tải tiến trình cục bộ · M · 5đ
Là người chơi, tôi muốn thoát game không mất tiến trình.
- **Given** đang chơi **When** thoát/đưa app xuống nền **Then** lưu tiền, chỉ số, màn hiện tại.
- **Given** mở lại **When** tải **Then** khôi phục đúng; file lưu hỏng → dùng bản dự phòng gần nhất, không crash.

---

## F3 – Nhân vật (CHR)

### SPB-CHR-01 · Mô hình dữ liệu nhân vật và vai trò · M · 3đ
Là Developer, tôi muốn nhân vật định nghĩa bằng dữ liệu, để thêm/chỉnh dễ.
- **Given** `characters.json` **When** nạp **Then** có đủ 5 nhân vật với vai trò, chỉ số gốc, hệ số tăng.
- **Given** thiếu trường bắt buộc **When** nạp **Then** báo lỗi cụ thể theo nhân vật.

### SPB-CHR-02 · 5 nhân vật chơi được (placeholder trước) · M · 8đ ⚠Q10, Q11
Là người chơi, tôi muốn đội đủ 5 nhân vật, để có đội hình Tây Du.
- **Given** vào game **When** đội hình hiển thị **Then** thấy Đường Tăng, Ngộ Không, Bát Giới, Sa Tăng, Bạch Long Mã đúng vai trò.
- **Given** nhân vật chưa có art thật **When** chạy **Then** dùng placeholder có nhãn tên, không vỡ layout.

### SPB-CHR-03 · Kỹ năng đặc trưng của từng nhân vật · M · 8đ
Là người chơi, tôi muốn mỗi nhân vật có chiêu riêng, để cảm giác khác biệt.
- **Given** combat **When** kỹ năng hồi xong **Then** nhân vật tự xuất chiêu: Đường Tăng "lý lẽ đa cấp" làm quái giảm sức; Ngộ Không phân thân đánh thêm; Bát Giới hút đòn tăng giáp (cộng dồn có trần); Sa Tăng hồi máu cả đội; Bạch Long Mã bốc đầu gây choáng.
- **Given** kỹ năng kích hoạt **When** xảy ra **Then** có chữ tượng thanh + SFX riêng.
- Mô tả kỹ năng hiển thị theo giọng dí dỏm công sở (NFR-06).

### SPB-CHR-04 · Bộ 6 biểu cảm rời · S · 5đ ⚠Q6
Là Artist/Animator, tôi muốn biểu cảm tách lớp, để diễn hài linh hoạt.
- **Given** nhân vật **When** đổi trạng thái (đánh, trúng đòn, thắng, nghỉ…) **Then** biểu cảm tương ứng hiện (mắt/miệng/mày thay độc lập).
- **Given** đủ 5 nhân vật **When** kiểm tra **Then** mỗi nhân vật có đủ 6 biểu cảm.

### SPB-CHR-05 · Chạm nhân vật → biểu cảm + thoại · S · 3đ
Là người chơi, tôi muốn chạm vào nhân vật để nghe câu thoại.
- **Given** chạm nhân vật **When** chạm **Then** đổi biểu cảm và phát 1 câu thoại ngẫu nhiên, không lặp liên tiếp cùng câu.
- **Given** chạm liên tục **When** spam **Then** có thời gian chờ, không chồng âm thanh vỡ.

### SPB-CHR-06 · Art nhân vật đạt quy chuẩn (Spine) · M · 5đ ⚠Q15
Là Artist, tôi muốn art đạt chuẩn, để đưa vào game.
- **Given** mỗi nhân vật **When** nghiệm thu **Then** có 1 yếu tố Cổ trang + 1 Hiện đại + 1 phụ kiện Hài hước, outline nâu/tím than 3–4px, không `#000000`, tỉ lệ đầu:thân 1:1.5 hoặc 1:2.
- **Given** file `.PSD` **When** kiểm tra **Then** tách lớp mắt/miệng/mày, đúng quy ước tên.
- *Ghi chú:* điểm chỉ tính phần tích hợp vào game; công vẽ do Artist ước riêng.

---

## F4 – Kẻ địch (ENM)

### SPB-ENM-01 · 3 loại tiểu yêu công sở · M · 5đ ⚠Q4
Là người chơi, tôi muốn quái đa dạng, để không nhàm.
- **Given** màn chơi **When** quái xuất hiện **Then** có 3 loại, mỗi loại khác chỉ số/hành vi và khác ngoại hình.
- **Given** từng loại **When** bị hạ **Then** rơi thưởng đúng theo cấu hình riêng.

### SPB-ENM-02 · Boss Bạch Cốt Tinh · M · 8đ ⚠Q5
Là người chơi, tôi muốn trận boss đáng nhớ.
- **Given** vào trận boss **When** bắt đầu **Then** hiện thanh máu boss, nhạc chuyển Trap (AUD-02).
- **Given** boss mất ngưỡng HP **When** qua pha **Then** đổi hành vi theo thiết kế (mặc định 2 pha).
- **Given** boss chết **When** hạ **Then** rơi thưởng riêng, chữ tượng thanh/hiệu ứng ăn mừng.

### SPB-ENM-03 · Spawn quái dùng Object Pool · M · 3đ
- **Given** quái liên tục sinh và chết **When** chạy 10 phút **Then** số node không tăng vô hạn (tái dùng instance), không rò bộ nhớ.

### SPB-ENM-04 · Dữ liệu quái data-driven · S · 2đ
- **Given** `enemies.json` **When** chỉnh HP/sát thương/rơi **Then** áp dụng không cần sửa code.

---

## F5 – Môi trường (MAP)

### SPB-MAP-01 · Bản đồ cuộn ngang 3 lớp parallax · M · 5đ
- **Given** đội di chuyển **When** nền cuộn **Then** 3 lớp (xa/giữa/gần) cuộn với tốc độ khác nhau, không khe hở.
- **Given** chạy lâu **When** cuộn liên tục **Then** vòng lặp liền mạch, không giật.

### SPB-MAP-02 · Phong cách màu môi trường pastel · S · 3đ
- **Given** asset nền **When** nghiệm thu **Then** giảm bão hoà 20–30%, không viền nét, nhân vật vẫn nổi bật (kiểm bằng ảnh chụp).

### SPB-MAP-03 · Chủ đề bản đồ MVP và chi tiết hài · C · 3đ
- **Given** bản đồ **When** chạy **Then** có ≥3 chi tiết nền mang yếu tố công sở/hiện đại hài hước (biển quảng cáo, cổng "Tây Thiên Express"…).

---

## F6 – Giao diện (UI)

### SPB-UI-01 · Bố cục màn chính dọc · M · 5đ
- **Given** màn chính **When** hiển thị **Then** có khu chiến đấu, HUD Vàng/Công đức, đội hình, nút mở nâng cấp; thao tác chính trong tầm ngón cái.
- **Given** màn có tai thỏ/safe area **When** chạy **Then** HUD không bị che.

### SPB-UI-02 · Thanh máu dạng pin điện thoại · M · 2đ
- **Given** nhân vật/boss **When** mất máu **Then** thanh dạng pin giảm đúng %, đổi màu theo mức (xanh→vàng→đỏ).

### SPB-UI-03 · Thông báo dạng Push Notification · S · 5đ
- **Given** sự kiện (nhận thưởng, bị bắt tiểu yêu…) **When** xảy ra **Then** banner kiểu push trượt xuống, tự ẩn sau vài giây, xếp hàng khi nhiều.
- Nội dung theo giọng hài công sở.

### SPB-UI-04 · Nút bo tròn nảy khi bấm · M · 2đ
- **Given** nút tương tác **When** bấm **Then** hiệu ứng nảy ngắn (<300ms) + SFX.

### SPB-UI-05 · Chữ tượng thanh truyện tranh · S · 5đ
- **Given** đòn mạnh/sự kiện **When** xảy ra **Then** hiện "BỐP!"/"KHẨU NGHIỆP +999" cỡ lớn, có animation, dùng Object Pool, không che quá nhiều khu chiến đấu.

### SPB-UI-06 · Bảng nâng cấp nhân vật · M · 5đ
- **Given** mở bảng **When** hiển thị **Then** liệt kê 5 nhân vật, chỉ số hiện tại, giá nâng cấp (tính bằng Công đức, icon sen); nâng được ngay trong bảng (nối CORE-05).
- **Given** bảng mở **When** đóng **Then** quay lại combat không bị gián đoạn.

---

## F2 – Offline (OFF)

### SPB-OFF-01 · Ghi và lấy mốc thời gian máy chủ · M · 5đ ⚠Q3
- **Given** thoát game **When** lưu **Then** ghi timestamp máy chủ lần cuối hoạt động.
- **Given** mở lại có mạng **When** khởi động **Then** lấy timestamp máy chủ hiện tại và tính thời gian offline = hiệu.

### SPB-OFF-02 · Tính thưởng offline có trần · M · 5đ ⚠Q8
- **Given** offline T giờ **When** tính **Then** thưởng = công thức theo sức mạnh × min(T, trần); công thức/ trần đọc từ `game_config`.
- **Given** T = 0 hoặc rất ngắn **When** mở lại **Then** không hiện popup thưởng.

### SPB-OFF-03 · Popup "Livestream tụng kinh" · S · 3đ
- **Given** có thưởng offline **When** mở game **Then** popup hài hiển thị thời gian offline, Vàng/Công đức nhận, nút nhận (có thể nhân đôi sau này).
- **Given** bấm nhận **When** xác nhận **Then** cộng vào ví đúng 1 lần (bấm liên tiếp không cộng đôi).

### SPB-OFF-04 · Chống chỉnh giờ thiết bị · M · 5đ
- **Given** người chơi đổi giờ máy tiến lên **When** mở game **Then** thưởng vẫn tính theo giờ máy chủ, không tăng.
- **Given** không có mạng **When** mở game **Then** không cấp thưởng offline (hoặc theo chính sách Q8), có thông báo rõ.

---

## F7 – Âm thanh (AUD)

### SPB-AUD-01 · Trình quản lý âm thanh + BGM Lo-fi hành quân · M · 5đ
- **Given** vào game **When** hành quân **Then** phát BGM Lo-fi (85–95 BPM) lặp liền mạch.
- **Given** chạy lâu **When** loop **Then** không khựng ở điểm lặp.

### SPB-AUD-02 · BGM Trap khi đấu Boss + chuyển cảnh mượt · M · 3đ
- **Given** vào trận boss **When** bắt đầu **Then** crossfade sang Trap (130–140 BPM); boss xong crossfade về Lo-fi.

### SPB-AUD-03 · Tự giảm BGM khi mở menu · S · 2đ
- **Given** mở menu/bảng **When** hiển thị **Then** BGM giảm âm lượng mượt; đóng menu → trả về mức cũ.

### SPB-AUD-04 · 15 SFX cốt lõi · S · 3đ
- **Given** gói SFX **When** nghiệm thu **Then** đủ 15 hiệu ứng, phủ: đòn đánh hài (nồi nhôm, mõ x2), UI kiếm tiền (ting ting, bấm chuột), nhận thưởng, nâng cấp…; mỗi SFX gắn đúng sự kiện.

### SPB-AUD-05 · 15 câu thoại VO mẫu · C · 3đ
- **Given** 15 câu **When** nghiệm thu **Then** mỗi câu 2–4s, mỗi nhân vật 3 câu, phát đúng khi xuất chiêu/chạm.

### SPB-AUD-06 · Chuẩn file âm thanh & loop point · S · 3đ
- **Given** file gốc **When** kiểm tra **Then** WAV 44.1kHz 16-bit; bản tích hợp OGG; BGM có loop point cấu hình.

---

## F9 – Onboarding (ONB)

### SPB-ONB-01 · Đạt "mốc sức mạnh đầu tiên" ≤3 phút · M · 5đ ⚠Q9
- **Given** người chơi mới **When** mở game lần đầu **Then** trong ≤3 phút (đo bằng người thật/kịch bản) đạt mốc đã định ở Q9.
- **Given** tốc độ kiếm tiền đầu game **When** đo **Then** đủ Vàng nâng cấp lần đầu không cần chờ/nạp.

### SPB-ONB-02 · Hướng dẫn hài, ngắn gọn · S · 3đ
- **Given** lần đầu **When** vào game **Then** có ≤3 gợi ý (chỉ vào nút nâng cấp…) giọng hài; có thể bỏ qua; không hiện lại sau khi hoàn thành.

---

## F8 – Cộng đồng (SOC)

### SPB-SOC-01 · Chỉ số Khẩu Nghiệp + BXH · S · 8đ ⚠Q2
- **Given** người chơi hoạt động **When** đạt điều kiện **Then** Khẩu Nghiệp tăng theo công thức đã định.
- **Given** mở BXH **When** hiển thị **Then** thấy top N + thứ hạng mình, cập nhật định kỳ; chế độ bạn bè và toàn bộ.

### SPB-SOC-02 · Kết bạn · S · 5đ ⚠Q12
- **Given** nhập mã bạn hợp lệ **When** gửi lời mời **Then** bạn nhận được và chấp nhận → vào danh sách bạn.
- **Given** mã sai/trùng/chính mình **When** gửi **Then** báo lỗi rõ.

### SPB-SOC-03 · Sang nhà bạn bè · S · 5đ
- **Given** chọn một người bạn **When** vào **Then** xem khu của bạn và các tiểu yêu đang có.
- **Given** mất mạng/bạn xoá **When** vào **Then** báo lỗi thân thiện, quay lại được.

### SPB-SOC-04 · Bắt tiểu yêu của bạn → culi · S · 8đ
- **Given** ở nhà bạn **When** bắt thành công **Then** tiểu yêu thành culi của mình, tạo thu nhập thụ động; bạn nhận thông báo kiểu push hài.
- **Given** bắt **When** thất bại **Then** có phản hồi hài, không phạt nặng.

### SPB-SOC-05 · Giới hạn chống lạm dụng · C · 5đ
- **Given** một người chơi **When** bắt liên tục **Then** bị giới hạn lượt/ngày; một bạn không bị bắt hết, luôn còn tối thiểu theo cấu hình.

---

## 3. Việc PO cần xác nhận trước khi sang bước tiếp (test case)
1. **Duyệt cách chia Feature/Module** và **ưu tiên MoSCoW** ở trên.
2. **Trả lời Q1–Q15** ([spec.md](spec.md) mục 9) – tối thiểu **Q1, Q3, Q9, Q15** vì chặn PBI M.
3. Xác nhận **sprint gợi ý** có phù hợp năng lực đội không (điểm đang là ước lượng tương đối, chưa qua Planning Poker).

## 4. Chưa làm (cố ý dừng theo yêu cầu)
- **Test case (A3) và chạy test (A4):** chưa lập. Code game hiện trống nên không có gì để chạy; sẽ lập sau khi PO duyệt backlog và khi có code.
