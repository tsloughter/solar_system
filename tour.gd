extends Node3D

const System = preload("res://system.gd")
const HOME = Vector2(-0.59, 0.20)
const TURN_RATE = 1.35
const TILT_LIMIT = 1.50

@onready var system: System = $System
@onready var camera: Camera3D = $Camera
@onready var narration: AudioStreamPlayer = $Narration
@onready var hud = $HUD

var current := 0
var destination := 0
var requested := 0
var paused := false
var orbit := HOME
var elapsed := 0.0
var duration := 0.0
var launch_angles: Vector2
var launch_radius: float
var dragging := false


func _ready() -> void:
	hud.travel.connect(travel)
	hud.pause_pressed.connect(toggle_pause)
	hud.fullscreen_pressed.connect(toggle_fullscreen)
	_dock()
	_narrate()


func _narrate() -> void:
	narration.stream = load("res://assets/voice/%s.ogg" % System.NAMES[current].to_lower())
	narration.play()


func _direction(angles: Vector2) -> Vector3:
	return Vector3(sin(angles.x)*cos(angles.y), sin(angles.y), cos(angles.x)*cos(angles.y))


func _distance(index: int, direction: Vector3) -> float:
	var world := system.worlds[index]
	var factor := 4.43
	if index == 6:
		# Make room for the projected rings as the camera climbs over Saturn.
		var up := Vector3.UP.slide(direction).normalized()
		var alignment := up.dot(world.basis.y.normalized())
		factor = maxf(6.8, 10.5*sqrt(maxf(0, 1.0-alignment*alignment)))
	return world.scale.x * factor


func _dock() -> void:
	var center := system.worlds[current].position
	var direction := _direction(orbit)
	camera.position = center + direction*_distance(current, direction)
	camera.look_at(center)
	camera.rotate_object_local(Vector3.RIGHT, -0.116)
	camera.fov = 48
	system.dust.set_shader_parameter("velocity", Vector3.ZERO)
	hud.show_world(current, paused)


func travel(index: int) -> void:
	requested = wrapi(index, 0, System.NAMES.size())
	if destination != current or requested == current:
		return
	narration.stop()
	destination = requested
	elapsed = 0.0
	var origin := system.worlds[current].position
	var target := system.worlds[destination].position
	duration = 3.8 + origin.distance_to(target)*0.009
	launch_angles = Vector2(-signf(target.x-origin.x)*0.6, 0.32)
	launch_radius = _distance(current, _direction(orbit))*1.12
	dragging = false


func _fly(delta: float) -> void:
	elapsed += delta
	var t := minf(1.0, elapsed/duration)
	var origin := system.worlds[current].position
	var target := system.worlds[destination].position
	var previous := camera.position
	# Turn on a spherical arc first, so departure from the far side never cuts through a world.
	var turn := smoothstep(0.0, 0.26, t)
	var angles := Vector2(lerp_angle(orbit.x, launch_angles.x, turn), lerpf(orbit.y, launch_angles.y, turn))
	var launch := origin + _direction(angles)*lerpf(_distance(current, _direction(orbit)), launch_radius, turn)
	var cruise := smoothstep(0.20, 1.0, t)
	var lift := sin(PI*cruise)
	var clearance := 13.0 if abs(destination-current) > 1 else 4.5
	# Ease distance and heading separately. A straight chord can pass closer
	# than the docking radius and whip around the target on inbound trips.
	var offset := launch - target
	var home := _direction(HOME)
	var heading := offset.normalized().slerp(home, smoothstep(0.36, 1.0, t))
	var radius := lerpf(_distance(destination, home), offset.length(), (1.0-cruise)*(1.0-cruise))
	camera.position = target + heading*radius + Vector3(0, clearance, 6.0)*lift

	# Interpolate between fixed headings while clearing the departure world.
	# Interpolating two moving headings can flip at 180 degrees on a far-side launch.
	var departing := Basis.looking_at(-_direction(orbit))
	var forward := Basis.looking_at(target-origin-_direction(launch_angles)*launch_radius)
	var arriving := Basis.looking_at(target-camera.position)
	var aim := smoothstep(0.0, 0.34, t)
	camera.basis = departing.slerp(forward, aim).slerp(arriving, smoothstep(0.26, 0.40, t))
	camera.rotate_object_local(Vector3.RIGHT, -0.116*(1.0-lift))
	camera.fov = 48.0 + 12.0*lift
	system.dust.set_shader_parameter("velocity", (camera.position-previous)/maxf(delta, 0.001))
	hud.show_flight(current, destination, cruise, paused)
	if t >= 1.0:
		current = destination
		orbit = HOME
		_dock()
		if requested != current:
			travel(requested)
		else:
			_narrate()


func _process(delta: float) -> void:
	if not paused:
		system.advance(delta)
	if destination != current:
		_fly(delta)
		return
	var turn := Input.get_vector("ui_left", "ui_right", "ui_down", "ui_up")
	if turn != Vector2.ZERO:
		_orbit(turn*TURN_RATE*delta)


func _orbit(amount: Vector2) -> void:
	orbit.x = wrapf(orbit.x + amount.x, -PI, PI)
	orbit.y = clampf(orbit.y + amount.y, -TILT_LIMIT, TILT_LIMIT)
	_dock()


func toggle_pause() -> void:
	paused = not paused
	hud.show_world(current, paused)


func toggle_fullscreen() -> void:
	var window := get_window()
	window.mode = Window.MODE_WINDOWED if window.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_A: travel(requested - 1)
			KEY_D: travel(requested + 1)
			KEY_R:
				if destination == current:
					narration.play()
			KEY_SPACE: toggle_pause()
			KEY_F: toggle_fullscreen()
			KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN:
				if destination == current:
					var directions := {KEY_LEFT: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT,
						KEY_UP: Vector2.DOWN, KEY_DOWN: Vector2.UP}
					_orbit(directions[event.keycode]*0.05)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		dragging = event.pressed and destination == current
	elif event is InputEventMouseMotion and dragging:
		_orbit(Vector2(-event.relative.x, event.relative.y)*0.006)
