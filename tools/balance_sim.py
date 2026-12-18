#!/usr/bin/env python3
"""Mô phỏng cân bằng v0.1 - nâng cấp chỉ số hero bằng Công đức vs enemy.

Chỉ dùng stdlib. Chạy:  python3 -I tools/balance_sim.py [--csv <thư mục>]
Mô hình GIẢI TÍCH (không phải mô phỏng từng đòn): đủ để kiểm tra nhịp, chưa thay được
test thật trong Godot. Mọi hằng số ở khối PARAMS sẽ chuyển thành data/game_config.json.
"""
import csv
import math
import os
import sys

# ----------------------------------------------------------------- PARAMS
HEROES = {
    #            role      HP   ATK  DEF  đòn/s  hệ số giá
    "duong_tang":   ("Buff",    120, 10,  8, 0.8, 1.00),
    "ngo_khong":    ("DPS",      90, 28,  5, 1.0, 1.25),
    "bat_gioi":     ("Tank",    220,  9, 14, 0.8, 0.90),
    "sa_tang":      ("Support", 130,  9,  8, 0.8, 0.90),
    "bach_long_ma": ("Speed",   100, 14,  6, 1.5, 1.00),
}
STAT_GROWTH = 1.09          # mỗi cấp: HP/ATK/DEF x1.10
MILESTONE_EVERY = 10        # mỗi 10 cấp: thêm x1.25 (mốc "bùm")
MILESTONE_MULT = 1.20
COST_BASE = 60              # giá Lv1->2 (trước hệ số hero)
COST_GROWTH = 1.14          # giá mỗi cấp x1.13
START_MERIT = 20            # tặng lần đầu (onboarding)

STAGES_PER_CHAPTER = 10     # màn 10 của chương = Boss
KILLS_PER_STAGE = 10
ENEMY_HP0, ENEMY_ATK0 = 70, 9
ENEMY_HP_GROWTH = 1.14      # mỗi màn
ENEMY_ATK_GROWTH = 1.125
ENEMY_DEF_RATIO = 0.35      # DEF quái = 0.35 x ATK cùng màn (đủ để DEF hero có nghĩa)
MERIT0 = 5.0                # Công đức/quái ở màn 1
MERIT_GROWTH = 1.12         # tăng theo màn, ~ theo HP quái để nhịp ổn định

# loại quái: (hp, atk, merit, số lượng/10 quái, tên)
ENEMY_TYPES = {
    "thuc_tap":  (0.70, 0.80, 0.70, 5, "Yêu Thực Tập"),   # đông, yếu
    "quan_ly":   (2.00, 1.00, 1.60, 3, "Yêu Quản Lý"),    # trâu, thưởng cao
    "deadline":  (0.90, 1.60, 1.10, 2, "Yêu Deadline"),   # đau, mỏng
}
BOSS = (16.0, 2.0, 40.0, "Bạch Cốt Tinh")  # hp x, atk x, merit x (x merit gốc), tên

# hệ số kỹ năng bị động gộp (xấp xỉ, thay cho mô phỏng kỹ năng thật)
BUFF_TEAM_ATK = 1.10        # Đường Tăng
STUN_INCOMING = 0.90        # Bạch Long Mã (choáng ~10% thời gian)
HEAL_PCT_PER_S = 0.012      # Sa Tăng: ~1.2% HP tối đa cả đội / giây
TANK_AGGRO = 0.5            # Bát Giới hứng 50% đòn
ATTACK_UPTIME = 0.85        # tỉ lệ thời gian thực sự đánh (di chuyển, chờ)
SPAWN_WALK_S = 3.0          # giây đi giữa 2 con / đợt


