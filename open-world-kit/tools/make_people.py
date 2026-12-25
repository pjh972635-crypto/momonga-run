#!/usr/bin/env python3
"""tools/stories/people.npc 를 resources/npcs/*.tres 로 옮긴다."""
import os, re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
out = os.path.join(ROOT, "resources", "npcs")


def quote(text):
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"') + '"'


count = 0
for part in open(os.path.join(ROOT, "tools/stories/people.npc"), encoding="utf-8").read().split("=== ")[1:]:
    head, body = part.split("\n", 1)
    name, title, role, place, offset, facing, body_skin, height, extra = [x.strip() for x in head.split("|")]
    body_class, skin, face, hood = re.match(r"(\w+):(\w*)@(\w*)(\+hood)?$", body_skin).groups()
    lines = body.rstrip().split("\n")
    own = dict(re.match(r"class (\w+): (.+)", l).groups() for l in lines if l.startswith("class "))
    talk = "\n".join(l for l in lines if not l.startswith("class "))
    blocks = []
    for block in talk.split("\n---\n"):
        rows = block.split("\n")
        # 문단 안에서 되풀이된 @지역 표시는 걷어 낸다.
        blocks.append("\n".join([rows[0]] + [re.sub(r"^@\w+ ", "", r) for r in rows[1:]]))
    fields = ['script = ExtResource("1")', f'id = &"{name}"', f"display_name = {quote(title)}", f"role = {quote(role)}", f'place = &"{place}"', f"offset = Vector2({offset})", f"facing = {facing}.0", f'body = &"{body_class}"', f'idle = &"m/{body_class}_idle"' if body_class in ("mage", "cleric", "warlock") else 'idle = &"Idle"', f"height = {height}", f"talk = {quote((chr(10) * 2).join(blocks))}"]
    if skin:
        fields.insert(8, 'outfit = ExtResource("2")')
    if face:
        fields.insert(9 if skin else 8, f'face = &"{face}"')
    if hood:
        fields.insert(10 if skin else 9, "covered = true")
    if own:
        table = ", ".join('&"%s": %s' % (k, quote(v.replace("\\n", "\n"))) for k, v in own.items())
        fields.append(f"to_class = Dictionary[StringName, String]({{{table}}})")
    place, _, after = place.partition("@")
    fields[4] = f'place = &"{place}"'
    if after:
        fields.append(f'after = &"{after}"')
    if extra:
        service, text = extra.removeprefix("service=").split(":")
        fields += [f'service = &"{service}"', f"service_text = {quote(text)}"]
    with open(os.path.join(out, name + ".tres"), "w", encoding="utf-8") as file:
        file.write('[gd_resource type="Resource" script_class="NpcData" load_steps=3 format=3]\n\n[ext_resource type="Script" path="res://scripts/world/npc_data.gd" id="1"]\n[ext_resource type="Texture2D" path="res://assets/characters/outfits/%s.png" id="2"]\n\n[resource]\n%s\n' % (skin, "\n".join(fields)))
    count += 1
print("사람", count)
