# Tài liệu đặc tả – Thỉnh Kinh 4.0 (Tây Du Khởi Nghiệp) – Giai đoạn MVP

- **Nguồn:** `project_instruction_th_nh_kinh_4_0.md` v1.0 (Downloads) – đây là *Project Instruction*, chưa phải GDD chi tiết. Tài liệu này **chuẩn hoá** nó thành đặc tả có ID yêu cầu để lập backlog.
- **Thư mục mã nguồn:** `/home/namcg/Tây Du Khởi Nghiệp` · **Engine:** Godot 4.7, renderer Mobile · **Git:** chưa khởi tạo
- **Hiện trạng code (đã kiểm chứng):** chỉ có `project.godot` + `icon.svg`. **Chưa có scene, script, asset nào.** Màn hình chưa đặt dọc 9:16 (không có `viewport_width/height`, `orientation`).
- **Quy ước:** `[Spec]` = có trong tài liệu gốc · `[Giả định]` = tôi suy ra để làm được backlog, **PO cần xác nhận** (xem mục 9).

---

## 1. Mục tiêu sản phẩm
Idle RPG mobile dọc 9:16, hài hước Tây Du Ký × công sở 4.0. Ba trụ cột `[Spec]`:
- **P1 Zero-Stress Comedy** – không áp lực cày, cười qua biểu cảm/tình huống.
- **P2 Rewarding Idle Loop** – tiến trình chạy cả khi offline, số nhảy lớn, nâng cấp mượt.
- **P3 Playful Social** – tương tác vui (bắt tiểu yêu bạn bè, BXH đấu khẩu) hơn là so lực chiến.

**Tiêu chí thành công MVP** `[Spec]`: người chơi mới đạt mốc sức mạnh đầu tiên trong ≤3 phút; 60 FPS trên máy tầm trung; phần thưởng offline chống chỉnh giờ.

## 2. Phạm vi MVP
**Trong phạm vi** `[Spec]`: Core loop; 5 nhân vật; 3 tiểu yêu + Boss Bạch Cốt Tinh; 1 bản đồ cuộn ngang 3 lớp; UI chính màn dọc; 2 BGM + 15 SFX + 15 VO; BXH Khẩu Nghiệp; sang nhà bạn bắt tiểu yêu.
**Ngoài phạm vi** `[Giả định]`: 81 KPI đầy đủ (MVP chỉ 1 map + 1 boss), tập đoàn/guild, thu phí/IAP, quảng cáo, đa ngôn ngữ (chỉ tiếng Việt), PvP thời gian thực.

## 3. Thuật ngữ
| Thuật ngữ | Nghĩa |
|---|---|
| KPI | Kiếp nạn/màn chơi (81 KPI toàn game) |
| Tiểu yêu | Quái thường, phiên bản "nhân viên công sở" |
| Công đức | Điểm kiếm được từ livestream tụng kinh, kể cả offline `[Spec]` |
| Vàng | Tiền rơi khi đánh quái `[Spec]` |
| Khẩu Nghiệp | Điểm xếp hạng BXH `[Giả định: định nghĩa ở Q2]` |
| Culi | Tiểu yêu bắt được từ nhà bạn bè về làm việc cho mình `[Spec]` |

## 4. Yêu cầu chức năng

### F1 – Core Idle Loop (module CORE)
- **FR-CORE-01** Đội hình tự di chuyển ngang trên bản đồ, gặp quái thì tự chiến đấu, không cần thao tác.
- **FR-CORE-02** Chiến đấu tự động theo vai trò (Buff/DPS/Tank/Support/Speed); quái chết rơi Vàng + Công đức.
- **FR-CORE-03** Người chơi dùng Vàng/Công đức để nâng chỉ số nhân vật; chỉ số tăng thấy ngay trong combat.
- **FR-CORE-04** Số sát thương/vàng bay ra dạng chữ nổi; số lớn hiển thị rút gọn (K, M, B…) `[Giả định]`.
- **FR-CORE-05** Tiến trình (màn, tiền, chỉ số) lưu cục bộ và khôi phục khi mở lại.
- **FR-CORE-06** Hết quái trên màn → gặp Boss; thắng boss → mở màn kế (MVP: 1 vòng lặp màn + 1 boss) `[Giả định]`.

