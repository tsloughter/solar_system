extends SceneTree

const Explorer = preload("res://explorer.gd")
var app: Explorer


func _initialize() -> void:
	call_deferred("_run")


func _press(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)


func _hearing(clip: String) -> bool:
	return app.narration.playing and app.narration.stream.resource_path.ends_with("/%s.ogg" % clip)


func _compare() -> void:
	var voice := app.narration.get_stream_playback()
	var square := app.hud.marker
	assert(app.model.rendered.visible)
	_press(KEY_P)
	app._process(.01)
	assert(app.model.reference.visible and not app.model.rendered.visible)
	assert(app.model.reference.material_override.albedo_texture.resource_path.ends_with(
		"/%s.jpg" % app.stops[app.current].id))
	assert(app.hud.marker == square and app.narration.get_stream_playback() == voice)
	_press(KEY_P)
	assert(app.model.rendered.visible and not app.model.reference.visible)


func _approach() -> void:
	var target := app.incoming
	app._process(app.OVERVIEW_TIME)
	var center := root.get_visible_rect().get_center().x
	var offset := INF
	var size := 0.0
	for i in 60:
		app._process(app.ZOOM_TIME/60)
		var screen := app.camera.unproject_position(target.global_position)
		var edge := app.camera.unproject_position(target.to_global(Vector3.RIGHT))
		assert(target.visible and absf(screen.x-center) <= offset+.001)
		assert(screen.distance_to(edge) >= size-.001)
		offset = absf(screen.x-center)
		size = screen.distance_to(edge)
		if i == 35:
			assert(app.chart.field.visible, "Lost the background during approach")
	app._process(.01)
	assert(app.model == target and not app.flying and offset < .01)


