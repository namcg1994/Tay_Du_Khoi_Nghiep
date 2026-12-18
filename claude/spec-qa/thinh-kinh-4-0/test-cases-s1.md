# Test Case – Sprint 1 – Thỉnh Kinh 4.0

- **Dự án:** Tây Du Khởi Nghiệp (Thỉnh Kinh 4.0) · **Thư mục mã nguồn:** `/home/namcg/Tây Du Khởi Nghiệp` · **Engine:** Godot 4.7 (Mobile renderer)
- **Commit mốc:** không có (dự án chưa là git repo, impediment I1) · **Ngày soạn:** 2026-12-16 · **Người soạn:** QA (Claude) · **Duyệt ghi file:** PO Nam, 2026-12-16
- **Phạm vi:** 8 PBI forecast của Sprint 1 (TEC-01, 02, 04; CORE-01..04; MAP-01). UI-01 là stretch nên **chưa lập case**.
- **Nguồn:** [product-backlog.md](product-backlog.md) · [sprint-backlog-s1.md](sprint-backlog-s1.md) · [spec.md](spec.md)
- **Trạng thái:** mọi case = **Not run**. Chưa chạy test nào (bước A4 chưa làm). Cột "Căn cứ" là chỗ đã đọc code để thiết kế case, **không phải kết quả Pass**.

## 0. Tổng quan

| Module | PBI phủ | Case | Tự động | Kiểm code | Manual | Smoke |
|---|---|---|---|---|---|---|
| TEC | 01, 02, 04 | 20 | 8 | 5 | 7 | 5 |
| CORE | 01, 02, 03, 04 | 38 | 32 | 1 | 5 | 5 |
| MAP | 01 | 12 | 8 | 0 | 4 | 4 |
| **Tổng** | 8 PBI | **70** | **48** | **6** | **16** | **14** |

**Test tự động chạy được ngay** (code đã tồn tại, file đã viết ở `qa_spec/`): 11 case = TC-TEC-01, 02, 03, 08 và TC-MAP-01..07.
**Test tự động chờ code** (37 case): TC-TEC-10..13, TC-CORE (32 case Auto), TC-MAP-10. Chưa viết script vì chưa có API thật; sẽ viết khi CORE/Config/Pool có code, bám đúng tên hàm lúc đó.

**Lệnh chạy test tự động** (chưa kiểm là máy có Godot; chưa chạy lần nào):
```
godot --headless --path . res://qa_spec/qa_spec_runner.tscn
```

## 1. Giả định và câu hỏi mở (mới, ngoài Q1–Q15 ở spec.md)

| Mã | Nội dung | Giả định tạm thời trong test case |
|---|---|---|
| Q16 | Định dạng rút gọn số (làm tròn hay cắt, mấy chữ số thập phân, đơn vị sau B) | 1 chữ số thập phân, **cắt xuống**, bỏ ",0"; K, M, B, T. Không bao giờ ra "1000K" |
| Q17 | "Hồi sinh nhẹ" là bao lâu, mất gì | Hồi sinh sau tối đa T giây (config), đầy HP, **không mất Vàng/tiến trình** |
| Q18 | Giá trị mặc định của `data/game_config.json` và tên key | Test tự động dùng config test riêng; tên key trong case chỉ là giả định (vd. `battle.engage_range`) |
| Q-S1a | TEC-01: sai số tỉ lệ chấp nhận được so với 9:16 | ≤ 1% (941×1672 lệch khoảng 0,06% nên đạt) |
| Q-S1b | Công thức sát thương tối thiểu khi ATK ≤ DEF | Sát thương tối thiểu = 1 |

## 2. TEC – Nền tảng & pipeline (20 case)

Cột: ID · PBI/AC · Tiêu đề · Tiền điều kiện · Bước · Kết quả mong đợi · Dữ liệu test · Ưu tiên · Loại · Smoke · Cách chạy · Nền tảng · Auto test / Căn cứ

