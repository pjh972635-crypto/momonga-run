class_name WorldData
extends Resource
## 미리 구운 세계: 높이, 걸을 수 있는 곳, 땅의 조각, 나무와 풀. tools/bake_world.gd가 만든다.

const GRID := 2.0
const CHUNK := 16

@export var columns := 0
@export var rows := 0
@export var heights: PackedFloat32Array
## 0보다 크면 걸을 수 있다. 가장자리까지의 거리다.
## 지역 -> 돌아올 것들 [조각, 자리, 각도]
@export var growth := {}
@export var walk: PackedFloat32Array
## 땅 조각의 꼭짓점 배열들
@export var ground: Array[Array] = []
@export var ground_index: PackedInt32Array
## 막힌 가장자리를 따라 세운 벽의 삼각형
@export var fence: PackedVector3Array
## [조각 이름, 개수, MultiMesh 버퍼, 차지하는 상자, 그림자를 드리우는가]
@export var scatter: Array[Array] = []
## 부딪히는 나무와 바위: x, z, 반지름. 반지름이 음수면 다음 칸에 상자의 반쪽 크기와 각도가 온다.
@export var trunks: PackedVector3Array
## "마을/조각" -> 그 조각이 선 자리
@export var spots: Dictionary[String, Vector2] = {}


func _sample(table: PackedFloat32Array, pos: Vector2) -> float:
	var spot := (pos - WorldPlan.RECT.position) / GRID
	var x := clampf(spot.x, 0.0, columns - 1.001)
	var y := clampf(spot.y, 0.0, rows - 1.001)
	var i := int(x)
	var j := int(y)
	var at := j * columns + i
	var fx := x - i
	return lerpf(lerpf(table[at], table[at + 1], fx), lerpf(table[at + columns], table[at + columns + 1], fx), y - j)


func height(pos: Vector2) -> float:
	return _sample(heights, pos)


func openness(pos: Vector2) -> float:
	return _sample(walk, pos)
