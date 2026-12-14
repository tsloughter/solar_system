extends SceneTree

const Tour = preload("res://tour.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var tour: Tour = preload("res://solar.tscn").instantiate()
	root.add_child(tour)
	tour.set_process(false)
	var worlds: Array[MeshInstance3D] = tour.system.worlds
	var start := tour.camera.position
	assert(tour.current == 0)
	assert(tour.narration.playing and tour.narration.stream.resource_path.ends_with("/sun.ogg"))
	var introduction := tour.narration.get_stream_playback()
	tour._orbit(Vector2(0.1, 0))
	assert(tour.narration.get_stream_playback() == introduction)
	# Two quick taps should complete both trips without teleporting mid-flight.
	tour.travel(1)
	assert(not tour.narration.playing)
	tour._process(tour.duration * 0.5)
	var halfway: Vector3 = tour.camera.position
	assert(halfway.distance_to(start) > 5.0)
	tour.travel(2)
	assert(tour.camera.position == halfway and tour.destination == 1)
	tour._process(tour.duration)
	assert(tour.current == 1 and tour.destination == 2)
	assert(not tour.narration.playing)
	tour._process(tour.duration)
	assert(tour.current == 2 and tour.destination == 2)
	assert(tour.narration.playing and tour.narration.stream.resource_path.ends_with("/venus.ogg"))

	# Sample every direct route, including the long wraparound and a far-side departure.
	for origin in worlds.size():
		for target in worlds.size():
			if origin == target:
				continue
			tour.current = origin
			tour.destination = origin
			tour.orbit = Vector2(2.9, -0.6) if origin > target else tour.HOME
			tour._dock()
			tour.travel(target)
			var step: float = tour.duration/120.0
			var distance := INF
			for frame in 121:
				var last: Basis = tour.camera.basis
				tour._process(step)
				var turn := last.get_rotation_quaternion().angle_to(tour.camera.quaternion)
				assert(turn < 0.30)
				if frame >= 60:
					var remaining := tour.camera.position.distance_to(worlds[target].position)
					assert(remaining <= distance + .001, "Camera overshot %s" % worlds[target].name)
					assert(turn/step < 2.0, "Abrupt turn toward %s" % worlds[target].name)
					distance = remaining
				for world in worlds:
					var limit := world.scale.x * (2.28 if world.name == "Saturn" else 1.0)
					assert(tour.camera.position.distance_to(world.position) > limit,
						"%s to %s intersects %s" % [worlds[origin].name, worlds[target].name, world.name])
			assert(tour.current == target and tour.destination == target)
			assert(tour.narration.playing)
			assert(tour.narration.stream.resource_path.get_file() == worlds[target].name.to_lower() + ".ogg")
			var point := tour.camera.unproject_position(worlds[target].position)
			assert(absf(point.x - root.get_visible_rect().size.x/2.0) < 1.0)

	tour.narration.stop()
	var replay := InputEventKey.new()
	replay.keycode = KEY_R
	replay.pressed = true
	root.push_input(replay)
	assert(tour.narration.playing)
	await tour.narration.finished
	assert(not tour.narration.playing)
	print("Flight paths and narration passed")
	quit()
