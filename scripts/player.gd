extends CharacterBody3D
# Karakter sederhana dari bentuk dasar, dengan ayunan tangan dan kaki.

const SPEED := 3.2
const GRAVITY := 9.8

var model: Node3D
var limbs: Array[Node3D] = []
var walk_time := 0.0

func _ready() -> void:
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.28
	capsule.height = 1.7
	collision.shape = capsule
	collision.position.y = 0.85
	add_child(collision)

	model = Node3D.new()
	model.rotation.y = PI
	add_child(model)

	var skin := Color(0.72, 0.5, 0.34)
	var shirt := Color(0.75, 0.16, 0.14)
	var pants := Color(0.13, 0.17, 0.28)
	var hair := Color(0.06, 0.04, 0.03)

	_part(model, _capsule(0.21, 0.65), Vector3(0, 1.12, 0), shirt)
	_part(model, _sphere(0.17), Vector3(0, 1.6, 0), skin)
	_part(model, _sphere(0.18), Vector3(0, 1.66, -0.04), hair)
	for x in [-0.06, 0.06]:
		_part(model, _sphere(0.022), Vector3(x, 1.61, 0.16), hair)

	# Urutan: kaki kiri, kaki kanan, tangan kiri, tangan kanan
	for x in [-0.11, 0.11]:
		var hip := _joint(Vector3(x, 0.84, 0))
		_part(hip, _capsule(0.09, 0.84), Vector3(0, -0.42, 0), pants)
	for x in [-0.29, 0.29]:
		var shoulder := _joint(Vector3(x, 1.38, 0))
		_part(shoulder, _capsule(0.065, 0.62), Vector3(0, -0.28, 0), skin)

func move(direction: Vector3, delta: float) -> void:
	velocity.x = direction.x * SPEED
	velocity.z = direction.z * SPEED
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	move_and_slide()

	var amount := Vector2(direction.x, direction.z).length()
	var swing := 0.0
	if amount > 0.05:
		model.rotation.y = lerp_angle(model.rotation.y, atan2(direction.x, direction.z), 12.0 * delta)
		walk_time += delta * 9.0 * amount
		swing = sin(walk_time) * 0.6 * amount
	limbs[0].rotation.x = swing
	limbs[1].rotation.x = -swing
	limbs[2].rotation.x = -swing
	limbs[3].rotation.x = swing

func _joint(pos: Vector3) -> Node3D:
	var joint := Node3D.new()
	joint.position = pos
	model.add_child(joint)
	limbs.append(joint)
	return joint

func _part(parent: Node3D, shape: PrimitiveMesh, pos: Vector3, color: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.8
	shape.material = material
	var mesh := MeshInstance3D.new()
	mesh.mesh = shape
	mesh.position = pos
	parent.add_child(mesh)

func _capsule(radius: float, height: float) -> CapsuleMesh:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	return mesh

func _sphere(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	return mesh
