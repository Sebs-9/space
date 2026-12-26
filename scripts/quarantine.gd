extends Node3D

const SIZE := 32
const LIMIT := 0.38
const TRACKS := [
	[Vector2(0.05, 0.45), Vector2(0.95, 0.45)],
	[Vector2(0.05, 0.45), Vector2(0.26, 0.82), Vector2(0.76, 0.82), Vector2(0.95, 0.45)],
]
const FLIGHT_LAYER := 15
const MAP_WIDTH := 2.6
const MAP_HEIGHT := 1.45

var route := 0
var layer := FLIGHT_LAYER
var peak := 0.0
var _grid := PackedFloat32Array()
var _background := StandardMaterial3D.new()
var _track := MeshInstance3D.new()

func _ready() -> void:
	_grid.resize(SIZE * SIZE * SIZE)
	for z in SIZE:
		for y in SIZE:
			for x in SIZE:
				var p := Vector3(x, y, z) / (SIZE - 1)
				var d := (p - Vector3(0.51, 0.45, 0.50)) / Vector3(0.23, 0.22, 0.30)
				_grid[_index(x, y, z)] = 0.06 + 0.88 * exp(-d.length_squared())
	var mesh := QuadMesh.new()
	mesh.size = Vector2(MAP_WIDTH, MAP_HEIGHT)
	var panel := MeshInstance3D.new()
	panel.mesh = mesh
	_background.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	panel.material_override = _background
	add_child(panel)
	add_child(_track)
	update_map()
	hide()

func sample(at: Vector3) -> float:
	var p := at.clamp(Vector3.ZERO, Vector3.ONE) * (SIZE - 1)
	var base := Vector3i(mini(floori(p.x), SIZE - 2), mini(floori(p.y), SIZE - 2), mini(floori(p.z), SIZE - 2))
	var f := p - Vector3(base)
	var total := 0.0
	for z in 2:
		for y in 2:
			var a := _grid[_index(base.x, base.y + y, base.z + z)]
			var b := _grid[_index(base.x + 1, base.y + y, base.z + z)]
			total += lerpf(a, b, f.x) * (f.y if y else 1.0 - f.y) * (f.z if z else 1.0 - f.z)
	return total

func select_route(value: int) -> void:
	route = posmod(value, TRACKS.size())
	update_map()

func update_map() -> void:
	var path: Array = TRACKS[route]
	peak = 0.0
	for segment in path.size() - 1:
		for step in 65:
			var xy: Vector2 = path[segment].lerp(path[segment + 1], step / 64.0)
			peak = maxf(peak, sample(Vector3(xy.x, xy.y, float(FLIGHT_LAYER) / (SIZE - 1))))
	var image := Image.create_empty(96, 54, false, Image.FORMAT_RGB8)
	for y in image.get_height():
		for x in image.get_width():
			var value := sample(Vector3(float(x) / 95.0, 1.0 - float(y) / 53.0, float(layer) / (SIZE - 1)))
			var color := Color("#101e38").lerp(Color("#ff6b39"), value)
			if absf(value - LIMIT) < 0.022:
				color = Color("#ffe1a3")
			image.set_pixel(x, y, color)
	_background.albedo_texture = ImageTexture.create_from_image(image)

	var mesh := ImmediateMesh.new()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("#91ffeb") if clear() else Color("#ffffff")
	mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, material)
	for point: Vector2 in path:
		mesh.surface_add_vertex(Vector3((point.x - 0.5) * MAP_WIDTH, (point.y - 0.5) * MAP_HEIGHT, 0.015))
	mesh.surface_end()
	_track.mesh = mesh

func clear() -> bool:
	return peak < LIMIT

func _index(x: int, y: int, z: int) -> int:
	return (z * SIZE + y) * SIZE + x
