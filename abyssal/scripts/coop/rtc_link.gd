class_name RtcLink
extends Link
## 인터넷 너머의 두 사람을 곧바로 잇는다(WebRTC). 서로를 찾는 동안에만 중개 서버를 쓴다.
## 중개 서버는 PeerJS의 공개 서버와 같은 말을 한다. 방 번호가 곧 상대의 이름이다.
## 이어진 뒤에는 두 기기가 직접 주고받고, 공유기가 막으면 중계 서버를 거친다.

const BROKER := "wss://0.peerjs.com/peerjs"
const PREFIX := "abyssal-lost-depths-"
const DIGITS := 6
const ICE := {"iceServers": [
	{"urls": ["stun:stun.l.google.com:19302", "stun:stun1.l.google.com:19302"]},
	{"urls": ["turn:eu-0.turn.peerjs.com:3478", "turn:us-0.turn.peerjs.com:3478"], "username": "peerjs", "credential": "peerjsp"},
]}
const HEARTBEAT := 5.0
const FIND_TIME := 14.0
const JOIN_TIME := 32.0
## 친구에게 번호를 보내러 다른 앱에 다녀오면 휴대폰이 접속을 끊는다. 돌아오면 같은 방을 다시 연다.
const RETRIES := 8
const KNOCK_AGAIN := 2.5
## 두드리자마자 중개 서버가 끊는 일이 이만큼 되풀이되면 신청을 받아 주지 않는 것이다.
const SNUBS := 3
const SNUB_TIME := 3.0

var broker := BROKER
var code := ""

var _socket: WebSocketPeer
var _greeted := false
var _hosting := false
var _beat := 0.0
var _age := 0.0
var _tries := 0
var _me := ""
var _them := ""
## 같은 표를 내밀면 중개 서버가 끊겼던 이로 알아본다.
var _token := _noise(12)
## 지금 나누는 이야기의 이름. 그만둔 시도의 소식을 걸러 낸다.
var _talk := ""
var _knocks := 0
var _knock_wait := 0.0
var _knocked_at := -100000
var _snubs := 0
## 방을 연 이가 대답했는가.
var _answered := false
var _quiet := 0.0
var _last := 0
var _peer: WebRTCPeerConnection
var _sure: WebRTCDataChannel
var _loose: WebRTCDataChannel
var _described := false
var _waiting: Array[Dictionary] = []


## 이 기기에서 인터넷 협동을 할 수 있는가. 웹판에는 언제나 들어 있다.
static func is_supported() -> bool:
	return OS.has_feature("web") or ClassDB.class_exists(&"WebRTCLibPeerConnection")


func host() -> void:
	_hosting = true
	_open_room()


func join(room: String) -> void:
	code = room
	_them = PREFIX + room
	_me = PREFIX + "guest-" + _noise(12)
	_call_broker()


func _open_room() -> void:
	code = ""
	for i in DIGITS:
		code += str(randi_range(0, 9))
	_me = PREFIX + code
	_call_broker()


static func _noise(length: int) -> String:
	return Crypto.new().generate_random_bytes(length / 2).hex_encode()


func _call_broker() -> void:
	_greeted = false
	_quiet = 0.0
	if _tries == 0:
		_age = 0.0
	_socket = WebSocketPeer.new()
	var url := "%s?key=peerjs&id=%s&token=%s&version=1.5.4" % [broker, _me, _token]
	if _socket.connect_to_url(url) != OK:
		shut.call_deferred("중개 서버에 닿지 못했다")


func _process(_delta: float) -> void:
	# 느린 기기에서는 게임 시계가 늘어진다. 기다림은 진짜 시계로 잰다.
	var now := Time.get_ticks_msec()
	var delta := minf((now - _last) / 1000.0, 1.0) if _last > 0 else 0.0
	_last = now
	_age += delta
	if _socket:
		_poll_broker(delta)
	if _peer:
		_poll_peer()
	if is_queued_for_deletion() or is_open:
		return
	if not _greeted and _age > FIND_TIME:
		shut("중개 서버가 대답하지 않는다. 잠시 뒤에 다시 해 보자")
	elif _greeted and _age > JOIN_TIME and (_peer or not _hosting):
		_give_up()
	if _knock_wait > 0.0:
		_knock_wait -= delta
		if _knock_wait <= 0.0 and _greeted:
			_knock()


