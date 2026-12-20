#!/usr/bin/env python3
"""Sinh prompt vẽ sprite ENEMY (tiểu yêu, Boss Ải, Đại Boss) đồng bộ style Tây Du Khởi Nghiệp.

Mỗi prompt = 1 ảnh = 4 khung animation RUN xếp ngang 1x4, quái LUÔN nhìn/chạy sang TRÁI.
Style rút ra từ art đã duyệt: assets/enemies/chuot_tieu_yeu, assets/enemies/meo_tieu_yeu (concept + run sheet).
Roster theo "Plan quái theo chương & boss cuối ải v0.2" (8 chương Mùa 1).

Dùng (chỉ stdlib):
  python3 -I tools/gen_enemy_prompts.py                       # in mọi prompt run ra màn hình
  python3 -I tools/gen_enemy_prompts.py --chapter 2           # chỉ chương 2
  python3 -I tools/gen_enemy_prompts.py --id chon_viral       # 1 quái
  python3 -I tools/gen_enemy_prompts.py --mode concept        # ảnh concept đứng (khoá thiết kế trước khi vẽ run)
  python3 -I tools/gen_enemy_prompts.py --bg green            # nền xanh chroma để tách nền dễ hơn
  python3 -I tools/gen_enemy_prompts.py --out exports/enemy_prompts   # ghi .md cho từng quái + prompts.json
  python3 -I tools/gen_enemy_prompts.py --list                # liệt kê id

Quy trình gợi ý để giữ đồng bộ:
  1. Sinh concept (--mode concept) cho quái mới, duyệt thiết kế.
  2. Sinh run sheet (mặc định), ĐÍNH KÈM ảnh concept đã duyệt + 1 run sheet cũ (vd SRC_MeoTieuYeu_RunSheet_v01.png)
     làm ảnh tham chiếu. Prompt đã ghi rõ phải bám ảnh tham chiếu.
  3. Đặt tên file nguồn: SRC_<TenQuai>_RunSheet_v01.png trong assets/enemies/<id>/source/.

Đưa vào game: python3 -I tools/build_enemy_run.py <id> <sheet.png> --bg gray
  => tách nền, căn khung, tạo CHAR/DATA + <id>.gd/.tscn với sheet_frames = 4, sheet_faces_right = false (không lật).
"""
import argparse
import json
import os
import sys

# ------------------------------------------------------------------ STYLE CHUNG (khoá, không sửa từng quái)
STYLE = (
    "2D game character sprite for a mobile idle RPG, comedic 'Journey to the West x modern office' theme. "
    "Chibi proportions: big head about 40% of total height, short body and limbs, oversized hands and feet. "
    "Clean cartoon cel shading with 2 tones per colour plus a soft highlight, no painterly texture, no gradients on outline. "
    "Thick uniform outline 3-4 px in warm dark brown (#3B2318) or deep navy-purple (#2A1F3D), NEVER pure black. "
    "Saturated warm palette on the character: signature red cloth headband with a gold auspicious-cloud ornament "
    "and a red tassel on one side (shared minion uniform), accents of purple and lime green. "
    "Office gag props: lanyard with purple ID badge, loosened tie, yellow sticky notes, worn or torn office shirt. "
    "Grumpy, tired, sarcastic expression (half-closed eyes, eye bags), funny not scary. "
    "Same art style as the approved minions 'Chuot Tieu Yeu' (rat intern) and 'Meo Tieu Yeu' (cat manager)."
)

BACKGROUNDS = {
    "gray": "plain flat light gray background (#D9D9D9), no scenery, no floor texture",
    "green": "plain flat chroma green background (#00FF00), no scenery, no shadow colour spill on the character",
    "transparent": "transparent background (PNG with alpha), no scenery",
}

RUN_LAYOUT = (
    "ONE image containing exactly 4 animation frames of a RUN CYCLE, arranged in a single horizontal row (1 row x 4 columns), "
    "equal-width cells, generous empty space between frames, no borders, no grid lines, no frame numbers, no text. "
    "Wide canvas, aspect ratio 2:1 (for example 2048x1024)."
)

RUN_FRAMES = (
    "Frame 1 CONTACT: front (left) foot touches ground heel-first, back leg extended behind, opposite arm forward. "
    "Frame 2 DOWN/PASSING: body lowest, legs passing under the body, slight squash. "
    "Frame 3 CONTACT (mirror of frame 1): other foot forward touching ground, arms swapped. "
    "Frame 4 UP/PASSING: body highest, both feet off or nearly off the ground, slight stretch, hair/tassel/tail trailing to the RIGHT. "
    "Frames must loop seamlessly 4 -> 1. Energetic but comedic run, slight forward lean toward the LEFT."
)

