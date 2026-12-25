class_name Goals
## 외형 해금과 업적이 함께 쓰는 조건 계산. 저장 데이터만 보고 진행도를 낸다.

static func progress(kind: StringName, target: StringName = &"", owner_class: StringName = &"") -> int:
	match kind:
		&"free": return 1
		&"clear": return Profile.region_clears.get(String(target), 0)
		&"clear_all":
			return RegionData.ordered().filter(func(r: RegionData) -> bool: return Profile.region_clears.has(String(r.id))).size()
		&"mastery": return Profile.mastery_level(owner_class if owner_class else Profile.class_id)
		&"mastery_any":
			var best := 0
			for id: StringName in Database.table("classes"):
				best = maxi(best, Profile.mastery_level(id))
			return best
		&"classes": return Profile.mastery.size()
		&"kill": return Profile.codex.get(String(target), 0)
		&"kills":
			var total := 0
			for count: int in Profile.codex.values():
				total += count
			return total
		&"species": return Profile.codex.size()
		&"pages":
			return Profile.pages.size() if not target else PageData.of_region(target).filter(func(p: PageData) -> bool: return Profile.pages.has(String(p.id))).size()
		&"relics": return Profile.relics_found.size()
		&"gear": return Profile.gear_found.size()
		&"sets": return SetData.ordered().filter(func(kit: SetData) -> bool: return kit.armor().values().all(func(i: ItemData) -> bool: return Profile.gear_found.has(String(i.id)))).size()
		&"wins": return Profile.wins
		&"endless": return Profile.best_wave()
		&"runs": return Profile.runs
		&"requests": return RequestData.finished()
		&"places": return Profile.found.size()
		&"vow_best": return Profile.vow_best.values().max() if Profile.vow_best else 0
		&"steeds": return Steed.tamed()
		&"drafts": return Database.table("enemies").values().filter(func(e: EnemyData) -> bool: return e.sketch and Profile.codex.has(String(e.id))).size()
		&"vow_regions": return Profile.vow_best.size()
	return Profile.totals.get(String(kind), 0)


static func region_name(id: StringName) -> String:
	return Database.region(id).display_name


## 조건을 한 줄로 설명한다.
static func describe(kind: StringName, amount: int, target: StringName = &"", owner_class: StringName = &"") -> String:
	match kind:
		&"free": return "기본"
		&"clear": return "%s %d회 돌파" % [region_name(target), amount]
		&"clear_all": return "지역 %d곳 돌파" % amount
		&"mastery": return "%s 숙련도 %d" % [Database.player_class(owner_class).display_name if owner_class else "현재 직업", amount]
		&"mastery_any": return "아무 직업 숙련도 %d" % amount
		&"classes": return "직업 %d개로 탐험" % amount
		&"kill": return "%s %d회 처치" % [Database.enemy(target).display_name, amount]
		&"kills": return "적 %d마리 처치" % amount
		&"species": return "몬스터 %d종 발견" % amount
		&"pages": return "%s기록 조각 %d개" % [region_name(target) + " " if target else "", amount]
		&"relics": return "유물 %d종 발견" % amount
		&"wins": return "%d회 돌파" % amount
		&"runs": return "%d회 탐험" % amount
		&"secrets": return "숨겨진 방 %d곳 발견" % amount
		&"events": return "사건 %d번 겪기" % amount
		&"pits": return "적을 구덩이에 %d번 떨어뜨리기" % amount
		&"parries": return "완벽 방어·회피 %d번" % amount
		&"specials": return "특수 정예 %d마리 처치" % amount
		&"dismantled": return "장비 %d개 분해" % amount
		&"upgrades": return "장비 강화 %d번" % amount
		&"endless": return "끝없는 심연 %d물결 돌파" % amount
		&"promotions": return "장비 승급 %d번" % amount
		&"imprints": return "각인 %d번 새기기" % amount
		&"gear": return "방어구 %d종 발견" % amount
		&"sets": return "장비 세트 %d벌 모으기" % amount
		&"trials": return "보스 시련 %d번 넘기" % amount
		&"counters": return "푸른 빛 %d번 맞받아치기" % amount
		&"requests": return "마을 사람의 부탁 %d개 들어주기" % amount
		&"places": return "세계에서 %d곳 찾기" % amount
		&"lords": return "밤의 군주 %d번 쓰러뜨리기" % amount
		&"sieges": return "마을 습격 %d번 막아 내기" % amount
		&"vows": return "맹약을 걸고 %d번 돌파" % amount
		&"fellow_meet": return "다른 주인공 %d명과 만나기" % amount
		&"fellow_wins": return "동행과 함께 %d번 돌파" % amount
		&"fellow_bond": return "동행 %d명과 속마음 나누기" % amount
		&"answers": return "사건방에서 나만의 답 %d번 찾기" % amount
		&"home_works": return "나의 터에 시설 %d가지 놓기" % amount
		&"vow_best": return "무게 %d의 맹약으로 돌파" % amount
		&"vow_regions": return "지역 %d곳을 맹약으로 돌파" % amount
		&"drafts": return "지워진 초고 %d종 쓰러뜨리기" % amount
		&"foils": return "지난날의 그늘 %d번 넘어서기" % amount
		&"roads": return "길 위의 사람 %d번 돕거나 거래하기" % amount
		&"wilds": return "들판의 무리 %d번 흩기" % amount
		&"steeds": return "직업의 탈것 %d마리 길들이기" % amount
		&"ridden": return "탈것으로 %dm 달리기" % amount
		&"flawless": return "피해 없이 보스전 %d번 승리" % amount
	return ""
