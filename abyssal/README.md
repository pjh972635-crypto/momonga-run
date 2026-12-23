# ABYSSAL : THE LOST DEPTHS

Godot 4.6로 만드는 2.5D 액션 로그라이트 RPG. 개발 중인 0.2.0 버전이다.

## 실행
Godot 4.6.3에서 `project.godot`를 열고 F5. 빌드는 `godot --headless --export-release Windows build/windows/Abyssal.exe`.

## 조작
WASD 이동 · 좌클릭 공격 · 우클릭 방어(기사)/보조 공격 · Space 회피 · Q E R F 스킬 · Tab 장비 · Esc 일시정지

## 구조
- `scripts/classes/kits/` 직업별 규칙 (고유 자원, 능력 효과). 공통 틀은 `class_kit.gd`
- `resources/` 직업, 스킬, 공격, 능력, 빌드, 장비, 적의 수치. 폴더에 `.tres`를 넣으면 자동으로 등록된다
- `scripts/skills/skill_runner.gd` 스킬 종류별 실행
- 직업 추가: `ClassKit`을 상속한 스크립트 하나와 `resources/classes/`의 `.tres` 하나

## 검증
```
godot --headless --fixed-fps 60 res://tests/run_tests.tscn                 # 공통 기능
CLASS=mage godot --headless --fixed-fps 60 res://tests/class_tests.tscn    # 직업별
CLASS=mage SKILL=1 SEED=1 godot --headless --fixed-fps 60 res://tests/cycle.tscn  # 봇이 전체 완주
```
현황은 [docs/CHECKLIST.md](docs/CHECKLIST.md).

## 외부 자원
KayKit (CC0) · game-icons.net (CC BY 3.0) · Cinzel, 나눔명조, Noto Sans KR (OFL). 음악과 효과음은 직접 합성.

## 안드로이드

- 내보내기 프리셋 `Android` (arm64, 모바일 렌더러). Android SDK의 `apksigner`와 JDK, Godot Android 템플릿이 필요하다.
- 서명 키는 저장소에 넣지 않는다. `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `_USER`, `_PASSWORD` 환경변수로 넘긴다.
- PC에서 터치 화면 시험: 실행 인자 끝에 `-- --touch`를 붙인다. 테스트는 `res://tests/touch_tests.tscn -- --touch`.
