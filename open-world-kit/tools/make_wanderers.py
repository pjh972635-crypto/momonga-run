#!/usr/bin/env python3
"""tools/stories/wanderers.npc 를 resources/wanderers/*.tres 로 옮긴다."""
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
out = os.path.join(ROOT, "resources", "wanderers")
os.makedirs(out, exist_ok=True)


def quote(text):
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"') + '"'


count = 0
for part in open(os.path.join(ROOT, "tools/stories/wanderers.npc"), encoding="utf-8").read().split("=== ")[1:]:
    head, body = part.split("\n", 1)
    name, title, role, kind, body_skin, height = [x.strip() for x in head.split("|")]
    body_class, skin = body_skin.split(":")
    meet, thanks, again = body.rstrip().split("\n---\n")
    idle = f"m/{body_class}_idle" if body_class in ("mage", "cleric", "warlock") else "Idle"
    fields = ['script = ExtResource("1")', f'id = &"{name}"', f"display_name = {quote(title)}", f"role = {quote(role)}", f'kind = &"{kind}"', f'body = &"{body_class}"', f'idle = &"{idle}"', f"height = {height}", f"talk = {quote(meet)}", f"thanks = {quote(thanks)}", f"again = {quote(again)}", 'outfit = ExtResource("2")']
    with open(os.path.join(out, name + ".tres"), "w", encoding="utf-8") as file:
        file.write('[gd_resource type="Resource" script_class="WandererData" load_steps=3 format=3]\n\n[ext_resource type="Script" path="res://scripts/world/wanderer_data.gd" id="1"]\n[ext_resource type="Texture2D" path="res://assets/characters/outfits/%s.png" id="2"]\n\n[resource]\n%s\n' % (skin, "\n".join(fields)))
    count += 1
print("나그네", count)
