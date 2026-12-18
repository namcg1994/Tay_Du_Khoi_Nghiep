# Feature Design Doc · Offline "Livestream Tụng Kinh" + KPI Ngày + Điểm Danh · v0.1 (bản nháp, chờ PO duyệt)

- **Phủ backlog:** SPB-OFF-01..04 (F2) và phần "nhiệm vụ ngày/đăng nhập" chưa có trong backlog (đề xuất thêm: **DLY-01..03**).
- **Đi kèm:** [bang-can-bang-hero-enemy-v0.1.md](bang-can-bang-hero-enemy-v0.1.md) (mục 7, R-A), [spec.md](spec.md) (FR-OFF-01..04, NFR-03).
- **Nguồn:** audit giữ chân 2026-12-18. Nhận định "chưa có lý do quay lại ngày mai" đã kiểm trong code: `saved_unix` chỉ được ghi ([game_state.gd:119](../../../core/economy/game_state.gd)), không nơi nào đọc; 6 nút phụ đều là khung rỗng.
- **Ký hiệu:** `[Giả định]` = tôi tự đặt, cần PO/GD xác nhận. `[Đo]` = số phải đo trong Godot (bảng cân bằng v0.1 mới là mô hình giấy).

---

## 1. Mục tiêu

| # | Mục tiêu | Đo bằng |
|---|---|---|
| G1 | Người chơi có lý do mở game lại trong 24h | D1 retention, % phiên bắt đầu bằng popup offline |
| G2 | Thoát game không bị cảm giác "thiệt" (trụ cột P2) | % người chơi nhận thưởng offline ≥1 lần trong 3 ngày đầu |
| G3 | Mỗi phiên có mục tiêu ngắn, không thành việc nhà | Tỷ lệ hoàn thành KPI ngày, thời gian hoàn thành |
| G4 | Thưởng thụ động **không** phá đường cong nâng cấp | Tỷ trọng Công đức thụ động ≤ 55% tổng thu của người chơi 1 giờ/ngày `[Đo]` |

## 2. Vấn đề

1. Idle game mà tắt máy thì tiến trình đứng; trụ cột P2 chưa đạt.
2. Vòng lặp hiện tại (giết quái → Công đức → nâng cấp → qua màn) đóng kín trong 1 phiên, không có thứ gì kéo người chơi qua ngày hôm sau.
3. Nút Livestream và KPI đang hiển thị chấm đỏ **giả** (`side_menu.build({"livestream":1,"mail":3})`, [main_screen.gd:185](../../../assets/ui/main/main_screen.gd)), bấm vào chỉ ra toast "thực tập sinh đang code".

## 3. Trụ cột thiết kế (ràng buộc cho mọi quyết định bên dưới)

- **Không phạt, không FOMO.** Bỏ lỡ một ngày không mất gì đã có (khớp P1 và tinh thần "thua không phạt"). Chuỗi điểm danh **không reset**.
- **Thưởng là "đẩy nhẹ", không phải "vượt chương".** Offline chỉ cho Công đức, không tự qua màn, không tự thắng Boss.
- **Quay lại phải có việc để làm ngay.** Nhận thưởng → thẻ hero sáng lên "nâng được rồi" → nâng cấp → đánh tiếp. Đây là nghi thức quay lại.
- **Số liệu nằm trong `game_config.json`** để GD chỉnh không sửa code (đã có quy ước, test TC-ECO-01).

---

## 4. Tính năng A: Livestream Tụng Kinh (thưởng offline)

### 4.1 Luật

