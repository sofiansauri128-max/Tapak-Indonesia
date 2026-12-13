extends Node3D
# Pintu berengsel. Posisi node ini adalah letak engselnya.

const WIDTH := 1.2
const HEIGHT := 2.1

var is_open := false
var closed_yaw := 0.0
var _tween: Tween

func _ready() -> void:
	closed_yaw = rotation.y

	var size := Vector3(WIDTH - 0.06, HEIGHT, 0.08)
	var body := StaticBody3D.new()
	body.position = Vector3(WIDTH / 2.0, HEIGHT / 2.0, 0)
	add_child(body)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)

	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.4, 0.22, 0.1)
	var panel := BoxMesh.new()
	panel.size = size
	panel.material = material
	var mesh := MeshInstance3D.new()
	mesh.mesh = panel
	body.add_child(mesh)

# Titik tengah kusen pintu.
func center() -> Vector3:
	return position + Vector3(WIDTH / 2.0, 0, 0).rotated(Vector3.UP, closed_yaw)

func toggle(player_position: Vector3) -> void:
	var target := closed_yaw
	if is_open:
		# Jangan menutup kalau pemain masih di ambang pintu.
		var flat := Vector3(player_position.x, 0, player_position.z)
		if flat.distance_to(center()) < 0.8:
			return
	else:
		# Pintu selalu membuka menjauhi pemain.
		var local := (player_position - position).rotated(Vector3.UP, -closed_yaw)
		target += deg_to_rad(100.0 if local.z > 0.0 else -100.0)
	is_open = not is_open
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "rotation:y", target, 0.45)