| ID | PBI/AC | Tiêu đề | Tiền điều kiện | Bước | Kết quả mong đợi | Dữ liệu test | Ưu tiên | Loại | Smoke | Cách chạy | Nền tảng | Auto test / Căn cứ |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| TC-TEC-01 | SPB-TEC-01 / AC1 | Tỉ lệ viewport xấp xỉ 9:16 | Mở được project.godot | Đọc `display/window/size/viewport_width` và `viewport_height`; tính w/h | Độ lệch so với 9/16 ≤ 1% | Hiện tại 941×1672 (0,5628). Đạt: 720×1280, 1080×1920. Không đạt: 1000×1700 | Cao | Biên | x | Tự động | Godot headless | `qa_spec/tests/test_tec_project_settings.gd::test_viewport_ratio`; căn cứ project.godot:20-21 |
| TC-TEC-02 | SPB-TEC-01 / AC1 | Orientation là portrait | Như trên | Đọc `display/window/handheld/orientation` | Giá trị thuộc nhóm dọc (1 portrait, 3 reverse portrait, 5 sensor portrait). Không phải 0, 2, 4, 6 | Hiện tại = 1 | Cao | Chức năng | x | Tự động | Godot headless | `test_tec_project_settings.gd::test_orientation_portrait`; căn cứ project.godot:26 |
| TC-TEC-03 | SPB-TEC-01 / AC1 | Stretch mode phù hợp mobile | Như trên | Đọc `display/window/stretch/mode` và `aspect` | mode thuộc canvas_items hoặc viewport; aspect thuộc keep, expand, keep_width, keep_height. Không phải disabled | Hiện tại canvas_items + keep | TB | Chức năng | | Tự động | Godot headless | `test_tec_project_settings.gd::test_stretch_mode`; căn cứ project.godot:24-25 |
| TC-TEC-04 | SPB-TEC-01 / AC1 | Chạy ở cửa sổ 9:16 hiển thị đủ khung | Build editor chạy được | Chạy project (F5); quan sát cửa sổ 470×836 | Khung đúng dọc, không viền thừa, không lệch, nền phủ kín | window override 470×836 | Cao | Chức năng | | Manual | Editor desktop | Chụp màn hình làm bằng chứng |
| TC-TEC-05 | SPB-TEC-01 / AC2 | Tỉ lệ 19.5:9 không cắt phần quan trọng | Có HUD/khu chiến đấu (hoặc scene hiện tại) | Đặt cửa sổ 1080×2340 hoặc emulator 19.5:9; chạy | Vùng quan trọng không bị cắt; thanh đen (letterbox) nếu có thì đối xứng | 1080×2340 | Cao | Biên | | Manual | Emulator/thiết bị | Chụp màn hình |
| TC-TEC-06 | SPB-TEC-01 / AC2 | Tỉ lệ 4:3 (dọc 3:4) không cắt | Như trên | Cửa sổ 1536×2048; chạy | Không cắt phần quan trọng, không méo | 1536×2048 | TB | Biên | | Manual | Emulator/tablet | Chụp màn hình |
| TC-TEC-07 | SPB-TEC-01 / AC1 | Xoay ngang thiết bị vẫn giữ dọc | Chạy trên Android/emulator | Xoay thiết bị sang ngang, rồi ngược lại | Game không xoay ngang (hoặc xử lý nhất quán theo thiết kế) | Android 1 máy | TB | Âm | | Manual | Thiết bị/emulator | Video ngắn |
| TC-TEC-08 | SPB-TEC-01 / DoD2 | Scene chính nạp và chạy được | project.godot có main_scene | Nạp main_scene, instantiate, add vào cây, chạy 5 frame | Nạp không lỗi, node hợp lệ sau 5 frame. Cảnh báo console kiểm thêm bằng grep output | `application/run/main_scene` | Cao | Smoke | x | Tự động | Godot headless | `test_tec_project_settings.gd::test_main_scene_loads`; căn cứ project.godot:14 |
| TC-TEC-09 | SPB-TEC-01 / task | README ghi cách chạy dự án | – | Mở README ở gốc project | Có hướng dẫn mở, chạy, chạy test, yêu cầu Godot 4.7 | – | TB | Chức năng | | Kiểm code | Godot editor | Hiện chưa thấy README ở gốc project |
| TC-TEC-10 | SPB-TEC-02 / AC1 | Đổi giá trị trong game_config.json được áp dụng | Autoload `Config` và `data/game_config.json` có | Đặt `drop.gold` từ A sang B; chạy lại (không sửa script) | `Config` trả B ở lần chạy sau | A=10, B=25 (tên key giả định) | Cao | Chức năng | x | Tự động (chờ code) | Godot headless | Chờ TEC-02; `qa_spec/tests/test_tec_config.gd` (chưa viết) |
| TC-TEC-11 | SPB-TEC-02 / AC2 | JSON sai cú pháp: báo lỗi và dùng mặc định | Config loader có | Ghi file `{"drop": ` (cụt); khởi động loader | Có log lỗi nêu rõ file và nguyên nhân; trả giá trị mặc định; không crash | File cụt, thừa dấu phẩy, UTF-8 BOM | Cao | Âm | x | Tự động (chờ code) | Godot headless | Chờ TEC-02; `test_tec_config.gd` |
| TC-TEC-12 | SPB-TEC-02 / AC2 | File config thiếu hoặc rỗng 0 byte | Như trên | (a) xoá file; (b) file 0 byte; (c) chỉ có `{}` | Cả ba đều dùng mặc định, có log; không crash | 3 tình huống | Cao | Âm | | Tự động (chờ code) | Godot headless | Chờ TEC-02; `test_tec_config.gd` |
| TC-TEC-13 | SPB-TEC-02 / AC2 | Key thiếu, sai kiểu, giá trị âm: mặc định theo từng key | Như trên | Cho `drop.gold` = "abc", `battle.engage_range` = -5, bỏ `economy.upgrade_base`; nạp | Chỉ key hỏng dùng mặc định (kèm log từng key); key hợp lệ giữ nguyên | chuỗi thay số, âm, null, thiếu key | TB | Biên | | Tự động (chờ code) | Godot headless | Chờ TEC-02; `test_tec_config.gd` |
| TC-TEC-14 | SPB-TEC-02 / task | Cây thư mục đúng chuẩn | – | Liệt kê thư mục gốc | Có `core/ characters/ enemies/ map/ ui/ audio/ data/ tools/` | 8 thư mục | TB | Chức năng | | Kiểm code | Godot editor | Hiện mới có `assets/` và `tools/`; chưa có các thư mục còn lại |
| TC-TEC-15 | SPB-TEC-02 / DoD4 | Không hard-code số cân bằng trong script | Có script game | Grep hằng số cân bằng (HP, sát thương, giá, tỉ lệ rơi, hệ số) trong `*.gd` | Mọi số cân bằng đọc từ `data/`; ngoại lệ hiển thị (như hệ số parallax) phải được liệt kê và PO duyệt | – | TB | Chức năng | | Kiểm code | Godot editor | Đã thấy: [main_bg.gd:12-16](../../../assets/ui/main/main_bg.gd) hệ số 0.3/1.0/1.5 viết cứng (cần PO quyết thuộc cân bằng hay hiển thị) |
| TC-TEC-16 | SPB-TEC-04 / AC1 | Nạp skeleton Spine mẫu và chạy animation | Có runtime `spine-godot` hợp Godot 4.7; skeleton mẫu (Q15) | Nạp skeleton vào scene; phát animation idle, run, attack; chạy ở Mobile renderer | Animation chạy mượt, đúng, không lỗi console | 1 skeleton mẫu | Cao | Smoke | x | Manual | Godot 4.7 Mobile | Ghi phiên bản runtime, video ngắn |
| TC-TEC-17 | SPB-TEC-04 / AC1 | Đổi skin/slot biểu cảm khi chạy | TC-TEC-16 đạt | Gọi đổi skin và đổi attachment slot (mắt/miệng) lúc chạy | Biểu cảm đổi đúng, không nhấp nháy, không rò tài nguyên | 2 skin, 3 biểu cảm | Cao | Chức năng | | Manual | Godot 4.7 Mobile | Video ngắn |
| TC-TEC-18 | SPB-TEC-04 / AC2 | Đo FPS với 20 skeleton cùng lúc | TC-TEC-16 đạt; máy tầm trung hoặc emulator | Sinh 20 skeleton, chạy 60 giây, đo FPS trung bình và 1% low | Có số FPS thật kèm tên thiết bị; nếu < 60 thì có phương án dự phòng | 20 skeleton, 60 giây | Cao | Hiệu năng | | Manual | Thiết bị tầm trung | Số liệu thô + ảnh Profiler |
| TC-TEC-19 | SPB-TEC-04 / Output | `docs/spine-spike.md` có kết luận Go/No-Go | Đã chạy spike | Mở file | Có kết luận Go/No-Go rõ; số FPS thật + thiết bị; phương án dự phòng nếu No-Go (AnimationPlayer/cut-out) | – | Cao | Chức năng | | Kiểm code | Godot editor | Hiện chưa có `docs/` |
| TC-TEC-20 | SPB-TEC-04 / Q15 | Thiếu giấy phép/runtime Spine: kết luận có điều kiện, repo không hỏng | Chưa có giấy phép hoặc runtime | Gỡ plugin Spine, mở project và chạy scene chính | Project vẫn mở/chạy được; spike ghi rõ "kết luận có điều kiện" | – | TB | Âm | | Kiểm code | Godot editor | Ghi trong spine-spike.md |

