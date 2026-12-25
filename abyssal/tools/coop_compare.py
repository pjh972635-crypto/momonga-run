#!/usr/bin/env python3
"""협동 시험의 두 기록(SNAP 줄)을 맞춰 보고 두 화면이 얼마나 어긋났는지 적는다.
쓰는 법: coop_compare.py 방을연쪽.log 들어온쪽.log"""
import math, statistics, sys

def read(path):
    shots = {}
    for line in open(path, errors="replace"):
        if not line.startswith("SNAP "):
            continue
        _, frame, *rest = line.split()
        fields = dict(part.split("=", 1) for part in rest)
        foes = {}
        for foe in filter(None, fields["foes"].split("|")):
            n, kind, health, x, z, state = foe.split(":")
            foes[int(n)] = (kind, int(health), float(x), float(z), int(state))
        shots[int(frame)] = (fields["me"].split(":"), fields["mate"].split(":"), fields["cleared"], foes)
    return shots

host, guest = read(sys.argv[1]), read(sys.argv[2])
gap, health, only, mate, cleared, total = [], [], [], [], 0, 0
wrong = 0
kinds = {}
for frame, (me, friend, done, foes) in host.items():
    near = min(guest, key=lambda f: abs(f - frame), default=None)
    if near is None or abs(near - frame) > 3:
        continue
    g_me, g_friend, g_done, g_foes = guest[near]
    total += 1
    cleared += set(done.split(",")) != set(g_done.split(","))
    only.append(len(set(foes) ^ set(g_foes)))
    for n in set(foes) & set(g_foes):
        a, b = foes[n], g_foes[n]
        wrong += a[0] != b[0]
        gap.append(math.hypot(a[2] - b[2], a[3] - b[3]))
        kinds.setdefault((a[0], a[4], b[4]), []).append(gap[-1])
        health.append(abs(a[1] - b[1]) / max(a[1], b[1], 1))
    if len(friend) == 4 and len(g_friend) == 4:
        mate.append(math.hypot(float(me[0]) - float(g_friend[0]), float(me[1]) - float(g_friend[1])))
        mate.append(math.hypot(float(g_me[0]) - float(friend[0]), float(g_me[1]) - float(friend[1])))

def line(name, values, unit=""):
    if not values:
        return f"{name}: 없음"
    values = sorted(values)
    return f"{name}: 평균 {statistics.mean(values):.2f}{unit}  95% {values[int(len(values) * 0.95)]:.2f}{unit}  최대 {values[-1]:.2f}{unit}"

print(f"맞춘 순간 {total}  정리한 방이 다른 순간 {cleared}  종류가 다른 적 {wrong}  한쪽에만 있는 적이 보인 순간 {sum(o > 0 for o in only)}")
print(line("적의 자리", gap, "m"))
print(line("적의 체력", [h * 100 for h in health], "%"))
print(line("동료의 자리", mate, "m"))
far = sorted(((statistics.mean(v), len(v), k) for k, v in kinds.items() if statistics.mean(v) > 1.0), reverse=True)[:8]
for mean, count, (kind, a, b) in far:
    print(f"  멀리 어긋난 적: {kind} 상태 {a}/{b}  평균 {mean:.1f}m  {count}번")
