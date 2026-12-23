extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load("res://scenes/SeasideSplash.tscn") as PackedScene
	var splash: SeasideSplash = packed.instantiate() as SeasideSplash
	splash.auto_transition = false
	root.add_child(splash)
	await process_frame
	splash.set_preview_progress(0.65, 1.85)
	await process_frame
	await process_frame
	var img := root.get_viewport().get_texture().get_image()
	var err := img.save_png("res://verify/05_seaside_splash_wave.png")
	print("CAPTURE_SPLASH_ERR=", err, " SIZE=", img.get_size())
	quit(0 if err == OK else 1)
