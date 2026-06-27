extends Node2D

const ENEMY_SCENE = preload("res://enemy.tscn")

enum GameState { MENU, PLAYING, GAME_OVER }

@onready var spawn_timer: Timer = $SpawnTimer
@onready var player: Area2D = $Player
@onready var ray_particles: GPUParticles2D = $RayParticles
@onready var audio_player: AudioStreamPlayer = $BackgroundMusic
@onready var white_hole_sprite: Sprite2D = $WhiteHole

# UI Element References
@onready var main_menu: CenterContainer = $UI/MainMenu
@onready var hud: MarginContainer = $UI/HUD
@onready var score_label: Label = $UI/HUD/VBoxContainer/TopRow/ScoreLabel
@onready var level_label: Label = $UI/HUD/VBoxContainer/TopRow/LevelLabel
@onready var core_hp_label: Label = $UI/HUD/VBoxContainer/TopRow/CoreHPLabel
@onready var hp_bar: ProgressBar = $UI/HUD/VBoxContainer/HPBar
@onready var xp_bar: ProgressBar = $UI/HUD/VBoxContainer/XPBar
@onready var menu_high_score_label: Label = $UI/MainMenu/VBoxContainer/MenuHighScoreLabel

# GameOver references
@onready var game_over_panel: CenterContainer = $UI/GameOverPanel
@onready var final_score_label: Label = $UI/GameOverPanel/VBoxContainer/FinalScoreLabel
@onready var high_score_label: Label = $UI/GameOverPanel/VBoxContainer/HighScoreLabel
@onready var revive_button: Button = $UI/GameOverPanel/VBoxContainer/ReviveButton

# Button References
@onready var play_button: Button = $UI/MainMenu/VBoxContainer/PlayButton
@onready var restart_button: Button = $UI/GameOverPanel/VBoxContainer/RestartButton
@onready var menu_button: Button = $UI/GameOverPanel/VBoxContainer/MenuButton

# Level Up references
@onready var level_up_panel: CenterContainer = $UI/LevelUpPanel
@onready var upgrade_btn_1: Button = $UI/LevelUpPanel/VBoxContainer/UpgradeButton1
@onready var upgrade_btn_2: Button = $UI/LevelUpPanel/VBoxContainer/UpgradeButton2
@onready var upgrade_btn_3: Button = $UI/LevelUpPanel/VBoxContainer/UpgradeButton3

var current_state: GameState = GameState.MENU
var score: float = 0.0
var high_score: int = 0

# Swarm Gameplay Stats
var core_max_health: int = 100
var core_health: int = 100
var level: int = 1
var xp: int = 0
var xp_needed: int = 10
var has_revived_this_run: bool = false

# Upgrade System
enum UpgradeType { ATTACK_SPEED, DAMAGE, MULTISHOT, ORBIT_SPEED, REPAIR }
var active_upgrade_choices: Array = []

func _ready() -> void:
	print("Graviton Swarm: Core Systems Initializing...")
	play_background_music()
	
	# Connect UI button signals
	play_button.pressed.connect(start_game)
	restart_button.pressed.connect(start_game)
	menu_button.pressed.connect(go_to_menu)
	revive_button.pressed.connect(watch_revive_ad)
	
	# Connect Level Up button signals
	upgrade_btn_1.pressed.connect(func(): select_upgrade(0))
	upgrade_btn_2.pressed.connect(func(): select_upgrade(1))
	upgrade_btn_3.pressed.connect(func(): select_upgrade(2))
	
	# Connect spawn timer signal
	spawn_timer.timeout.connect(_on_spawn_timer_timeout)
	
	# Initial setup: load high score and enter Menu state
	high_score = SaveManager.load_high_score()
	go_to_menu()

func play_background_music() -> void:
	print("Playing background music placeholder: Upbeat K-pop Style Loop")
	if audio_player.stream:
		audio_player.play()
	else:
		print("Warning: No background music stream set. Standing by for asset upload.")

func go_to_menu() -> void:
	# Ensure game is unpaused when entering menu
	get_tree().paused = false
	current_state = GameState.MENU
	
	# Update UI visibility
	main_menu.visible = true
	hud.visible = false
	game_over_panel.visible = false
	level_up_panel.visible = false
	
	# Refresh high score label
	high_score = SaveManager.load_high_score()
	menu_high_score_label.text = "HIGH SCORE: " + str(high_score)
	
	# Disable and hide player
	player.visible = false
	player.set_physics_process(false)
	
	# Stop spawning and clean up active entities
	spawn_timer.stop()
	clean_entities()
	
	# Keep visual background particles active
	ray_particles.speed_scale = 1.0

