extends Area2D

const XP_GEM_SCENE = preload("res://xp_gem.tscn")

@export var speed: float = 145.0
@export var max_health: float = 1.0
@export var damage_to_core: int = 10

var health: float = 1.0

func _ready() -> void:
	add_to_group("enemies")
	# Register in hazards so that colliding with player ship triggers Game Over
	add_to_group("hazards")
	health = max_health
	
	# Face the central core
	rotation = position.angle() + PI
	
	area_entered.connect(_on_area_entered)

func _physics_process(delta: float) -> void:
	# Travel straight toward center (0,0)
	var dir = -position.normalized()
	position += dir * speed * delta
	
	# If reached the Core boundary (70 pixels from center)
	if position.length_squared() < 4900.0:
		hit_core()

func take_damage(amount: float) -> void:
	health -= amount
	
	# Visual hit flash (Game Juice)
	var tween = create_tween()
	modulate = Color(5.0, 5.0, 5.0, 1.0) # Overbright bloom
	tween.tween_property(self, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.08)
	
	if health <= 0.0:
		die()

func die() -> void:
	# Spawn XP Gem at current coordinates
	var gem = XP_GEM_SCENE.instantiate()
	gem.position = position
	get_parent().call_deferred("add_child", gem)
	queue_free()

func hit_core() -> void:
	var main = get_parent()
	if main and main.has_method("damage_core"):
		main.damage_core(damage_to_core)
	queue_free()

func _on_area_entered(_area: Area2D) -> void:
	# Handled dynamically by laser hits and player collision group triggers
	pass
