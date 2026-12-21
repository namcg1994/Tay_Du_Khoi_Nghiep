# Prompt chương 9 (Kim Bình Phủ → Tam Tê Đại Vương)

Đính kèm SRC_ChuotTieuYeu_Concept_v01.png + SRC_MeoTieuYeu_RunSheet_v01.png làm ảnh tham chiếu style. 4 quái đầu xếp 1 hàng 4 khung. Boss cuối là ba anh em tê giác Tích Hàn, Tích Thử, Tích Trần chạy chung một sprite, lưới 2x2.

Lưu ý: kế hoạch Mùa 1 chỉ có 8 chương. Chương 9 là mình tự thiết kế, lấy tích Kim Bình Phủ: ba yêu tê giác giả làm Phật để ăn trộm dầu đèn trong hội hoa đăng. Phiên bản công sở là Phòng Sự Kiện.

## Tiểu Yêu Đèn Lồng

`tieu_yeu_den_long`: quái thường ch.9, loại 'đông' (nhỏ, yếu, nhiều), ải 9-1 đến 9-9, thay Chuột Thực Tập

```
2D game character sprite for a mobile idle RPG, comedic 'Journey to the West x modern office' theme. Chibi proportions: big head about 40% of total height, short body and limbs, oversized hands and feet. Clean cartoon cel shading with 2 tones per colour plus a soft highlight, no painterly texture. Thick uniform outline 3-4 px in warm dark brown (#3B2318), NEVER pure black. Signature red cloth headband with a gold auspicious-cloud ornament and a red tassel on one side, accents of purple and lime green. Office gag props: lanyard with purple ID badge, sticky notes. Eager, wide-eyed event-intern grin, funny not scary. Same art style as the attached reference rat and cat minions (style only, not their species).

CHARACTER: 'Tieu Yeu Den Long' - a small skinny anthropomorphic rhino calf imp with blue-grey skin, one tiny stubby nose horn, small round ears and a thin tail, scrappy and hurried. Lantern festival event intern: red event polo shirt with a gold trim, a round red paper lantern with a soft warm glow hanging from a short stick held up in the front hand, a roll of event tickets at the belt, ID badge on a lanyard. Common minion enemy.

Plain flat light gray background (#D9D9D9), no scenery. Any lantern glow, frost, steam or dust stay compact and attached to the character or its props, no loose floating particles, no smoke clouds, no loose snowflakes or dust clouds.

ONE image containing exactly 4 animation frames of a RUN CYCLE in a single horizontal row (1 row x 4 columns), equal-width cells, generous empty space between frames, no borders, no grid, no text. Aspect ratio 2:1 (2048x1024).

FACING: the character faces and runs toward the LEFT in EVERY frame (three-quarter side view, face pointing left). Never facing right, never facing the camera. Tassel, lantern tassel and tail trail toward the RIGHT.

Frame 1 CONTACT: front (left) foot heel touches ground, back leg extended, opposite arm forward. Frame 2 DOWN: body lowest, legs passing, slight squash. Frame 3 CONTACT mirrored: other foot forward, arms swapped. Frame 4 UP: body highest, feet nearly off the ground, slight stretch. Seamless loop 4 -> 1, slight forward lean to the LEFT.

CONSISTENCY: identical design, colours, outfit, props and proportions in all 4 frames; same scale and camera angle; feet on the same baseline in every cell; character centred in each cell; lantern stick always in the same front hand; only the pose changes. Small soft oval ground shadow under each frame.
```

Negative:

```
facing right, front view, back view, mirrored frames, different outfit between frames, missing lantern, readable text, extra limbs, extra fingers, inconsistent colours, different sizes, cropped body, floating particles, smoke clouds, watermark, scenery, realistic, 3D render, blurry, pure black outline
```

## Tê Giác Kho Dầu

`te_giac_kho_dau`: quái thường ch.9, loại 'trâu' (to, chậm, máu dày), ải 9-1 đến 9-9, thay Mèo Quản Lý

