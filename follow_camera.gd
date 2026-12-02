class_name FollowCamera
extends Camera2D

@export var target: Motorcycle

@export_group("Takip")
@export var offset_from_target: Vector2 = Vector2(0.0, -40.0)
@export var follow_speed: float = 6.0
@export var look_ahead_factor: float = 0.25
@export var max_look_ahead: Vector2 = Vector2(260.0, 120.0)
@export var vertical_look_factor: float = 0.1

@export_group("Zoom")
@export var zoom_in_level: float = 1.25
@export var zoom_out_level: float = 0.85
@export var zoom_speed_reference: float = 900.0
@export var zoom_follow_speed: float = 2.5

@export_group("Sınırlar")
@export var left_limit: int = -200


func _ready() -> void:
	if target == null:
		target = get_parent() as Motorcycle
	assert(target != null, "FollowCamera: target bulunamadı (Motorcycle olmalı).")

	top_level = true
	limit_left = left_limit
	position_smoothing_enabled = false
	global_position = target.global_position + offset_from_target
	zoom = Vector2.ONE * zoom_in_level
	make_current()


func _process(delta: float) -> void:
	var vel: Vector2 = target.linear_velocity

	var look: Vector2 = Vector2(
		clampf(vel.x * look_ahead_factor, -max_look_ahead.x, max_look_ahead.x),
		clampf(vel.y * vertical_look_factor, -max_look_ahead.y, max_look_ahead.y)
	)
	var desired_pos: Vector2 = target.global_position + offset_from_target + look
	var follow_weight: float = 1.0 - exp(-follow_speed * delta)
	global_position = global_position.lerp(desired_pos, follow_weight)

	var speed_ratio: float = clampf(vel.length() / zoom_speed_reference, 0.0, 1.0)
	var desired_zoom: float = lerpf(zoom_in_level, zoom_out_level, speed_ratio)
	var zoom_weight: float = 1.0 - exp(-zoom_follow_speed * delta)
	zoom = zoom.lerp(Vector2.ONE * desired_zoom, zoom_weight)