| Mục | Quy tắc | Ghi chú |
|---|---|---|
| Đơn vị thưởng | **Chỉ Công đức** | Vàng và Bánh Bao hiện chưa có chỗ tiêu, không phát (xem câu mở C1) |
| Thời gian tính | `T = clamp(now − last_active, 0, cap)` | `cap = 8h` `[Spec Q8]` |
| Ngưỡng tối thiểu | `T < 120s` → không thưởng, không popup | Tránh popup khi chuyển app nhanh `[Giả định]` |
| Tốc độ gốc | `rate` = Công đức/giây ở **màn cao nhất ≤ (stage−1) mà đội thắng**, tính bằng `CombatModel.fight_stage(levels, s)`: `merit / time` | Dùng đúng công thức đang chạy, không cần mô phỏng thêm, test headless được. Dùng stage−1 để không hưởng lợi từ màn Boss đang kẹt |
| Hiệu suất | `efficiency = 10%` | Theo khuyến nghị R-A của bảng cân bằng (25% sẽ nhảy qua 2 chương). `[Đo]` |
| Công thức | `offline_merit = rate × efficiency × T` | |
| Tiến trình | **Không** đổi `stage`, `kills`, `best_stage` | Offline chỉ nạp tiền, người chơi tự nâng cấp rồi tự đánh |
| Nhận | Cộng vào ví **đúng 1 lần** | Xem 4.3 |

**Ví dụ** (số của bảng cân bằng: màn 9 thu ~2,3 Công đức/giây): offline 8h → `2,3 × 0,10 × 28800 ≈ 6,6K` Công đức ≈ **48 phút chơi thật**. Con số này là cốt lõi: *"qua đêm = thêm khoảng 45 phút tiến bộ"*. Chỉnh `efficiency` để nhích mục tiêu này, đừng chỉnh theo cảm tính.

> Ước lượng thô: 6,6K Công đức đưa 5 hero từ Lv3 lên khoảng Lv12 (tính từ tổng giá, hệ số 5,05). Vẫn mạnh với người chơi mới ở màn 9. Nên kiểm bằng `balance_bot.gd` trước khi chốt 10%.

**Phương án B (chưa chọn): bậc thang.** 0–2h hiệu suất 100%×e, 2–8h hiệu suất 50%×e. Giờ hiệu dụng của 8h = 5h. Ưu: khuyến khích mở game 2 lần/ngày. Nhược: phức tạp, khó giải thích trong popup. Khuyên: để B làm thử nghiệm sau khi có số D1.

### 4.2 User flow

```
Mở game ─► đọc save ─► T ≥ 120s ?
             │ không ─► vào thẳng chiến đấu
             │ có
             ▼
  Tính offline_merit ─► GHI pending + đóng dấu last_active=now (một lần, trước khi hiện popup)
             ▼
  Popup "LIVESTREAM TỤNG KINH"
    "Sếp vắng mặt 7g 42p. Khán giả để lại: 1.234 lượt xem, 6.612 Công đức"
    [ NHẬN ]  (nút ×2 xem quảng cáo: ẩn, ngoài MVP – Q13)
             ▼
  Công đức bay về HUD ─► cộng ví ─► xoá pending
             ▼
  Panel hero: thẻ đủ tiền sáng + toast "Nâng cấp ngay đi sếp!"
```

- Giọng văn hài: tiêu đề popup đổi theo T (vài biến thể: <1h "Tụng kinh chớp nhoáng", 1–4h "Ca đêm tăng ca", ≥8h "Livestream xuyên đêm, đạt trần!"). Khi chạm trần, thêm dòng "Đầy rồi, đừng để phí" (gợi quay lại sớm hơn, không đe dọa).
- Nút **Livestream** (side_menu) thành **đồng hồ sống**: hiện "Đầy sau 7g 12p" (đếm từ lần nhận gần nhất) để người chơi biết khi nào đáng quay lại; chấm đỏ chỉ sáng khi đang có `pending_offline` chưa nhận. Bỏ chấm đỏ "Thư" giả.

### 4.3 Chống nhận đôi, chống mất thưởng

1. Khi tính xong, ghi **`pending_offline`** và **`last_active_unix = now`** vào save *trước khi* hiện popup. Crash giữa chừng thì lần mở sau vẫn thấy pending, không tính lại, không mất.
2. Bấm nhận: `wallet.add(pending)` rồi `pending = 0` trong cùng lượt xử lý; nút bị vô hiệu ngay (chống bấm liên tiếp, theo SPB-OFF-03).
3. Đóng popup bằng nút Back/× = coi như nhận (không bắt người chơi bấm lại).

