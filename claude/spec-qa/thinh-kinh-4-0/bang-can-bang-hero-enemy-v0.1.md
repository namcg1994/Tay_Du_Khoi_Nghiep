# Bảng cân bằng Hero ↔ Enemy · v0.1 (PO duyệt 2026-12-17; chưa đo trong Godot)

- **Đi kèm:** [task-brief-nang-cap-hero-cong-duc.md](task-brief-nang-cap-hero-cong-duc.md)
- **Nguồn số liệu:** `tools/balance_sim.py` (mô hình giải tích, stdlib). CSV: `exports/balance_v01/*.csv`. Chạy lại: `python3 -I tools/balance_sim.py --csv exports/balance_v01`
- **Độ tin cậy:** đây là **mô hình giấy**, chưa chạy trong Godot. Dùng để chốt *hình dạng đường cong và nhịp*, không phải con số cuối. Mọi hằng số sẽ vào `data/game_config.json` để GD chỉnh không cần sửa code.
- **Ký hiệu:** `[Giả định]` = tôi tự đặt để có số, cần PO/GD xác nhận.

---

## 1. Mục tiêu nhịp chơi (thứ cần duyệt trước, vì mọi con số dưới đây suy ra từ đây)

| # | Mục tiêu | Giá trị đích | Vì sao | Mô phỏng đạt |
|---|---|---|---|---|
| T1 | Lần nâng cấp đầu tiên | ≤ 60s kể từ lúc vào game | Onboarding ≤3 phút (Spec) | **0:29** |
| T2 | "Mốc sức mạnh đầu tiên" `[Q9]` | ≤ 3:00: ≥5 lần nâng + đã sang màn 1-5 | Thấy số tăng + thấy tiến | **3:00 → màn 1-7, 6 lần nâng** |
| T3 | Bức tường đầu: Boss chương 1 | Tới màn 9 ~5 phút, thắng Boss ~12 phút | Có chuyện để "nâng cấp rồi quay lại" | màn 9 lúc **5:16**, thắng Boss lúc **11:53** |
| T4 | Chờ giữa 2 lần nâng | 30–40s (đầu) → ~1 phút (Lv17) → ~1,7 phút (Lv29) | Chậm dần nhưng không thành cày (P1) | 34s / 62s / 102s |
| T5 | Boss chương 2 / 3 | ~50 phút / ~2 giờ (chơi chăm) | Tạo lý do treo máy + offline (P2) | **52:42 / 1h58** |
| T6 | Thua không bị phạt | Lùi 1 màn, giữ nguyên tiền & cấp | Trụ cột P1 | đã mô hình |
| T7 | Số liệu hiển thị | Thấy "đã tay": mỗi cấp +9% (+20% tại cấp bội 10) | Trụ cột P2 | xem mục 3 |

## 2. Quy tắc tính toán `[Giả định toàn bộ]`

```
Chỉ số hero(L)   = Base × 1.09^(L-1) × 1.20^floor(L/10)        // mốc "bùm" mỗi 10 cấp
Giá nâng L→L+1   = 60 × HệSốGiáHero × 1.14^(L-1)               // đơn vị: Công đức
Sát thương thực  = ATK_công × ATK_công / (ATK_công + DEF_thủ)  // DEF = 1 nửa ATK ⇒ giảm 50%
Quái màn s       : HP = 70×1.14^(s-1) | ATK = 9×1.125^(s-1) | DEF = 0.35×ATK
Công đức/quái    = 5 × 1.12^(s-1) × hệ số loại quái
Màn 10, 20, 30…  = Boss Bạch Cốt Tinh;  mỗi màn thường = 10 quái;  1 chương = 10 màn
```

Vì sao hình dạng này: hero tăng ~11%/cấp (đã gồm mốc), giá tăng 14%/cấp ⇒ **lợi suất giảm nhẹ**, buộc người chơi chờ lâu hơn dần. Quái tăng 14% HP/màn nhưng Công đức chỉ tăng 12%/màn ⇒ thu nhập tụt dần so với độ khó ⇒ có "tường" tự nhiên tại Boss, không cần chặn cứng.

### Bộ kỹ năng bị động đã gộp vào mô hình (xấp xỉ, kỹ năng thật làm ở CHR-03)
| Hero | Hệ số | Ý nghĩa trong mô hình |
|---|---|---|
| Đường Tăng (Buff) | ATK cả đội ×1.10 | Lý lẽ đa cấp |
| Bạch Long Mã (Speed) | Sát thương quái gây ra ×0.90 | Choáng ~10% thời gian |
| Sa Tăng (Support) | Hồi 1.2% HP tối đa cả đội/giây | Trà sữa trân châu |
| Bát Giới (Tank) | Hứng 50% đòn, DEF tính theo 50/50 Tank và trung bình đội | Hút sát thương |
| Chung | Thời gian thực sự đánh = 85%; mỗi quái cách nhau ~3s đi bộ | Di chuyển, chờ |