## 3. CORE – Core Idle Loop (38 case)

Tên key config trong case là **giả định** (Q18). Quy ước: `R` = tầm kích hoạt chiến đấu (`battle.engage_range`), `T` = thời gian hồi sinh tối đa.

| ID | PBI/AC | Tiêu đề | Tiền điều kiện | Bước | Kết quả mong đợi | Dữ liệu test | Ưu tiên | Loại | Smoke | Cách chạy | Nền tảng | Auto test / Căn cứ |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| TC-CORE-01 | SPB-CORE-01 / AC1 | Không có quái: đội tiến sang phải liên tục | Scene hành quân, 0 quái | Chạy 300 frame; ghi x của đội mỗi frame | x tăng đơn điệu, trạng thái luôn Marching | 5 placeholder, 300 frame | Cao | Chức năng | x | Tự động (chờ code) | Godot headless | `qa_spec/tests/test_core_march.gd` (chưa viết) |
| TC-CORE-02 | SPB-CORE-01 / AC1 | Phát tín hiệu cuộn khi Marching, dừng khi Fighting | Như trên | Chạy Marching 60 frame, rồi ép Fighting 60 frame; đếm tín hiệu cuộn | Có tín hiệu mỗi frame khi Marching; 0 tín hiệu khi Fighting | 60+60 frame | Cao | Chuyển trạng thái | | Tự động (chờ code) | Godot headless | `test_core_march.gd` |
| TC-CORE-03 | SPB-CORE-01 / AC2 | Quái vào tầm: Marching → Fighting (biên R) | 1 quái đứng yên | Đặt khoảng cách tới quái = R+1, R, R-1 | R+1: vẫn Marching. R và R-1: chuyển Fighting (biên R theo quy ước "≤ R là trong tầm") | R từ config | Cao | Biên | x | Tự động (chờ code) | Godot headless | `test_core_march.gd` |
| TC-CORE-04 | SPB-CORE-01 / AC3 | Hết quái: Fighting → Marching | Đang Fighting, còn 1 quái | Giết quái cuối | Về Marching trong ≤ 1 giây, đội đi tiếp | 1 quái | Cao | Chuyển trạng thái | | Tự động (chờ code) | Godot headless | `test_core_march.gd` |
| TC-CORE-05 | SPB-CORE-01 / AC3 | Hai quái chết cùng frame hoặc ngay frame vừa dừng: không kẹt Fighting | Có 2 quái trong tầm | (a) giết cả 2 trong cùng frame; (b) giết quái đúng frame đội vừa vào Fighting | Về Marching; không kẹt; không phát tín hiệu hai lần | 2 quái | Cao | Chuyển trạng thái | | Tự động (chờ code) | Godot headless | `test_core_march.gd` |
| TC-CORE-06 | SPB-CORE-01 / AC2-3 | Chuyển trạng thái không hợp lệ bị chặn | – | Ép Fighting khi 0 quái; ép Marching khi còn quái trong tầm | Máy trạng thái tự về đúng trạng thái theo điều kiện, không crash | – | TB | Âm | | Tự động (chờ code) | Godot headless | `test_core_march.gd` |
| TC-CORE-07 | SPB-CORE-01 / AC1 | Đội đi mượt, không trượt chân so với nền | Có CORE-01 và MAP-01 | Chạy 2 phút, quan sát nhân vật và nền | Không giật, không trượt chân rõ rệt; cảm giác "đang đi" | – | TB | Chức năng | | Manual | Thiết bị/emulator | Video |
| TC-CORE-08 | SPB-CORE-02 / AC1 | Tank hút đòn | Đội đủ 5 vai trò, 1 quái | Chạy N=1000 lượt quái chọn mục tiêu (seed cố định) | Tank bị nhắm với tỉ lệ ≥ ngưỡng config (giả định ≥ 50%) | seed 12345, N=1000 | Cao | Chức năng | | Tự động (chờ code) | Godot headless | `qa_spec/tests/test_core_combat.gd` (chưa viết) |
| TC-CORE-09 | SPB-CORE-02 / AC1 | Công thức sát thương DPS (biên ATK/DEF) | Config chỉ số test | Tính sát thương với ATK<DEF, ATK=DEF, ATK>DEF, DEF=0 | Theo công thức; ATK≤DEF cho sát thương tối thiểu 1 (giả định Q-S1b); không âm | ATK 10/DEF 20; 10/10; 20/10; 10/0 | Cao | Biên | | Tự động (chờ code) | Godot headless | `test_core_combat.gd` |
| TC-CORE-10 | SPB-CORE-02 / AC1 | Support hồi máu: không vượt maxHP, không hồi người đã gục | Đồng đội bị thương | Hồi khi HP = max-1, = max, và khi mục tiêu đã gục | HP ≤ maxHP; người gục không được hồi | HP 99/100, 100/100, 0/100 | TB | Biên | | Tự động (chờ code) | Godot headless | `test_core_combat.gd` |
| TC-CORE-11 | SPB-CORE-02 / AC1 | Buff có thời hạn, không cộng dồn vượt trần | Có nhân vật Buff | Buff 3 lần liên tiếp; chờ hết hạn | Cộng dồn không vượt trần config; hết hạn trả về chỉ số gốc | trần x2 (giả định) | TB | Biên | | Tự động (chờ code) | Godot headless | `test_core_combat.gd` |
| TC-CORE-12 | SPB-CORE-02 / AC1 | Speed gây choáng có thời hạn | Có nhân vật Speed | Gây choáng quái T giây | Quái mất lượt trong T giây rồi hành động lại; choáng chồng không kéo dài vô hạn | T=2 giây | TB | Chuyển trạng thái | | Tự động (chờ code) | Godot headless | `test_core_combat.gd` |
| TC-CORE-13 | SPB-CORE-02 / AC2 | HP về 0: gục, trận tiếp tục; HP không âm | Còn ≥ 1 đồng đội | Gây sát thương = HP-1, = HP, = HP+1 | HP-1: còn sống HP=1. HP và HP+1: gục, HP = 0 (không âm), các đồng đội tiếp tục | HP 100 | Cao | Biên | x | Tự động (chờ code) | Godot headless | `test_core_combat.gd` |
| TC-CORE-14 | SPB-CORE-02 / AC2 | Nhân vật gục không còn bị nhắm và không hành động | Có nhân vật gục | Chạy 100 frame | Quái không nhắm người gục; người gục không tấn công/hồi | – | Cao | Chức năng | | Tự động (chờ code) | Godot headless | `test_core_combat.gd` |
| TC-CORE-15 | SPB-CORE-02 / AC3 | Cả đội gục: hồi sinh nhẹ rồi quay lại đánh | Cả 5 nhân vật gục | Chờ ≤ T giây | Cả đội hồi sinh (HP đầy), trận tiếp tục | T từ config | Cao | Chuyển trạng thái | | Tự động (chờ code) | Godot headless | `test_core_combat.gd` |
| TC-CORE-16 | SPB-CORE-02 / AC3 | Hồi sinh không phạt nặng | Có ví Vàng | Ghi ví trước và sau khi cả đội gục và hồi sinh | Vàng và tiến trình không giảm (giả định Q17) | ví 500 | Cao | Chức năng | | Tự động (chờ code) | Godot headless | `test_core_combat.gd` |
| TC-CORE-17 | SPB-CORE-02 / AC2-3 | Cả đội và quái cùng chết đúng một tick | 1 nhân vật còn 1 HP, 1 quái còn 1 HP | Cho hai bên gây sát thương chí mạng cùng tick | Không crash, không kẹt; kết quả xác định (hồi sinh, quái chết) và rơi Vàng đúng 1 lần | – | TB | Âm | | Tự động (chờ code) | Godot headless | `test_core_combat.gd` |
| TC-CORE-18 | SPB-CORE-02 / task | Chỉ số HP/ATK/DEF đọc từ config | Config test | Đổi ATK trong config; chạy lại | Sát thương đổi theo; không sửa script | ATK 10 sang 30 | Cao | Chức năng | | Tự động (chờ code) | Godot headless | `test_core_combat.gd` |
| TC-CORE-19 | SPB-CORE-02 / task | Config chỉ số cực đoan: không crash | Config test | HP=0, ATK âm, DEF=1e9, HP=1e18 | Giá trị được kẹp về dải hợp lệ + log; không crash, không chia 0 | 4 bộ giá trị | TB | Âm | | Tự động (chờ code) | Godot headless | `test_core_combat.gd` |
| TC-CORE-20 | SPB-CORE-02 / task | Mô phỏng tăng tốc tương đương 10 phút: không lỗi, node ổn định | Mô phỏng headless | Chạy vòng chiến đấu tăng tốc ≈ 36.000 frame; đếm node đầu/giữa/cuối | Không lỗi; số node cuối ≤ số node đầu + ngưỡng nhỏ | 36.000 frame | Cao | Hiệu năng | | Tự động (chờ code) | Godot headless | `test_core_soak.gd` (chưa viết) |
| TC-CORE-21 | SPB-CORE-02 / task | Chạy thật 10 phút: FPS và console sạch | Bản chạy trên thiết bị/emulator | Chạy 10 phút; đo FPS và xem console | FPS ≥ 60 (NFR); không lỗi/cảnh báo mới | 10 phút | Cao | Hiệu năng | | Manual | Thiết bị tầm trung | Số FPS + ảnh Profiler |
| TC-CORE-22 | SPB-CORE-02 / AC1 | Cảm giác chiến đấu: nhận ra vai trò từng nhân vật | Có CORE-02 | Xem 2 phút combat | PO phân biệt được Tank/DPS/Support/Buff/Speed qua hành vi và hiệu ứng | – | TB | Chức năng | | Manual | Thiết bị/emulator | Ghi chú PO + video |
| TC-CORE-23 | SPB-CORE-03 / AC1 | Quái chết rơi Vàng đúng lượng và cộng vào ví | Config drop.gold=G | Giết 1 quái | Ví tăng đúng G; một lần | G=10 | Cao | Chức năng | x | Tự động (chờ code) | Godot headless | `qa_spec/tests/test_core_economy.gd` (chưa viết) |
| TC-CORE-24 | SPB-CORE-03 / AC2 | Đổi lượng rơi trong config thì lượng rơi đổi | Như trên | Đổi G 10 sang 25; giết 1 quái | Ví tăng 25 | 10, 25 | Cao | Chức năng | | Tự động (chờ code) | Godot headless | `test_core_economy.gd` |
| TC-CORE-25 | SPB-CORE-03 / AC1 | Biên lượng rơi: 0, 1, rất lớn | Config test | G=0, G=1, G=2^53 | Ví đúng, không tràn, không âm | 0, 1, 9007199254740992 | TB | Biên | | Tự động (chờ code) | Godot headless | `test_core_economy.gd` |
| TC-CORE-26 | SPB-CORE-03 / AC1 | Tín hiệu chết phát 2 lần: chỉ rơi 1 lần | Quái chết | Phát tín hiệu chết 2 lần | Chỉ cộng 1 lần | – | Cao | Âm | | Tự động (chờ code) | Godot headless | `test_core_economy.gd` |
| TC-CORE-27 | SPB-CORE-03 / AC1 (Q1) | Cờ Công đức tắt thì ví Công đức không đổi; bật thì cộng | Cờ trong config | Giết quái với cờ tắt, rồi bật | Tắt: Công đức không đổi. Bật: tăng theo config | – | TB | Chức năng | | Tự động (chờ code) | Godot headless | `test_core_economy.gd` |
| TC-CORE-28 | SPB-CORE-03 / AC1 | Vàng tự cộng, không cần chạm | Bản chạy được | Giết quái, quan sát | Vàng bay/cộng tự động vào HUD, không cần thao tác | – | TB | Chức năng | | Manual | Thiết bị/emulator | Video |
| TC-CORE-29 | SPB-CORE-04 / AC1 | Trúng đòn: hiện chữ số bay rồi biến mất | Có label pool | Gây 1 đòn | Hiện số sát thương, bay lên, biến mất sau thời gian config | – | Cao | Chức năng | | Tự động (chờ code) | Godot headless | `qa_spec/tests/test_core_floating_text.gd` (chưa viết) |
| TC-CORE-30 | SPB-CORE-04 / AC1 | Object Pool: tái dùng instance, node không tăng | Như trên | Hiển thị 1000 chữ số lần lượt | Số node không tăng quá cỡ pool; instance được tái dùng | 1000 lần | Cao | Hiệu năng | | Tự động (chờ code) | Godot headless | `test_core_floating_text.gd` |
| TC-CORE-31 | SPB-CORE-04 / AC1 | Pool cạn trong 1 frame: không crash, không rò | Như trên | Hiển thị 200 chữ số trong 1 frame (> cỡ pool) | Pool mở rộng hoặc bỏ qua theo thiết kế; không crash; sau khi hết hạn node trở về pool | 200 | TB | Âm | | Tự động (chờ code) | Godot headless | `test_core_floating_text.gd` |
| TC-CORE-32 | SPB-CORE-04 / AC2 | Rút gọn số: các giá trị thường | Hàm `format_number` | Gọi với các giá trị bên phải | Trả đúng chuỗi (theo Q16 giả định) | 0→"0"; 1→"1"; 999→"999"; 1000→"1K"; 1001→"1K"; 1500→"1.5K"; 9999→"9.9K"; 10000→"10K" | Cao | Biên | x | Tự động (chờ code) | Godot headless | `test_core_floating_text.gd` |
| TC-CORE-33 | SPB-CORE-04 / AC2 | Rút gọn số: biên chuyển đơn vị | Như trên | Gọi với các giá trị bên phải | Không bao giờ ra "1000K"/"1000M" | 999999→"999.9K"; 1000000→"1M"; 999999999→"999.9M"; 1000000000→"1B" | Cao | Biên | | Tự động (chờ code) | Godot headless | `test_core_floating_text.gd` |
| TC-CORE-34 | SPB-CORE-04 / AC2 | Rút gọn số: giá trị cực đoan | Như trên | Gọi với 1e15, 9223372036854775807, -5, NaN, INF | Không crash; chuỗi hợp lệ (số âm có dấu "-"; NaN/INF ra giá trị an toàn theo thiết kế) | 5 giá trị | TB | Âm | | Tự động (chờ code) | Godot headless | `test_core_floating_text.gd` |
| TC-CORE-35 | SPB-CORE-04 / AC2 | Chuỗi rút gọn không tràn khung | Như trên | Quét 1 đến 1e18 theo bậc 10 và các biên | Độ dài chuỗi ≤ 7 ký tự (giả định) với mọi giá trị | Dải 1..1e18 | TB | Biên | | Tự động (chờ code) | Godot headless | `test_core_floating_text.gd` |
| TC-CORE-36 | SPB-CORE-04 / AC1-2 | Số bay đọc được, không che quá nhiều khu chiến đấu | 5 nhân vật đánh cùng lúc | Xem 2 phút combat | Số dễ đọc, không che quái/nhân vật quá nhiều | – | TB | Chức năng | | Manual | Thiết bị/emulator | Ảnh chụp lúc đông số nhất |
| TC-CORE-37 | SPB-CORE-04 / task | Không rò node sau 10 phút chữ bay | Mô phỏng | Chạy tăng tốc ≈ 36.000 frame với chữ bay liên tục; đếm node | Node cuối ≤ node đầu + ngưỡng nhỏ | 36.000 frame | Cao | Hiệu năng | | Tự động (chờ code) | Godot headless | `test_core_soak.gd` |
| TC-CORE-38 | SPB-CORE-03/04 / DoD5 | Đường nóng không `instantiate()`/`queue_free()` mỗi lần | Có code chữ bay, Vàng | Rà code chỗ hiển thị chữ bay và sinh Vàng | Dùng pool; không tạo/huỷ node mỗi hit | – | TB | Chức năng | | Kiểm code | Godot editor | Chờ code |

