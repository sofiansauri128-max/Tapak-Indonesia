extends Node3D
# Menyusun dunia, pemain, kamera, dan tombol di layar.

const Player := preload("res://scripts/player.gd")
const Door := preload("res://scripts/door.gd")
const Controls := preload("res://scripts/controls.gd")

const WALL_H := 2.2
const WALL_T := 0.15
const CAM_DISTANCE := 7.0

var player: Player
var controls: Controls
var camera: Camera3D
var cam_yaw := 0.0
var cam_pitch := deg_to_rad(55.0)

var doors: Array[Door] = []
var faded: Array[MeshInstance3D] = []
var _materials := {}
var _glass_wall: StandardMaterial3D

func _ready() -> void:
	_glass_wall = StandardMaterial3D.new()
	_glass_wall.albedo_color = Color(0.93, 0.9, 0.82, 0.25)
	_glass_wall.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_build_light()
	_build_ground()
	_build_house()
	_build_furniture()
	_build_garden()

	player = Player.new()
	player.position = Vector3(0, 0.05, 5.8)
	add_child(player)

	camera = Camera3D.new()
	camera.fov = 55.0
	add_child(camera)
	camera.current = true

	var layer := CanvasLayer.new()
	add_child(layer)
	controls = Controls.new()
	controls.look_dragged.connect(_on_look)
	controls.action_pressed.connect(_on_action)
	layer.add_child(controls)

	_update_camera()

func _physics_process(delta: float) -> void:
	var stick: Vector2 = controls.stick
	var direction := Basis(Vector3.UP, cam_yaw) * Vector3(stick.x, 0, stick.y)
	player.move(direction, delta)

	var door := _nearest_door()
	if door == null:
		controls.set_action("")
	else:
		controls.set_action("Tutup Pintu" if door.is_open else "Buka Pintu")

	_update_camera()
	_fade_walls()

func _update_camera() -> void:
	var target := player.position + Vector3(0, 1.0, 0)
	var offset := Vector3(0, sin(cam_pitch), cos(cam_pitch)) * CAM_DISTANCE
	camera.position = target + Basis(Vector3.UP, cam_yaw) * offset
	camera.look_at(target)

func _on_look(relative: Vector2) -> void:
	cam_yaw -= relative.x * 0.006
	cam_pitch = clampf(cam_pitch + relative.y * 0.004, deg_to_rad(30.0), deg_to_rad(75.0))

func _on_action() -> void:
	var door := _nearest_door()
	if door != null:
		door.toggle(player.position)

func _nearest_door() -> Door:
	var best: Door = null
	var best_distance := 1.6
	for door in doors:
		var distance := door.center().distance_to(Vector3(player.position.x, 0, player.position.z))
		if distance < best_distance:
			best = door
			best_distance = distance
	return best

# Dinding yang menghalangi pandangan dibuat tembus.
func _fade_walls() -> void:
	for mesh in faded:
		mesh.material_override = null
	faded.clear()
	var space := get_world_3d().direct_space_state
	var excluded: Array[RID] = []
	for i in 4:
		var query := PhysicsRayQueryParameters3D.create(
			camera.position, player.position + Vector3(0, 0.8, 0), 2, excluded)
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			break
		var body: Node = hit["collider"]
		var mesh: MeshInstance3D = body.get_meta("mesh")
		mesh.material_override = _glass_wall
		faded.append(mesh)
		excluded.append(hit["rid"])

# ---------- Bahan dan bentuk dasar ----------

func _mat(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.85
		_materials[color] = material
	return _materials[color]

# Kotak. Jika solid, pemain tidak bisa menembusnya.
func _box(pos: Vector3, size: Vector3, color: Color, solid := true, layers := 1) -> Node3D:
	var mesh := MeshInstance3D.new()
	var shape_mesh := BoxMesh.new()
	shape_mesh.size = size
	shape_mesh.material = _mat(color)
	mesh.mesh = shape_mesh
	if not solid:
		mesh.position = pos
		add_child(mesh)
		return mesh
	var body := StaticBody3D.new()
	body.position = pos
	body.collision_layer = layers
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	body.add_child(mesh)
	body.set_meta("mesh", mesh)
	add_child(body)
	return body

func _wall(from: Vector2, to: Vector2) -> void:
	var middle := (from + to) / 2.0
	var size := Vector3(absf(to.x - from.x) + WALL_T, WALL_H, absf(to.y - from.y) + WALL_T)
	_box(Vector3(middle.x, WALL_H / 2.0, middle.y), size, Color(0.93, 0.9, 0.82), true, 3)

# ---------- Dunia ----------

func _build_light() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 35, 0)
	sun.light_color = Color(1.0, 0.95, 0.85)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	add_child(sun)

	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.62, 0.78, 0.92)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	environment.ambient_light_energy = 0.55
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)

