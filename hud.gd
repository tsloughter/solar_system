extends Control

signal travel(index: int)
signal pause_pressed
signal fullscreen_pressed
signal home_pressed

const NAMES = preload("res://system.gd").NAMES
const FACTS = [
	"Our very own star!", "The closest planet to the Sun.", "The hottest planet of all.",
	"Our home in space!", "Red dust covers this rocky world.", "The biggest planet in our solar system.",
	"Its rings are made of ice and rock.", "This planet spins on its side!", "The windiest planet of all."
]
const ICONS = preload("res://assets/navigation.png")
const SIZES = [53, 29, 40, 43, 34, 57, 79, 44, 42]
const GOLD = Color("ffca66")
const MUTED = Color("c4cde0")
const PANEL = Color("141e32ba")
const BORDER = Color("ffffff42")

var regular := FontVariation.new()
var bold := FontVariation.new()
var fade := GradientTexture2D.new()
var keycap := StyleBoxFlat.new()
var current := 0
var destination := 0
var paused := false
var progress := 0.0
var actions: Dictionary[Rect2, Callable] = {}


func _ready() -> void:
	regular.base_font = preload("res://assets/nunito.ttf")
	var weight := TextServerManager.get_primary_interface().name_to_tag("weight")
	regular.variation_opentype = {weight: 650}
	bold.base_font = regular.base_font
	bold.variation_opentype = {weight: 850}
	fade.fill_to = Vector2.DOWN
	fade.gradient = Gradient.new()
	fade.gradient.colors = PackedColorArray([Color("03061100"), Color("040712f0")])
	keycap.bg_color = PANEL
	keycap.border_color = BORDER
	keycap.set_border_width_all(1)
	keycap.set_corner_radius_all(5)


func show_world(index: int, stopped: bool) -> void:
	show_flight(index, index, 0, stopped)


func show_flight(origin: int, target: int, amount: float, stopped: bool) -> void:
	current = origin
	destination = target
	paused = stopped
	progress = amount
	queue_redraw()


func _text(text: String, center: Vector2, height: int, color := Color.WHITE, font := regular) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x
	draw_string(font, center + Vector2(-width/2, height*0.34), text, HORIZONTAL_ALIGNMENT_LEFT, -1, height, color)


func _circle(center: Vector2, radius: float, action: Callable) -> void:
	draw_circle(center, radius, PANEL, true, -1, true)
	draw_circle(center, radius, BORDER, false, 1, true)
	actions[Rect2(center-Vector2.ONE*radius, Vector2.ONE*radius*2)] = action


func _header(menu := false) -> void:
	var logo := Vector2(54, 45)
	draw_circle(logo, 13, GOLD, false, 2.3, true)
	var ring := PackedVector2Array()
	for i in 61:
		var angle := i*TAU/60
		ring.append(logo + Vector2(21*cos(angle), 5*sin(angle)).rotated(-0.46))
	draw_polyline(ring, GOLD, 2, true)
	if menu:
		_text("Solar Explorer", Vector2(165, 45), 23, Color.WHITE, bold)
	else:
		_text("Tours", Vector2(116, 45), 21, Color.WHITE, bold)
		_keys(Vector2(157, 45), ["Esc"], "")
		actions[Rect2(25, 17, 184, 56)] = home_pressed.emit
	_fullscreen_button()
	if menu:
		return
	var play := Vector2(size.x-110, 45)
	_circle(play, 21, pause_pressed.emit)
	if paused:
		draw_colored_polygon([play+Vector2(-5,-8), play+Vector2(8,0), play+Vector2(-5,8)], Color.WHITE)
	else:
		for x in [-4, 4]:
			draw_line(play+Vector2(x,-7), play+Vector2(x,7), Color.WHITE, 3, true)


func _fullscreen_button() -> void:
	var expand := Vector2(size.x-56, 45)
	_circle(expand, 21, fullscreen_pressed.emit)
	for x in [-1, 1]:
		for y in [-1, 1]:
			var p := expand + Vector2(8*x, 8*y)
			draw_polyline([p-Vector2(5*x,0), p, p-Vector2(0,5*y)], Color.WHITE, 2, true)


func _keys(start: Vector2, keys: Array, label: String) -> void:
	for key in keys:
		var width := maxi(26, ceili(regular.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x) + 14)
		draw_style_box(keycap, Rect2(start-Vector2(0,12), Vector2(width,24)))
		_text(key, start+Vector2(width/2.0,0), 14)
		start.x += width + 4
	draw_string(regular, start+Vector2(5,5), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, MUTED)


func _draw() -> void:
	actions.clear()
	var top := size.y*(0.78 if current != destination else 0.58)
	draw_texture_rect(fade, Rect2(0, top, size.x, size.y-top), false)
	_header()
	var center := Vector2(size.x/2, size.y*0.70)
	if current != destination:
		var target: String = "the Sun" if destination == 0 else NAMES[destination]
		var track := Vector2(center.x-156, size.y-57)
		_text("Flying to " + target, track+Vector2(156,-44), 29, Color.WHITE, bold)
		draw_line(track, track+Vector2(312,0), BORDER, 2)
		var cursor := track+Vector2(312*progress,0)
		draw_line(track, cursor, GOLD, 2)
		draw_circle(cursor, 5, GOLD, true, -1, true)
		return

	_text("The Sun" if current == 0 else NAMES[current], center-Vector2(0, 18), 48, Color.WHITE, bold)
	_text(FACTS[current], center+Vector2(0, 25), 18, MUTED)
	for side in [-1, 1]:
		var p := center + Vector2(206*side, 0)
		_circle(p, 23, travel.emit.bind(current+side))
		draw_polyline([p+Vector2(-4*side,-8), p+Vector2(4*side,0), p+Vector2(-4*side,8)], Color.WHITE, 2, true)

	var row := Vector2(center.x, size.y*0.83)
	draw_line(row-Vector2(392,0), row+Vector2(392,0), BORDER, 1)
	for i in NAMES.size():
		var p := row + Vector2(98*(i-4), 0)
		if i == current:
			draw_circle(p, 33, Color("130f17"), true, -1, true)
			draw_circle(p, 33, GOLD, false, 2, true)
		var extent: Vector2 = Vector2.ONE*SIZES[i]
		draw_texture_rect_region(ICONS, Rect2(p-extent/2, extent), Rect2(160*i, 0, 160, 160))
		_text(NAMES[i], p+Vector2(0, 47), 15, GOLD if i == current else MUTED)
		actions[Rect2(p-Vector2(46,36), Vector2(92,96))] = travel.emit.bind(i)
	var footer := Vector2(center.x, size.y-36)
	_keys(footer-Vector2(300,0), ["A", "D"], "Fly")
	_keys(footer-Vector2(174,0), ["\u2190", "\u2191", "\u2193", "\u2192"], "Orbit")
	_keys(footer+Vector2(32,0), ["R"], "Listen again")
	_keys(footer+Vector2(186,0), ["Space"], "Play" if paused else "Pause")


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for area in actions:
			if area.has_point(event.position):
				actions[area].call()
				get_viewport().set_input_as_handled()
				return