## 이번 시도는 이어지지 않았다. 방을 연 쪽은 계속 기다린다.
func _give_up() -> void:
	if _hosting:
		_drop_peer()
	else:
		shut(why_not(_answered))


## 어디서 막혔는지에 따라 할 일이 다르다.
static func why_not(answered: bool) -> String:
	if answered:
		return "친구는 찾았지만 두 기기를 잇는 길이 막혀 있다. 한쪽을 데이터나 다른 와이파이로 바꿔 보자"
	return "방에서 대답이 없다. 번호가 맞는지, 방을 연 친구의 게임 화면이 켜져 있는지 확인하자"


func _drop_peer() -> void:
	if _peer:
		_peer.close()
	_peer = null
	_described = false
	_waiting.clear()


## 방을 연 이를 부른다.
func _knock() -> void:
	_drop_peer()
	_knocks += 1
	_talk = "dc_%s_%d" % [_me.right(6), _knocks]
	_answered = false
	step = "방을 연 친구를 부르는 중"
	_connect_peer()
	_peer.create_offer()


func _poll_broker(delta: float) -> void:
	_socket.poll()
	match _socket.get_ready_state():
		WebSocketPeer.STATE_CLOSED:
			_socket = null
			if is_open:
				return
			if not _hosting and _greeted and not _answered and Time.get_ticks_msec() - _knocked_at < SNUB_TIME * 1000.0:
				# 돌아와서 다시 두드리게 비워 둔다.
				_drop_peer()
				_snubs += 1
				if _snubs >= SNUBS:
					shut("중개 서버가 신청을 받아 주지 않는다. 새로고침해 최신판으로 다시 해 보자")
					return
			# 방을 열어 둔 채 기다리는 동안 끊기면 같은 번호로 다시 연다.
			if _tries < RETRIES and (_greeted or _tries > 0):
				_tries += 1
				_call_broker()
			else:
				shut("중개 서버와 끊겼다")
			return
		WebSocketPeer.STATE_OPEN:
			_beat += delta
			_quiet += delta
			# 끊겼다 돌아온 이에게는 인사를 다시 하지 않는다.
			if _tries > 0 and not _greeted and _quiet > 1.5:
				_welcome()
			if _beat > HEARTBEAT:
				_beat = 0.0
				_socket.send_text('{"type":"HEARTBEAT"}')
	while _socket and _socket.get_available_packet_count() > 0:
		var note: Variant = JSON.parse_string(_socket.get_packet().get_string_from_utf8())
		if note is Dictionary:
			_hear(note)
		if is_queued_for_deletion():
			return


func _hear(note: Dictionary) -> void:
	var load: Dictionary = note.payload if note.get("payload") is Dictionary else {}
	match note.get("type", ""):
		"OPEN":
			_welcome()
		"ID-TAKEN":
			# 같은 번호의 방이 이미 있다. 다시 이어진 것이면 옛 접속이 사라질 때까지 기다린다.
			_socket.close()
			_socket = null
			if _hosting and _tries == 0:
				_token = _noise(12)
				_open_room()
			else:
				shut("방 번호가 이미 쓰이고 있다")
		"ERROR", "INVALID-KEY":
			shut("중개 서버가 거절했다")
		"EXPIRE":
			# 방을 연 이가 잠깐 자리를 비웠을 수 있다. 다시 두드린다.
			if not _hosting and not is_open and _knock_wait <= 0.0:
				_knock_wait = KNOCK_AGAIN
		"OFFER":
			if not _hosting or is_open or not load.get("sdp") is Dictionary:
				return
			_drop_peer()
			_them = str(note.get("src", ""))
			_talk = str(load.get("connectionId", ""))
			_age = 0.0
			_connect_peer()
			_describe(load.sdp)
		"ANSWER":
			if _peer and not _described and _is_ours(note, load) and load.get("sdp") is Dictionary:
				_answered = true
				step = "친구를 찾았다. 두 기기를 잇는 중"
				_describe(load.sdp)
		"CANDIDATE":
			if _peer and _is_ours(note, load) and load.get("candidate") is Dictionary:
				_waiting.append(load.candidate)
				_try_candidates()


