class_name Link
extends Node
## 두 모험가를 잇는 통로. 무엇으로 이었는지는 하위 클래스만 안다.

signal opened()
signal received(bytes: PackedByteArray)
signal closed(reason: String)
## 방이 만들어졌다. code를 동료에게 알려 준다.
signal hosted(code: String)
## 이어지기까지의 걸음이 바뀌었다.
signal stepped()

var is_open := false
## 지금 무엇을 하는 중인지 한 줄. 잇는 동안 화면에 보여 준다.
var step := "":
	set(value):
		if step != value:
			step = value
			stepped.emit()


## 방을 연다.
func host() -> void:
	pass


func join(_code: String) -> void:
	pass


## sure가 거짓이면 사라져도 되는 소식이다. 늦게 온 것보다 새것이 낫다.
func send(_bytes: PackedByteArray, _sure := true) -> void:
	pass


## 길이와 상관없이 아직 보내지 못하고 쌓인 양이 많으면 참.
func is_clogged() -> bool:
	return false


func shut(reason := "") -> void:
	if is_queued_for_deletion():
		return
	is_open = false
	queue_free()
	closed.emit(reason)
