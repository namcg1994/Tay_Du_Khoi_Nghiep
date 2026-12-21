# Prompt chương 8 (Sư Đà Lĩnh → 3 Ma Vương)

Đính kèm SRC_ChuotTieuYeu_Concept_v01.png + SRC_MeoTieuYeu_RunSheet_v01.png làm ảnh tham chiếu style. 4 quái đầu xếp 1 hàng 4 khung. Boss cuối là Thanh Sư, Bạch Tượng và Đại Bàng Kim Sí chạy chung một sprite, lưới 2x2 giống 3 Đại Tiên.

Lưu ý: roster gốc của chương 8 chỉ có boss, chưa có quái thường. Ba quái thường dưới đây (Tiểu Toản Phong, Voi Kho Quỹ, Ưng Giao Vận) là mình tự thiết kế theo ba nhà sư tử, voi và đại bàng.

## Tiểu Toản Phong

`tieu_toan_phong`: quái thường ch.8, loại 'đông' (nhỏ, yếu, nhiều), ải 8-1 đến 8-9, thay Chuột Thực Tập

```
2D game character sprite for a mobile idle RPG, comedic 'Journey to the West x modern office' theme. Chibi proportions: big head about 40% of total height, short body and limbs, oversized hands and feet. Clean cartoon cel shading with 2 tones per colour plus a soft highlight, no painterly texture. Thick uniform outline 3-4 px in warm dark brown (#3B2318), NEVER pure black. Signature red cloth headband with a gold auspicious-cloud ornament and a red tassel on one side, accents of purple and lime green. Office gag props: lanyard with purple ID badge, sticky notes. Jumpy, nervous patrol-intern expression, funny not scary. Same art style as the attached reference rat and cat minions (style only, not their species).

CHARACTER: 'Tieu Toan Phong' - a small skinny anthropomorphic lion cub imp with tawny fur, a scruffy short mane, round ears and a thin tail with a tuft, scrappy and hurried. Mountain patrol intern: oversized security vest over a yellow shirt, a small brass gong hanging on a cord at the hip, a walkie-talkie held up near the mouth in the front hand, a wooden patrol tag on a lanyard. Common minion enemy.

Plain flat light gray background (#D9D9D9), no scenery. Any feathers, glow or effects stay compact and attached to the character or its props, no loose floating particles, no smoke clouds, no loose feathers.

ONE image containing exactly 4 animation frames of a RUN CYCLE in a single horizontal row (1 row x 4 columns), equal-width cells, generous empty space between frames, no borders, no grid, no text. Aspect ratio 2:1 (2048x1024).

FACING: the character faces and runs toward the LEFT in EVERY frame (three-quarter side view, face pointing left). Never facing right, never facing the camera. Tassel, mane tufts and tail tuft trail toward the RIGHT.

Frame 1 CONTACT: front (left) foot heel touches ground, back leg extended, opposite arm forward. Frame 2 DOWN: body lowest, legs passing, slight squash. Frame 3 CONTACT mirrored: other foot forward, arms swapped. Frame 4 UP: body highest, feet nearly off the ground, slight stretch. Seamless loop 4 -> 1, slight forward lean to the LEFT.

CONSISTENCY: identical design, colours, outfit, props and proportions in all 4 frames; same scale and camera angle; feet on the same baseline in every cell; character centred in each cell; walkie-talkie always in the same front hand and gong always at the same hip; only the pose changes. Small soft oval ground shadow under each frame.
```

Negative:

```
facing right, front view, back view, mirrored frames, different outfit between frames, missing walkie-talkie, readable text, extra limbs, extra fingers, inconsistent colours, different sizes, cropped body, floating particles, smoke clouds, watermark, scenery, realistic, 3D render, blurry, pure black outline
```

## Voi Kho Quỹ

`voi_kho_quy`: quái thường ch.8, loại 'trâu' (to, chậm, máu dày), ải 8-1 đến 8-9, thay Mèo Quản Lý

