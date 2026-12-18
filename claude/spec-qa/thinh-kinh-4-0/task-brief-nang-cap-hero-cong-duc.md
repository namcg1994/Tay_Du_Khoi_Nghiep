# Task Brief · Nâng cấp chỉ số Hero bằng Công đức

- **Trạng thái:** ✅ PO (Nam) DUYỆT 2026-12-17 ("Duyệt hết": D1–D8 theo khuyến nghị, mục tiêu nhịp T1–T7, cho phép sửa spec/backlog). Đã sửa `spec.md` Q1 và `product-backlog.md` CORE-05/UI-06. Chưa viết code game; chờ đưa vào Sprint 2.
- **Loại:** Sửa đổi PBI có sẵn → thay **SPB-CORE-05** (đang dùng Vàng) và nối **SPB-UI-06**
- **Đề xuất Sprint:** S2 · **Ước lượng:** 8đ (CORE-05 gốc 5đ + đổi tiền tệ + mua x1/x10/MAX + dữ liệu cân bằng) — *chưa qua Planning Poker*
- **Ưu tiên:** M · **Trụ cột:** P2 Rewarding Idle Loop (chính), P1 Zero-Stress (không phạt thua)
- **Đi kèm:** [bang-can-bang-hero-enemy-v0.1.md](bang-can-bang-hero-enemy-v0.1.md)

---

## 1. Vấn đề & mục tiêu
Người chơi cần một lý do rõ ràng để quay lại nâng đội: kiếm **Công đức** từ đánh quái → tiêu vào nâng cấp **cấp độ hero** → thấy chỉ số và sát thương tăng ngay trong trận → đi được xa hơn.

**Mục tiêu đo được** (từ mô phỏng, xem bảng cân bằng mục 1):
- Nâng cấp lần đầu ≤ 60s; trong 3 phút đầu ≥ 5 lần nâng và qua màn 1-5.
- Boss chương 1 thắng được khoảng phút 12 khi hero Lv TB ≥ 6.
- Thua boss không mất tiền/cấp.

## 2. ⚠ Thay đổi so với tài liệu hiện có (cần PO xác nhận)
| Chỗ | Hiện đang ghi | Brief này đề xuất |
|---|---|---|
| `spec.md` Q1 + CORE-05 | **Vàng** nâng chỉ số; Công đức là meta | **Công đức** nâng chỉ số hero |
| UI `hero_upgrade_panel.gd` | Giá hiển thị gần với **Bánh Bao** (tài nguyên nâng tướng) | Giá hiển thị bằng **icon Công đức (sen)** |
| `sprint-backlog-s1.md` CORE-03 | Công đức chỉ là cờ cấu hình, chưa dùng | Công đức rơi thật từ S2, là nguồn thu chính |

## 3. Quyết định cần PO duyệt
| # | Câu hỏi | Đề xuất (khuyến nghị) | Phương án khác |
|---|---|---|---|
| **D1** ✅ PO chốt 2026-12-17 (theo khuyến nghị) | Công đức nâng chỉ số ⇒ **Vàng dùng vào đâu?** | Vàng = tiền cho **kỹ năng** và **culi** (ngoài phạm vi brief này). Trước mắt Vàng vẫn rơi nhưng chưa có chỗ tiêu ⇒ *ghi nợ*, phải chốt trước CHR-03 | (a) Đảo vai trò: Vàng nâng cấp, Công đức nâng sao/mở khoá; (b) Bỏ Vàng khỏi MVP |
| **D2** | Bánh Bao trên panel là gì? | Giữ làm nguyên liệu **sau này** (thăng hạng); trong brief này **không dùng** | Gộp vào Công đức, bỏ Bánh Bao |
| **D3** ✅ PO chốt 2026-12-17 (theo khuyến nghị) | Đơn vị nâng cấp | **1 cấp/hero**, tăng đồng thời HP/ATK/DEF (khớp UI hiện tại: 1 thẻ = 1 nút) | Nâng riêng từng chỉ số (sâu hơn nhưng 15 nút, nặng cho 3 phút đầu) |
| **D4** | Trần cấp MVP | **Lv 50** (~4h chơi chăm). Cấp 51+ để dành chuyển sinh/thăng hạng | Không trần, hoặc 100 |
| **D5** | Mua nhiều: x1 / x10 / MAX | **Có** (UI đã có nút) | Chỉ x1 |
| **D6** | Gán loại quái | `Chuột Tiểu Yêu` (asset đã có) = **Yêu Thực Tập**; 2 loại còn lại làm sau | Đặt tên khác (Q4) |
| **D7** | Thua Boss | Lùi 1 màn, **giữ nguyên** tiền/cấp, banner hài; thêm nút "Farm tiếp" nếu thua ≥3 lần liên tiếp | Tự động cho hero hồi sinh đánh lại boss ngay |
| **D8** | Hiệu suất Công đức offline | **Chưa chốt ở brief này**; khởi điểm 10% khi làm OFF-02 (xem rủi ro R-A) | – |

