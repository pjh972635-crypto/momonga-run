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
		&"descents": return Profile.descent_runs()
		&"descent_wins": return Profile.descent_wins()
		&"depth": return Profile.descent_depth()
		&"class_depth": return Profile.descent_record(target).get("best", 0)
		&"nights": return Profile.deepest_night()
		&"unsealed": return Unlocks.FATES.size() + Unlocks.CARDS.size() - Unlocks.sealed().size()
		&"fates": return Profile.fates_won()
		&"cards": return CardBook.count(CardBook.Rim.SEEN)
		&"silver": return CardBook.count(CardBook.Rim.SILVER)
		&"gilded": return CardBook.count(CardBook.Rim.GOLD)
		&"legends": return CardBook.all().filter(func(b: BoonData) -> bool: return b.tier >= BoonData.Tier.LEGENDARY and Profile.cards.has(String(b.id))).size()
		&"vow_best": return Profile.vow_best.values().max() if Profile.vow_best else 0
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
		&"descents": return "심연으로 %d번 뛰어내리기" % amount
		&"descent_wins": return "끝의 목소리를 %d번 이기기" % amount
		&"depth": return "한 판에 %d걸음 내려가기" % amount
		&"class_depth": return "%s %d걸음 내려가기" % [UiStyle.toward(Database.player_class(target).display_name), amount]
		&"nights": return "%s을 이기기" % Night.title(amount)
		&"unsealed": return "잠긴 운명과 카드를 %d가지 열기" % amount
		&"dailies": return "오늘의 판을 %d번 하기" % amount
		&"day_streak": return "오늘의 판을 %d일 이어서 하기" % amount
		&"fates": return "운명 %d가지로 이기기" % amount
		&"cards": return "패첩에 카드 %d장 모으기" % amount
		&"silver": return "은테 두른 카드 %d장" % amount
		&"gilded": return "금테 두른 카드 %d장" % amount
		&"legends": return "전설과 신화 %d가지 가져 보기" % amount
		&"draws": return "%d번 뽑기" % amount
		&"redraws": return "주사위를 %d번 굴리기" % amount
		&"bets": return "걸기 %d번" % amount
		&"bets_lost": return "걸다가 %d번 깨지기" % amount
		&"jackpots": return "같은 색 셋을 %d번 펴기" % amount
		&"bets_won": return "걸기에서 %d번 이기기" % amount
		&"forges": return "능력을 %d번 합치기" % amount
		&"casts": return "심연에 낚싯줄을 %d번 드리우기" % amount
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
		&"vows": return "맹약을 걸고 %d번 돌파" % amount
		&"fellow_meet": return "다른 주인공 %d명과 만나기" % amount
		&"fellow_wins": return "동행과 함께 %d번 돌파" % amount
		&"fellow_bond": return "동행 %d명과 속마음 나누기" % amount
		&"answers": return "사건방에서 나만의 답 %d번 찾기" % amount
		&"vow_best": return "무게 %d의 맹약으로 돌파" % amount
		&"vow_regions": return "지역 %d곳을 맹약으로 돌파" % amount
		&"drafts": return "지워진 초고 %d종 쓰러뜨리기" % amount
		&"foils": return "지난날의 그늘 %d번 넘어서기" % amount
		&"flawless": return "피해 없이 보스전 %d번 승리" % amount
	return ""