### 4.4 Thời gian và chống chỉnh giờ (SPB-OFF-01, OFF-04)

Spec yêu cầu **timestamp máy chủ** (NFR-03). Hiện **chưa có backend** (`res://backend/` chưa có). Hai giai đoạn:

| Giai đoạn | Cách | Chặn được | Không chặn được |
|---|---|---|---|
| **v0 – prototype (đề xuất làm ngay)** | Giờ thiết bị. Kẹp: `now < last_active` → T = 0 (đổi giờ lùi không thưởng). Có trần 8h | Đổi giờ lùi, offline quá dài | **Đổi giờ tiến** (mỗi lần tiến 8h = 1 lần thưởng), sửa file save (JSON thuần, đã sửa được) |
| **v1 – trước khi ra người chơi thật** | Lấy giờ máy chủ khi khởi động (một endpoint trả `now`); lưu `last_active` theo giờ máy chủ; không mạng → T = 0 + thông báo rõ | Đổi giờ tiến | Sửa file save (cần ký/chữ ký, ngoài phạm vi) |

Chấp nhận rủi ro đổi giờ tiến ở v0 vì game chưa có tiền thật và chỉ có 1 người chơi cục bộ. **Không được bỏ qua ở v1.** Gắn cờ `offline_trust: "device"|"server"` trong save để biết bản nào đã cấp thưởng.

---

## 5. Tính năng B: KPI Ngày (nhiệm vụ ngày)

Gắn vào nút **KPI** (id `quest`, hiện rỗng).

### 5.1 Luật

- Mỗi ngày có **3 nhiệm vụ** chọn từ pool theo **hạt giống = ngày** (mọi máy cùng ngày ra cùng bộ; không cần server để sinh).
- Tiến độ đếm **từ lúc làm mới**, không đếm lùi quá khứ.
- Hoàn thành 3/3 mở **Rương KPI** (thưởng thêm).
- Làm mới lúc **04:00 giờ thiết bị** `[Giả định, câu mở C3]` (người chơi thức khuya không bị cắt giữa chừng). v1 theo giờ máy chủ.
- Nhiệm vụ **không hết hạn giữa chừng, không phạt khi bỏ**.

### 5.2 Pool nhiệm vụ (mục tiêu `[Đo]`: cả 3 xong trong 10–15 phút chơi chủ động)

| id | Mô tả (giọng hài) | Mục tiêu | Sự kiện đếm | Thưởng (phút thu nhập) |
|---|---|---|---|---|
| `kill` | "Dọn dẹp tồn đọng: hạ N tiểu yêu" | 120 | `on_enemy_killed` | 2 |
| `upgrade` | "Xin sếp duyệt: nâng cấp N lần" | 8 | `upgrade_hero` thành công (tính theo số cấp) | 4 |
| `skill` | "Họp khẩn: dùng kỹ năng N lần" | 8 | Tung skill (Coaching/Nghỉ Trưa/Phân Thân) | 4 |
| `stage` | "Hoàn thành KPI: qua N màn" | 4 | `stage_cleared` (đếm cả màn farm) | 6 |
| `crit` | "Đánh cho ra bài: N đòn chí mạng" | 40 | Hit crit | 2 |
| `loot` | "Thu hoạch: nhặt N vật phẩm rơi" | 60 | `loot_collected` | 2 |

Quy tắc chọn bộ 3: tối đa 1 nhiệm vụ thưởng 6; luôn có ít nhất 1 nhiệm vụ "thụ động được" (`kill` hoặc `skill`, nhờ AUTO) để người ít thao tác vẫn xong.

### 5.3 Thưởng theo "phút thu nhập"

`thưởng = phút × 60 × rate_ref`, với `rate_ref` giống mục 4.1. Thưởng **co giãn theo tiến độ** nên không thành vô nghĩa ở màn sau. Rương KPI (3/3): **8 phút**. Tổng ngày ≈ 20 phút `[Đo]`.

---

## 6. Tính năng C: Điểm Danh 7 Ngày

