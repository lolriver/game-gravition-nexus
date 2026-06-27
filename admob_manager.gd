extends Node

# Google AdMob Manager Autoload Singleton

signal interstitial_loaded
signal interstitial_failed_to_load(error_code)
signal interstitial_opened
signal interstitial_closed

@export var interstitial_id: String = "ca-app-pub-3940256099942544/1033173712" # Google Test Ad ID
var is_ad_loaded: bool = false
var real_admob: Object = null

func _ready() -> void:
	# Check if the real AdMob engine singleton is registered (usually when exported to Android)
	if Engine.has_singleton("AdMob"):
		real_admob = Engine.get_singleton("AdMob")
		print("[AdMobManager] Found Google AdMob Engine Singleton!")
	else:
		print("[AdMobManager] Running on non-Android platform or AdMob plugin missing. Using desktop simulator.")
		# Pre-load the first test ad on desktop startup
		load_interstitial()

func load_interstitial() -> void:
	print("[AdMobManager] Requesting interstitial load...")
	if real_admob:
		if real_admob.has_method("load_interstitial"):
			real_admob.load_interstitial(interstitial_id)
	else:
		# Simulate loading on desktop
		var timer = get_tree().create_timer(1.0)
		timer.timeout.connect(func():
			is_ad_loaded = true
			print("[AdMobManager] Interstitial loaded successfully (Simulated).")
			emit_signal("interstitial_loaded")
		)

func show_interstitial() -> void:
	print("[AdMobManager] Requesting interstitial display...")
	if real_admob:
		if real_admob.has_method("show_interstitial"):
			real_admob.show_interstitial()
	else:
		# Simulate showing on desktop
		if is_ad_loaded:
			is_ad_loaded = false
			print("[AdMobManager] Showing Interstitial Ad... (Simulated overlay)")
			emit_signal("interstitial_opened")
			
			# Simulate user viewing and closing the ad after 1.2 seconds
			var timer = get_tree().create_timer(1.2)
			timer.timeout.connect(func():
				print("[AdMobManager] Interstitial Ad closed (Simulated).")
				emit_signal("interstitial_closed")
				load_interstitial()
			)
		else:
			print("[AdMobManager] Cannot show ad, not loaded. Requesting load now.")
			load_interstitial()
			emit_signal("interstitial_closed")
