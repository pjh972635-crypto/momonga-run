# Open World Kit

ABYSSAL 5.2.0의 열린 세계만 떼어 낸 Godot 4.6 프로젝트다. 다음 게임의 재료로 쓰려고 따로 보관한다. ABYSSAL의 빌드에는 들어가지 않는다.

## 열기
Godot 4.6에서 이 폴더를 연다. 시작 장면은 `scenes/hub.tscn`이고, 기록이 없으면 기사로 새로 만든다.

## 들어 있는 것
| 것 | 어디 |
|---|---|
| 땅, 길, 마을, 명소의 자리 | `scripts/world/world_plan.gd`, `world_sites.gd` |
| 구운 지형 | `resources/world/world.res` (`tools/bake_world.gd`가 만든다) |
| 세계의 진행: 낮밤, 날씨, 만남, 사건 | `scripts/core/hub_stage.gd`, `day_time.gd`, `world_life.gd` |
| 들판 무리와 밤의 군주 | `wild_pack.gd` |
| 마을 사람과 부탁 | `resources/npcs`, `resources/requests` |
| 길 위의 사건, 마을 습격, 채집, 탈것, 나의 터, 동행, 발자취 | `road_event.gd`, `siege.gd`, `world_find.gd`, `steed.gd`, `homestead.gd`, `fellow_spot.gd`, `trail_mark.gd` |
| 큰 지도와 작은 지도 | `scripts/ui/world_map_menu.gd`, `world_minimap.gd` |

## 던전 잇기
던전은 없다. 문을 고르면 `HubStage.gate_opened(region)` 신호가 나온다. 여기에 게임의 던전을 잇고, 돌아올 때 `DemoGate.clear(region)`처럼 기록을 적은 뒤 `Router.go(Router.HUB)`를 부른다. 잇지 않으면 빈 문이라고 알려 주고, "돌파한 셈 친다"로 뒤의 변화를 볼 수 있다.

## 온라인
없다. `scripts/net/offline.gd`가 언제나 "이어져 있지 않다"고 답한다. 온라인을 붙일 때는 이 파일을 바꾼다.

## 시험
`godot --headless --fixed-fps 60 res://tests/world_tests.tscn`처럼 돌린다. 킷에 맞춘 것은 `compile_check`, `world_tests`, `wild_tests`, `steed_tests`, `road_tests`, `siege_tests`, `growth_tests`, `home_tests`, `foil_tests`다.
`tests/`의 나머지는 ABYSSAL의 던전, 무한 모드, 협동을 보던 것이라 여기서는 돌지 않는다. 지워도 된다.