func _is_ours(note: Dictionary, load: Dictionary) -> bool:
	return str(note.get("src", "")) == _them and str(load.get("connectionId", "")) == _talk


func _welcome() -> void:
	var again := _greeted or _tries > 0
	_greeted = true
	_tries = 0
	if _hosting:
		_age = 0.0
		if not again:
			hosted.emit(code)
	elif _peer == null:
		_age = 0.0
		_knock()


func _tell_broker(kind: String, load: Dictionary) -> void:
	_socket.send_text(JSON.stringify(letter(kind, _them, _talk, load)))
	if kind == "OFFER":
		_knocked_at = Time.get_ticks_msec()


## 중개 서버에 건네는 말. 공개 서버는 신청(OFFER)에 label과 serialization이 없으면 까닭도 알리지 않고
## 접속을 끊는다. 직접 띄운 PeerServer는 따지지 않으므로, 바꾸면 tools/coop_web.js로 진짜 서버에서 확인한다.
static func letter(kind: String, to: String, talk: String, load: Dictionary) -> Dictionary:
	var payload := load.duplicate()
	payload.type = "data"
	payload.connectionId = talk
	if kind == "OFFER":
		payload.merge({"label": talk, "serialization": "binary", "reliable": true})
	return {"type": kind, "dst": to, "payload": payload}


func _connect_peer() -> void:
	_peer = WebRTCPeerConnection.new()
	_peer.initialize(ICE)
	_sure = _peer.create_data_channel("sure", {"negotiated": true, "id": 1})
	_loose = _peer.create_data_channel("loose", {"negotiated": true, "id": 2, "ordered": false, "maxRetransmits": 0})
	_sure.write_mode = WebRTCDataChannel.WRITE_MODE_BINARY
	_loose.write_mode = WebRTCDataChannel.WRITE_MODE_BINARY
	var made := _peer
	_peer.session_description_created.connect(func(kind: String, sdp: String) -> void:
		if made != _peer:
			return
		_peer.set_local_description(kind, sdp)
		if _socket:
			_tell_broker("OFFER" if kind == "offer" else "ANSWER", {"sdp": {"type": kind, "sdp": sdp}}))
	_peer.ice_candidate_created.connect(func(media: String, index: int, text: String) -> void:
		if _socket and made == _peer:
			_tell_broker("CANDIDATE", {"candidate": {"candidate": text, "sdpMid": media, "sdpMLineIndex": index}}))


func _describe(sdp: Dictionary) -> void:
	_peer.set_remote_description(str(sdp.get("type", "")), str(sdp.get("sdp", "")))
	_described = true
	_try_candidates()


## 상대의 소개를 받기 전에 온 길은 모아 두었다가 알려 준다.
func _try_candidates() -> void:
	if not _described:
		return
	for road in _waiting:
		_peer.add_ice_candidate(str(road.get("sdpMid", "")), int(road.get("sdpMLineIndex", 0)), str(road.get("candidate", "")))
	_waiting.clear()


func _poll_peer() -> void:
	_peer.poll()
	var state := _peer.get_connection_state()
	if state in [WebRTCPeerConnection.STATE_FAILED, WebRTCPeerConnection.STATE_CLOSED]:
		if is_open:
			shut("동료와의 연결이 끊겼다")
		else:
			_give_up()
		return
	_sure.poll()
	_loose.poll()
	if not is_open:
		if _sure.get_ready_state() == WebRTCDataChannel.STATE_OPEN and _loose.get_ready_state() == WebRTCDataChannel.STATE_OPEN:
			is_open = true
			if _socket:
				_socket.close()
			opened.emit()
		return
	if _sure.get_ready_state() == WebRTCDataChannel.STATE_CLOSED:
		shut("동료가 떠났다")
		return
	for channel: WebRTCDataChannel in [_sure, _loose]:
		while channel.get_available_packet_count() > 0:
			received.emit(channel.get_packet())
			if is_queued_for_deletion():
				return


func send(bytes: PackedByteArray, sure := true) -> void:
	if is_open:
		(_sure if sure else _loose).put_packet(bytes)


func is_clogged() -> bool:
	return is_open and _loose.get_buffered_amount() > 16384


func shut(reason := "") -> void:
	if _peer:
		_peer.close()
	if _socket:
		_socket.close()
	super(reason)