func start_game() -> void:
	get_tree().paused = false
	current_state = GameState.PLAYING
	
	# Update UI visibility
	main_menu.visible = false
	hud.visible = true
	game_over_panel.visible = false
	level_up_panel.visible = false
	
	# Reset Core and progression stats
	core_health = core_max_health
	level = 1
	xp = 0
	xp_needed = 10
	score = 0.0
	has_revived_this_run = false
	revive_button.visible = true
	
	# Reset player upgrades
	if player and player.has_method("reset_upgrades"):
		player.reset_upgrades()
	
	# Update HUD elements
	update_hud_display()
	
	# Clean up any residual gameplay objects
	clean_entities()
	
	# Reset and activate player ship
	player.angle = 0.0
	player.direction = 1.0
	player.current_speed = player.target_speed
	player.update_position(0.0)
	player.trail.clear_points()
	player.visible = true
	player.set_physics_process(true)
	player.start_invulnerability(1.5)
	
	# Start spawning
	spawn_timer.wait_time = 0.8
	spawn_timer.start()
	ray_particles.speed_scale = 1.0

func update_hud_display() -> void:
	score_label.text = "SCORE: " + str(int(score))
	level_label.text = "LV " + str(level)
	core_hp_label.text = "CORE: " + str(core_health) + "%"
	hp_bar.max_value = core_max_health
	hp_bar.value = core_health
	xp_bar.max_value = xp_needed
	xp_bar.value = xp

func clean_entities() -> void:
	get_tree().call_group("enemies", "queue_free")
	get_tree().call_group("player_lasers", "queue_free")
	get_tree().call_group("xp_gems", "queue_free")

func _physics_process(delta: float) -> void:
	# Increment score over time during playing
	if current_state == GameState.PLAYING:
		score += delta * 15.0
		score_label.text = "SCORE: " + str(int(score))

func _on_spawn_timer_timeout() -> void:
	if current_state != GameState.PLAYING:
		return
		
	# Spawn a swarm enemy off-screen
	var enemy = ENEMY_SCENE.instantiate()
	
	# Choose random angle along a circle of radius 1050 px
	var angle = randf_range(0.0, 2.0 * PI)
	enemy.position = Vector2(cos(angle), sin(angle)) * 1050.0
	
	# Scale enemy speed slightly based on level to increase difficulty
	enemy.speed = 145.0 + (level * 6.0)
	
	# Increase enemy health on high levels
	if level >= 5:
		enemy.max_health = 2.0
		
	add_child(enemy)
	
	# Dynamically adjust spawn rates
	spawn_timer.wait_time = max(0.28, 0.8 - (level * 0.05))

func damage_core(amount: int) -> void:
	if current_state != GameState.PLAYING:
		return
		
	core_health = max(0, core_health - amount)
	core_hp_label.text = "CORE: " + str(core_health) + "%"
	hp_bar.value = core_health
	
	# Visual core flash (Game Juice)
	var flash_tween = create_tween()
	white_hole_sprite.modulate = Color(3.0, 1.5, 1.5, 1.0) # Reddish overbright
	flash_tween.tween_property(white_hole_sprite, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.15)
	
	if core_health <= 0:
		game_over()

func add_xp(amount: int) -> void:
	if current_state != GameState.PLAYING:
		return
		
	xp += amount
	if xp >= xp_needed:
		xp -= xp_needed
		level += 1
		xp_needed = level * 10
		trigger_level_up()
		
	update_hud_display()

func trigger_level_up() -> void:
	# Pause game process
	get_tree().paused = true
	
	# Choose 3 random unique upgrades to offer
	active_upgrade_choices.clear()
	var upgrades_pool = [
		UpgradeType.ATTACK_SPEED,
		UpgradeType.DAMAGE,
		UpgradeType.MULTISHOT,
		UpgradeType.ORBIT_SPEED,
		UpgradeType.REPAIR
	]
	
	upgrades_pool.shuffle()
	active_upgrade_choices = [upgrades_pool[0], upgrades_pool[1], upgrades_pool[2]]
	
	# Set button text based on selection
	set_upgrade_button_text(upgrade_btn_1, active_upgrade_choices[0])
	set_upgrade_button_text(upgrade_btn_2, active_upgrade_choices[1])
	set_upgrade_button_text(upgrade_btn_3, active_upgrade_choices[2])
	
	# Show level up overlay
	level_up_panel.visible = true

