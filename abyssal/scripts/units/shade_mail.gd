class_name ShadeMail
extends Node3D
## 월식 갑주: 몸 둘레를 도는 검은 조각과 등 뒤의 월식 고리.

var _left := 6.0
var _player: Player


static func wrap(player: Player, seconds: float) -> void:
	for old in player.get_children():
		if old is ShadeMail:
			old.queue_free()
	var mail := ShadeMail.new()
	mail._player = player
	mail._left = seconds
	player.add_child(mail)
	mail.position.y = player.lift


func _ready() -> void:
	add_child(RegionProps.node(RegionProps.PREFIX + "a_void_mail", 1.0))


func _process(delta: float) -> void:
	_left -= delta
	rotation.y += delta * 2.4
	if _left <= 0.0 or _player.shield <= 0.0:
		queue_free()