FACING = (
    "FACING: the character faces and runs toward the LEFT side of the image in EVERY frame "
    "(three-quarter side view, nose/snout pointing left, chest turned left). Never facing right, never facing the camera, never back view. "
    "Motion trails, hair, tassel, tail and loose cloth flow toward the RIGHT (behind the character)."
)

CONSISTENCY = (
    "CONSISTENCY ACROSS ALL 4 FRAMES: the exact same character design, identical colours, identical outfit, props, accessories, "
    "markings and proportions in every frame; same scale and same camera angle; feet baseline on the same horizontal line in every cell "
    "(except the airborne lift in frame 4, max 5% of character height); character horizontally centred in each cell; "
    "only the pose changes. Props stay on the same side of the body in every frame. Small soft oval ground shadow under each frame. "
    "If a reference image is attached, match its design and art style exactly."
)

NEGATIVE = (
    "facing right, front view, back view, mirrored frames, different outfit between frames, missing props, extra limbs, extra fingers, "
    "inconsistent colours, different character sizes, cropped body, overlapping frames, text, numbers, watermark, logo, signature, "
    "scenery, floor tiles, realistic, 3D render, painterly, blurry, pure black outline, horror, gore"
)

CONCEPT_LAYOUT = (
    "ONE image, single character full-body concept, standing idle pose, three-quarter view facing LEFT, "
    "full body visible head to toe with margin, portrait aspect ratio 2:3 (for example 1024x1536), no text."
)

# ------------------------------------------------------------------ ROSTER (Plan v0.2)
# kind: mob (tiểu yêu) | stage_boss (Boss Ải, to hơn, nhiều phụ kiện) | chapter_boss (Đại Boss)
# role: swarm (Đông) | bruiser (Trâu) | striker (Đau)  -> ảnh hưởng dáng người
ROLE_BODY = {
    "swarm": "small and skinny body, scrappy and hurried",
    "bruiser": "chunky, wide and heavy body, slow but powerful stomping run",
    "striker": "lean and wiry body, fast aggressive sprint",
    "boss": "large imposing body for a boss, still chibi, about 1.4x the size of a minion, confident heavy run",
}