func set_upgrade_button_text(button: Button, type: UpgradeType) -> void:
	match type:
		UpgradeType.ATTACK_SPEED:
			button.text = "Attack Speed +20% [Faster Laser]"
		UpgradeType.DAMAGE:
			button.text = "Damage +50% [Stronger Hits]"
		UpgradeType.MULTISHOT:
			button.text = "Multishot +1 [Shoot Wide]"
		UpgradeType.ORBIT_SPEED:
			button.text = "Orbit Speed +15% [Fly Faster]"
		UpgradeType.REPAIR:
			button.text = "Core Repair +30 HP [Protect Core]"

func select_upgrade(index: int) -> void:
	var selected_type = active_upgrade_choices[index]
	
	# Apply upgrade
	match selected_type:
		UpgradeType.ATTACK_SPEED:
			player.fire_rate *= 1.2
			print("[LevelUp] Upgraded Attack Speed. New fire rate: ", player.fire_rate)
		UpgradeType.DAMAGE:
			player.laser_damage += 0.5
			print("[LevelUp] Upgraded Laser Damage. New damage: ", player.laser_damage)
		UpgradeType.MULTISHOT:
			player.multishot += 1
			print("[LevelUp] Upgraded Multishot. Projectiles: ", player.multishot)
		UpgradeType.ORBIT_SPEED:
			player.target_speed *= 1.15
			print("[LevelUp] Upgraded Orbit Speed. New target speed: ", player.target_speed)
		UpgradeType.REPAIR:
			core_health = min(core_max_health, core_health + 30)
			update_hud_display()
			print("[LevelUp] Repaired Core. HP: ", core_health)
			
	# Hide panel and unpause
	level_up_panel.visible = false
	get_tree().paused = false

func game_over() -> void:
	if current_state == GameState.GAME_OVER:
		return
		
	current_state = GameState.GAME_OVER
	print("Game Over triggered!")
	
	# Stop timers and freeze gameplay elements
	spawn_timer.stop()
	get_tree().call_group("enemies", "set_physics_process", false)
	get_tree().call_group("xp_gems", "set_physics_process", false)
	
	player.set_physics_process(false)
	ray_particles.speed_scale = 0.0
	
	# Score management
	var final_score = int(score)
	if final_score > high_score:
		high_score = final_score
		SaveManager.save_high_score(high_score)
		
	final_score_label.text = "SCORE: " + str(final_score)
	high_score_label.text = "BEST SCORE: " + str(high_score)
	
	# UI overlays
	hud.visible = false
	game_over_panel.visible = true
	
	# If player already revived this run, hide the button
	revive_button.visible = not has_revived_this_run
	
	# Call AdMob interstitial ad placeholder
	AdMobManager.show_interstitial()

func watch_revive_ad() -> void:
	# Offer Revive by simulating Rewarded Video ad
	print("[AdMobManager] Requesting Rewarded Video Ad for Revive...")
	# Simulate showing rewarded ad: wait 1.2s then revive
	revive_button.disabled = true
	var timer = get_tree().create_timer(1.2)
	timer.timeout.connect(func():
		print("[AdMobManager] Rewarded Video Ad Finished. Player rewarded with Revive!")
		revive_button.disabled = false
		revive_game()
	)

func revive_game() -> void:
	has_revived_this_run = true
	current_state = GameState.PLAYING
	
	# Restore Core to 50% HP
	core_health = core_max_health / 2
	update_hud_display()
	
	# Hide Game Over UI and show HUD
	game_over_panel.visible = false
	hud.visible = true
	
	# Clear active enemy swarms to give the player breathing room
	clean_entities()
	
	# Reactivate player
	player.set_physics_process(true)
	player.start_invulnerability(1.5)
	ray_particles.speed_scale = 1.0
	
	# Restart spawn timer
	spawn_timer.start()
	print("Game Revived! Resuming survival...")
