class_name ItemData
extends Resource
## 장비 원형. 실제 획득품은 ItemFactory가 등급과 옵션을 굴려 만든다.

@export var id: StringName
@export var display_name := ""
@export_enum("weapon", "helmet", "armor", "gloves", "boots", "necklace", "ring", "relic") var slot := "weapon"
@export var icon: Texture2D
## 비어 있으면 모든 직업이 쓴다.
@export var classes: Array[StringName] = []
@export var mods: Dictionary[StringName, float] = {}
## 이 지역에서만 떨어진다. 비어 있으면 어디서나 나온다.
@export var region: StringName
## 유물의 고정 효과. relic으로 표시된 BoonData의 id다.
@export var effect: StringName

@export_group("Appearance")
## 손에 드는 모델. 비어 있으면 직업 모델에 내장된 노드(show_nodes)를 쓴다.
@export var hand_model: PackedScene
@export var hand_bone := "handslot.r"
@export var hand_scale := 1.0
## 손에 든 모델과 몸에 보이는 부위의 색.
@export var tint := Color.WHITE
@export var glow := 0.0
## GearLook이 붙이는 장식.
@export var look: StringName
## 장착 시 보이게 할 캐릭터 모델의 노드 이름.
@export var show_nodes: Array[String] = []
