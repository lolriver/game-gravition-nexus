extends Area2D

signal reversed

const LASER_SCENE = preload("res://laser_projectile.tscn")

@onready var trail: Line2D = $Trail
@onready var ship_core: Polygon2D = $ShipCore
@onready var ship_glow: Polygon2D = $ShipGlow

@export var orbital_radius: float = 350.0
@export var base_orbit_speed: float = 2.2
@export var lerp_speed: float = 9.0

# Upgradeable stats
var target_speed: float = 2.2
var fire_rate: float = 2.5 # Shots per second
var laser_damage: float = 1.0
var multishot: int = 1
var is_invulnerable: bool = false

var current_speed: float = 2.2
var direction: float = 1.0 # 1.0 for CW, -1.0 for CCW
var angle: float = 0.0
var max_trail_points: int = 18
var fire_cooldown: float = 0.0

func _ready() -> void:
	trail.top_level = true
	trail.clear_points()
	area_entered.connect(_on_area_entered)
	target_speed = base_orbit_speed
	current_speed = target_speed
	update_position(0.0)

func _physics_process(delta: float) -> void:
	# Smoothly interpolate speed to direction to make rotation change organic
	current_speed = move_toward(current_speed, target_speed * direction, delta * lerp_speed)
	
	# Update angle
	angle += current_speed * delta
	angle = fmod(angle, 2.0 * PI)
	
	update_position(delta)
	update_trail()
	
	# Auto-firing logic (only fire if game state is PLAYING - value 1)
	var parent = get_parent()
	if parent and parent.get("current_state") == 1:
		fire_cooldown -= delta
		if fire_cooldown <= 0.0:
			fire_cooldown = 1.0 / fire_rate
			fire_lasers()

func update_position(_delta: float) -> void:
	var target_pos = Vector2(cos(angle), sin(angle)) * orbital_radius
	position = target_pos
	
	# Determine tangent velocity vector
	var velocity = Vector2(-sin(angle), cos(angle)) * current_speed
	if velocity.length() > 0.01:
		rotation = velocity.angle()
	
	var tilt_factor = abs(current_speed) / target_speed
	scale = Vector2(0.8 + 0.2 * tilt_factor, 0.7 + 0.3 * tilt_factor)

func update_trail() -> void:
	trail.add_point(global_position)
	var speed_ratio = abs(current_speed) / target_speed
	trail.width = 6.0 * speed_ratio
	while trail.get_point_count() > max_trail_points:
		trail.remove_point(0)

func _unhandled_input(event: InputEvent) -> void:
	var parent = get_parent()
	if parent and parent.get("current_state") != 1:
		return
		
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			reverse_direction()
	elif event is InputEventScreenTouch and event.pressed:
		reverse_direction()

func reverse_direction() -> void:
	direction = -direction
	emit_signal("reversed")
	
	var tween = create_tween()
	tween.tween_property(ship_glow, "scale", Vector2(1.6, 1.6), 0.08)
	tween.parallel().tween_property(trail, "width", 15.0, 0.08)
	
	tween.tween_property(ship_glow, "scale", Vector2(1.0, 1.0), 0.15)
	tween.parallel().tween_property(trail, "width", 6.0, 0.15)

func fire_lasers() -> void:
	var outward_dir = position.normalized()
	var angles = []
	if multishot == 1:
		angles = [0.0]
	elif multishot == 2:
		angles = [-0.15, 0.15]
	elif multishot == 3:
		angles = [-0.25, 0.0, 0.25]
	else:
		angles = [-0.3, -0.1, 0.1, 0.3]
		
	for offset_angle in angles:
		var dir = outward_dir.rotated(offset_angle)
		var proj = LASER_SCENE.instantiate()
		proj.position = position
		proj.direction = dir
		proj.damage = laser_damage
		get_parent().add_child(proj)

func reset_upgrades() -> void:
	target_speed = base_orbit_speed
	fire_rate = 2.5
	laser_damage = 1.0
	multishot = 1
	is_invulnerable = false

func start_invulnerability(duration: float = 1.5) -> void:
	is_invulnerable = true
	
	# Flashing visual effect for invulnerability
	var flash_tween = create_tween().set_loops(int(duration / 0.15))
	flash_tween.tween_property(self, "modulate:a", 0.3, 0.07)
	flash_tween.tween_property(self, "modulate:a", 1.0, 0.08)
	
	var timer = get_tree().create_timer(duration)
	timer.timeout.connect(func():
		is_invulnerable = false
		modulate.a = 1.0
	)

func _on_area_entered(area: Area2D) -> void:
	if is_invulnerable or area.is_queued_for_deletion():
		return
		
	# Colliding with hazards (enemies or obstacles) kills player
	if area.is_in_group("hazards"):
		var parent = get_parent()
		if parent and parent.has_method("game_over"):
			parent.game_over()
