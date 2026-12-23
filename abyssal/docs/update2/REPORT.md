# 메가 업데이트 2.0: 최종 보고 (0.4.0)

## 추가된 지역
| 지역 | 환경 장치 | 일반 몬스터 | 정예 | 보스 |
|---|---|---|---|---|
| 얼어붙은 망각 | 한파, 빙판, 고드름 | 빙결 늑대, 서리 마법사, 얼음 갑옷 기사, 얼음 망령 | 고대 빙하 골렘 | 빙하의 수호자 이스카르 |
| 침몰한 왕국 | 해류, 분출구, 침수 | 심연의 촉수, 산호 갑옷 병사, 심해 추적자, 수몰된 망령 | 고대 왕국의 수호자 | 고대 수호자 탈라손 |
| 공허의 경계 | 차원문, 중력장, 균열 | 균열 마법사, 차원 파수꾼, 공허의 추적자, 뒤틀린 기사 | 공허의 포식자 | 경계의 문지기 네메론 |

## 추가된 것
- 아이템 41종, 유물 효과, 전용 능력 11종, 사건 11종, 기록 조각 12개, 정예 접사
- 외형 43종 (의상 18, 머리 9, 등 6, 무기 빛 5, 기운 5), 의뢰 41개

## 캐릭터 디자인
- 직업마다 어깨, 허리, 등 장식으로 윤곽을 다르게 했다
- 착용한 장비가 모델에 보인다. 외형은 능력치와 따로 고른다

## UI와 편의 기능
- 모험가 창 (장비, 능력, 스킬, 빌드, 외형), 큰 지도, 도감, 네 갈래 설정, 대장간 재설정
- HUD에 상태이상 아이콘과 목표, 보스 이름 배너
- 자동 줍기, 더 좋은 장비 자동 장착, 자동 분해, 잠금, 일괄 분해, 능력치 비교

## 기존 시스템 변경
- 지하묘지에 고정되어 있던 배경, 음악, 조우, 보스 연출을 지역 데이터로 옮겼다
- 저장 형식을 올렸다. 이전 저장은 자동으로 변환한다
- 적의 냉기가 플레이어를 느리게 하고 얼린다
- 지역 난이도 배율을 다시 정했다 (`BALANCE.md`)

## 발견한 오류와 해결
- 문이 닫힐 때 문턱에 있던 적이 밖에 갇히면 방이 끝나지 않을 수 있음 → 밖으로 나간 적을 안으로 들인다
- 노리던 분신이 사라진 순간 특수 공격을 쓰면 오류 → 대상을 다시 고른다
- 달성할 수 없는 의뢰 3개 → 목표 수를 고치고, 모든 의뢰가 달성 가능한지 검사하는 테스트를 넣었다
- 흰 빛 번짐, 날씨 입자 크기, 차원문 반복 이동, 비대칭 투사체 → 고쳤다
- 보스 테스트가 가끔 실패 → 보스가 스스로 쓴 공격이 측정에 섞였다. 테스트를 고쳤다

## 테스트 결과
| 테스트 | 통과 | 실패 |
|---|---|---|
| 공통 run_tests | 98 | 0 |
| 직업별 class_tests (6개 직업) | 434 | 0 |
| 지역별 region_tests (4개 지역) | 467 | 0 |
| 외형, 의뢰, 저장 meta_tests | 39 | 0 |
| 터치 touch_tests | 64 | 0 |
| 창 크기 ui_shots (PC, 터치) | 48 | 0 |

- 성장 봇: `BALANCE.md`
- 터치 봇과 마우스 봇: 6개 직업 모두 지하묘지 완주
- 네 지역 반복 진입: 메모리 증가 0MB
- 웹 빌드: Chromium의 PC와 휴대폰 화면에서 메뉴, 던전 입장, 이동, 공격, 모험가 창 확인
- APK: 서명과 버전만 확인

## 미완성과 미확인
- 기획서의 2~4지역은 만들지 않았다
- 실제 휴대폰, 아이폰과 Safari, 실제 FPS, 소리는 확인하지 못했다
- 난이도는 봇으로만 맞췄다
- 직업별 전용 모델은 없다. KayKit 모델에 의상과 장식을 더했다
- 협동 플레이가 없어 기사의 아군 보호는 자기 보호막만 있다

## 다음 업데이트 제안
1. 실제 기기에서 난이도, FPS, 소리 조정
2. 기획서의 2~4지역
3. 직업별 전용 모델과 애니메이션
4. 지역을 이어서 도전하는 심층 모드