## 4. MAP – Môi trường (12 case)

Code đã có: [main_bg.gd](../../../assets/ui/main/main_bg.gd), [main_bg.tscn](../../../assets/ui/main/main_bg.tscn), [road_scroll.gdshader](../../../assets/ui/main/road_scroll.gdshader), [layout.json](../../../assets/ui/main/layout.json).

| ID | PBI/AC | Tiêu đề | Tiền điều kiện | Bước | Kết quả mong đợi | Dữ liệu test | Ưu tiên | Loại | Smoke | Cách chạy | Nền tảng | Auto test / Căn cứ |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| TC-MAP-01 | SPB-MAP-01 / AC1 | 3 lớp có hệ số tốc độ khác nhau, xa chậm hơn gần | Nạp main_bg.tscn | Đọc `layer_factors` | Có đủ City, Road, Foreground; City < Road < Foreground | Hiện tại 0.3 / 1.0 / 1.5 | Cao | Chức năng | x | Tự động | Godot headless | `qa_spec/tests/test_map_parallax.gd::test_layer_factors_depth`; căn cứ main_bg.gd:12-16 |
| TC-MAP-02 | SPB-MAP-01 / AC1 | Tốc độ mỗi lớp = tốc độ đường × hệ số / rộng tile | Scene đã _ready | Đọc `speed_tiles` trong ShaderMaterial từng lớp | Khớp công thức, sai số 0,0005 | speed 400: City ≈ 0.0638, Road ≈ 1.905, Foreground ≈ 0.319 (theo kích thước texture thực) | Cao | Chức năng | x | Tự động | Godot headless | `test_map_parallax.gd::test_speed_matches_formula`; căn cứ main_bg.gd:25-36 |
| TC-MAP-03 | SPB-MAP-01 / AC1 | `repeats` khớp kích thước node và layout.json | Như trên | Đọc `repeats`, `layer.size.x`, texture width, layout.json | repeats = rộng node / rộng tile cho từng lớp; Road tile_width trong layout.json = rộng texture Road | 941 / 210 = 4.4809 | TB | Chức năng | | Tự động | Godot headless | `test_map_parallax.gd::test_repeats_match_layout`; căn cứ layout.json |
| TC-MAP-04 | SPB-MAP-01 / AC1 | `set_scrolling(false)` dừng mọi lớp; `true` khôi phục | Như trên | Gọi `set_scrolling(false)`, đọc tốc độ; gọi `set_scrolling(true)`, đọc lại | false: cả 3 lớp speed_tiles = 0. true: trở lại giá trị công thức | – | Cao | Chuyển trạng thái | x | Tự động | Godot headless | `test_map_parallax.gd::test_set_scrolling`; căn cứ main_bg.gd:40-42 |
| TC-MAP-05 | SPB-MAP-01 / AC1 | Tốc độ cuộn biên: 0, âm, rất lớn, đặt trước _ready | Nạp scene | (a) speed=0; (b) -400; (c) 1e6; (d) đặt 123 trước khi add vào cây | Không crash; mọi giá trị hữu hạn; khớp công thức. (d): sau _ready dùng 123. Hành vi âm chưa có trong spec nên chỉ ghi nhận | 0, -400, 1000000, 123 | TB | Biên | | Tự động | Godot headless | `test_map_parallax.gd::test_speed_boundaries`; căn cứ main_bg.gd:6-9, 26 |
| TC-MAP-06 | SPB-MAP-01 / AC2 | Cả 3 lớp bật `texture_repeat` | Nạp scene | Đọc `texture_repeat` từng lớp | = ENABLED (shader yêu cầu để lặp liền mạch) | 3 lớp | Cao | Chức năng | | Tự động | Godot headless | `test_map_parallax.gd::test_texture_repeat_enabled`; căn cứ road_scroll.gdshader:2, main_bg.tscn:40,49,59 |
| TC-MAP-07 | SPB-MAP-01 / task | Thiếu material/texture ở 1 lớp: bỏ qua lớp đó, lớp khác vẫn chạy | Nạp scene | Gỡ material của City; đổi `scroll_speed_px` | Không crash; Road và Foreground cập nhật theo tốc độ mới; City bị bỏ qua | – | TB | Âm | | Tự động | Godot headless | `test_map_parallax.gd::test_missing_material_tolerated`; căn cứ main_bg.gd:30-31 |
| TC-MAP-08 | SPB-MAP-01 / AC1 | Không khe hở ở biên tile của 3 lớp | Bản chạy được | Chạy, chụp ảnh ở nhiều thời điểm; phóng to biên tile của mỗi lớp | Không thấy khe, đường nối, nhấp nháy ở biên tile | 3 lớp, ≥ 10 ảnh | Cao | Chức năng | x | Manual | Thiết bị/emulator | Ảnh chụp phóng to |
| TC-MAP-09 | SPB-MAP-01 / AC2 | Cuộn liên tục 30 phút: liền mạch, không giật | Bản chạy được | Treo 30 phút; xem định kỳ | Vòng lặp vẫn liền mạch, không giật hay nhảy sau khi treo lâu (shader dùng `fract(TIME * speed)`) | 30 phút | TB | Hiệu năng | | Manual | Thiết bị/emulator | Video đoạn đầu và đoạn cuối |
| TC-MAP-10 | SPB-MAP-01 / task | Nhận tín hiệu cuộn từ CORE-01 | CORE-01 xong | Cho đội Marching rồi Fighting | Marching: nền cuộn. Fighting: nền đứng yên (gọi `set_scrolling`) | – | Cao | Chuyển trạng thái | | Tự động (chờ code) | Godot headless | Chờ CORE-01. Hiện [main_bg.gd](../../../assets/ui/main/main_bg.gd) chưa có chỗ nhận tín hiệu, chỉ có `set_scrolling()` |
| TC-MAP-11 | SPB-MAP-01 / NFR | FPS ≥ 60 khi cuộn 3 lớp | Bản chạy được | Chạy 5 phút, đo FPS | FPS ≥ 60 (trung bình và 1% low) | 5 phút | Cao | Hiệu năng | | Manual | Thiết bị tầm trung | Số FPS + ảnh Profiler |
| TC-MAP-12 | SPB-MAP-01 / TEC-01 | Nền phủ kín ở 19.5:9 và 4:3 | Bản chạy được | Chạy ở 1080×2340 và 1536×2048 | Không lộ vùng trống/giật ở mép; letterbox (nếu có) đối xứng | 2 tỉ lệ | TB | Biên | | Manual | Emulator/thiết bị | Ảnh chụp |