func _run() -> void:
	app = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(app)
	app.set_process(false)
	assert(_hearing("choose"))
	_press(KEY_1)
	assert(app.solar.camera.current and not app.narration.playing)
	assert(app.solar.narration.stream.resource_path.ends_with("/sun.ogg"))
	_press(KEY_D)
	assert(app.solar.destination == 1)
	_press(KEY_ESCAPE)
	await process_frame
	assert(_hearing("choose") and app.camera.current)

	_press(KEY_RIGHT)
	assert(_hearing("choose_galaxy"))
	_press(KEY_ENTER)
	assert(_hearing("milky"))
	_compare()
	var outside := app.camera.position
	app._process(30)
	assert(app.camera.position == outside and not app.flying)
	_press(KEY_A)
	assert(app.hud.overview and app.hud.pin.is_equal_approx(app.camera.unproject_position(Vector3.ZERO)))
	_approach()
	assert(_hearing("solar"))
	var planets := app.model.worlds
	assert(planets.size() == 9 and planets[0].global_position.is_zero_approx())
	var start: Array[Vector3] = []
	for planet in planets:
		start.append(planet.position)
	app._process(2)
	for i in range(1, planets.size()):
		assert(planets[i].position != start[i])
		assert(is_equal_approx(planets[i].position.length(), start[i].length()))
		assert(planets[i].position.length() > planets[i-1].position.length())
		assert(app.camera.is_position_in_frustum(planets[i].global_position))
	_press(KEY_SPACE)
	var earth := planets[3].position
	app._process(1)
	assert(planets[3].position == earth)
	_press(KEY_SPACE)
	_press(KEY_D)
	app._process(2.6)
	assert(app.hud.overview and app.hud.pin.is_equal_approx(app.camera.unproject_position(Vector3.ZERO)))
	app._process(2)
	assert(_hearing("milky"))
	_press(KEY_A)
	app._process(4)
	_press(KEY_A)
	app._process(2)
	var midway := app.camera.position
	assert(midway.z < outside.z and not app.narration.playing)
	_press(KEY_A)
	assert(app.camera.position == midway)
	app._process(4.5)
	assert(app.stops[app.current].id == "proxima" and not app.narration.playing)
	var nearby := app.camera.position.z
	app._process(2.6)
	assert(app.camera.position.is_equal_approx(outside) and app.chart.galaxies[0].visible)
	assert(app.hud.overview and not app.narration.playing)
	app._process(4)
	assert(_hearing("proxima_b") and is_equal_approx(app.camera.position.z, nearby))
	_press(KEY_P)
	assert(not app.hud.reference)
	_press(KEY_SPACE)
	var clock := app.model.clock
	_press(KEY_LEFT)
	app._process(.1)
	assert(app.model.tilt.x != 0 and app.model.clock == clock)
	for clip in ["kepler", "betelgeuse", "orion", "tarantula", "r136", "milky"]:
		_press(KEY_A)
		app._process(7)
		assert(_hearing(clip))
		if clip in ["orion","tarantula"]:
			_compare()
		await process_frame
	app._process(30)
	assert(app.camera.position == outside and not app.flying)
	_press(KEY_A)
	assert(app.stops[app.destination].id == "solar")
	_press(KEY_ESCAPE)
	assert(_hearing("choose") and not app.incoming)
	_press(KEY_3)
	assert(_hearing("universe") and app.chart.field.visible)
	var field_view := app.camera.position
	for galaxy in app.chart.galaxies:
		assert(galaxy.visible and app.camera.is_position_in_frustum(galaxy.position))
	app._process(30)
	assert(app.camera.position == field_view and not app.flying)
	_press(KEY_A)
	_approach()
	for clip in ["whirlpool", "sombrero", "cigar", "pinwheel", "cartwheel"]:
		assert(_hearing(clip) and app.detail == 0)
		assert(app.camera.position.z < field_view.z/5 and not app.chart.field.visible)
		for place in range(1, 4):
			_press(KEY_ENTER)
			app._process(.1)
			assert(_hearing("%s_%d" % [clip, place]))
			assert(root.get_visible_rect().encloses(app.hud.marker))
			assert(app.hud.marker.size.x == app.hud.marker.size.y and app.hud.marker.has_area())
			_compare()
		_press(KEY_ENTER)
		assert(_hearing(clip))
		_press(KEY_Q)
		assert(_hearing(clip + "_3"))
		_press(KEY_P)
		var departing := app.model
		_press(KEY_A)
		_press(KEY_ENTER)
		assert(not app.narration.playing and not app.hud.reference)
		app._process(.25)
		assert(departing.reference.visible and departing.rendered.visible)
		app._process(2.55)
		assert(not departing.reference.visible)
		assert(app.camera.position.is_equal_approx(field_view) and app.chart.field.visible)
		if clip != "cartwheel":
			assert(app.flying)
			assert(app.hud.pin.is_equal_approx(app.camera.unproject_position(app.incoming.position)))
		app._process(4)
		await process_frame
	assert(_hearing("universe") and app.detail == 0)
	app._process(30)
	assert(app.camera.position == field_view and not app.flying)
	_press(KEY_A)
	app._process(4)
	assert(_hearing("whirlpool"))
	_press(KEY_ENTER)
	var feature := app.stops[app.current].landmarks[0]
	app.model.turn(Vector2(.45, -.4))
	app._process(.1)
	var ray := app.camera.project_ray_normal(app.hud.marker.get_center())
	var pivot := app.model.pivot
	var plane := Plane(pivot.global_basis.z.normalized(), pivot.global_position)
	var hit := pivot.to_local(plane.intersects_ray(app.camera.global_position, ray))
	var uv := Vector2(hit.x, -hit.y)/app.model.picture_size + Vector2(.5,.5)
	assert(uv.is_equal_approx(feature.uv))
	app.narration.stop()
	_press(KEY_R)
	assert(_hearing("whirlpool_1"))
	await app.narration.finished
	print("Tour selection, flights, landmarks and speech passed")
	quit()