```
2D game character sprite for a mobile idle RPG, comedic 'Journey to the West x modern office' theme. Chibi proportions: big head about 40% of total height, short body and limbs, oversized hands and feet. Clean cartoon cel shading with 2 tones per colour plus a soft highlight, no painterly texture. Thick uniform outline 3-4 px in warm dark brown (#3B2318), NEVER pure black. Signature red cloth headband with a gold auspicious-cloud ornament and a red tassel on one side, accents of purple and lime green. Office gag props: lanyard with purple ID badge, sticky notes. Stubborn, tight-lipped treasury-clerk frown, funny not scary. Same art style as the attached reference rat and cat minions (style only, not their species).

CHARACTER: 'Voi Kho Quy' - a chunky anthropomorphic elephant cub demon with pale grey-pink skin, big floppy ears, a short curled trunk and small tusks, wide and heavy body about 1.15x the size of a minion, slow but powerful stomping run. Treasury clerk: white short-sleeve shirt with sleeve garters and a green visor over the headband, a small heavy iron safe carried in front with both arms, a bunch of keys at the belt, ID badge on a lanyard. Common minion enemy.

Plain flat light gray background (#D9D9D9), no scenery. Any feathers, glow or effects stay compact and attached to the character or its props, no loose floating particles, no smoke clouds, no loose feathers.

ONE image containing exactly 4 animation frames of a RUN CYCLE in a single horizontal row (1 row x 4 columns), equal-width cells, generous empty space between frames, no borders, no grid, no text. Aspect ratio 2:1 (2048x1024).

FACING: the character faces and runs toward the LEFT in EVERY frame (three-quarter side view, face pointing left). Never facing right, never facing the camera. Tassel, ears and visor strap trail toward the RIGHT.

Frame 1 CONTACT: front (left) foot heel touches ground, back leg extended, opposite arm forward. Frame 2 DOWN: body lowest, legs passing, slight squash. Frame 3 CONTACT mirrored: other foot forward, arms swapped. Frame 4 UP: body highest, small lift (heavy stomping run), slight stretch. Seamless loop 4 -> 1, slight forward lean to the LEFT.

CONSISTENCY: identical design, colours, outfit, props and proportions in all 4 frames; same scale and camera angle; feet on the same baseline in every cell; character centred in each cell; safe always carried in front with both arms and keys always at the same hip; only the pose changes. Small soft oval ground shadow under each frame.
```

Negative:

```
facing right, front view, back view, mirrored frames, different outfit between frames, missing iron safe, readable text, extra limbs, extra fingers, inconsistent colours, different sizes, cropped body, floating particles, smoke clouds, watermark, scenery, realistic, 3D render, blurry, pure black outline
```

## Ưng Giao Vận

`ung_giao_van`: quái thường ch.8, loại 'nhanh' (gầy, chạy nhanh), ải 8-1 đến 8-9, thay Chuột Deadline thường

```
2D game character sprite for a mobile idle RPG, comedic 'Journey to the West x modern office' theme. Chibi proportions: big head about 40% of total height, short body and limbs, oversized hands and feet. Clean cartoon cel shading with 2 tones per colour plus a soft highlight, no painterly texture. Thick uniform outline 3-4 px in warm dark brown (#3B2318), NEVER pure black. Signature red cloth headband with a gold auspicious-cloud ornament and a red tassel on one side, accents of purple and lime green. Office gag props: lanyard with purple ID badge, sticky notes. Cocky, hyper-focused delivery-rush expression, funny not scary. Same art style as the attached reference rat and cat minions (style only, not their species).

CHARACTER: 'Ung Giao Van' - a lean wiry anthropomorphic hawk demon with brown-and-cream feathers, a sharp yellow beak, small folded wings on the back, fast aggressive sprint. Express courier: orange delivery jacket with a lightning-bolt patch, a small parcel tucked under the front arm, a phone strapped to the wrist, aviator goggles pushed up on the head under the headband, ID badge on a lanyard. Common minion enemy.

Plain flat light gray background (#D9D9D9), no scenery. Any feathers, glow or effects stay compact and attached to the character or its props, no loose floating particles, no smoke clouds, no loose feathers.

ONE image containing exactly 4 animation frames of a RUN CYCLE in a single horizontal row (1 row x 4 columns), equal-width cells, generous empty space between frames, no borders, no grid, no text. Aspect ratio 2:1 (2048x1024).

FACING: the character faces and runs toward the LEFT in EVERY frame (three-quarter side view, face pointing left). Never facing right, never facing the camera. Tassel, folded wing tips and tail feathers trail toward the RIGHT.

Frame 1 CONTACT: front (left) foot heel touches ground, back leg extended, opposite arm forward. Frame 2 DOWN: body lowest, legs passing, slight squash. Frame 3 CONTACT mirrored: other foot forward, arms swapped. Frame 4 UP: body highest, feet clearly off the ground (fast sprint), slight stretch. Seamless loop 4 -> 1, slight forward lean to the LEFT.

CONSISTENCY: identical design, colours, outfit, props and proportions in all 4 frames; same scale and camera angle; feet on the same baseline in every cell; character centred in each cell; parcel always under the same front arm and wings always folded on the back; only the pose changes. Small soft oval ground shadow under each frame.
```

