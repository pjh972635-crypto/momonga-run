# ABYSSAL : THE LOST DEPTHS

Godot 4.6로 만드는 2.5D 액션 로그라이크. 적을 쓰러뜨려 모은 혼으로 능력을 뽑고, 걸고, 합치며 열여섯 걸음을 내려간다. 혼자서도, 둘이서도 한다. 지금 버전은 6.0.1이다.

## 실행
Godot 4.6.3에서 `project.godot`를 열고 F5. 빌드는 `godot --headless --export-release Windows build/windows/Abyssal.exe`.

## 조작
WASD 이동 · 좌클릭 공격 · 우클릭 방어(기사)/보조 공격 · Space 회피 · Q E R F 스킬 · Tab 모험가(장비, 스킬, 외형) · C 뽑기 · M 지도(야영지에서는 옛길) · Esc 일시정지

## 구조
- `scripts/classes/kits/` 직업별 규칙 (고유 자원, 능력 효과). 공통 틀은 `class_kit.gd`
- `resources/` 직업, 스킬, 공격, 능력, 빌드, 장비, 적의 수치. 폴더에 `.tres`를 넣으면 자동으로 등록된다
- `scripts/skills/skill_runner.gd` 스킬 종류별 실행
- 직업 추가: `ClassKit`을 상속한 스크립트 하나와 `resources/classes/`의 `.tres` 하나

- `resources/regions/` 지역 수치, `scripts/regions/` 지역 장치와 소품. 적, 공격, 조우, 장비는 `region` 값으로 지역에 묶인다
- `resources/cosmetics/`, `resources/achievements/` 외형과 의뢰
- `scripts/endless/` 끝없는 심연, `resources/materials/` 재료
- 업데이트 기록: `docs/update2/` (0.4.0), `docs/update3/` (0.5.0), `docs/update4/` (1.0.0), `docs/update5/` (3.0.0을 향한 단계별 기록), `docs/update6/` (3.1.0), `docs/update7/` (3.2.0부터), `docs/update8/` (5.5.0부터)
- `scripts/descent/` 이어지는 한 판: 막과 걸음, 갈림길의 문, 오늘의 운명, 그늘. `scripts/skills/fate.gd`와 `scripts/systems/fortune.gd`가 뽑기의 규칙이다. 설계는 `docs/update8/LUCK_DESIGN.md`
- `scripts/camp/` 등불 야영지와 심연 낚시. `scripts/systems/save_move.gd`가 예전 저장본을 옮긴다
- 열린 세계는 `../open-world-kit/`으로 옮겼다. 다른 게임의 바탕으로 쓴다
- `tools/stories/` 이야기 원고. `tools/make_stories.py`와 `tools/make_people.py`가 `.tres`로 옮긴다

## 검증
```
godot --headless --fixed-fps 60 res://tests/run_tests.tscn                 # 공통 기능
CLASS=mage godot --headless --fixed-fps 60 res://tests/class_tests.tscn    # 직업별
CLASS=mage SKILL=1 SEED=1 REGION=frost godot --headless --fixed-fps 60 res://tests/cycle.tscn  # 봇이 전체 완주
REGION=frost PART=mobs godot --headless --fixed-fps 60 res://tests/region_tests.tscn  # 지역별 (place, mobs, boss)
godot --headless --fixed-fps 60 res://tests/meta_tests.tscn                # 외형, 의뢰, 저장, 편의 기능
WHERE=hub godot --headless res://tests/ui_shots.tscn                       # 창이 화면을 넘는지
CLASS=mage CAMPAIGN=1 RUNS=30 godot --headless --fixed-fps 60 res://tests/cycle.tscn  # 성장하며 지역을 차례로
PART=flow godot --headless --fixed-fps 60 res://tests/endless_tests.tscn     # 무한 모드 (plan, flow, boss)
CLASS=mage godot --headless --fixed-fps 60 res://tests/first_run.tscn          # 첫 탐험 안내
godot --headless res://tests/load_times.tscn                               # 지역 입장 시간과 메모리
```
웹 빌드는 `godot --headless --export-release Web` 뒤에 `python3 tools/split_web.py ../abyssal-web`를 꼭 돌린다. 큰 파일을 조각으로 나눠, 받다가 끊겨도 이어받게 한다.

웹에서 바로 하기: https://pjh972635-crypto.github.io/momonga-run/abyssal-web/

현황은 [docs/CHECKLIST.md](docs/CHECKLIST.md).

## 광고 영상 촬영
`tests/reel.tscn`(전투), `tests/reel_looks.tscn`(인물)를 `--write-movie`로 찍는다. 세로 1080×1920은 `override.cfg`에서 창 크기를 바꿔야 한다. 전투는 봇이 실제로 플레이한다.

## 외부 자원
KayKit (CC0) · game-icons.net (CC BY 3.0) · Cinzel, 나눔명조, Noto Sans KR (OFL). 음악과 효과음은 직접 합성.

## 안드로이드

- 내보내기 프리셋 `Android` (arm64, 모바일 렌더러). Android SDK의 `apksigner`와 JDK, Godot Android 템플릿이 필요하다.
- 서명 키는 저장소에 넣지 않는다. `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `_USER`, `_PASSWORD` 환경변수로 넘긴다.
- PC에서 터치 화면 시험: 실행 인자 끝에 `-- --touch`를 붙인다. 테스트는 `res://tests/touch_tests.tscn -- --touch`.
