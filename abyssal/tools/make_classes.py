"""새 직업의 .tres(직업, 공격, 스킬, 계열, 능력, 융합, 무기, 옷)를 표에서 만든다.
표는 tools/classes/*.py 에 직업마다 하나씩 있다. 실행: python3 tools/make_classes.py"""
import importlib.util
import pathlib
import re

R = pathlib.Path("resources")
COMMON, UNCOMMON, RARE, LEGENDARY, MYTHIC = range(5)


def lit(v):
    """파이썬 값 -> .tres 표기"""
    if isinstance(v, Raw):
        return str(v)
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return repr(v)
    if isinstance(v, str):
        return '&"%s"' % v[1:] if v.startswith("&") else '"%s"' % v.replace('"', '\\"')
    if isinstance(v, tuple):
        return "Color(%s)" % ", ".join(str(x) for x in (v if len(v) == 4 else v + (1,)))
    raise TypeError(v)


class Raw(str):
    pass


def mods(d):
    return Raw("Dictionary[StringName, float]({%s})" % ", ".join('&"%s": %s' % (k, float(v)) for k, v in d.items()))


def names(items):
    return Raw("Array[StringName]([%s])" % ", ".join('&"%s"' % i for i in items))


class Tres:
    def __init__(self, kind, script):
        self.kind, self.ext, self.body = kind, [], []
        self.put("script", self.link("Script", script))

    def link(self, kind, path):
        if (kind, path) not in self.ext:
            self.ext.append((kind, path))
        return Raw('ExtResource("%d")' % self.ext.index((kind, path)))

    def icon(self, name):
        path = "assets/icons/%s.svg" % name
        assert pathlib.Path(path).exists(), path
        return self.link("Texture2D", path)

    def put(self, key, value):
        self.body.append("%s = %s" % (key, lit(value)))

    def save(self, path):
        for kind, p in self.ext:
            assert kind == "Texture2D" or pathlib.Path(p).exists() or p.startswith("resources") or p.endswith((".res", ".png")), p
        head = '[gd_resource type="Resource" script_class="%s" load_steps=%d format=3]\n\n' % (self.kind, len(self.ext) + 1)
        head += "".join('[ext_resource type="%s" path="res://%s" id="%d"]\n' % (k, p, i) for i, (k, p) in enumerate(self.ext))
        (R / path).write_text(head + "\n[resource]\n" + "\n".join(self.body) + "\n")


def attack(id, spec):
    t = Tres("AttackData", "scripts/combat/attack_data.gd")
    t.put("id", "&" + id)
    for key, value in spec.items():
        t.put(key, value)
    t.save("attacks/%s.tres" % id)


