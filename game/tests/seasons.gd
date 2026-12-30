extends SceneTree

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../references/gameplay/seasons/"))
	run.call_deferred()

func run() -> void:
	var world := preload("res://island.tscn").instantiate()
	root.add_child(world)
	var settings = world.get_node("WorldSettings")
	var camera = world.get_node("Camera")
	for i in 12:
		await physics_frame
	camera.set_process(false)
	camera.position = Vector3(-3.7,5.2,12.6)
	camera.look_at(Vector3(-2.15,1.4,.5))
	camera.fov = 48
	settings.toggle()
	assert(settings.time_auto and settings.weather_auto and not InputMap.has_action("twilight"))
	settings.hour=23.9
	settings.day_length_seconds=12.
	settings.weather_remaining=.01
	for i in 16:
		await process_frame
	assert(settings.hour<1. and settings.weather!=0)
	settings.day_length_seconds=1440.
	for season in 4:
		settings.choose("season",season)
		settings.choose("weather",4 if season==3 else 0)
		settings.choose("time",0)
		for i in 95:
			await process_frame
		assert(settings.season_value[season]>.99)
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../references/gameplay/seasons/"+settings.SEASONS[season]+".png"))
	settings.choose("weather",2)
	settings.choose("time",2)
	for i in 95:
		await process_frame
	assert(settings.rain.emitting and not settings.snow.emitting and settings.daylight>.99)
	assert(world.get_node("Sun").light_energy<.1)
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../references/gameplay/seasons/RainyNight.png"))
	assert(not settings.weather_auto and not settings.time_auto)
	settings.choose("weather",6)
	settings.choose("time",3)
	settings.update_light(2.)
	assert(settings.dawn>.95 and not settings.time_auto)
	settings.choose("time",settings.TIMES.size())
	assert(settings.time_auto and settings.weather_auto)
	settings.choose("weather",0)
	settings.hour=6.5
	settings.update_light(2.)
	var env=world.get_node("Day").environment
	assert(settings.dawn>.95 and env.fog_density<.0005)
	assert(env.ambient_light_color.b>env.ambient_light_color.g)
	assert(world.get_node("Sun").light_color.r>world.get_node("Sun").light_color.g)
	settings.choose("weather",5)
	settings.update_light(2.)
	assert(env.fog_density>.03)
	settings.hour=9.
	settings.update_light(2.)
	assert(settings.dawn<.01)
	settings.choose("weather",3)
	for i in 95:
		await process_frame
	assert(settings.weather_value.y>.99 and not settings.rain.emitting)
	assert(world.try_place(Vector3(15,0,4.15),"cherry"))
	settings.toggle()
	print("PASS seasons, weather and night")
	quit()




