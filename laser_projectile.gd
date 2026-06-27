extends Area2D

@export var speed: float = 750.0
var direction: Vector2 = Vector2.RIGHT
var damage: float = 1.0

func _ready() -> void:
	add_to_group("player_lasers")
	rotation = direction.angle()
	area_entered.connect(_on_area_entered)

func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	
	# Clean up if it travels beyond screen bounds (1100 px from center)
	if position.length_squared() > 1210000.0:
		queue_free()

func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("enemies"):
		if area.has_method("take_damage"):
			area.take_damage(damage)
		queue_free()
