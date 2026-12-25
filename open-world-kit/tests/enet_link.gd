class_name EnetLink
extends Link
## 시험용: 같은 컴퓨터의 두 게임을 곧바로 잇는다.

const PORT := 24117

var port := PORT
var address := "127.0.0.1"
## 시험용: 이만큼(초) 늦게 도착하게 하고, 이 비율만큼 가벼운 소식을 잃는다.
var lag := 0.0
var loss := 0.0

var _net := ENetConnection.new()
var _peer: ENetPacketPeer
var _late: Array[Array] = []
var _clock := 0.0


func host() -> void:
	if _net.create_host_bound("*", port, 1, 2) != OK:
		shut.call_deferred("방을 만들지 못했다")
		return
	hosted.emit.call_deferred("LOCAL")


func join(_code: String) -> void:
	if _net.create_host(1, 2) != OK:
		shut.call_deferred("연결하지 못했다")
		return
	_peer = _net.connect_to_host(address, port, 2)


func send(bytes: PackedByteArray, sure := true) -> void:
	if _peer and is_open:
		_peer.send(0 if sure else 1, bytes, ENetPacketPeer.FLAG_RELIABLE if sure else ENetPacketPeer.FLAG_UNSEQUENCED)


func _process(delta: float) -> void:
	_clock += delta
	var now := _clock
	while _late and _late[0][0] <= now:
		received.emit(_late.pop_front()[1])
	while true:
		var event: Array = _net.service()
		match event[0]:
			ENetConnection.EVENT_CONNECT:
				_peer = event[1]
				is_open = true
				opened.emit()
			ENetConnection.EVENT_DISCONNECT:
				shut("동료가 떠났다")
				return
			ENetConnection.EVENT_RECEIVE:
				var bytes: PackedByteArray = event[1].get_packet()
				if event[3] == 1 and randf() < loss:
					continue
				if lag > 0.0:
					_late.append([now + lag, bytes])
				else:
					received.emit(bytes)
			_:
				return


func shut(reason := "") -> void:
	if _peer and is_open:
		_peer.peer_disconnect_now()
	_net.flush()
	super(reason)


func _exit_tree() -> void:
	_net.destroy()
