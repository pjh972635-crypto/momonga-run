class_name Lockstep
extends Node
## 두 게임의 시간을 맞춘다. 빨리 감아 돌리는 시험에서 한쪽이 앞서가면 지연이 아니라 시간 자체가 어긋난다.

const LEAD := 2

var frame := 0
var alive := false

var _pipe := StreamPeerTCP.new()
var _theirs := 0


static func meet(host: bool, port: int) -> Lockstep:
	var node := Lockstep.new()
	node.process_mode = Node.PROCESS_MODE_ALWAYS
	node.process_priority = -1000
	if host:
		var server := TCPServer.new()
		server.listen(port, "127.0.0.1")
		var until := Time.get_ticks_msec() + 60000
		while not server.is_connection_available() and Time.get_ticks_msec() < until:
			OS.delay_msec(5)
		if server.is_connection_available():
			node._pipe = server.take_connection()
	else:
		var until := Time.get_ticks_msec() + 60000
		while node._pipe.get_status() != StreamPeerTCP.STATUS_CONNECTED and Time.get_ticks_msec() < until:
			node._pipe.disconnect_from_host()
			node._pipe.connect_to_host("127.0.0.1", port)
			for i in 20:
				node._pipe.poll()
				if node._pipe.get_status() == StreamPeerTCP.STATUS_CONNECTED:
					break
				OS.delay_msec(5)
	node._pipe.set_no_delay(true)
	node._pipe.poll()
	node.alive = node._pipe.get_status() == StreamPeerTCP.STATUS_CONNECTED
	return node


func _process(_delta: float) -> void:
	if not alive:
		return
	frame += 1
	_pipe.put_u8(1)
	var until := Time.get_ticks_msec() + 60000
	while _theirs < frame - LEAD:
		_pipe.poll()
		if _pipe.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			alive = false
			return
		var ready := _pipe.get_available_bytes()
		if ready > 0:
			_theirs += ready
			_pipe.get_data(ready)
		elif Time.get_ticks_msec() > until:
			alive = false
			return
		else:
			OS.delay_usec(50)