ROSTER = [
    # ---- Chương 1: Bạch Cốt Sơn -> Phòng Nhân Sự
    dict(id="chuot_thuc_tap", ch=1, kind="mob", role="swarm", name="Chuột Thực Tập",
         species="grey rat",
         look="rat intern with sticky notes all over a torn white shirt, red striped tie, headset around neck, ID badge, bandaged forearms, patched dark trousers, long pink tail"),
    dict(id="meo_quan_ly", ch=1, kind="mob", role="bruiser", name="Mèo Quản Lý",
         species="grey tabby cat",
         look="cat manager with purple goggles on forehead over the headband, torn white shirt with green stains, black shorts, purple and lime sneakers, fish-shaped keychain, ID badge"),
    dict(id="chuot_deadline", ch=1, kind="mob", role="striker", name="Chuột Deadline",
         species="reddish-grey rat",
         look="frantic rat holding a ringing alarm clock, red-tinted fur, sweat drops, rolled-up sleeves, tie flying, calendar page stuck on the back"),
    dict(id="meo_truong_phong", ch=1, kind="stage_boss", role="boss", name="Mèo Trưởng Phòng",
         species="grey tabby cat",
         look="bigger boss version of the cat manager: thick black-rim glasses, neat red tie, vest, clipboard under one arm, blank golden name plate badge"),
    dict(id="bach_cot_tinh_thon_nu", ch=1, kind="chapter_boss", role="boss", name="Bạch Cốt Tinh – Thôn Nữ (pha 1)",
         species="pale skeleton demon woman disguised as a pretty village girl",
         look="HR lady disguise: white and lilac ao ba ba, rice basket with lunch box, HR lanyard, sweet smile but skull shadow visible in her shadow, faint bone hairpin"),
    dict(id="bach_cot_tinh_ba_lao", ch=1, kind="chapter_boss", role="boss", name="Bạch Cốt Tinh – Bà Lão (pha 2)",
         species="pale skeleton demon disguised as an old woman",
         look="old lady disguise with walking cane, grey bun, cardigan, reading glasses, HR lanyard, bony hands, purple ghost wisps"),
    dict(id="bach_cot_tinh_ong_lao", ch=1, kind="chapter_boss", role="boss", name="Bạch Cốt Tinh – Ông Lão (pha 3)",
         species="pale skeleton demon disguised as an old man",
         look="old man disguise with long white beard, prayer beads, suit jacket, HR lanyard, angry glowing purple eyes, bones showing through torn sleeves"),
    # ---- Chương 2: Hoàng Phong Lĩnh -> Phòng Truyền Thông
    dict(id="chon_viral", ch=2, kind="mob", role="swarm", name="Chồn Viral",
         species="yellow weasel",
         look="weasel holding a smartphone on a selfie stick, ring light clipped to the phone, hoodie, ID badge"),
    dict(id="chon_content", ch=2, kind="mob", role="bruiser", name="Chồn Content Manager",
         species="plump yellow weasel",
         look="chubby weasel carrying a huge content calendar board and a laptop, beanie, oversized sweater"),
    dict(id="chon_seeding", ch=2, kind="mob", role="striker", name="Chồn Seeding",
         species="lean yellow weasel",
         look="weasel throwing yellow sand-wind puffs from a handheld fan, dust mask, many phones in pockets"),
    dict(id="chon_truong_ban_drama", ch=2, kind="stage_boss", role="boss", name="Chồn Trưởng Ban Drama",
         species="big yellow weasel",
         look="boss weasel with megaphone, sunglasses, popcorn bucket, gold chain lanyard"),
    dict(id="hoang_phong_quai", ch=2, kind="chapter_boss", role="boss", name="Hoàng Phong Quái – KOL Gió Vàng",
         species="large yellow marten demon",
         look="KOL demon with golden trident microphone, swirling yellow wind cape, streaming headset, influencer outfit"),
    # ---- Chương 3: Liên Hoa Động -> Ban Giám Đốc
    dict(id="yeu_tro_ly", ch=3, kind="mob", role="swarm", name="Yêu Trợ Lý",
         species="small horned imp",
         look="assistant imp carrying a coffee tray and tablet, cardigan, ID badge"),
    dict(id="yeu_ke_toan", ch=3, kind="mob", role="bruiser", name="Yêu Kế Toán",
         species="stout horned ogre",
         look="accountant ogre with giant abacus and calculator, sleeve garters, thick glasses"),
    dict(id="yeu_phap_che", ch=3, kind="mob", role="striker", name="Yêu Pháp Chế",
         species="thin horned imp",
         look="legal imp holding a small sealing gourd and a contract scroll, pen behind ear, stern face"),
    dict(id="thu_ky_ho_lo", ch=3, kind="stage_boss", role="boss", name="Thư Ký Hồ Lô",
         species="big horned demon",
         look="secretary demon with a big red gourd on the back, schedule book, earpiece"),
    dict(id="kim_giac", ch=3, kind="chapter_boss", role="boss", name="Kim Giác – Song CEO (vàng)",
         species="large demon king with one golden horn",
         look="CEO in gold suit, gold horn, purple-gold gourd treasure, luxury watch"),
    dict(id="ngan_giac", ch=3, kind="chapter_boss", role="boss", name="Ngân Giác – Song CEO (bạc)",
         species="large demon king with one silver horn",
         look="CEO in silver suit, silver horn, jade vase treasure, silver tie"),
    # ---- Chương 4: Hỏa Vân Động -> Văn phòng Con Sếp
    dict(id="dong_tu_tiep_lua", ch=4, kind="mob", role="swarm", name="Đồng Tử Tiếp Lửa",
         species="small fire imp kid",
         look="kid imp with small flame on the head, carrying a lighter-shaped torch, school backpack"),
    dict(id="ve_si_nha_sep", ch=4, kind="mob", role="bruiser", name="Vệ Sĩ Nhà Sếp",
         species="burly fire ogre",
         look="bodyguard ogre in black suit and sunglasses, fire-red skin, earpiece, fire extinguisher"),
    dict(id="yeu_phao_hoa", ch=4, kind="mob", role="striker", name="Yêu Pháo Hoa",
         species="wiry fire imp",
         look="firework imp holding sparklers and a rocket, burnt hair, goggles"),
    dict(id="bao_mau_lua", ch=4, kind="stage_boss", role="boss", name="Bảo Mẫu Lửa",
         species="big fire ogress",
         look="nanny ogress with baby bottle full of fire, apron, toy bag"),
    dict(id="hong_hai_nhi", ch=4, kind="chapter_boss", role="boss", name="Hồng Hài Nhi – Con Sếp Gen Alpha",
         species="demon boy",
         look="spoiled red boy with fire-tipped spear, red dudou over a hoodie, tablet in one hand, flame wheels under feet, Samadhi fire aura"),
    # ---- Chương 5: Xa Trì Quốc -> Hội Đồng Quản Trị
    dict(id="dao_si_kpi", ch=5, kind="mob", role="swarm", name="Đạo Sĩ Chạy KPI",
         species="small Taoist goblin",
         look="taoist goblin in robe with KPI chart flag on the back, running shoes"),
    dict(id="dao_si_tham_dinh", ch=5, kind="mob", role="bruiser", name="Đạo Sĩ Thẩm Định",
         species="heavy Taoist goblin",
         look="auditor taoist with giant stamp seal and stack of documents"),
    dict(id="dao_si_y_te", ch=5, kind="mob", role="striker", name="Đạo Sĩ Y Tế",
         species="thin Taoist goblin",
         look="medic taoist with first-aid gourd and healing talisman, green glow"),
    dict(id="dao_si_truong_ban", ch=5, kind="stage_boss", role="boss", name="Đạo Sĩ Trưởng Ban",
         species="big Taoist goblin",
         look="board-secretary taoist with fly-whisk and laser pointer"),
    dict(id="ho_luc_dai_tien", ch=5, kind="chapter_boss", role="boss", name="Hổ Lực Đại Tiên",
         species="tiger demon immortal",
         look="tiger taoist in red robe, pitch deck scroll, golden talisman sword"),
    dict(id="loc_luc_dai_tien", ch=5, kind="chapter_boss", role="boss", name="Lộc Lực Đại Tiên",
         species="deer demon immortal",
         look="deer taoist in green robe, antlers, healing gourd, investor briefcase"),
    dict(id="duong_luc_dai_tien", ch=5, kind="chapter_boss", role="boss", name="Dương Lực Đại Tiên",
         species="goat demon immortal",
         look="goat taoist in blue robe, carrying a small boiling oil wok, beard, shareholder pin"),
    # ---- Chương 6: Hỏa Diệm Sơn -> Tập đoàn BĐS Ngưu Gia
    dict(id="yeu_moi_gioi", ch=6, kind="mob", role="swarm", name="Yêu Môi Giới",
         species="small bull-horned imp",
         look="real-estate broker imp with flyers and a 'for sale' sign, slick hair, cheap suit"),
    dict(id="nguu_bao_ve", ch=6, kind="mob", role="bruiser", name="Ngưu Bảo Vệ",
         species="bulky bull demon",
         look="security bull with riot shield, guard uniform, whistle"),
    dict(id="yeu_quat_gio", ch=6, kind="mob", role="striker", name="Yêu Quạt Gió",
         species="lean bull-horned imp",
         look="imp with a big banana-leaf fan, sweating, heat waves"),
    dict(id="nguu_quan_ly_du_an", ch=6, kind="stage_boss", role="boss", name="Ngưu Quản Lý Dự Án",
         species="big bull demon",
         look="project manager bull with hard hat, blueprints, construction vest"),
    dict(id="thiet_phien_cong_chua", ch=6, kind="chapter_boss", role="boss", name="Thiết Phiến Công Chúa",
         species="demon princess",
         look="chairwoman princess in red qipao blazer, giant iron banana-leaf fan, gold jewellery"),
    dict(id="nguu_ma_vuong", ch=6, kind="chapter_boss", role="boss", name="Ngưu Ma Vương",
         species="huge bull demon king",
         look="chairman bull king in black armour-suit, iron staff, gold horns, cigar-shaped incense"),
    # ---- Chương 7: Bàn Ti Động -> Agency Influencer
    dict(id="nhen_livestream", ch=7, kind="mob", role="swarm", name="Nhện Livestream",
         species="small spider demon girl",
         look="spider girl with phone tripod and ring light, four small spider legs on her back"),
    dict(id="nhen_quan_ly_fanpage", ch=7, kind="mob", role="bruiser", name="Nhện Quản Lý Fanpage",
         species="plump spider demon",
         look="spider with laptop and many like/heart stickers, spider legs typing"),
    dict(id="nhen_to", ch=7, kind="mob", role="striker", name="Nhện Tơ",
         species="lean spider demon",
         look="spider shooting silk web strands from wrists, sleek tracksuit"),
    dict(id="nhen_truong_nhom", ch=7, kind="stage_boss", role="boss", name="Nhện Trưởng Nhóm",
         species="big spider demon woman",
         look="team lead spider with web-pattern blazer, clipboard, many spider legs"),
    dict(id="bach_nhan_ma_quan", ch=7, kind="chapter_boss", role="boss", name="Bách Nhãn Ma Quân",
         species="centipede demon with many eyes",
         look="surveillance demon covered in glowing eyes like security cameras, taoist robe, golden light beams"),
    # ---- Chương 8: Sư Đà Lĩnh -> Tập đoàn Đa Quốc Gia
    dict(id="pho_tong_su_da", ch=8, kind="stage_boss", role="boss", name="Phó Tổng Sư Đà",
         species="big lion-headed demon",
         look="vice president demon in corporate uniform, globe pin, tablet"),
    dict(id="thanh_su", ch=8, kind="chapter_boss", role="boss", name="Thanh Sư",
         species="blue-green lion demon king",
         look="lion CEO in green suit, huge mane, wide mouth, gold chain"),
    dict(id="bach_tuong", ch=8, kind="chapter_boss", role="boss", name="Bạch Tượng",
         species="white elephant demon king",
         look="elephant CFO in white suit, long trunk, ledger book"),
    dict(id="dai_bang_kim_si", ch=8, kind="chapter_boss", role="boss", name="Đại Bàng Kim Sí",
         species="golden roc bird demon king",
         look="golden eagle chairman with huge golden wings, sharp suit, jet-wing cape"),
]