- Lịch 7 ô; mỗi ngày mở game lần đầu (sau mốc 04:00) được **nhận 1 ô**, ô kế tiếp mở.
- **Không reset khi bỏ ngày.** Đếm số lần nhận, không đếm ngày liên tiếp. Sau ô 7 quay lại ô 1 (vòng mới, thưởng nhân 1,0; sau này tăng theo chương).
- Thưởng (phút thu nhập): `3, 3, 5, 5, 6, 6, 12` (trung bình ~5,7). Ô 7 có thêm **danh hiệu hài** (cosmetic, khi có hệ danh hiệu `[Giả định]`).
- Hiển thị trong cùng popup KPI (tab 2) để không thêm nút mới.

---

## 7. Tác động kinh tế

**Nguồn mới:** offline, KPI ngày, điểm danh, đều đi qua `wallet.add()` (không đường tắt). **Sink:** không thêm; sink vẫn là nâng cấp hero.

Quy đổi theo "giờ chơi chủ động ở màn hiện tại" (1,0 = 1 giờ), người chơi 1 giờ/ngày, mở game 1 lần/ngày:

| Nguồn | Giờ-quy-đổi |
|---|---|
| Chơi chủ động | 1,00 |
| Offline 8h × 10% | 0,80 |
| KPI ngày (3 nhiệm vụ + rương ≈ 20 phút) | 0,33 |
| Điểm danh (TB 5,7 phút) | 0,10 |
| **Thụ động / tổng** | **1,23 / 2,23 ≈ 55%** |

Người chơi 3 giờ/ngày: `1,23 / 4,23 ≈ 29%`. Mức 55% cho người chơi nhẹ là **trần chấp nhận**; vượt thì giảm `efficiency` (núm chỉnh đầu tiên) rồi mới đụng thưởng KPI. Rủi ro lạm phát theo thời gian: vì thưởng đều quy đổi từ `rate_ref` nên **tự co theo đường cong**, không cần cân lại mỗi chương.

Sức mạnh: 1 ngày đủ thụ động ≈ +1,23 giờ chơi → rút ngắn mốc "Boss chương 2" (52 phút chơi) xuống còn khoảng 1 ngày đầu. Chấp nhận, vì T5 mục tiêu là 2 giờ cho chương 3 ("lý do treo máy").

## 8. Tác động KPI (giả thuyết → kiểm chứng)

| Giả thuyết | Chỉ số | Mục tiêu tham chiếu `[Giả định thể loại]` | Kiểm |
|---|---|---|---|
| Có thưởng offline thì mở lại trong 24h | D1 | ≥ 40% | So cohort có/không popup |
| KPI ngày tạo thói quen | D7, số phiên/ngày | D7 ≥ 15%, ≥ 2,5 phiên | A/B bật/tắt KPI |
| Thưởng thụ động không phá nhịp | Thời gian đến Boss chương 1 | Giữ 8–16 phút ở người chơi mới (offline chưa có ở phiên 1) | `balance_bot` + telemetry |
| Chạm trần 8h làm người chơi quay lại sớm hơn | Phân phối khoảng cách giữa 2 phiên | Đỉnh quanh 6–10h | Histogram `T` |

Sự kiện telemetry cần có: `offline_claimed{T, merit, capped}`, `kpi_task_done{id}`, `kpi_chest_opened`, `checkin_claimed{slot}`, `session_start{gap_hours}`.

## 9. Phụ thuộc và thiết kế kỹ thuật (gợi ý, theo kiến trúc hiện có)