## 3. Chỉ số 5 hero theo cấp (HP / ATK / DEF)

**Lv1 (gốc):**

| Hero | Vai trò | HP | ATK | DEF | Đòn/giây | Hệ số giá |
|---|---|---|---|---|---|---|
| Đường Tăng | Buff | 120 | 10 | 8 | 0.8 | 1.00 |
| Ngộ Không | DPS | 90 | 28 | 5 | 1.0 | 1.25 |
| Bát Giới | Tank | 220 | 9 | 14 | 0.8 | 0.90 |
| Sa Tăng | Support | 130 | 9 | 8 | 0.8 | 0.90 |
| Bạch Long Mã | Speed | 100 | 14 | 6 | 1.5 | 1.00 |

**Theo cấp:**

| Cấp | Đường Tăng | Ngộ Không | Bát Giới | Sa Tăng | Bạch Long Mã |
|---|---|---|---|---|---|
| 1 | 120/10/8 | 90/28/5 | 220/9/14 | 130/9/8 | 100/14/6 |
| 5 | 169/14/11 | 127/40/7 | 311/13/20 | 184/13/11 | 141/20/8 |
| 10 | 313/26/21 | 235/73/13 | 573/23/36 | 339/23/21 | 261/36/16 |
| 20 | 888/74/59 | 666/207/37 | 1.6K/67/104 | 963/67/59 | 740/104/44 |
| 30 | 2.5K/210/168 | 1.9K/589/105 | 4.6K/189/294 | 2.7K/189/168 | 2.1K/294/126 |
| 50 | 20.4K/1.7K/1.4K | 15.3K/4.8K/849 | 37.3K/1.5K/2.4K | 22.1K/1.5K/1.4K | 17.0K/2.4K/1.0K |

Cấp 75/100 có trong CSV nhưng **không dùng cho MVP** (xem mục 7, câu D4).

## 4. Giá nâng cấp (Công đức)

| Nâng | Đường Tăng | Ngộ Không | Bát Giới | Sa Tăng | Bạch Long Mã |
|---|---|---|---|---|---|
| 1→2 | 60 | 75 | 54 | 54 | 60 |
| 2→3 | 68 | 85 | 62 | 62 | 68 |
| 5→6 | 101 | 127 | 91 | 91 | 101 |
| 10→11 | 195 | 244 | 176 | 176 | 195 |
| 20→21 | 723 | 904 | 651 | 651 | 723 |
| 30→31 | 2.7K | 3.4K | 2.4K | 2.4K | 2.7K |
| 50→51 | 36.9K | 46.1K | 33.2K | 33.2K | 36.9K |

Ngộ Không đắt nhất (DPS giữ nhịp hạ quái) ⇒ người chơi phải **chọn** dồn vào đâu: đúng tinh thần "Dễ tiếp cận – Khó tối ưu". Hiện mô phỏng giả định người chơi mua *cấp rẻ nhất trước* (tức cân đều); chưa mô phỏng chiến thuật dồn một hero.

## 5. Enemy theo màn

Loại quái là **placeholder theo Q4** (`Yêu Thực Tập / Yêu Quản Lý / Yêu Deadline`). Hệ số so với "quái chuẩn" của màn:

| Loại | HP | ATK | Công đức | SL / 10 quái | Vai trò thiết kế |
|---|---|---|---|---|---|
| Yêu Thực Tập | ×0.70 | ×0.80 | ×0.70 | 5 | Đông, yếu, tạo cảm giác "quét sạch" |
| Yêu Quản Lý | ×2.00 | ×1.00 | ×1.60 | 3 | Trâu, thưởng cao, kéo dài trận |
| Yêu Deadline | ×0.90 | ×1.60 | ×1.10 | 2 | Mỏng nhưng đau, thử Tank/Support |
| Boss Bạch Cốt Tinh | ×16 | ×2.0 | ×40 | 1 | Cổng chương; MVP chưa có 2 pha (Q5) |

**Giá trị cụ thể (HP / ATK / DEF / Công đức rơi):**