```
2D game character sprite for a mobile idle RPG, comedic 'Journey to the West x modern office' theme. Chibi proportions: big head about 40% of total height, short body and limbs, oversized hands and feet. Clean cartoon cel shading with 2 tones per colour plus a soft highlight, no painterly texture. Thick uniform outline 3-4 px in warm dark brown (#3B2318), NEVER pure black. Signature red cloth headband with a gold auspicious-cloud ornament and a red tassel on one side, accents of purple and lime green. Office gag props: lanyard with purple ID badge, sticky notes. Grumpy, greedy warehouse-keeper scowl, funny not scary. Same art style as the attached reference rat and cat minions (style only, not their species).

CHARACTER: 'Te Giac Kho Dau' - a chunky heavy anthropomorphic rhino demon with thick grey skin plates, one big nose horn, wide and heavy body about 1.15x the size of a minion, slow but powerful stomping run. Lamp-oil warehouse keeper: brown work overalls with oil stains, a small golden oil jar hugged in front with both arms (sealed lid, no spills), a key ring at the belt, ID badge on a lanyard. Common minion enemy.

Plain flat light gray background (#D9D9D9), no scenery. Any lantern glow, frost, steam or dust stay compact and attached to the character or its props, no loose floating particles, no smoke clouds, no loose snowflakes or dust clouds.

ONE image containing exactly 4 animation frames of a RUN CYCLE in a single horizontal row (1 row x 4 columns), equal-width cells, generous empty space between frames, no borders, no grid, no text. Aspect ratio 2:1 (2048x1024).

FACING: the character faces and runs toward the LEFT in EVERY frame (three-quarter side view, face pointing left). Never facing right, never facing the camera. Tassel and tail trail toward the RIGHT.

Frame 1 CONTACT: front (left) foot heel touches ground, back leg extended, opposite arm forward. Frame 2 DOWN: body lowest, legs passing, slight squash. Frame 3 CONTACT mirrored: other foot forward, arms swapped. Frame 4 UP: body highest, small lift (heavy stomping run), slight stretch. Seamless loop 4 -> 1, slight forward lean to the LEFT.

CONSISTENCY: identical design, colours, outfit, props and proportions in all 4 frames; same scale and camera angle; feet on the same baseline in every cell; character centred in each cell; oil jar always hugged in front with both arms; only the pose changes. Small soft oval ground shadow under each frame.
```

Negative:

```
facing right, front view, back view, mirrored frames, different outfit between frames, missing oil jar, readable text, extra limbs, extra fingers, inconsistent colours, different sizes, cropped body, floating particles, smoke clouds, watermark, scenery, realistic, 3D render, blurry, pure black outline
```

## Tê Non Chuyển Phát

`te_non_chuyen_phat`: quái thường ch.9, loại 'nhanh' (gầy, chạy nhanh), ải 9-1 đến 9-9, thay Chuột Deadline thường

```
2D game character sprite for a mobile idle RPG, comedic 'Journey to the West x modern office' theme. Chibi proportions: big head about 40% of total height, short body and limbs, oversized hands and feet. Clean cartoon cel shading with 2 tones per colour plus a soft highlight, no painterly texture. Thick uniform outline 3-4 px in warm dark brown (#3B2318), NEVER pure black. Signature red cloth headband with a gold auspicious-cloud ornament and a red tassel on one side, accents of purple and lime green. Office gag props: lanyard with purple ID badge, sticky notes. Cheeky, hyper speed-runner grin, funny not scary. Same art style as the attached reference rat and cat minions (style only, not their species).

CHARACTER: 'Te Non Chuyen Phat' - a lean wiry anthropomorphic young rhino demon with light grey skin, a small sharp nose horn, fast aggressive sprint. Express courier for the festival: lime green windbreaker, a red event cap worn backwards over the headband, a stack of three gift boxes tied with ribbon carried under the front arm, a phone strapped to the wrist, ID badge on a lanyard. Common minion enemy.

Plain flat light gray background (#D9D9D9), no scenery. Any lantern glow, frost, steam or dust stay compact and attached to the character or its props, no loose floating particles, no smoke clouds, no loose snowflakes or dust clouds.

ONE image containing exactly 4 animation frames of a RUN CYCLE in a single horizontal row (1 row x 4 columns), equal-width cells, generous empty space between frames, no borders, no grid, no text. Aspect ratio 2:1 (2048x1024).

FACING: the character faces and runs toward the LEFT in EVERY frame (three-quarter side view, face pointing left). Never facing right, never facing the camera. Tassel, cap strap, ribbon ends and tail trail toward the RIGHT.

Frame 1 CONTACT: front (left) foot heel touches ground, back leg extended, opposite arm forward. Frame 2 DOWN: body lowest, legs passing, slight squash. Frame 3 CONTACT mirrored: other foot forward, arms swapped. Frame 4 UP: body highest, feet clearly off the ground (fast sprint), slight stretch. Seamless loop 4 -> 1, slight forward lean to the LEFT.

CONSISTENCY: identical design, colours, outfit, props and proportions in all 4 frames; same scale and camera angle; feet on the same baseline in every cell; character centred in each cell; gift boxes always under the same front arm; only the pose changes. Small soft oval ground shadow under each frame.
```