## 4. Phạm vi
**Trong phạm vi:**
1. Dữ liệu cân bằng trong `data/game_config.json` (mục 6).
2. Logic `HeroProgress`: cấp, chỉ số theo cấp, giá, kiểm đủ tiền, trừ tiền, áp chỉ số vào trận ngay.
3. Ví Công đức: cộng khi quái chết, trừ khi nâng.
4. Nối `hero_upgrade_panel.gd` (đã có signal `upgrade_pressed(hero_id)`, `multiplier_changed`) vào logic thật; thẻ hiển thị Lv + giá, nút xám khi thiếu tiền.
5. Phản hồi nâng cấp: số tăng bay lên (dùng CORE-04), nút nhún (UI-04), chữ hài kiểu "SẾP ĐÃ DUYỆT +9%".
6. Lưu/khôi phục cấp hero (nhờ CORE-07; nếu CORE-07 chưa xong thì lưu tạm 1 file JSON).
7. Test tự động cho công thức & ví (không cần mở game).

**Ngoài phạm vi:** kỹ năng chủ động (CHR-03), thăng hạng/sao/chuyển sinh, Vàng (D1), Bánh Bao (D2), offline (OFF-*), boss 2 pha (ENM-02), âm thanh nâng cấp (AUD-04), nạp tiền/quảng cáo.

## 5. Luật (Given / When / Then)
- **Cho** hero Lv L < 50 và Công đức ≥ giá **khi** bấm nâng **thì** trừ giá, L+1, chỉ số mới áp dụng ngay đòn kế tiếp, giá lần sau theo công thức.
- **Cho** Công đức < giá **khi** bấm **thì** không trừ, nút xám, thẻ rung nhẹ + dòng chữ hài ("Ví mỏng quá sếp ơi…"), không crash.
- **Cho** Lv = 50 **khi** hiển thị **thì** nút ghi "TỐI ĐA", không nâng được.
- **Cho** chế độ x10 **khi** đủ tiền cho k<10 cấp **thì** nâng k cấp (không từ chối cả cụm); MAX = nâng tối đa mua được.
- **Cho** nâng nhiều hero cùng lúc/bấm liên tục **khi** spam **thì** mỗi lần bấm xử lý nguyên tử, không âm ví, không nâng hơn số tiền cho phép.
- **Cho** thua Boss **khi** cả đội gục **thì** lùi 1 màn, ví và cấp giữ nguyên.
- **Cho** đổi `game_config.json` **khi** chạy lại **thì** chỉ số/giá đổi theo, không sửa code; file hỏng ⇒ báo lỗi rõ + dùng giá trị mặc định.
- Số lớn hiển thị rút gọn K/M/B (đã có `ui_format.gd`).

## 6. Dữ liệu cấu hình đề xuất (`data/game_config.json`, khối mới)
```json
{
  "hero_upgrade": {
    "currency": "merit",
    "level_cap": 50,
    "start_merit": 20,
    "stat_growth": 1.09,
    "milestone_every": 10,
    "milestone_mult": 1.20,
    "cost_base": 60,
    "cost_growth": 1.14,
    "heroes": {
      "duong_tang":   {"role": "buff",    "hp": 120, "atk": 10, "def": 8,  "atk_speed": 0.8, "cost_mult": 1.00},
      "ngo_khong":    {"role": "dps",     "hp": 90,  "atk": 28, "def": 5,  "atk_speed": 1.0, "cost_mult": 1.25},
      "bat_gioi":     {"role": "tank",    "hp": 220, "atk": 9,  "def": 14, "atk_speed": 0.8, "cost_mult": 0.90},
      "sa_tang":      {"role": "support", "hp": 130, "atk": 9,  "def": 8,  "atk_speed": 0.8, "cost_mult": 0.90},
      "bach_long_ma": {"role": "speed",   "hp": 100, "atk": 14, "def": 6,  "atk_speed": 1.5, "cost_mult": 1.00}
    }
  },
  "stage": {
    "per_chapter": 10, "kills_per_stage": 10,
    "enemy_hp0": 70, "enemy_atk0": 9, "enemy_hp_growth": 1.14, "enemy_atk_growth": 1.125,
    "enemy_def_ratio": 0.35, "merit0": 5, "merit_growth": 1.12,
    "enemy_types": {
      "thuc_tap": {"hp": 0.70, "atk": 0.80, "merit": 0.70, "per10": 5},
      "quan_ly":  {"hp": 2.00, "atk": 1.00, "merit": 1.60, "per10": 3},
      "deadline": {"hp": 0.90, "atk": 1.60, "merit": 1.10, "per10": 2}
    },
    "boss": {"hp": 16.0, "atk": 2.0, "merit": 40.0}
  }
}
```
Tên khoá theo `snake_case` không dấu; bản ghi `enemies.json` (ENM-04) sẽ lấy khối `enemy_types` khi làm S2.

