extends Area2D

@export var speed: float = 240.0
@export var xp_value: int = 1

func _ready() -> void:
	add_to_group("xp_gems")

func _physics_process(delta: float) -> void:
	# Travel straight toward the center core (0,0)
	var dir = -position.normalized()
	position += dir * speed * delta
	
	# If reached Core boundary (60 pixels from center)
	if position.length_squared() < 3600.0:
		collect_gem()

func collect_gem() -> void:
	var main = get_parent()
	if main and main.has_method("add_xp"):
		main.add_xp(xp_value)
	queue_free()