def make(c):
    cid = c["id"]
    for i, spec in enumerate(c["combo"]):
        attack("%s_%d" % (cid, i + 1), spec)
    attack(cid + "_second", c["secondary"])
    for s in c["skills"]:
        attack("skill_" + s["id"], s["attack"])
        t = Tres("SkillData", "scripts/skills/skill_data.gd")
        t.put("id", "&" + s["id"])
        t.put("icon", t.icon(s["icon"]))
        t.put("attack", t.link("Resource", "resources/attacks/skill_%s.tres" % s["id"]))
        for key, value in s.items():
            if key == "buff_mods":
                t.put(key, mods(value))
            elif key not in ("id", "icon", "attack"):
                t.put(key, value)
        t.save("skills/%s.tres" % s["id"])
    for bid, (title, note, icon, bonus) in c["builds"].items():
        t = Tres("BuildData", "scripts/classes/build_data.gd")
        t.put("id", "&" + bid)
        t.put("display_name", title)
        t.put("description", note)
        t.put("icon", t.icon(icon))
        t.put("bonus", mods(bonus))
        t.save("builds/%s.tres" % bid)
    for bid, (tier, title, note, icon, tags, stacks, gives) in c["boons"].items():
        boon(cid, bid, tier, title, note, icon, tags, stacks, gives, bid)
    for s, tag in zip(c["skills"], c["ranks"]):
        boon(cid, "rank_" + s["id"], UNCOMMON, s["display_name"] + " 강화", "피해가 25% 늘고 재사용 대기시간이 8% 줄어든다.", s["icon"], tag, 3, {}, "", s["id"], .55)
    for fid, (first, second, title, note, icon, color) in c["fusions"].items():
        t = Tres("FusionData", "scripts/classes/fusion_data.gd")
        t.put("id", "&" + fid)
        t.put("class_id", "&" + cid)
        t.put("display_name", title)
        t.put("description", note)
        t.put("icon", t.icon(icon))
        t.put("color", color)
        t.put("first", t.link("Resource", "resources/builds/%s.tres" % first))
        t.put("second", t.link("Resource", "resources/builds/%s.tres" % second))
        t.save("fusions/%s.tres" % fid)
    for iid, (title, kit, icon, gives) in c["weapons"].items():
        t = Tres("ItemData", "scripts/items/item_data.gd")
        t.put("id", "&" + iid)
        t.put("display_name", title)
        t.put("slot", "weapon")
        t.put("icon", t.icon(icon))
        if kit not in ("base", "bone"):
            t.put("region", "&" + kit)
        t.put("mods", mods(gives))
        t.put("classes", names([cid]))
        t.put("hand_model", t.link("PackedScene", "scenes/weapons/%s_%s.tscn" % (c["weapon_kind"], kit)))
        t.put("hand_scale", c.get("weapon_scale", 1.0))
        t.save("items/%s.tres" % iid)
    for i, (oid, (title, note, rarity, goal, amount)) in enumerate(c["outfits"].items()):
        t = Tres("CosmeticData", "scripts/items/cosmetic_data.gd")
        t.put("id", "&" + oid)
        t.put("display_name", title)
        t.put("note", note)
        t.put("slot", "outfit")
        t.put("order", 10 + i)
        t.put("class_id", "&" + cid)
        t.put("texture", t.link("Texture2D", "assets/characters/outfits/%s.png" % oid))
        t.put("rarity", rarity)
        t.put("goal", "&" + goal)
        t.put("goal_amount", amount)
        t.save("cosmetics/%s.tres" % oid)
    t = Tres("ClassData", "scripts/classes/class_data.gd")
    ad, sd, bd = (t.link("Script", "scripts/%s.gd" % p) for p in ("combat/attack_data", "skills/skill_data", "classes/build_data"))
    t.put("id", "&" + cid)
    t.put("model", t.link("PackedScene", "assets/characters/models/%s.scn" % c["model"]))
    t.put("body", t.link("ArrayMesh", "assets/characters/bodies/%s.res" % cid))
    t.put("kit", t.link("Script", "scripts/classes/kits/%s_kit.gd" % cid))
    many = lambda kind, folder, ids: Raw("Array[%s]([%s])" % (kind, ", ".join(t.link("Resource", "resources/%s/%s.tres" % (folder, i)) for i in ids)))
    t.put("combo", many(ad, "attacks", ["%s_%d" % (cid, i + 1) for i in range(len(c["combo"]))]))
    t.put("secondary", t.link("Resource", "resources/attacks/%s_second.tres" % cid))
    t.put("skills", many(sd, "skills", [s["id"] for s in c["skills"]]))
    t.put("builds", many(bd, "builds", c["builds"]))
    t.put("texture", t.link("Texture2D", "assets/characters/%s_texture.png" % cid.capitalize()))
    t.put("secondary_icon", t.icon(c["secondary_icon"]))
    t.put("start_items", names([next(iter(c["weapons"]))]))
    t.put("hidden_nodes", Raw("Array[String]([%s])" % ", ".join('"%s"' % n for n in c["hidden"])))
    t.put("build", Raw("Dictionary[String, float]({%s})" % ", ".join('"%s": %s' % kv for kv in c["shape"].items())))
    t.put("per_level", mods(c["per_level"]))
    for key, value in c["data"].items():
        t.put(key, value)
    t.save("classes/%s.tres" % cid)


def boon(cid, bid, tier, title, note, icon, tags, stacks, gives, effect, skill="", weight=1.0):
    t = Tres("BoonData", "scripts/skills/boon_data.gd")
    t.put("id", "&" + bid)
    t.put("display_name", title)
    t.put("description", note)
    t.put("icon", t.icon(icon))
    t.put("tags", names(tags.split()))
    t.put("max_stacks", stacks)
    t.put("weight", weight)
    t.put("classes", names([cid]))
    if effect:
        t.put("effect", "&" + effect)
    if skill:
        t.put("skill", "&" + skill)
    if gives:
        t.put("mods", mods(gives))
    t.put("tier", tier)
    t.save("boons/%s.tres" % bid)


def share_tags(like):
    """공용 능력이 새 계열에도 쓰이게, 성격이 가까운 기존 계열의 꼬리표를 따라 붙인다."""
    count = 0
    for path in sorted((R / "boons").glob("*.tres")):
        text = path.read_text()
        found = re.search(r"tags = Array\[StringName\]\(\[(.*?)\]\)", text)
        if not found or "\nclasses = " in text:
            continue
        tags = re.findall(r'&"(\w+)"', found.group(1))
        extra = [new for new, old in like.items() if old in tags and new not in tags]
        if extra:
            path.write_text(text.replace(found.group(0), "tags = " + names(tags + extra)))
            count += len(extra)
    print("공용 능력에 붙인 꼬리표", count)


if __name__ == "__main__":
    alike = {}
    for path in sorted(pathlib.Path("tools/classes").glob("*.py")):
        spec = importlib.util.spec_from_file_location(path.stem, path)
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        make(module.CLASS)
        alike.update(module.CLASS["alike"])
        print("직업", path.stem)
    share_tags(alike)
