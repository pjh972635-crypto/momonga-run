class_name CreditsMenu
extends Modal
## 외부 자원의 출처. 아이콘(CC BY 3.0)은 표기가 의무다.

const LINES := [
	["3D 모델 · 애니메이션", "KayKit (Kay Lousberg) — Adventurers, Skeletons, Dungeon Remastered · CC0"],
	["아이콘", "game-icons.net (Lorc, Delapouite 외 기여자) · CC BY 3.0 · 색상 변경"],
	["글꼴", "Cinzel, 나눔명조, Noto Sans KR · SIL Open Font License 1.1"],
	["음악 · 효과음", "이 게임을 위해 직접 합성"],
	["엔진", "Godot Engine · MIT License (godotengine.org/license)"],
]


func _init() -> void:
	pauses = false
	dim = 0.92


func _fill() -> void:
	column.add_child(UiStyle.label("제작 정보", UiStyle.HEAD_FONT, 50, UiStyle.GOLD))
	column.add_child(UiStyle.gap(16))
	for line: Array in LINES:
		column.add_child(UiStyle.label(line[0], UiStyle.HEAD_FONT, 24, UiStyle.TEXT))
		column.add_child(UiStyle.label(line[1], UiStyle.BODY_FONT, 20, UiStyle.TEXT_DIM))
		column.add_child(UiStyle.gap(6))
	add_button("닫기", close, true)