| Màn | Yêu Thực Tập | Yêu Quản Lý | Yêu Deadline | Boss |
|---|---|---|---|---|
| 1 | 49/7.2/2.5/3.5 | 140/9.0/3.1/8.0 | 63/14.4/5.0/5.5 | – |
| 3 | 64/9.1/3.2/4.4 | 182/11.4/4.0/10.0 | 82/18.2/6.4/6.9 | – |
| 5 | 83/11.5/4.0/5.5 | 236/14.4/5.0/12.6 | 106/23.1/8.1/8.7 | – |
| 9 | 140/18.5/6.5/8.7 | 399/23.1/8.1/19.8 | 180/36.9/12.9/13.6 | – |
| **10** | – | – | – | **3.6K/52/18/555** |
| 15 | 307/37.5/13.1/17.1 | 877/46.8/16.4/39.1 | 394/74.9/26.2/26.9 | – |
| **20** | – | – | – | **13.5K/169/59/1723** |
| **30** | – | – | – | **50.1K/548/192/5350** |
| **50** | – | – | – | **688K/5.8K/2.0K/51.6K** |

## 6. Kiểm nhịp trận: hero lúc vào màn vs enemy (người chơi chăm, mua cấp rẻ nhất)

| Màn | Vào lúc | Cấp TB hero | Giây hạ 1 Yêu Thực Tập | Giây dọn màn | DPS đội | HP đội |
|---|---|---|---|---|---|---|
| 1 | 0:00 | 1.0 | 0.9s | 29s | 55 | 660 |
| 2 | 0:29 | 1.2 | 1.0s | 31s | 55 | 680 |
| 5 | 2:11 | 1.8 | 1.5s | 40s | 54 | 711 |
| 9 | 5:16 | 3.0 | 2.7s | 59s | 52 | 805 |
| **10 (Boss)** | 11:53 | 6.0 | – | 52s | 70 | 1.0K |
| 20 (Boss) | 51:43 | 17.6 | 2.5s | 58s | 232 | 3.4K |
| 30 (Boss) | 1h57 | 29.0 | 2.9s | 65s | 768 | 12.1K |

**Ngưỡng thắng Boss chương 1:** cả đội cần Lv TB **≥ 6** (Lv ≤5 thua, đã kiểm). Tổng Công đức cần để đưa 5 hero lên Lv6 ≈ 5.05 (tổng hệ số giá) × (60+68+78+89+101) ≈ **2.0K** — đó chính là "tường" ~6,5 phút ở màn 9 (vào màn 9 lúc 5:16, thắng Boss lúc 11:53).

**Mốc dòng thời gian tổng hợp:**

| Thời điểm | Màn | Cấp TB | Số lần nâng | Số lần thua |
|---|---|---|---|---|
| 1:00 | 1-3 | 1.2 | 1 | 0 |
| 3:00 | 1-7 | 2.2 | 6 | 0 |
| 5:00 | 1-9 | 2.6 | 8 | 0 |
| 10:00 | 1-10 | 5.0 | 20 | 2 |
| 30:00 | 2-9 | 10.6 | 48 | 5 |
| 1h | 3-7 | 19.4 | 92 | 13 |
| 2h | 4-3 | 29.6 | 143 | 30 |
| 4h | 5-7 | 41.2 | 201 | 57 |

Số lần thua cao ở giờ thứ 2–4 (27 lần) là **dấu hiệu cần xem**: người chơi bị đẩy lùi quá nhiều lần tại boss. Giải pháp đề xuất: thêm "nhắc nhẹ hài hước" thay vì thua lặp lại, hoặc cho nút "Tạm nghỉ boss, farm tiếp" (xem câu D7).

## 7. Điểm tôi không chắc, nên PO/GD nhìn kỹ

| # | Vấn đề | Chi tiết |
|---|---|---|
| R-A | **Offline làm vỡ đường cong** | Màn 9 thu ~2.3 Công đức/giây. Offline 8h ở hiệu suất 25% = ~16.7K Công đức ≈ 200+ lần nâng (Lv3 → ~Lv25) ⇒ qua luôn chương 1–2. Đề nghị `offline_efficiency` khởi điểm **10%** và chỉnh ở OFF-02. Đây là lý do chưa chốt con số offline trong brief này. |
| R-B | Người chơi dồn 1 hero | Chưa mô phỏng. Ngộ Không đắt nhất nhưng chỉ có 1 hero gây sát thương lớn, dồn vào đây có thể đi nhanh hơn "cân đều" ⇒ cần test chiến thuật. |
| R-C | Mô hình giải tích | Không có aggro/choáng/kỹ năng chủ động thật; sai số lệch hàng chục % có thể. Số cuối phải đo trong Godot (chạy 10 phút không lỗi, CORE-02). |
| R-D | Chưa có độ khó theo vai trò | Mới có 3 loại quái đối xứng; Tank/Support chưa được "thử" riêng. |
| R-E | Công đức nuôi cả Vàng? | Nếu Vàng không có nơi tiêu, "tiền chết" (câu D1 trong brief). |