KIND_NOTE = {
    "mob": "Common minion enemy.",
    "stage_boss": "Mini-boss ('Truong Phong'): same species family as the chapter minions but bigger, more accessories, more confident.",
    "chapter_boss": "Chapter boss: most detailed design of the chapter, strong readable silhouette, still comedic chibi.",
}


def char_block(e):
    body = ROLE_BODY["boss"] if e["kind"] != "mob" else ROLE_BODY[e["role"]]
    return (f"CHARACTER: '{e['name']}' — a {e['species']}, anthropomorphic, {body}. {e['look']}. "
            f"Wears the minion red headband with gold cloud ornament (bosses may wear it as a crown-like band). {KIND_NOTE[e['kind']]}")


def build(e, mode="run", bg="gray"):
    parts = [STYLE, char_block(e), BACKGROUNDS[bg]]
    if mode == "run":
        parts += [RUN_LAYOUT, FACING, RUN_FRAMES, CONSISTENCY]
    else:
        parts += [CONCEPT_LAYOUT, "Show every prop clearly so it can be reused identically in animation frames."]
    return {"id": e["id"], "chapter": e["ch"], "kind": e["kind"], "name": e["name"], "mode": mode,
            "prompt": "\n\n".join(parts), "negative_prompt": NEGATIVE,
            "suggested_file": f"assets/enemies/{e['id']}/source/SRC_{''.join(w.capitalize() for w in e['id'].split('_'))}_"
                              f"{'RunSheet' if mode == 'run' else 'Concept'}_v01.png"}