Negative:

```
facing right, front view, back view, mirrored frames, different outfit between frames, missing gift boxes, readable text, extra limbs, extra fingers, inconsistent colours, different sizes, cropped body, floating particles, smoke clouds, watermark, scenery, realistic, 3D render, blurry, pure black outline
```

## Tê Giác Trưởng Ban Sự Kiện

`te_giac_truong_ban`: Boss Ải (Trưởng Phòng) ch.9, chưa dùng đến khi game có Boss Ải

```
2D game character sprite for a mobile idle RPG, comedic 'Journey to the West x modern office' theme. Chibi proportions: big head about 40% of total height, short body and limbs, oversized hands and feet. Clean cartoon cel shading with 2 tones per colour plus a soft highlight, no painterly texture. Thick uniform outline 3-4 px in warm dark brown (#3B2318), NEVER pure black. Signature red cloth headband with a gold auspicious-cloud ornament and a red tassel on one side, accents of purple and lime green. Office gag props: lanyard with purple ID badge, sticky notes. Bossy, impatient event-director scowl, funny not scary. Same art style as the attached reference rat and cat minions (style only, not their species).

CHARACTER: 'Te Giac Truong Ban' - a big anthropomorphic rhino demon with dark grey armoured skin and a long curved nose horn, about 1.4x the size of a minion, still chibi, confident heavy run. Head of the events committee: maroon blazer with gold lantern-pattern trim over a white shirt, a megaphone in the front hand, a clipboard under the other arm, a headset mic, gold ID badge on a lanyard. Mini-boss ('Truong Phong'): same rhino family as the chapter minions but bigger, more accessories, more confident.

Plain flat light gray background (#D9D9D9), no scenery. Any lantern glow, frost, steam or dust stay compact and attached to the character or its props, no loose floating particles, no smoke clouds, no loose snowflakes or dust clouds.

ONE image containing exactly 4 animation frames of a RUN CYCLE in a single horizontal row (1 row x 4 columns), equal-width cells, generous empty space between frames, no borders, no grid, no text. Aspect ratio 2:1 (2048x1024).

FACING: the character faces and runs toward the LEFT in EVERY frame (three-quarter side view, face pointing left). Never facing right, never facing the camera. Tassel, blazer tails and tail trail toward the RIGHT.

Frame 1 CONTACT: front (left) foot heel touches ground, back leg extended, opposite arm forward. Frame 2 DOWN: body lowest, legs passing, slight squash. Frame 3 CONTACT mirrored: other foot forward, arms swapped. Frame 4 UP: body highest, small lift (heavy run), slight stretch. Seamless loop 4 -> 1, slight forward lean to the LEFT.

CONSISTENCY: identical design, colours, outfit, props and proportions in all 4 frames; same scale and camera angle; feet on the same baseline in every cell; character centred in each cell; megaphone always in the same front hand and clipboard always under the same arm; only the pose changes. Small soft oval ground shadow under each frame.
```

