extends Node3D

const FIELD_LENGTH := 48.0
const FIELD_WIDTH := 30.0
const PLAYER_SPEED := 7.0
const SPRINT_SPEED := 10.5

var player: CharacterBody3D
var ball: RigidBody3D
var camera: Camera3D
var hud_label: Label
var kick_cooldown := 0.0

func _ready() -> void:
	_setup_input()
	_build_environment()
	_build_pitch()
	_build_player()
	_build_ball()
	_build_camera()
	_build_hud()

func _process(delta: float) -> void:
	kick_cooldown = maxf(0.0, kick_cooldown - delta)
	if is_instance_valid(camera) and is_instance_valid(player):
		var target := player.global_position + Vector3(0, 1.0, 0)
		var desired := player.global_position + Vector3(0, 12, 14)
		camera.global_position = camera.global_position.lerp(desired, delta * 4.0)
		camera.look_at(target, Vector3.UP)
	if hud_label:
		hud_label.text = "GLOBAL SOCCER LEAGUE 27     |     TRAINING MODE\nWASD / ARROWS: MOVE     SHIFT: SPRINT     SPACE: KICK"

func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed("kick"):
		_kick_ball()

func _setup_input() -> void:
	_add_key("move_forward", KEY_W)
	_add_key("move_forward", KEY_UP)
	_add_key("move_back", KEY_S)
	_add_key("move_back", KEY_DOWN)
	_add_key("move_left", KEY_A)
	_add_key("move_left", KEY_LEFT)
	_add_key("move_right", KEY_D)
	_add_key("move_right", KEY_RIGHT)
	_add_key("sprint", KEY_SHIFT)
	_add_key("kick", KEY_SPACE)

func _add_key(action: String, keycode: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	InputMap.action_add_event(action, event)

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.62, 0.72)
	env.ambient_light_energy = 0.65
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -25, 0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	add_child(sun)

func _build_pitch() -> void:
	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color(0.055, 0.32, 0.12)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(FIELD_WIDTH + 8, FIELD_LENGTH + 8)
	ground.mesh = plane
	ground.material_override = grass
	ground.position.y = -0.12
	add_child(ground)
	var floor_body := StaticBody3D.new()
	floor_body.name = "PitchCollision"
	floor_body.position.y = -0.04
	var floor_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(FIELD_WIDTH + 8, 0.15, FIELD_LENGTH + 8)
	floor_shape.shape = floor_box
	floor_body.add_child(floor_shape)
	add_child(floor_body)
	_add_box("Pitch", Vector3(FIELD_WIDTH, 0.15, FIELD_LENGTH), Vector3(0, -0.04, 0), Color(0.08, 0.42, 0.16))
	for i in range(10):
		var stripe_mat := StandardMaterial3D.new()
		stripe_mat.albedo_color = Color(0.09, 0.46, 0.18) if i % 2 == 0 else Color(0.075, 0.39, 0.15)
		var stripe := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(FIELD_WIDTH, 0.02, FIELD_LENGTH / 10.0)
		stripe.mesh = mesh
		stripe.material_override = stripe_mat
		stripe.position = Vector3(0, 0.045, -FIELD_LENGTH / 2.0 + (i + 0.5) * FIELD_LENGTH / 10.0)
		add_child(stripe)
	var line_mat := StandardMaterial3D.new()
	line_mat.albedo_color = Color(0.92, 0.94, 0.88)
	_add_line(Vector3(-FIELD_WIDTH/2, 0.07, -FIELD_LENGTH/2), Vector3(FIELD_WIDTH/2, 0.07, -FIELD_LENGTH/2), line_mat)
	_add_line(Vector3(-FIELD_WIDTH/2, 0.07, FIELD_LENGTH/2), Vector3(FIELD_WIDTH/2, 0.07, FIELD_LENGTH/2), line_mat)
	_add_line(Vector3(-FIELD_WIDTH/2, 0.07, 0), Vector3(FIELD_WIDTH/2, 0.07, 0), line_mat)
	_add_line(Vector3(-FIELD_WIDTH/2, 0.07, -FIELD_LENGTH/2), Vector3(-FIELD_WIDTH/2, 0.07, FIELD_LENGTH/2), line_mat)
	_add_line(Vector3(FIELD_WIDTH/2, 0.07, -FIELD_LENGTH/2), Vector3(FIELD_WIDTH/2, 0.07, FIELD_LENGTH/2), line_mat)
	var circle := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 4.9
	ring.outer_radius = 5.05
	circle.mesh = ring
	circle.material_override = line_mat
	circle.position.y = 0.08
	circle.rotation_degrees.x = 90
	add_child(circle)
	_add_goal(-FIELD_LENGTH / 2.0, line_mat)
	_add_goal(FIELD_LENGTH / 2.0, line_mat)