def to_md(p):
    return (f"# {p['name']} ({p['id']}) — chương {p['chapter']}, {p['kind']}, {p['mode']}\n\n"
            f"File gợi ý: `{p['suggested_file']}`\n\n## Prompt\n\n```\n{p['prompt']}\n```\n\n"
            f"## Negative prompt\n\n```\n{p['negative_prompt']}\n```\n")


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--chapter", type=int)
    ap.add_argument("--id")
    ap.add_argument("--kind", choices=["mob", "stage_boss", "chapter_boss"])
    ap.add_argument("--mode", choices=["run", "concept"], default="run")
    ap.add_argument("--bg", choices=list(BACKGROUNDS), default="gray")
    ap.add_argument("--out", help="thư mục ghi <id>.md + prompts.json")
    ap.add_argument("--list", action="store_true")
    a = ap.parse_args(argv)

    sel = [e for e in ROSTER
           if (a.chapter is None or e["ch"] == a.chapter)
           and (a.id is None or e["id"] == a.id)
           and (a.kind is None or e["kind"] == a.kind)]
    if not sel:
        sys.exit("Không có quái nào khớp. Dùng --list để xem id.")
    if a.list:
        for e in sel:
            print(f"ch{e['ch']}  {e['kind']:<13} {e['id']:<24} {e['name']}")
        return
    prompts = [build(e, a.mode, a.bg) for e in sel]
    if a.out:
        os.makedirs(a.out, exist_ok=True)
        for p in prompts:
            with open(os.path.join(a.out, f"{p['id']}_{a.mode}.md"), "w", encoding="utf-8") as f:
                f.write(to_md(p))
        with open(os.path.join(a.out, f"prompts_{a.mode}.json"), "w", encoding="utf-8") as f:
            json.dump(prompts, f, ensure_ascii=False, indent=2)
        print(f"Đã ghi {len(prompts)} prompt vào {a.out}")
    else:
        for p in prompts:
            print(to_md(p))
            print("-" * 80)


if __name__ == "__main__":
    main()