func _build_ground() -> void:
	_box(Vector3(0, -0.25, 0), Vector3(30, 0.5, 30), Color(0.32, 0.52, 0.24))
	# Pagar tak terlihat agar pemain tidak jatuh dari tepi.
	for side in [-1.0, 1.0]:
		for axis in [Vector3(1, 0, 0), Vector3(0, 0, 1)]:
			var body := StaticBody3D.new()
			var collision := CollisionShape3D.new()
			var shape := BoxShape3D.new()
			shape.size = Vector3(0.5, 3, 30) if axis.x == 1 else Vector3(30, 3, 0.5)
			collision.shape = shape
			body.add_child(collision)
			body.position = axis * 15.0 * side + Vector3(0, 1.5, 0)
			add_child(body)

func _build_house() -> void:
	# Lantai keramik dan teras
	_box(Vector3(0, 0.005, 0), Vector3(10, 0.01, 8), Color(0.82, 0.8, 0.76), false)
	_box(Vector3(0, 0.005, 5), Vector3(5, 0.01, 2), Color(0.66, 0.34, 0.24), false)

	# Dinding luar, celah pintu depan di x -0.6 sampai 0.6
	_wall(Vector2(-5, -4), Vector2(5, -4))
	_wall(Vector2(-5, -4), Vector2(-5, 4))
	_wall(Vector2(5, -4), Vector2(5, 4))
	_wall(Vector2(-5, 4), Vector2(-0.67, 4))
	_wall(Vector2(0.67, 4), Vector2(5, 4))

	# Sekat: kamar tidur (belakang kanan) dan dapur (depan kanan)
	_wall(Vector2(1.5, -4), Vector2(1.5, -2.67))
	_wall(Vector2(1.5, -1.33), Vector2(1.5, 1.5))
	_wall(Vector2(1.5, 2.9), Vector2(1.5, 4))
	_wall(Vector2(1.5, 0.3), Vector2(5, 0.3))

	_add_door(Vector3(-0.6, 0, 4), 0.0)
	_add_door(Vector3(1.5, 0, -2.6), -PI / 2.0)

func _add_door(hinge: Vector3, yaw: float) -> void:
	var door := Door.new()
	door.position = hinge
	door.rotation.y = yaw
	add_child(door)
	doors.append(door)

func _build_furniture() -> void:
	var wood := Color(0.45, 0.28, 0.15)
	# Ruang tamu: sofa, meja, TV
	_box(Vector3(-3.9, 0.25, 0), Vector3(0.9, 0.5, 2.4), Color(0.25, 0.4, 0.55))
	_box(Vector3(-4.6, 0.55, 0), Vector3(0.5, 1.1, 2.4), Color(0.2, 0.33, 0.46))
	_box(Vector3(-2.4, 0.22, 0), Vector3(0.7, 0.44, 1.2), wood)
	_box(Vector3(-2.5, 0.25, -3.6), Vector3(1.8, 0.5, 0.5), wood)
	_box(Vector3(-2.5, 0.95, -3.65), Vector3(1.4, 0.8, 0.08), Color(0.05, 0.05, 0.07))
	# Kamar tidur: kasur, bantal, lemari
	_box(Vector3(3.9, 0.25, -2.7), Vector3(1.9, 0.5, 2.3), Color(0.75, 0.3, 0.3))
	_box(Vector3(3.9, 0.56, -3.55), Vector3(1.4, 0.12, 0.45), Color(0.97, 0.97, 0.95))
	_box(Vector3(2.2, 0.9, -0.15), Vector3(1.0, 1.8, 0.6), wood)
	# Dapur: meja masak, kompor, galon
	_box(Vector3(4.55, 0.45, 2.2), Vector3(0.7, 0.9, 2.6), Color(0.7, 0.72, 0.74))
	_box(Vector3(4.55, 0.95, 1.6), Vector3(0.5, 0.1, 0.8), Color(0.12, 0.12, 0.12))
	_box(Vector3(2.1, 0.45, 0.75), Vector3(0.45, 0.9, 0.45), Color(0.3, 0.55, 0.85))

func _build_garden() -> void:
	for spot in [Vector3(-8, 0, 5), Vector3(8, 0, 6), Vector3(-9, 0, -6), Vector3(9, 0, -5)]:
		_box(spot + Vector3(0, 1.1, 0), Vector3(0.35, 2.2, 0.35), Color(0.4, 0.27, 0.16))
		_leaves(spot + Vector3(0, 2.8, 0), 1.3)
	for x in [-2.2, 2.2]:
		_box(Vector3(x, 0.2, 5.7), Vector3(0.4, 0.4, 0.4), Color(0.7, 0.35, 0.2))
		_leaves(Vector3(x, 0.65, 5.7), 0.32)

func _leaves(pos: Vector3, radius: float) -> void:
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 1.7
	sphere.radial_segments = 12
	sphere.rings = 6
	sphere.material = _mat(Color(0.18, 0.42, 0.17))
	mesh.mesh = sphere
	mesh.position = pos
	add_child(mesh)
