extends Node3D

const Atlas = preload("res://atlas.gd")
const Mode = Atlas.Mode
const System = preload("res://system.gd")
const Model = preload("res://space_model.gd")
const Hud = preload("res://explorer_hud.gd")
const SolarTour = preload("res://tour.gd")
const SpaceMap = preload("res://space_map.gd")
const ZOOM_TIME = 2.5
const OVERVIEW_TIME = 1.3

@onready var hud: Hud = $HUD
@onready var camera: Camera3D = $Camera
@onready var narration: AudioStreamPlayer = $Narration

var mode := Mode.MENU
var solar: SolarTour
var stops: Array[Atlas.Stop]
var current := 0
var destination := 0
var flying: bool:
	get: return current != destination
var requested := 0
var detail := 0
var model: Model
var incoming: Model
var chart: SpaceMap
var flight := 0.0
var wide := 0.0
var focus: Model
var dragging := false
var dust := ShaderMaterial.new()
var noise: Texture2D
var sky: Environment


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5104
	noise = System.noise_texture(rng)
	sky = System.make_sky()
	sky.background_energy_multiplier = .48
	System.make_dust(self, rng, dust, AABB(Vector3(-49,-32,0), Vector3(122,64,100)), 20000)
	hud.travel.connect(_fly_to)
	hud.selected.connect(_choose)
	hud.explore.connect(_explore)
	hud.compare.connect(_compare)
	hud.home_pressed.connect(_menu)
	hud.pause_pressed.connect(_pause)
	hud.fullscreen_pressed.connect(_fullscreen)
	get_viewport().size_changed.connect(_fit_view)
	_menu()


func _speak(clip: String) -> void:
	narration.stream = load("res://assets/voice/%s.ogg" % clip)
	narration.play()


func _menu() -> void:
	if solar:
		solar.narration.stop()
		solar.set_process_unhandled_input(false)
		solar.queue_free()
		solar = null
	if chart:
		chart.queue_free()
		chart = null
		model = null
		incoming = null
		focus = null
	mode = Mode.MENU
	destination = current
	dragging = false
	camera.make_current()
	camera.position = Vector3.ZERO
	camera.fov = 48
	dust.set_shader_parameter("velocity", Vector3.ZERO)
	get_world_3d().environment = sky
	hud.show()
	hud.menu = true
	hud.actions.clear()
	hud.queue_redraw()
	_speak("choose")


func _choose(choice: int) -> void:
	narration.stop()
	hud.actions.clear()
	hud.selection = choice
	hud.menu = false
	mode = choice + 1
	if mode == Mode.SOLAR:
		hud.hide()
		camera.clear_current()
		solar = preload("res://solar.tscn").instantiate()
		add_child(solar)
		solar.hud.home_pressed.connect(_menu)
		return
	stops = Atlas.galaxy() if mode == Mode.GALAXY else Atlas.universe()
	chart = SpaceMap.new()
	add_child(chart)
	chart.build(stops, noise, mode == Mode.UNIVERSE)
	current = 0
	destination = 0
	requested = 0
	hud.paused = false
	hud.reference = false
	hud.stops = stops
	model = chart.destination(0)
	_arrive()


func _fit_view() -> void:
	if chart:
		chart.frame(camera, focus, wide)


func _arrive() -> void:
	focus = model
	wide = 1.0 if current == 0 else 0.0
	_fit_view()
	detail = 0
	hud.detail = 0
	hud.show_world(current, hud.paused)
	if requested == current:
		_speak(stops[current].id)
	else:
		_fly_to(requested)


func _fly_to(index: int) -> void:
	requested = wrapi(index, 0, stops.size())
	if flying or requested == current:
		return
	narration.stop()
	hud.reference = false
	dragging = false
	destination = requested
	flight = 0
	incoming = chart.destination(destination)
	if mode == Mode.GALAXY and destination != 0:
		incoming.hide()
	_advance_flight(0)


