extends CharacterBody3D

const MOVE_SPEED: float = 5.5
const MOUSE_SENSITIVITY: float = 0.12
const LOOK_LIMIT: float = 85.0
const UDP_PORT: int = 4242
const PLAYER_ID: int = 1
const DEAD_ZONE: float = 0.12
const INPUT_TIMEOUT_MS: int = 500

@onready var head: Node3D = $Head
@onready var arm: Node = $Arm

var udp: PacketPeerUDP = PacketPeerUDP.new()
var udp_ready: bool = false
var joystick: Vector2 = Vector2.ZERO
var last_packet_ms: int = 0
var fire_was_down: bool = false
var look_pitch: float = 0.0
var status_label: Label

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var camera: Camera3D = $Head/Camera3D
	camera.current = true
	_create_status_label()
	var result: int = udp.bind(UDP_PORT, "0.0.0.0")
	if result == OK:
		udp_ready = true
		print("Waiting for ESP32 Player 1 on UDP port ", UDP_PORT)
		status_label.text = "ESP32: чакам връзка · UDP 4242 | WASD/стрелки · удар: SW/Space/клик"
	else:
		status_label.text = "Не мога да отворя UDP 4242 · клавиатурата работи"
		push_warning("Could not bind UDP port 4242. Error: %s" % result)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(deg_to_rad(-event.relative.x * MOUSE_SENSITIVITY))
		look_pitch = clampf(look_pitch - event.relative.y * MOUSE_SENSITIVITY, -LOOK_LIMIT, LOOK_LIMIT)
		head.rotation_degrees.x = look_pitch
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif event.keycode == KEY_SPACE or event.keycode == KEY_F:
			arm.play_punch()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		arm.play_punch()

func _physics_process(delta: float) -> void:
	_read_controller_packets()
	if Time.get_ticks_msec() - last_packet_ms > INPUT_TIMEOUT_MS:
		joystick = Vector2.ZERO
		if udp_ready:
			status_label.text = "ESP32: чакам пакет · провери IP и Wi-Fi | WASD/стрелки · удар: Space/клик"
	else:
		status_label.text = "ESP32: свързан · UDP 4242 | WASD/стрелки · удар: SW/Space/клик"

	var keyboard := Input.get_vector("left", "right", "up", "down")
	var move_input: Vector2 = (keyboard + joystick).limit_length(1.0)
	var local_direction := Vector3(move_input.x, 0.0, move_input.y)
	var direction := (global_transform.basis * local_direction).normalized()
	if direction.length_squared() > 0.0001:
		velocity.x = direction.x * MOVE_SPEED
		velocity.z = direction.z * MOVE_SPEED
	else:
		velocity.x = move_toward(velocity.x, 0.0, MOVE_SPEED * 8.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, MOVE_SPEED * 8.0 * delta)

	if not is_on_floor():
		velocity += get_gravity() * delta
	else:
		velocity.y = 0.0
	move_and_slide()

func _read_controller_packets() -> void:
	if not udp_ready:
		return
	while udp.get_available_packet_count() > 0:
		var packet_text := udp.get_packet().get_string_from_utf8().strip_edges()
		var values := packet_text.split(",")
		var x_index := 0
		var y_index := 1
		var fire_index := -1
		var id := PLAYER_ID

		# Current two-controller format: player_id,x,y,fire,color_id
		if values.size() >= 5:
			if not values[0].is_valid_int():
				continue
			id = values[0].to_int()
			x_index = 1
			y_index = 2
			fire_index = 3
		# Older one-controller format: x,y,fire
		elif values.size() == 3:
			fire_index = 2
		# Older player packet: player_id,x,y,color_id (no trigger)
		elif values.size() == 4:
			if not values[0].is_valid_int():
				continue
			id = values[0].to_int()
			x_index = 1
			y_index = 2
		else:
			continue

		if id != PLAYER_ID or not values[x_index].is_valid_float() or not values[y_index].is_valid_float():
			continue
		joystick = Vector2(values[x_index].to_float(), values[y_index].to_float()).limit_length(1.0)
		if joystick.length() < DEAD_ZONE:
			joystick = Vector2.ZERO
		last_packet_ms = Time.get_ticks_msec()

		if fire_index >= 0 and values.size() > fire_index:
			var fire_down := values[fire_index].strip_edges() == "1"
			if fire_down and not fire_was_down:
				arm.play_punch()
			fire_was_down = fire_down

func _create_status_label() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	status_label = Label.new()
	status_label.position = Vector2(18, 14)
	status_label.add_theme_font_size_override("font_size", 16)
	status_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	status_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	status_label.add_theme_constant_override("shadow_offset_x", 2)
	status_label.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(status_label)