## 5. Phân bổ Smoke (14 case)

- **TEC (5):** TC-TEC-01, 08, 10, 11, 16
- **CORE (5):** TC-CORE-01, 03, 13, 23, 32
- **MAP (4):** TC-MAP-01, 02, 04, 08 (TC-MAP-10 nên được nâng lên Smoke khi CORE-01 xong; hiện chưa tính)

## 6. Phát hiện sơ bộ khi thiết kế case (đọc code, chưa chạy, **chưa phải Fail**)

| # | Quan sát | Căn cứ | Việc cần làm |
|---|---|---|---|
| O1 | Hệ số parallax 0.3/1.0/1.5 viết cứng trong script, trái DoD mục 4 nếu coi là số cân bằng | main_bg.gd:12-16 | PO quyết định có chuyển sang `data/` hay không (TC-TEC-15) |
| O2 | `main_bg.gd` chưa có kết nối nhận tín hiệu cuộn từ CORE-01 (task của MAP-01) | main_bg.gd:40-42 | Theo dõi qua TC-MAP-10 khi CORE-01 xong |
| O3 | Viewport 941×1672 khác đề xuất 720×1280 của sprint backlog nhưng vẫn ≈ 9:16 | project.godot:20-21 | Không cần sửa; ghi nhận |
| O4 | Chưa thấy README ở gốc project và chưa có `data/`, `core/`… | cây thư mục | TC-TEC-09, 14 sẽ báo Fail nếu đến cuối sprint vẫn thiếu |
| O5 | Rút gọn số có bẫy làm tròn 999.999 thành "1000K" | – | TC-CORE-33; chốt Q16 trước khi code |