func _advance_flight(delta: float) -> void:
	var pullback := ZOOM_TIME if current != 0 else 0.0
	var leaving_home := destination == 0 and stops[current].id == "solar"
	var approach := pullback + (OVERVIEW_TIME if destination != 0 or leaving_home else 0.0)
	var duration := approach + (0.0 if destination == 0 else ZOOM_TIME)
	flight = minf(duration, flight+delta)
	var last := camera.position
	if model and model.reference_opacity > 0:
		model.fade_reference(1.0-smoothstep(0, .65, flight))
	if model and model.milky and not model.tilt.is_zero_approx():
		model.turn(-model.tilt.limit_length(delta))
	if flight < pullback:
		focus = model
		wide = smoothstep(0, pullback, flight)
	else:
		if mode == Mode.GALAXY and current != 0:
			model.hide()
		focus = incoming
		wide = 1.0 if destination == 0 else 1.0-smoothstep(approach, duration, flight)
	_fit_view()
	var velocity := (camera.position-last)/delta if delta > 0 else Vector3.ZERO
	dust.set_shader_parameter("velocity", velocity.limit_length(38))
	hud.overview = wide > .96 and (destination != 0 or leaving_home)
	if model and model.reference_opacity > 0:
		hud.overview = false
	if hud.overview:
		hud.pin = camera.unproject_position(model.global_position if leaving_home else incoming.global_position)
	hud.show_flight(current, destination, flight/duration, hud.paused)
	if flight >= duration:
		if mode == Mode.GALAXY and current != 0:
			model.queue_free()
		model = incoming
		incoming = null
		dust.set_shader_parameter("velocity", Vector3.ZERO)
		current = destination
		_arrive()


func _compare() -> void:
	if flying or not model or model.image_path.is_empty():
		return
	hud.reference = not hud.reference
	model.show_reference(hud.reference)
	_fit_view()
	hud.queue_redraw()


func _explore(step: int) -> void:
	if flying or stops[current].landmarks.is_empty():
		return
	var stop := stops[current]
	detail = wrapi(detail+step, 0, stop.landmarks.size()+1)
	hud.detail = detail
	_speak(stop.id if not detail else "%s_%d" % [stop.id, detail])
	hud.queue_redraw()


func _pause() -> void:
	hud.paused = not hud.paused
	hud.queue_redraw()


func _fullscreen() -> void:
	var window := get_window()
	window.mode = Window.MODE_WINDOWED if window.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN


func _process(delta: float) -> void:
	if mode == Mode.SOLAR or mode == Mode.MENU:
		return
	if not hud.paused:
		chart.advance(delta)
	if flying:
		_advance_flight(delta)
		return
	if not model:
		return
	var turn := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if turn != Vector2.ZERO:
		model.turn(turn*delta*1.25)
	if detail:
		hud.marker = model.marker(camera, stops[current].landmarks[detail-1])
		hud.queue_redraw()


func _menu_key(key: Key) -> void:
	match key:
		KEY_1, KEY_2, KEY_3:
			_choose(key-KEY_1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_choose(hud.selection)
		KEY_A, KEY_LEFT, KEY_UP, KEY_D, KEY_RIGHT, KEY_DOWN:
			var step := -1 if key in [KEY_A, KEY_LEFT, KEY_UP] else 1
			hud.selection = wrapi(hud.selection+step, 0, Atlas.TOURS.size())
			hud.queue_redraw()
			_speak(["choose_solar", "choose_galaxy", "choose_universe"][hud.selection])
		KEY_R:
			_speak("choose")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key: Key = event.keycode
		if key in [KEY_ESCAPE, KEY_M] and mode != Mode.MENU:
			_menu()
		elif mode == Mode.SOLAR:
			return
		elif key == KEY_F or (key == KEY_ESCAPE and get_window().mode == Window.MODE_FULLSCREEN):
			_fullscreen()
		elif mode == Mode.MENU:
			_menu_key(key)
		else:
			match key:
				KEY_A: _fly_to(requested+1)
				KEY_D: _fly_to(requested-1)
				KEY_SPACE: _pause()
				KEY_P: _compare()
				KEY_ENTER, KEY_KP_ENTER, KEY_E: _explore(1)
				KEY_Q: _explore(-1)
				KEY_R:
					if not flying:
						narration.play()
				KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN:
					if model and not flying:
						var turns := {KEY_LEFT: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT,
							KEY_UP: Vector2.UP, KEY_DOWN: Vector2.DOWN}
						model.turn(turns[key]*.055)
	elif model and not flying:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			dragging = event.pressed
		elif event is InputEventMouseMotion and dragging:
			model.turn(event.relative*.005)
