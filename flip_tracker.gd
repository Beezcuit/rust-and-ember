class_name FlipTracker
extends Node
## Takla sayısını ölçer. Chassis altına çocuk Node olarak eklenir.
## Hız fark etmez: dönüş, havalandığı andan yere kalıcı olarak oturana kadar birikir.

signal flip_completed(combo: int, points: int)
signal flips_banked(total_points: int)
signal flips_lost

@export var points_per_flip: int = 100
@export var landing_grace: float = 0.25     ## Bu süre yerde kalırsa iniş bitmiş sayılır
@export_range(0.5, 1.0, 0.01) var flip_tolerance: float = 0.9  ## Takla için gereken tur oranı

var _chassis: Motorcycle
var _in_session: bool = false
var _total_rotation: float = 0.0            ## Oturumda biriken dönüş (radyan)
var _last_rotation: float = 0.0
var _flips_done: int = 0
var _pending_points: int = 0
var _grounded_timer: float = 0.0


func _ready() -> void:
	_chassis = get_parent() as Motorcycle
	assert(_chassis != null, "FlipTracker: ebeveyn Motorcycle olmalı.")
	_last_rotation = _chassis.global_rotation


func _physics_process(delta: float) -> void:
	var rot: float = _chassis.global_rotation
	var step: float = wrapf(rot - _last_rotation, -PI, PI)
	_last_rotation = rot

	if _chassis.is_airborne:
		_in_session = true
		_grounded_timer = 0.0
	elif _in_session:
		_grounded_timer += delta
		if _grounded_timer >= landing_grace:
			_finish_session()
			return

	if not _in_session:
		return

	_total_rotation += step
	var slack: float = TAU * (1.0 - flip_tolerance)
	var flips_now: int = int((absf(_total_rotation) + slack) / TAU)
	while _flips_done < flips_now:
		_flips_done += 1
		var points: int = points_per_flip * _flips_done
		_pending_points += points
		flip_completed.emit(_flips_done, points)


func _finish_session() -> void:
	if _pending_points > 0:
		var upside_down: bool = cos(_chassis.global_rotation) < -0.3
		if upside_down:
			flips_lost.emit()
		else:
			flips_banked.emit(_pending_points)
	_in_session = false
	_total_rotation = 0.0
	_flips_done = 0
	_pending_points = 0
	_grounded_timer = 0.0
