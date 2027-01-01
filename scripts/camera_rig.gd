class_name CameraRig
extends Node3D
## Камера сверху под углом ~55°, как в Dota: следует за целью и не вращается.
## Колесо мыши меняет дистанцию.

@export var pitch_deg: float = 55.0
@export var yaw_deg: float = 0.0
@export var distance: float = 23.0
@export var min_distance: float = 13.0
@export var max_distance: float = 42.0
@export var height_offset: float = 1.2

var target: Node3D = null
var _cam: Camera3D = null
var _current_distance: float = 23.0

func _init() -> void:
	_cam = Camera3D.new()
	_cam.name = "GameCamera"
	add_child(_cam)

func _ready() -> void:
	_current_distance = distance
	_cam.current = true
	_cam.fov = 50.0
	_cam.near = 0.5
	_cam.far = 500.0

func _process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	var t := target.global_position + Vector3(0, height_offset, 0)
	_current_distance = lerp(_current_distance, distance, 1.0 - exp(-12.0 * delta))
	var pitch := deg_to_rad(pitch_deg)
	var offset := Vector3(0.0, sin(pitch), cos(pitch)) * _current_distance
	offset = offset.rotated(Vector3.UP, deg_to_rad(yaw_deg))
	var desired := t + offset
	var w := 1.0 - exp(-9.0 * delta)
	global_position = global_position.lerp(desired, w)
	_cam.look_at(t, Vector3.UP)

func zoom(step: float) -> void:
	distance = clampf(distance + step, min_distance, max_distance)

func get_camera() -> Camera3D:
	return _cam
