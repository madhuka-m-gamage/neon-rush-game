extends Area2D

@onready var sprite: Sprite2D = $Sprite2D

var lane_index: int = 0
var collided: bool = false
var near_miss_awarded: bool = false
var _phase: float = 0.0


func update_hazard(delta: float, ambulance_speed: float) -> void:
	_phase += delta * 10.0
	position.y += ambulance_speed * delta
	queue_redraw()


func _draw() -> void:
	var pulse: float = 0.5 + 0.5 * sin(_phase)
	# Flashing neon orange caution beacons on left and right posts
	draw_circle(Vector2(-38.0, -6.0), 12.0 + pulse * 6.0, Color(1.0, 0.48, 0.05, 0.35 * pulse))
	draw_circle(Vector2(38.0, -6.0), 12.0 + pulse * 6.0, Color(1.0, 0.48, 0.05, 0.35 * pulse))
	draw_circle(Vector2(-38.0, -6.0), 4.5, Color(1.0, 0.85, 0.25, 0.9 * pulse))
	draw_circle(Vector2(38.0, -6.0), 4.5, Color(1.0, 0.85, 0.25, 0.9 * pulse))