Negative:

```
facing right, front view, back view, mirrored frames, different outfit between frames, missing megaphone, readable text, extra limbs, extra fingers, inconsistent colours, different sizes, cropped body, floating particles, smoke clouds, watermark, scenery, realistic, 3D render, blurry, pure black outline
```

## Tam Tê Đại Vương: Tích Hàn, Tích Thử, Tích Trần (boss 9-10, ba con trong một sprite)

`tam_te_dai_vuong`: Đại Boss ch.9, ải 9-10. Lưới 2x2, 4 khung, mỗi khung có đủ 3 con.

```
2D game character sprite for a mobile idle RPG, comedic 'Journey to the West x modern office' theme. Chibi proportions: big head about 40% of total height, short body and limbs, oversized hands and feet. Clean cartoon cel shading with 2 tones per colour plus a soft highlight, no painterly texture. Thick uniform outline 3-4 px in warm dark brown (#3B2318), NEVER pure black. Signature red cloth headband with a gold auspicious-cloud ornament and a red tassel on one side, accents of purple and lime green. Office gag props: lanyard with purple ID badge, sticky notes. Greedy, scheming demon-king grins, three matching smug looks, funny not scary. Same art style as the attached reference rat and cat minions (style only, not their species).

CHARACTER: 'Tam Te Dai Vuong' - THREE rhino demon king brothers running together as one boss unit, each about 1.4x the size of a minion, still chibi, strong readable silhouettes, slightly staggered so all three faces are visible, the most detailed designs of the chapter. FRONT (left, lowest, slightly ahead): Tich Han, icy pale-blue rhino with a frosted crystal horn, light blue suit with a white fur collar, holding a small frosty fan in the front hand. MIDDLE (centre, slightly behind and higher): Tich Thu, orange-red rhino with a glowing warm horn, orange suit with rolled sleeves, holding a golden oil lamp with a small steady flame. BACK (right, furthest behind): Tich Tran, sandy-brown rhino with a dusty horn, khaki suit with a brown scarf, holding a small golden oil jar. All three wear the red headband with gold cloud ornament like a crown band and gold VIP lanyards. Chapter boss enemy.

Plain flat light gray background (#D9D9D9), no scenery. Any lantern glow, frost, steam or dust stay compact and attached to the character or its props, no loose floating particles, no smoke clouds, no loose snowflakes or dust clouds.

ONE image containing exactly 4 animation frames of a RUN CYCLE arranged in a 2 x 2 grid (2 rows x 2 columns), equal-size cells, generous empty space between cells so the group in one cell never touches another cell, no borders, no grid lines, no text. Square canvas 2048x2048. Read order: top-left = frame 1, top-right = frame 2, bottom-left = frame 3, bottom-right = frame 4.

FACING: the character faces and runs toward the LEFT in EVERY frame (three-quarter side view, face pointing left). Never facing right, never facing the camera. Collars, scarves, ties and tassels trail toward the RIGHT.

Frame 1 CONTACT: front (left) foot heel touches ground, back leg extended, opposite arm forward. Frame 2 DOWN: body lowest, legs passing, slight squash. Frame 3 CONTACT mirrored: other foot forward, arms swapped. Frame 4 UP: body highest, small lift (heavy bosses), slight stretch. Seamless loop 4 -> 1, slight forward lean to the LEFT.

CONSISTENCY: identical design, colours, outfit, props and proportions in all 4 frames; same scale and camera angle; feet on the same baseline in every cell; character centred in each cell; ice rhino always in front on the left, fire rhino always in the middle, dust rhino always at the back on the right, each holding the same prop in the same hand in every frame; the three never merge into one body; only the pose changes. Small soft oval ground shadow under each frame.
```

Negative:

```
facing right, front view, back view, mirrored frames, different outfit between frames, missing one brother, swapped positions, merged bodies, characters crossing into another cell, readable text, extra limbs, extra fingers, inconsistent colours, different sizes, cropped body, floating particles, smoke clouds, watermark, scenery, realistic, 3D render, blurry, pure black outline
```