func _add_line(a: Vector3, b: Vector3, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	var length := a.distance_to(b)
	box.size = Vector3(0.09, 0.035, length) if absf(a.x - b.x) < 0.01 else Vector3(length, 0.035, 0.09)
	mesh.mesh = box
	mesh.material_override = material
	mesh.position = (a + b) / 2.0
	add_child(mesh)

func _add_goal(z_pos: float, material: Material) -> void:
	var goal := Node3D.new()
	goal.position.z = z_pos
	add_child(goal)
	for x in [-3.7, 3.7]:
		_add_box("GoalPost", Vector3(0.18, 2.3, 0.18), Vector3(x, 1.1, 0), Color(0.94, 0.95, 0.92), goal)
	_add_box("GoalBar", Vector3(7.5, 0.18, 0.18), Vector3(0, 2.25, 0), Color(0.94, 0.95, 0.92), goal)

func _add_box(label: String, size: Vector3, pos: Vector3, color: Color, parent: Node = self) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	instance.material_override = material
	instance.position = pos
	instance.name = label
	parent.add_child(instance)
	return instance

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(0, 1.0, 7)
	add_child(player)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = 1.8
	collision.shape = capsule
	player.add_child(collision)
	var body := MeshInstance3D.new()
	var capsule_mesh := CapsuleMesh.new()
	capsule_mesh.radius = 0.42
	capsule_mesh.height = 1.8
	body.mesh = capsule_mesh
	var kit := StandardMaterial3D.new()
	kit.albedo_color = Color(0.86, 0.08, 0.12)
	body.material_override = kit
	player.add_child(body)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.24
	head_mesh.height = 0.48
	head.mesh = head_mesh
	head.position.y = 1.05
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.48, 0.29, 0.19)
	head.material_override = skin
	player.add_child(head)
	player.set_script(_player_controller_script())

func _player_controller_script() -> Script:
	var script := GDScript.new()
	script.source_code = "extends CharacterBody3D\n\nfunc _physics_process(delta: float) -> void:\n\tvar input_dir := Input.get_vector(\"move_left\", \"move_right\", \"move_forward\", \"move_back\")\n\tvar direction := Vector3(input_dir.x, 0, input_dir.y)\n\tvar speed := 10.5 if Input.is_action_pressed(\"sprint\") else 7.0\n\tvelocity.x = direction.x * speed\n\tvelocity.z = direction.z * speed\n\tif direction.length() > 0.1:\n\t\trotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), delta * 12.0)\n\tvelocity.y -= 24.0 * delta\n\tmove_and_slide()\n"
	script.reload()
	return script

func _build_ball() -> void:
	ball = RigidBody3D.new()
	ball.name = "Football"
	ball.position = Vector3(0, 0.65, 3.5)
	ball.mass = 0.43
	ball.linear_damp = 0.45
	ball.angular_damp = 0.3
	add_child(ball)
	var collision := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.32
	collision.shape = sphere
	ball.add_child(collision)
	var visual := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.32
	mesh.height = 0.64
	visual.mesh = mesh
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.94, 0.94, 0.9)
	visual.material_override = white
	ball.add_child(visual)

func _kick_ball() -> void:
	if kick_cooldown > 0.0 or not is_instance_valid(ball):
		return
	var offset := ball.global_position - player.global_position
	if offset.length() > 2.2:
		return
	var direction := -player.global_transform.basis.z
	direction.y = 0.12
	direction = direction.normalized()
	ball.apply_central_impulse(direction * 8.5 + Vector3.UP * 1.8)
	kick_cooldown = 0.45

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.name = "MatchCamera"
	camera.position = Vector3(0, 12, 14)
	camera.current = true
	camera.fov = 65
	add_child(camera)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(18, 18)
	panel.custom_minimum_size = Vector2(620, 74)
	layer.add_child(panel)
	hud_label = Label.new()
	hud_label.add_theme_color_override("font_color", Color(0.95, 0.93, 0.84))
	hud_label.add_theme_font_size_override("font_size", 16)
	panel.add_child(hud_label)