## 7. Tách task (gợi ý, Developers sẽ sửa)
- [ ] **T1** Mở rộng `Config` autoload (TEC-02): đọc khối `hero_upgrade` + `stage`, kiểm tra thiếu khoá, rơi về mặc định.
- [ ] **T2** `core/economy/hero_progress.gd`: `stats(hero_id, lv)`, `cost(hero_id, lv)`, `try_upgrade(hero_id, mode)`; tính bằng số thực nhưng lưu cấp dạng int.
- [ ] **T3** `core/economy/wallet.gd`: `merit`, `add()`, `spend()`; phát signal `changed`; không cho âm.
- [ ] **T4** Nối CORE-03: quái chết → `wallet.add(merit_drop(stage, type))`.
- [ ] **T5** Nối chỉ số vào combat (CORE-02): đội đọc chỉ số từ `HeroProgress` mỗi đòn, không cache cũ.
- [ ] **T6** Nối `hero_upgrade_panel.gd` / `main_screen.gd`: thay `SAMPLE`, hiển thị Lv + giá + trạng thái đủ/thiếu; x1/x10/MAX.
- [ ] **T7** Phản hồi: số bay, chữ hài, nút nhún; đổi icon giá sang Công đức.
- [ ] **T8** Lưu/tải cấp hero + ví.
- [ ] **T9** Test: `qa_spec/tests/test_hero_upgrade.gd` (công thức, ví, spam, trần cấp, config hỏng) + bản chạy `tools/balance_sim.py` đối chiếu giá trị với Godot (sai số < 1%).
- [ ] **T10** **Đo nhịp thật**: chạy bot tự mua cấp rẻ nhất trong Godot, so với bảng mục 1; báo lệch >25% để GD chỉnh.

## 8. Tiêu chí nghiệm thu
1. Cả 6 luật ở mục 5 chạy đúng, có test tự động.
2. Bảng giá & chỉ số trong game **khớp** `bang-can-bang-hero-enemy-v0.1.md` (Lv 1/5/10/20/30/50) với sai số < 1%.
3. Bot đo nhịp (T10): nâng đầu tiên ≤ 60s; ≥ 5 lần nâng trong 3 phút; Boss chương 1 thắng trong 8–16 phút.
4. Nâng cấp xong, sát thương trong combat tăng đúng từ đòn kế tiếp (kiểm bằng log).
5. 60 FPS trên máy tầm trung khi nâng x10 liên tục; không rò node.
6. Không có số cân bằng hard-code; không dùng `#000000` cho outline mới; tên file asset đúng quy ước.
7. Thoát/mở lại game: cấp & ví khôi phục đúng; file lưu hỏng không crash.

## 9. Phụ thuộc & rủi ro
**Phụ thuộc:** TEC-02 (config), CORE-02 (đội đọc chỉ số), CORE-03 (Công đức rơi), CORE-04 (số bay), UI-06 (bảng), CORE-07 (lưu).

| # | Rủi ro | Mức | Hướng giảm |
|---|---|---|---|
| R-A | Offline phá đường cong (8h × 25% ≈ +22 cấp ở màn 9) | Cao | Hiệu suất offline khởi điểm 10%; chốt ở OFF-02 |
| R-B | Người chơi dồn 1 hero thắng nhanh hơn dự kiến | TB | Mô phỏng chiến thuật dồn; có thể thêm "hệ số giá tăng theo tổng cấp đội" |
| R-C | Mô hình giấy lệch thực tế | TB | T10 đo trong Godot; mọi số nằm trong config |
| R-D | Vàng thành "tiền chết" nếu D1 chưa chốt | TB | Chốt D1 trước khi làm CHR-03 |
| R-E | Thua Boss lặp lại gây khó chịu (P1) | TB | D7: nút "Farm tiếp" + chữ hài; theo dõi số lần thua giờ 2–4 |
| R-F | Số rất lớn ở Lv cao (HP hàng triệu) tràn UI | Thấp | Cap Lv50 + rút gọn số (đã có) |

## 10. Đo lường (KPI)
Thời gian tới lần nâng đầu · số lần nâng trong 3 phút đầu · thời điểm thắng Boss chương 1 · số lần thua boss/phiên · tỉ lệ bấm nâng khi thiếu tiền (dấu hiệu UI/nhịp sai) · phân bố hero được nâng nhiều nhất (phát hiện meta lệch).

## 11. Definition of Done
Theo DoD của dự án (`sprint-backlog-s1.md` mục 5) + mục 8 ở trên. Yêu cầu thêm: PO chơi thử bản build và xác nhận cảm giác "đã tay" ở 3 phút đầu.

## 12. Việc cần PO làm để bắt đầu
1. Trả lời các quyết định còn lại: **D2, D4–D8** (D1, D3 đã chốt theo khuyến nghị).
2. Duyệt **mục tiêu nhịp T1–T7** ở bảng cân bằng (nếu muốn nhanh/chậm hơn, nói con số: tôi chạy lại mô phỏng).
3. Xác nhận cho phép sửa `spec.md` Q1 và `product-backlog.md` CORE-05/UI-06 theo mục 2.