# ----------------------------------------------------------------- MODEL
def hero_stat(base, lv):
    return base * (STAT_GROWTH ** (lv - 1)) * (MILESTONE_MULT ** (lv // MILESTONE_EVERY))


def hero_cost(hid, lv):
    """Giá nâng từ lv lên lv+1."""
    return COST_BASE * HEROES[hid][5] * (COST_GROWTH ** (lv - 1))


def stage_enemy(stage):
    s = stage - 1
    hp = ENEMY_HP0 * ENEMY_HP_GROWTH ** s
    atk = ENEMY_ATK0 * ENEMY_ATK_GROWTH ** s
    return hp, atk, MERIT0 * MERIT_GROWTH ** s


def is_boss(stage):
    return stage % STAGES_PER_CHAPTER == 0


def mit(atk, dfn):
    """Sát thương thực = atk * atk/(atk+def)."""
    return atk * atk / (atk + dfn)


def team_stats(levels):
    tot_hp = 0.0
    dps_parts = {}
    defs = {}
    for hid, (role, hp, atk, dfn, aps, _) in HEROES.items():
        lv = levels[hid]
        tot_hp += hero_stat(hp, lv)
        dps_parts[hid] = (hero_stat(atk, lv), aps)
        defs[hid] = hero_stat(dfn, lv)
    return tot_hp, dps_parts, defs


def fight_stage(levels, stage):
    """Trả (thời gian dọn màn giây, hero sống sót?, Công đức nhận, ttk_thường, dps_team, hp_team)."""
    ehp, eatk, emerit = stage_enemy(stage)
    tot_hp, dps_parts, defs = team_stats(levels)
    edef = ENEMY_DEF_RATIO * eatk
    if is_boss(stage):
        mobs = [(BOSS[0] * ehp, BOSS[1] * eatk, BOSS[2] * emerit)]
    else:
        mobs = []
        for _, (h, a, m, n, _) in ENEMY_TYPES.items():
            mobs += [(ehp * h, eatk * a, emerit * m)] * n
    # DPS đội lên 1 mục tiêu
    team_dps = sum(mit(atk, edef) * aps for atk, aps in dps_parts.values()) * BUFF_TEAM_ATK * ATTACK_UPTIME
    avg_def = sum(defs.values()) / len(defs)
    eff_def = TANK_AGGRO * defs["bat_gioi"] + (1 - TANK_AGGRO) * avg_def
    heal = HEAL_PCT_PER_S * tot_hp
    t = 0.0
    hp_pool = tot_hp
    merit = 0.0
    alive = True
    for (mhp, matk, mm) in mobs:
        kill_t = mhp / team_dps
        # quái đánh ~1 đòn/1.2s lên đội
        e_dps = mit(matk, eff_def) / 1.2 * STUN_INCOMING
        hp_pool += heal * kill_t - e_dps * kill_t
        hp_pool = min(hp_pool, tot_hp)
        t += kill_t + (0 if is_boss(stage) else SPAWN_WALK_S / 2)
        merit += mm
        if hp_pool <= 0:
            alive = False
            break
        # hồi nhẹ trong lúc đi bộ
        hp_pool = min(tot_hp, hp_pool + heal * SPAWN_WALK_S / 2)
    ttk_norm = (ehp * ENEMY_TYPES["thuc_tap"][0]) / team_dps
    return t, alive, merit, ttk_norm, team_dps, tot_hp


def simulate(max_minutes=240, dt_log=None):
    levels = {h: 1 for h in HEROES}
    wallet = START_MERIT
    stage = 1
    t = 0.0
    log = []
    first_up_t = None
    ups = 0
    deaths = 0
    stage_time = {}
    max_stage = 1
    log_marks = {60, 180, 300, 600, 900, 1200, 1800, 3600, 7200, 14400}
    marks = sorted(log_marks)
    while t < max_minutes * 60:
        # mua nâng cấp: luôn mua cái RẺ nhất mua được (người chơi chăm)
        bought = True
        while bought:
            bought = False
            cheapest = min(HEROES, key=lambda h: hero_cost(h, levels[h]))
            c = hero_cost(cheapest, levels[cheapest])
            if wallet >= c:
                wallet -= c
                levels[cheapest] += 1
                ups += 1
                bought = True
                if first_up_t is None:
                    first_up_t = t
        dur, alive, merit, ttk, dps, hp = fight_stage(levels, stage)
        if alive:
            t += dur
            wallet += merit
            stage_time.setdefault(stage, t)
            if stage + 1 <= stage + 1:
                stage += 1
            max_stage = max(max_stage, stage)
        else:
            # thua: lùi 1 màn, farm lại (hồi sinh nhẹ, không phạt tiền)
            deaths += 1
            t += dur
            wallet += merit * 0.5
            stage = max(1, stage - 1)
        while marks and t >= marks[0]:
            m = marks.pop(0)
            log.append((m, stage, dict(levels), ups, deaths))
    return log, first_up_t, stage_time, levels, deaths


# ----------------------------------------------------------------- REPORT
def fmt_t(sec):
    sec = int(sec)
    return f"{sec // 3600}h{(sec % 3600) // 60:02d}" if sec >= 3600 else f"{sec // 60}:{sec % 60:02d}"


def compact(x):
    for lim, suf in ((1e12, "T"), (1e9, "B"), (1e6, "M"), (1e3, "K")):
        if abs(x) >= lim:
            return f"{x / lim:.1f}{suf}"
    return f"{x:.0f}"


def main():
    csv_dir = None
    if "--csv" in sys.argv:
        csv_dir = sys.argv[sys.argv.index("--csv") + 1]
        os.makedirs(csv_dir, exist_ok=True)

    print("== A. Chỉ số hero theo cấp (HP/ATK/DEF) ==")
    rows_a = []
    for lv in (1, 5, 10, 20, 30, 50, 75, 100):
        row = [lv]
        for hid, (role, hp, atk, dfn, aps, _) in HEROES.items():
            row.append(f"{compact(hero_stat(hp, lv))}/{compact(hero_stat(atk, lv))}/{compact(hero_stat(dfn, lv))}")
        rows_a.append(row)
        print(row)

    print("\n== B. Giá nâng cấp (Công đức) ==")
    rows_b = []
    for lv in (1, 2, 5, 10, 20, 30, 50, 75, 100):
        row = [f"{lv}->{lv + 1}"] + [compact(hero_cost(h, lv)) for h in HEROES]
        rows_b.append(row)
        print(row)

    print("\n== C. Enemy theo màn ==")
    rows_c = []
    for st in (1, 2, 3, 5, 9, 10, 15, 20, 30, 50, 100):
        ehp, eatk, em = stage_enemy(st)
        if is_boss(st):
            nm = BOSS[3]
            rows_c.append([st, nm, compact(ehp * BOSS[0]), f"{eatk * BOSS[1]:.1f}", f"{ENEMY_DEF_RATIO * eatk * BOSS[1]:.1f}", f"{em * BOSS[2]:.0f}"])
        else:
            for k, (h, a, m, n, nm) in ENEMY_TYPES.items():
                rows_c.append([st, nm, compact(ehp * h), f"{eatk * a:.1f}", f"{ENEMY_DEF_RATIO * eatk * a:.1f}", f"{em * m:.1f}"])
    for r in rows_c:
        print(r)

    print("\n== D. Mô phỏng 1 người chơi chăm (mua cấp rẻ nhất) ==")
    log, first_up, stage_time, levels, deaths = simulate()
    print("Nâng cấp đầu tiên lúc:", fmt_t(first_up))
    rows_d = []
    for (m, stage, lv, ups, d) in log:
        chap, sub = divmod(stage - 1, STAGES_PER_CHAPTER)
        avg = sum(lv.values()) / 5
        row = [fmt_t(m), f"{chap + 1}-{sub + 1}", f"{avg:.1f}", f"{min(lv.values())}-{max(lv.values())}", ups, d]
        rows_d.append(row)
        print(row)
    print("Thời điểm lần đầu vào màn: ", {s: fmt_t(stage_time[s]) for s in (2, 5, 10, 11, 20, 30) if s in stage_time})

    print("\n== E. Kiểm nhịp trận (hero 'đúng đường cong' ở mỗi màn) ==")
    print("(cấp = trung bình hero lúc vào màn trong mô phỏng; TTK = giây hạ 1 Yêu Thực Tập; Clear = giây dọn màn)")
    # chạy lại, ghi cấp lúc vào màn
    levels = {h: 1 for h in HEROES}
    wallet, stage, t = START_MERIT, 1, 0.0
    rows_e = []
    seen = set()
    for _ in range(200000):
        b = True
        while b:
            b = False
            ch = min(HEROES, key=lambda h: hero_cost(h, levels[h]))
            c = hero_cost(ch, levels[ch])
            if wallet >= c:
                wallet -= c
                levels[ch] += 1
                b = True
        dur, alive, merit, ttk, dps, hp = fight_stage(levels, stage)
        if stage in (1, 2, 5, 9, 10, 11, 20, 30, 50) and stage not in seen and alive:
            seen.add(stage)
            row = [stage, fmt_t(t), f"{sum(levels.values()) / 5:.1f}", f"{ttk:.1f}s", f"{dur:.0f}s", compact(dps), compact(hp)]
            rows_e.append(row)
            print(row)
        if alive:
            t += dur
            wallet += merit
            stage += 1
        else:
            t += dur
            wallet += merit * 0.5
            stage = max(1, stage - 1)
        if t > 4 * 3600 or stage > 60:
            break

    if csv_dir:
        def dump(name, header, rows):
            with open(os.path.join(csv_dir, name), "w", newline="", encoding="utf-8-sig") as f:
                w = csv.writer(f)
                w.writerow(header)
                w.writerows(rows)
        dump("hero_stats.csv", ["Cap"] + list(HEROES), rows_a)
        dump("upgrade_cost.csv", ["Cap"] + list(HEROES), rows_b)
        dump("enemy_by_stage.csv", ["Man", "Quai", "HP", "ATK", "DEF", "CongDuc"], rows_c)
        dump("sim_timeline.csv", ["Moc", "Man", "CapTB", "CapMinMax", "SoLanNang", "SoLanThua"], rows_d)
        dump("pacing_check.csv", ["Man", "ThoiDiemVao", "CapTB", "TTK", "ThoiGianDonMan", "DPSdoi", "HPdoi"], rows_e)
        print("\nĐã ghi CSV vào", csv_dir)


if __name__ == "__main__":
    main()