### F2 – Offline Rewards (module OFF)
- **FR-OFF-01** Khi mở game, tính thời gian offline bằng **timestamp máy chủ**, không dùng giờ thiết bị `[Spec]`.
- **FR-OFF-02** Thưởng offline = f(sức mạnh đội, thời gian offline) có trần giờ `[Giả định: trần – Q8]`.
- **FR-OFF-03** Popup "Livestream tụng kinh" hiển thị thưởng nhận được, văn phong hài.
- **FR-OFF-04** Đổi giờ thiết bị không làm tăng thưởng; mất mạng → không cấp thưởng offline ngoài trần an toàn `[Giả định]`.

### F3 – Nhân vật (module CHR)
- **FR-CHR-01** 5 nhân vật: Đường Tăng (Buff), Ngộ Không (DPS), Bát Giới (Tank), Sa Tăng (Support), Bạch Long Mã (Speed) `[Spec]`.
- **FR-CHR-02** Mỗi nhân vật có bộ chỉ số + 1 kỹ năng chủ động theo mô tả gốc:
  Đường Tăng – lý lẽ đa cấp gây "trầm cảm" cho quái · Ngộ Không – phân thân chạy deadline · Bát Giới – hút sát thương → mỡ → tăng giáp · Sa Tăng – hồi máu bằng trà sữa trân châu · Bạch Long Mã – bốc đầu gây choáng.
- **FR-CHR-03** Mỗi nhân vật có **6 biểu cảm** (mắt/miệng/mày rời) gắn với trạng thái combat/idle/bị đánh/thắng…
- **FR-CHR-04** Chạm vào nhân vật → biểu cảm + 1 câu thoại VO ngẫu nhiên (3–5 câu/nhân vật).
- **FR-CHR-05** Thiết kế đạt quy tắc 3 yếu tố: Cổ trang + Hiện đại + Phụ kiện hài.

### F4 – Kẻ địch (module ENM)
- **FR-ENM-01** 3 loại tiểu yêu công sở, mỗi loại khác hành vi/chỉ số `[Giả định: tên và hành vi – Q4]`.
- **FR-ENM-02** Boss Bạch Cốt Tinh: HP lớn, ≥1 cơ chế riêng, nhạc nền chuyển sang Trap khi vào trận `[Giả định: cơ chế – Q5]`.
- **FR-ENM-03** Spawn/despawn quái dùng Object Pool.

### F5 – Môi trường (module MAP)
- **FR-MAP-01** 1 bản đồ cuộn ngang, 3 lớp parallax (xa/giữa/gần) tốc độ khác nhau, vòng lặp liền mạch.
- **FR-MAP-02** Môi trường pastel, giảm bão hoà 20–30%, không viền; nhân vật/VFX nóng, outline nâu đậm/tím than 3–4px, **không dùng `#000000`**.

### F6 – Giao diện (module UI)
- **FR-UI-01** Màn hình dọc 9:16; bố cục chính: khu chiến đấu, HUD tiền, đội hình, bảng nâng cấp.
- **FR-UI-02** Thanh máu dạng pin điện thoại.
- **FR-UI-03** Thông báo dạng Push Notification (nhận thưởng, sự kiện…).
- **FR-UI-04** Nút bo tròn, nảy nhẹ khi bấm.
- **FR-UI-05** Chữ tượng thanh truyện tranh ("BỐP!", "KHẨU NGHIỆP +999") khi đòn đánh/sự kiện.

