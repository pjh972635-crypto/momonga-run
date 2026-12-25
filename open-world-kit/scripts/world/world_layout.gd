class_name WorldLayout
extends DungeonLayout
## 열린 세계의 지형. 던전과 달리 칸이 아니라 부드러운 언덕이다.

var data: WorldData


func _init(source: WorldData) -> void:
	data = source


func height_at(pos: Vector3) -> float:
	return data.height(Vector2(pos.x, pos.z))


func base_of(cell: Vector2i) -> float:
	return height_at(to_world(cell))


func passable(_cell: Vector2i, _dir: Vector2i) -> bool:
	return true


## Ground가 바닥 그림을 지형에 붙일 때 쓰는 높이 그림.
func height_image() -> Image:
	return Image.create_from_data(data.columns, data.rows, false, Image.FORMAT_RF, data.heights.to_byte_array())


func height_rect() -> Vector4:
	var from := WorldPlan.RECT.position - Vector2.ONE * WorldData.GRID * 0.5
	return Vector4(from.x, from.y, data.columns * WorldData.GRID, data.rows * WorldData.GRID)
