extends Node3D
## Kamera: WASD/nuolet liikuttavat, Q/E kääntävät 45 astetta, rulla zoomaa.

const PAN_SPEED := 9.0
const PITCH := deg_to_rad(-50.0)

var bounds: Vector2i
var camera := Camera3D.new()

var _target: Vector3
var _yaw := deg_to_rad(45.0)
var _distance := 13.0


func _ready() -> void:
	camera.fov = 45.0
	camera.far = 70.0
	add_child(camera)
	camera.make_current()


func focus(point: Vector3, instant := false) -> void:
	_target = point
	if instant:
		position = point
		rotation.y = _yaw
		_place_camera(_distance)


## Viimeisen laukauksen lähikuva.
func film(point: Vector3) -> void:
	_distance = 6.0
	focus(point, true)


func _process(delta: float) -> void:
	var pan := Vector3(
		_key(KEY_D, KEY_RIGHT) - _key(KEY_A, KEY_LEFT), 0.0,
		_key(KEY_S, KEY_DOWN) - _key(KEY_W, KEY_UP))
	if pan != Vector3.ZERO:
		_target += pan.normalized().rotated(Vector3.UP, rotation.y) * PAN_SPEED * maxf(1.0, _distance / 11.0) * delta
		_target.x = clampf(_target.x, 0.0, bounds.x)
		_target.z = clampf(_target.z, 0.0, bounds.y)
	var weight := 1.0 - exp(-10.0 * delta)
	position = position.lerp(_target, weight)
	rotation.y = lerpf(rotation.y, _yaw, weight)
	_place_camera(lerpf(camera.position.length(), _distance, weight))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_Q: _yaw -= PI / 4.0
			KEY_E: _yaw += PI / 4.0
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP: _distance = maxf(6.0, _distance - 1.2)
			MOUSE_BUTTON_WHEEL_DOWN: _distance = minf(24.0, _distance + 1.2)


func _place_camera(distance: float) -> void:
	camera.rotation.x = PITCH
	camera.position = Vector3(0, -sin(PITCH), cos(PITCH)) * distance


func _key(a: Key, b: Key) -> float:
	return 1.0 if Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b) else 0.0