### F7 – Âm thanh (module AUD)
- **FR-AUD-01** BGM Lo-fi Oriental (85–95 BPM) khi hành quân; BGM Trap/Electronic (130–140 BPM) khi đấu Boss; chuyển cảnh mượt.
- **FR-AUD-02** Tự giảm âm lượng BGM khi mở menu.
- **FR-AUD-03** 15 SFX cốt lõi (đòn đánh hài; UI "kiếm tiền": ting ting, bấm chuột).
- **FR-AUD-04** 15 câu thoại VO mẫu (2–4s), khẩu khí cổ trang pha lóng công sở/Gen Z.
- **FR-AUD-05** BGM loop không khựng; WAV 44.1kHz/16-bit gốc, OGG khi tích hợp.

### F8 – Cộng đồng (module SOC)
- **FR-SOC-01** BXH Khẩu Nghiệp (toàn bộ + bạn bè) `[Giả định: phạm vi – Q2]`.
- **FR-SOC-02** Danh sách bạn bè `[Giả định: nguồn bạn bè – Q12]`.
- **FR-SOC-03** Sang nhà bạn: xem khu của bạn, thấy tiểu yêu của bạn.
- **FR-SOC-04** Bắt tiểu yêu của bạn → thành culi của mình, tạo thu nhập thụ động.
- **FR-SOC-05** Giới hạn/chống lạm dụng (số lần bắt/ngày, bạn bị bắt không mất hết) `[Giả định]` – bảo vệ trụ cột P1 "không áp lực".

### F9 – Onboarding (module ONB)
- **FR-ONB-01** Người chơi mới đạt "mốc sức mạnh đầu tiên" trong ≤3 phút `[Spec]`; định nghĩa mốc ở Q9.
- **FR-ONB-02** Hướng dẫn ngắn, hài, không chặn quá 2–3 thao tác.

### F10 – Nền tảng kỹ thuật & Pipeline (module TEC)
- **FR-TEC-01** Dự án Godot cấu hình dọc 9:16, mobile, cấu trúc thư mục chuẩn.
- **FR-TEC-02** Pipeline asset: tên file `[Loại]_[TênĐốiTượng]_[TrạngThái]_[PhiênBản]`; kiểm tra tự động.
- **FR-TEC-03** Backend tối thiểu: thời gian máy chủ, tài khoản/định danh, dữ liệu BXH & nhà bạn `[Giả định – Q3]`.
- **FR-TEC-04** Hiển thị Spine 2D trong Godot `[Spec: Spine 2D]` – cần runtime bên thứ ba (xem Rủi ro R1).

## 5. Yêu cầu phi chức năng
| ID | Yêu cầu | Nguồn |
|---|---|---|
| NFR-01 | 60 FPS ổn định trên máy tầm trung (đội + quái + chữ bay + tiền rơi) | Spec |
| NFR-02 | Object Pooling cho tiểu yêu, chữ bay, tiền rơi | Spec |
| NFR-03 | Thưởng offline tính theo thời gian máy chủ | Spec |
| NFR-04 | Không dùng đen thuần `#000000` ở outline | Spec |
| NFR-05 | Âm thanh không gây mệt khi treo lâu | Spec |
| NFR-06 | Mọi nội dung chữ giữ giọng dí dỏm, châm biếm công sở nhẹ | Spec |
| NFR-07 | Mọi thứ phải phục vụ ≥1 trụ cột P1–P3 | Spec |
| NFR-08 | Mức pin/nhiệt chấp nhận được khi treo máy `[Giả định: không có số liệu mục tiêu]` | Giả định |

## 6. Phụ thuộc giữa module
```
TEC ──► CORE ──► OFF
 │       │  ├──► ENM ──► AUD(boss BGM)
 │       │  ├──► CHR ──► AUD(VO)
 │       │  └──► MAP
 │       └──► UI (HUD hiển thị CORE/CHR/OFF)
 └──► SOC (cần backend TEC-03, dữ liệu ENM cho culi, CORE cho Khẩu Nghiệp)
ONB phụ thuộc CORE + UI + CHR
```

