#!/usr/bin/env python3
"""tools/stories/requests.req 를 resources/requests/*.tres 로 옮긴다."""
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def quote(text):
    return '"' + text.strip().replace("\\", "\\\\").replace('"', '\\"') + '"'


order = 0
for part in open(os.path.join(ROOT, "tools/stories/requests.req"), encoding="utf-8").read().split("=== ")[1:]:
    head, body = part.split("\n", 1)
    name, giver, title, goal, gate, gold, shards = [x.strip() for x in head.split("|")]
    kind, target, *amount = goal.split(":")
    ask, _, rest = body.partition("--- ")
    talk = {"ask": ask}
    for block in ("--- " + rest).split("--- ")[1:]:
        key, text = block.split("\n", 1)
        talk[key.strip()] = text
    assert talk.get("done"), name
    assert (kind in ("meet", "visit")) == ("there" in talk), name
    order += 1
    fields = ['script = ExtResource("1")', f'id = &"{name}"', f"order = {order}", f"display_name = {quote(title)}", f'giver = &"{giver}"', f'kind = &"{kind}"', f'target = &"{target}"', f"amount = {amount[0] if amount else 1}", f"gold = {gold}", f"shards = {shards}"]
    if gate != "-":
        fields.append(f'gate = &"{gate}"')
    fields += [f"{key} = {quote(talk[key])}" for key in ("ask", "there", "done") if key in talk]
    with open(os.path.join(ROOT, "resources/requests", name + ".tres"), "w", encoding="utf-8") as file:
        file.write('[gd_resource type="Resource" script_class="RequestData" load_steps=2 format=3]\n\n[ext_resource type="Script" path="res://scripts/world/request_data.gd" id="1"]\n\n[resource]\n' + "\n".join(fields) + "\n")
print("부탁", order)