| Phần | Vị trí | Việc |
|---|---|---|
| `OfflineModel` (thuần, headless) | `core/offline/offline_model.gd` (đúng ô trong backlog) | `compute(levels, stage, last_active, now, cfg) -> {T, merit, capped}` gọi `CombatModel.fight_stage` |
| `DailyModel` | `core/daily/daily_model.gd` | Chọn 3 nhiệm vụ theo hạt giống ngày; `on_event(id, n)`; trạng thái tiến độ/đã nhận; lịch điểm danh |
| Cấu hình | `data/game_config.json` + `DEFAULTS` trong [game_config.gd](../../../core/game_config.gd) | Khoá `offline` {cap_hours, efficiency, min_seconds}, `daily` {reset_hour, pool, chest_minutes}, `checkin` {minutes[7]}. **DEFAULTS phải khớp file** (TC-ECO-01 sẽ bắt lệch) |
| Save | [game_state.gd](../../../core/economy/game_state.gd) | Thêm khoá tuỳ chọn: `last_active_unix`, `pending_offline`, `daily{day_key, progress, claimed, chest}`, `checkin{slot, last_day_key}`, `offline_trust`. **Không cần tăng `SAVE_VERSION`**: `from_dict` dùng `d.get(key, mặc định)` nên save cũ vẫn nạp được |
| Hook sự kiện | `GameState.on_enemy_killed`, `on_stage_cleared`, `upgrade_hero`; skill cast và loot trong `main_screen.gd` | Chuyển thành signal hoặc gọi `daily.on_event` |
| UI | `side_menu.gd` (nút `livestream`, `quest`), popup mới `offline_popup.gd`, `kpi_panel.gd` | Dựng bằng code như các panel hiện có; icon `UI_Side_Livestream_v01`, `UI_Side_Quest_v01` đã có |
| Dọn số giả | `SAMPLE` trong `main_screen.gd` | Bỏ chấm đỏ giả; badge KPI = số nhiệm vụ có thể nhận |

**Lưu ý lỗi có sẵn cần sửa kèm:** [main_screen.gd:344](../../../assets/ui/main/main_screen.gd) `save_now()` bỏ qua khi `not _dirty`. Lúc tạm dừng/thoát, `last_active_unix` phải **luôn** được đóng dấu, nếu không nó cũ hơn thực tế và lần sau sẽ tính thưởng cho cả khoảng thời gian game đang mở (thưởng dư). Tách `stamp_active()` ra khỏi cờ `_dirty`.

## 10. Edge cases

| Tình huống | Xử lý |
|---|---|
| Lần mở đầu tiên, không có save | Không thưởng, đóng dấu `last_active` |
| Save hỏng, rơi về `.bak` | Dùng `last_active` của file nạp được; cả hai hỏng → coi là mới |
| Giờ máy lùi (`now < last_active`) | `T = 0`, ghi log, không phạt |
| Offline hàng tháng | Kẹp `cap` 8h; popup nói rõ "Đạt trần" |
| Thua/lùi màn trước khi thoát | `rate` lấy màn cao nhất ≤ stage−1 mà `alive`; không có màn nào thắng thì màn 1 |
| Đội yếu hơn khi nạp lại (đổi cấu hình) | Tính lại bằng cấp hiện tại, không lưu rate cũ |
| Qua mốc 04:00 khi đang mở game | KPI làm mới **ngay** (toast), tiến độ ngày cũ bị bỏ; thưởng chưa nhận của ngày cũ vẫn nhận được đến lần làm mới kế tiếp `[Giả định]` |
| Đổi múi giờ | Dùng ngày địa phương + ghi `day_key` dạng ngày; chấp nhận sai lệch tối đa 1 ngày ở v0 |
| Mở nhiều lần liên tiếp | Lần 2 có `T` rất nhỏ (< ngưỡng) nên không popup |
| Nhận pending nhưng ví vượt kiểu `float` rất lớn | `Wallet.add` đã kiểm hữu hạn; test giới hạn |
| Bấm Nhận 2 lần | Nút vô hiệu ngay lượt 1; `pending` về 0 trước khi phát signal |
| Hoàn thành nhiệm vụ nhưng chưa nhận rồi qua ngày | Xem dòng "Qua mốc 04:00" |

## 11. Rủi ro