## 7. Rủi ro
| ID | Rủi ro | Mức | Hướng giảm |
|---|---|---|---|
| R1 | Godot không hỗ trợ Spine gốc; cần `spine-godot` (bản build/extension riêng) tương thích Godot 4.7 – chưa kiểm chứng | Cao | Spike sớm (PBI TEC-04); phương án dự phòng: AnimationPlayer + sprite cut-out |
| R2 | Server-side timestamp cần backend, tài liệu chưa chỉ định dịch vụ | Cao | Chốt Q3 trước sprint 2 |
| R3 | Nội dung (art/âm/VO) nhiều, phụ thuộc đội ngoài code | TB | Dùng placeholder để chạy loop trước |
| R4 | Cân bằng idle (số lớn, offline) dễ lệch | TB | Đưa bảng cân bằng vào `game_config` data-driven |
| R5 | Tính năng bắt culi dễ gây cảm giác "bị ăn hiếp", đi ngược P1 | TB | FR-SOC-05 |

## 8. Giả định tổng
1. Đơn tiền tệ: **Vàng** (nâng chỉ số thường) và **Công đức** (từ livestream/offline, dùng cho nâng cấp meta) – chưa có trong Spec.
2. Chỉ 1 người chơi mỗi thiết bị/tài khoản; không PvP thời gian thực.
3. Dữ liệu cân bằng để trong file cấu hình (không hard-code).
4. Asset placeholder được phép trong lúc nghệ thuật chưa xong; tiêu chí "xong" của PBI nội dung nằm ở PBI riêng của nghệ thuật/âm.

## 9. Câu hỏi mở cho PO (Nam)
| # | Câu hỏi | Giả định đang dùng |
|---|---|---|
| Q1 | Vàng và Công đức khác nhau thế nào, dùng vào đâu? | **ĐÃ CHỐT 2026-12-17:** Công đức = nâng cấp độ hero (1 cấp/hero, trần Lv50); Vàng = kỹ năng/culi (chưa có chỗ tiêu, ghi nợ trước CHR-03). Xem `task-brief-nang-cap-hero-cong-duc.md` |
| Q2 | "Khẩu Nghiệp" là chỉ số gì, tăng bằng cách nào, BXH toàn server hay theo bạn bè? | Tích luỹ từ hoạt động chiến đấu + tương tác; BXH cả hai |
| Q3 | Backend dùng gì (Firebase, Supabase, tự dựng)? Đăng nhập bằng gì? | Chưa chọn; PBI backend để dạng spike |
| Q4 | Tên, chỉ số, hành vi 3 loại tiểu yêu công sở? | Placeholder: *Yêu Thực Tập*, *Yêu Quản Lý*, *Yêu Deadline* |
| Q5 | Cơ chế Boss Bạch Cốt Tinh (số pha, kỹ năng)? | 2 pha: pha 1 đánh thường, pha 2 triệu hồi tiểu yêu |
| Q6 | 6 biểu cảm gồm những gì? | Idle, Vui, Giận, Sốc, Mệt, Đắc ý |
| Q7 | MVP có bao nhiêu màn/KPI? | 1 bản đồ, lặp màn, 1 boss |
| Q8 | Trần giờ offline và công thức thưởng? | Trần 8 giờ, tuyến tính theo sức mạnh |
| Q9 | "Mốc sức mạnh đầu tiên" là gì (vd. nâng chỉ số lần đầu / thắng quái đầu / mở nhân vật thứ 2)? | Nâng cấp 1 chỉ số lần đầu + thấy số tăng |
| Q10 | Cả 5 nhân vật có trong đội từ đầu hay mở khoá dần? | Có đủ cả 5 ngay từ đầu (đơn giản nhất cho MVP) |
| Q11 | Bạch Long Mã đứng cùng đội như nhân vật hay là thú cưỡi? | Một thành viên đội |
| Q12 | Bạn bè lấy từ đâu (mã ID, Zalo, Facebook, danh bạ)? | Thêm bằng mã ID |
| Q13 | Có thu tiền/quảng cáo trong MVP không? | Không |
| Q14 | Cho phép dùng asset placeholder/AI-gen trong prototype không? | Có |
| Q15 | Spine: PO đã có giấy phép Spine và chấp nhận dùng runtime `spine-godot`? | Chưa rõ |