## 파일 목록 (이미지, 소리, `.tres` 자료, `.import`, `.uid` 제외)
### 신규
- `docs/update2/ANALYSIS.md`
- `docs/update2/BALANCE.md`
- `scripts/characters/goals.gd`
- `scripts/characters/player_look.gd`
- `scripts/characters/wear_props.gd`
- `scripts/enemies/attack_powers.gd`
- `scripts/enemies/bodies/block_body.gd`
- `scripts/enemies/bodies/tentacle_body.gd`
- `scripts/enemies/bodies/wolf_body.gd`
- `scripts/enemies/elite_affix.gd`
- `scripts/enemies/enemy_look.gd`
- `scripts/enemies/pull_field.gd`
- `scripts/items/cosmetic_data.gd`
- `scripts/items/relic_effects.gd`
- `scripts/regions/breakable.gd`
- `scripts/regions/event_altar.gd`
- `scripts/regions/event_data.gd`
- `scripts/regions/gimmicks/cold_wave.gd`
- `scripts/regions/gimmicks/current.gd`
- `scripts/regions/gimmicks/flood.gd`
- `scripts/regions/gimmicks/gravity_well.gd`
- `scripts/regions/gimmicks/icicle_fall.gd`
- `scripts/regions/gimmicks/pressure_vent.gd`
- `scripts/regions/gimmicks/rift_burst.gd`
- `scripts/regions/gimmicks/room_gimmick.gd`
- `scripts/regions/gimmicks/slippery_ice.gd`
- `scripts/regions/gimmicks/warp_pads.gd`
- `scripts/regions/hazard.gd`
- `scripts/regions/lore_page.gd`
- `scripts/regions/page_data.gd`
- `scripts/regions/region_data.gd`
- `scripts/regions/region_props.gd`
- `scripts/regions/secret_seal.gd`
- `scripts/regions/sluice_valve.gd`
- `scripts/regions/weather.gd`
- `scripts/systems/achievement_data.gd`
- `scripts/ui/equip_page.gd`
- `scripts/ui/event_menu.gd`
- `scripts/ui/looks_page.gd`
- `scripts/ui/map_menu.gd`
- `scripts/ui/model_preview.gd`
- `scripts/ui/region_menu.gd`
- `scripts/ui/tab_menu.gd`
- `shaders/cutaway.gdshaderinc`
- `shaders/region_prop.gdshader`
- `shaders/zone.gdshader`
- `tests/lineup.gd`
- `tests/lineup.tscn`
- `tests/meta_tests.gd`
- `tests/meta_tests.tscn`
- `tests/region_tests.gd`
- `tests/region_tests.tscn`
- `tests/ui_shots.gd`
- `tests/ui_shots.tscn`
- `tools/make_outfits.py`

### 수정
- `README.md`
- `docs/CHECKLIST.md`
- `export_presets.cfg`
- `project.godot`
- `scripts/bosses/boss.gd`
- `scripts/characters/character_visual.gd`
- `scripts/combat/attack_data.gd`
- `scripts/combat/combatant.gd`
- `scripts/combat/melee_query.gd`
- `scripts/combat/status_effects.gd`
- `scripts/core/dungeon_stage.gd`
- `scripts/core/hub_stage.gd`
- `scripts/core/main_menu.gd`
- `scripts/core/stage.gd`
- `scripts/dungeons/combat_room.gd`
- `scripts/dungeons/dungeon_builder.gd`
- `scripts/dungeons/dungeon_layout.gd`
- `scripts/dungeons/encounter_data.gd`
- `scripts/enemies/enemy.gd`
- `scripts/enemies/enemy_data.gd`
- `scripts/items/item_data.gd`
- `scripts/items/item_drop.gd`
- `scripts/items/item_factory.gd`
- `scripts/player/player.gd`
- `scripts/skills/boon_data.gd`
- `scripts/systems/controls.gd`
- `scripts/systems/database.gd`
- `scripts/systems/events.gd`
- `scripts/systems/profile.gd`
- `scripts/systems/run.gd`
- `scripts/systems/settings.gd`
- `scripts/systems/stats.gd`
- `scripts/systems/vfx.gd`
- `scripts/ui/class_menu.gd`
- `scripts/ui/codex_menu.gd`
- `scripts/ui/game_ui.gd`
- `scripts/ui/hud.gd`
- `scripts/ui/inventory_menu.gd`
- `scripts/ui/item_button.gd`
- `scripts/ui/minimap.gd`
- `scripts/ui/pause_menu.gd`
- `scripts/ui/result_menu.gd`
- `scripts/ui/settings_menu.gd`
- `scripts/ui/smith_menu.gd`
- `scripts/ui/touch_controls.gd`
- `scripts/ui/ui_style.gd`
- `scripts/units/decoy.gd`
- `shaders/dungeon.gdshader`
- `tests/bot_input.gd`
- `tests/class_tests.gd`
- `tests/cycle.gd`
- `tests/gallery.gd`
- `tests/run_tests.gd`
- `tests/touch_tests.gd`
- `tools/make_audio.py`

신규 `.tres` 자료: 267개 (`resources/` 아래)
