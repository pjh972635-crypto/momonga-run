# 0.5.0: 시작 시점 분석

기준 커밋 `45223c3` (0.4.0). 문제가 생기면 이 커밋으로 돌아온다.

| 항목 | 0.4.0 |
|---|---|
| 지역 | 4곳 |
| 장비 원형 | 등급, 강화, 옵션 재설정. 재료 없음 |
| 마지막 지역 뒤의 할 거리 | 없음 |
| 저장 | 임시 파일에 쓰고 바꾼다. 백업 없음, 앱이 꺼질 때 저장 없음 |
| 캐릭터 | 방향이 순간에 바뀌고, 등급이 겉모습에 드러나지 않음 |
| UI | 화면마다 틀이 조금씩 다름 |

## 지킨 것
직업 6종, 스킬, 빌드, 장비, 강화, 재설정, 의뢰, 도감, 기록, 기존 지역 4곳은 그대로 두고 더했다. 0.4.0 저장을 그대로 읽는다.

## 어디에 있나
- `scripts/endless/` 끝없는 심연 (물결 계획, 무대, 법칙)
- `scripts/enemies/bodies/` 새 몬스터의 몸과 움직임, `scripts/enemies/attack_powers.gd` 특수 공격
- `resources/materials/`, `scripts/items/material_data.gd` 재료
- `scripts/characters/player_look.gd`, `wear_props.gd` 겉모습