Negative:

```
facing right, front view, back view, mirrored frames, different outfit between frames, missing parcel, readable text, extra limbs, extra fingers, inconsistent colours, different sizes, cropped body, floating particles, smoke clouds, watermark, scenery, realistic, 3D render, blurry, pure black outline
```

## Phó Tổng Sư Đà

`pho_tong_su_da`: Boss Ải (Trưởng Phòng) ch.8, chưa dùng đến khi game có Boss Ải

```
2D game character sprite for a mobile idle RPG, comedic 'Journey to the West x modern office' theme. Chibi proportions: big head about 40% of total height, short body and limbs, oversized hands and feet. Clean cartoon cel shading with 2 tones per colour plus a soft highlight, no painterly texture. Thick uniform outline 3-4 px in warm dark brown (#3B2318), NEVER pure black. Signature red cloth headband with a gold auspicious-cloud ornament and a red tassel on one side, accents of purple and lime green. Office gag props: lanyard with purple ID badge, sticky notes. Smug, self-important vice-president grin, funny not scary. Same art style as the attached reference rat and cat minions (style only, not their species).

CHARACTER: 'Pho Tong Su Da' - a big anthropomorphic lion-headed demon with golden-brown fur and a neat mane, about 1.4x the size of a minion, still chibi, confident heavy run. Vice president: navy corporate suit with a gold globe lapel pin, a tablet held in the front hand, a coffee tumbler in the other hand, gold ID badge on a lanyard. Mini-boss ('Truong Phong'): same beast family as the chapter minions but bigger, more accessories, more confident.

Plain flat light gray background (#D9D9D9), no scenery. Any feathers, glow or effects stay compact and attached to the character or its props, no loose floating particles, no smoke clouds, no loose feathers.

ONE image containing exactly 4 animation frames of a RUN CYCLE in a single horizontal row (1 row x 4 columns), equal-width cells, generous empty space between frames, no borders, no grid, no text. Aspect ratio 2:1 (2048x1024).

FACING: the character faces and runs toward the LEFT in EVERY frame (three-quarter side view, face pointing left). Never facing right, never facing the camera. Tassel, mane and tail tuft trail toward the RIGHT.

Frame 1 CONTACT: front (left) foot heel touches ground, back leg extended, opposite arm forward. Frame 2 DOWN: body lowest, legs passing, slight squash. Frame 3 CONTACT mirrored: other foot forward, arms swapped. Frame 4 UP: body highest, small lift (heavy run), slight stretch. Seamless loop 4 -> 1, slight forward lean to the LEFT.

CONSISTENCY: identical design, colours, outfit, props and proportions in all 4 frames; same scale and camera angle; feet on the same baseline in every cell; character centred in each cell; tablet always in the same front hand and tumbler always in the other hand; only the pose changes. Small soft oval ground shadow under each frame.
```

Negative:

```
facing right, front view, back view, mirrored frames, different outfit between frames, missing tablet, readable text, extra limbs, extra fingers, inconsistent colours, different sizes, cropped body, floating particles, smoke clouds, watermark, scenery, realistic, 3D render, blurry, pure black outline
```

## Thanh Sư, Đại Bàng Kim Sí, Bạch Tượng (boss 8-10, ba con trong một sprite)

`su_da_tam_ma_vuong`: Đại Boss ch.8, ải 8-10. Lưới 2x2, 4 khung, mỗi khung có đủ 3 con.

```
2D game character sprite for a mobile idle RPG, comedic 'Journey to the West x modern office' theme. Chibi proportions: big head about 40% of total height, short body and limbs, oversized hands and feet. Clean cartoon cel shading with 2 tones per colour plus a soft highlight, no painterly texture. Thick uniform outline 3-4 px in warm dark brown (#3B2318), NEVER pure black. Signature red cloth headband with a gold auspicious-cloud ornament and a red tassel on one side, accents of purple and lime green. Office gag props: lanyard with purple ID badge, sticky notes. Domineering, arrogant demon-king expressions, three different smug looks, funny not scary. Same art style as the attached reference rat and cat minions (style only, not their species).

CHARACTER: 'Su Da Tam Ma Vuong' - THREE demon kings running together as one boss unit, each about 1.4x the size of a minion, still chibi, strong readable silhouettes, slightly staggered so all three faces are visible, the most detailed designs of the season. FRONT (left, lowest, slightly ahead): Thanh Su, blue-green lion king with a huge teal mane and a wide toothy grin, green CEO suit, thick gold chain, a gold sceptre in the front hand. MIDDLE (centre, slightly behind and higher): Dai Bang Kim Si, golden roc eagle king with a hooked beak, large golden wings folded half-open behind him, sharp black suit with a short jet-wing cape, gold cufflinks. BACK (right, furthest behind, biggest): Bach Tuong, white elephant king with a long curled trunk and gold-capped tusks, white suit with a red tie, a thick ledger book under one arm. All three wear the red headband with gold cloud ornament like a crown band and gold chairman lanyards. Chapter boss enemy.

Plain flat light gray background (#D9D9D9), no scenery. Any feathers, glow or effects stay compact and attached to the character or its props, no loose floating particles, no smoke clouds, no loose feathers.

ONE image containing exactly 4 animation frames of a RUN CYCLE arranged in a 2 x 2 grid (2 rows x 2 columns), equal-size cells, generous empty space between cells so the group in one cell never touches another cell, no borders, no grid lines, no text. Square canvas 2048x2048. Read order: top-left = frame 1, top-right = frame 2, bottom-left = frame 3, bottom-right = frame 4.

FACING: the character faces and runs toward the LEFT in EVERY frame (three-quarter side view, face pointing left). Never facing right, never facing the camera. Mane, cape, wing tips, ties and tassels trail toward the RIGHT.

Frame 1 CONTACT: front (left) foot heel touches ground, back leg extended, opposite arm forward. Frame 2 DOWN: body lowest, legs passing, slight squash. Frame 3 CONTACT mirrored: other foot forward, arms swapped. Frame 4 UP: body highest, small lift (heavy bosses), slight stretch. Seamless loop 4 -> 1, slight forward lean to the LEFT.

CONSISTENCY: identical design, colours, outfit, props and proportions in all 4 frames; same scale and camera angle; feet on the same baseline in every cell; character centred in each cell; lion always in front on the left, eagle always in the middle, elephant always at the back on the right, each holding the same props in the same hands in every frame; wings stay half-folded and never cover the other two; the three never merge into one body; only the pose changes. Small soft oval ground shadow under each frame.
```

Negative:

```
facing right, front view, back view, mirrored frames, different outfit between frames, missing one king, swapped positions, merged bodies, wings fully spread covering others, characters crossing into another cell, readable text, extra limbs, extra fingers, inconsistent colours, different sizes, cropped body, floating particles, smoke clouds, watermark, scenery, realistic, 3D render, blurry, pure black outline
```