| Rủi ro | Mức | Giảm thiểu |
|---|---|---|
| Offline làm vỡ đường cong (R-A) | Cao | `efficiency` 10%, `rate` theo stage−1, đo bằng `balance_bot` trước khi chốt; guardrail tỷ trọng thụ động ≤ 55% |
| Đổi giờ tiến ở v0 | Trung bình | Chấp nhận ở prototype; cờ `offline_trust`; bắt buộc server time ở v1 |
| KPI thành việc nhà | Trung bình | Mục tiêu 10–15 phút, có nhiệm vụ AUTO làm được, không phạt bỏ ngày |
| Thưởng thụ động khiến người chơi ít mở game chủ động | Trung bình | Thưởng ≤ 55% tổng; nâng cấp nhanh khi mở lại là nghi thức; cân nhắc phương án B (bậc thang) |
| Dùng Công đức làm thưởng duy nhất làm Vàng/Bánh Bao tiếp tục "chết" | Thấp–Trung bình | Việc riêng cần quyết (C1), không chặn tính năng này |
| Sửa file save JSON thuần | Thấp (prototype) | Ngoài phạm vi; xem xét ký save trước khi có BXH |

## 12. Phương án thay thế đã cân nhắc

| Phương án | Vì sao không chọn |
|---|---|
| Offline tiến màn thật (mô phỏng đánh) | Vỡ cân bằng, đắt, khó kiểm. Dùng giải tích 1 công thức là đủ |
| Chuỗi đăng nhập reset khi bỏ ngày | Phạt, trái P1, người chơi bỏ hẳn khi mất chuỗi |
| Thưởng cố định (vd 5000 Công đức) | Vô nghĩa sau vài màn, phải cân lại mỗi chương |
| Tặng Vàng/Bánh Bao | Chưa có sink, chỉ tăng "tiền chết" |

## 13. Phạm vi và kế hoạch

**Trong phạm vi bản này:** A (offline v0), B (KPI ngày), C (điểm danh), dọn số giả, telemetry sự kiện (log cục bộ nếu chưa có backend).
**Ngoài phạm vi:** nhân đôi bằng quảng cáo, push notification (FR-UI-03), server time (OFF-01/04 bản v1), bậc thang offline, danh hiệu, hộp thư.

| Mốc | Nội dung | Ước lượng `[Giả định]` |
|---|---|---|
| 1 | `OfflineModel` + `game_config` + save + test headless | 3đ |
| 2 | Popup Livestream + nối vào side_menu + sửa `save_now`/`stamp_active` | 3đ |
| 3 | `DailyModel` + hook sự kiện + test | 5đ |
| 4 | `kpi_panel` (KPI + Điểm danh) + badge thật | 5đ |
| 5 | Đo `balance_bot` với offline, chốt `efficiency` | 2đ |

**Test dự kiến (đặt tên theo quy ước hiện có):** `TC-OFF-01` công thức & trần; `TC-OFF-02` T dưới ngưỡng; `TC-OFF-03` giờ lùi; `TC-OFF-04` pending/nhận đúng 1 lần; `TC-OFF-05` save cũ nạp được; `TC-DLY-01` chọn bộ nhiệm vụ theo ngày ổn định; `TC-DLY-02` đếm sự kiện; `TC-DLY-03` qua mốc 04:00; `TC-DLY-04` điểm danh không reset; `TC-ECO-xx` DEFAULTS khớp JSON cho khoá mới.

## 14. Câu hỏi mở cho PO

| # | Câu hỏi | Đề xuất |
|---|---|---|
| C1 | Offline có thưởng Vàng không? Vàng và Bánh Bao có sink nào? | Chỉ Công đức; mở việc riêng cho sink của Vàng/Bánh Bao |
| C2 | `efficiency` khởi điểm 10% và `cap` 8h có chốt không? | 10% / 8h, đo xong mới khoá |
| C3 | Giờ làm mới ngày: 00:00 hay 04:00? | 04:00 |
| C4 | Chuỗi điểm danh không reset có được duyệt (trái với phổ biến của thể loại)? | Có, theo P1; xem lại sau khi có số D7 |
| C5 | Có làm bậc thang (phương án B) ngay không? | Chưa |
| C6 | v0 chấp nhận giờ thiết bị đến khi nào? Backend dự kiến mốc nào? | Trước khi có người chơi ngoài đội |
| C7 | Có thêm DLY-01..03 vào product backlog không? | Có, kèm OFF-01..04 vào Sprint 2 |
