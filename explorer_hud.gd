extends "res://hud.gd"

signal selected(index: int)
signal explore(step: int)
signal compare

const Atlas = preload("res://atlas.gd")
const CHOICES = preload("res://assets/space/choices.webp")
const COLORS = [GOLD, Color("92caff"), Color("efa2d9")]

var menu := true
var selection := 0
var stops: Array[Atlas.Stop]
var detail := 0
var marker: Rect2
var reference := false
var overview := false
var pin: Vector2


func _panel(rect: Rect2, background: Color, border: Color, radius: int, width := 1) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = background
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(radius)
	draw_style_box(box, rect)


func _chooser() -> void:
	var center := size/2
	_text("Where shall we go?", Vector2(center.x, size.y*.205), 54, Color.WHITE, bold)
	var descriptions := ["Sun and planets", "Stars and other worlds", "Distant galaxies"]
	for i in Atlas.TOURS.size():
		var p := Vector2(center.x + (i-1)*370, size.y*.52)
		var rect := Rect2(p-Vector2(171,185), Vector2(342,370))
		var accent: Color = COLORS[i]
		var active := i == selection
		if active:
			_panel(rect.grow(7), Color(accent,.09), Color(accent,.17), 32)
		_panel(rect, Color("0e162ac4"), accent if active else Color("61769c88"), 26, 3 if active else 1)
		draw_texture_rect_region(CHOICES, Rect2(p-Vector2(156,165), Vector2(312,234)),
			Rect2(640*i, 0, 640, 480))
		var badge := p+Vector2(-135,-150)
		draw_circle(badge, 18, accent, true, -1, true)
		_text(str(i+1), badge, 21, Color("070e20"), bold)
		_text(Atlas.TOURS[i], p+Vector2(0,94), 35, accent, bold)
		_text(descriptions[i], p+Vector2(0,137), 19, MUTED)
		actions[rect] = selected.emit.bind(i)
	var footer := Vector2(center.x, size.y*.884)
	_keys(footer-Vector2(224,0), ["1", "2", "3"], "Start tour")
	_keys(footer-Vector2(31,0), ["A", "D"], "Choose")
	_keys(footer+Vector2(116,0), ["Enter"], "Fly")


func _callout(label: String) -> void:
	var side := 1 if marker.get_center().x >= size.x*.5 else -1
	var origin := marker.get_center()+Vector2(side*marker.size.x/2, 0)
	var width := bold.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x+32
	var x := maxf(origin.x+76, size.x*.5+330) if side == 1 else minf(origin.x-76, size.x*.5-330)
	x = clampf(x, 32+width if side < 0 else 32, size.x-32-width if side > 0 else size.x-32)
	var y := clampf(origin.y-48 if origin.y < size.y*.38 else origin.y+48, 115, size.y*.62)
	var end := Vector2(x,y)
	var path := PackedVector2Array([origin, Vector2(origin.x+side*absf(y-origin.y), y), end])
	draw_rect(marker, Color("050b18df"), false, 6, true)
	draw_polyline(path, Color("050b18df"), 5, true)
	draw_rect(marker, GOLD, false, 3, true)
	draw_polyline(path, GOLD, 2, true)
	draw_circle(origin, 4, GOLD, true, -1, true)
	var label_center := end + Vector2(side*width*.5,0)
	_panel(Rect2(label_center-Vector2(width/2,22),Vector2(width,44)), Color("070e20ee"), GOLD, 13)
	_text(label, label_center, 21, GOLD, bold)


func _view_controls(stop: Atlas.Stop) -> void:
	if stop.id not in Atlas.FRAMES:
		_text(stop.source, Vector2(size.x*.5, 44), 15, MUTED, bold)
		return
	var milky := stop.id == "milky"
	var caption := "RENDERED VIEW"
	if stop.landmarks.is_empty():
		caption = stop.source.get_slice("   /   ", 0) + "   /   " + caption
	var button := "Artist's view" if milky else "Telescope image"
	if reference:
		caption = stop.source
		button = "Rendered view"
	var center := Vector2(size.x*.5,44)
	var width := bold.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
	_text(caption, center-Vector2(109,0), 15, MUTED, bold)
	var p := center+Vector2(width*.5+9,0)
	var rect := Rect2(p-Vector2(100,19),Vector2(200,38))
	_panel(rect, Color("0e162add"), BORDER, 18)
	_keys(p-Vector2(84,0), ["P"], "")
	_text(button,p+Vector2(16,0),16,GOLD,bold)
	actions[rect] = compare.emit


func _draw() -> void:
	actions.clear()
	_header(menu)
	if menu:
		_chooser()
		return
	var center := Vector2(size.x*.5, size.y*.745)
	draw_texture_rect(fade, Rect2(0, size.y*.60, size.x, size.y*.4), false)
	if current != destination:
		if overview:
			var distant := not stops[destination].landmarks.is_empty()
			var title := "A sky full of galaxies" if distant else "The Milky Way and its neighbor"
			if stops[destination].id == "milky":
				title = "Our Solar System is here!"
			_text(title, Vector2(center.x,52), 25, Color.WHITE, bold)
			var radius := 49.0 if distant else 19.0
			draw_circle(pin, radius, Color("040818ba"), false, 5, true)
			draw_circle(pin, radius, GOLD, false, 2, true)
			draw_circle(pin, radius+7, Color(GOLD,.32), false, 1.5, true)
		var track := Vector2(center.x-156, size.y-66)
		_text("Flying to " + stops[destination].title, track+Vector2(156,-44), 29, Color.WHITE, bold)
		draw_line(track, track+Vector2(312,0), BORDER, 2)
		var cursor := track+Vector2(312*progress,0)
		draw_line(track, cursor, GOLD, 2)
		draw_circle(cursor, 5, GOLD, true, -1, true)
		return
	var stop := stops[current]
	var has_places := not stop.landmarks.is_empty()
	_view_controls(stop)
	if detail:
		_callout(stop.landmarks[detail-1].label)
	_text(stop.title, center-Vector2(0,13), 43, Color.WHITE, bold)
	_text(stop.fact if not detail else stop.landmarks[detail-1].fact, center+Vector2(0,31), 20, MUTED)
	for side in [-1, 1]:
		var p := center+Vector2(side*311, 0)
		_circle(p, 24, travel.emit.bind(current+side))
		draw_polyline([p+Vector2(-4*side,-8),p+Vector2(4*side,0),p+Vector2(-4*side,8)], Color.WHITE, 2, true)

	var row := Vector2(center.x, size.y*.86)
	if current == 0:
		var button := Rect2(row-Vector2(171,23), Vector2(342,46))
		_panel(button, Color("251f20e8"), GOLD, 22)
		_keys(row-Vector2(148,0), ["A"], "")
		_text("Fly to " + stops[1].title, row+Vector2(15,0), 19, GOLD, bold)
		actions[button] = travel.emit.bind(1)
	elif has_places:
		var button := Rect2(row-Vector2(148,23), Vector2(296,46))
		_panel(button, Color("251f20e8"), GOLD, 22)
		var count := stop.landmarks.size()
		var prompt := "Explore %d places" % count if not detail else "Place %d of %d" % [detail, count]
		_text(prompt, row-Vector2(41,0), 19, GOLD, bold)
		_keys(row+Vector2(59,0), ["Enter"], "")
		actions[button] = explore.emit.bind(1)
	else:
		for i in stops.size():
			var dot := row + Vector2((i-(stops.size()-1)*.5)*36,0)
			draw_circle(dot, 7 if i == current else 4, GOLD if i == current else MUTED, true, -1, true)
			actions[Rect2(dot-Vector2(16,16), Vector2(32,32))] = travel.emit.bind(i)

	var footer := Vector2(center.x, size.y-36)
	var gap := 0 if stop.id == "universe" else 100
	_keys(footer-Vector2(238+gap,0), ["A"], "Next")
	_keys(footer-Vector2(148+gap,0), ["D"], "Back")
	if stop.id != "universe":
		_keys(footer-Vector2(156,0), ["Q","E"] if has_places else ["\u2190","\u2191","\u2193","\u2192"],
			"Places" if has_places else "Look")
	_keys(footer+Vector2(gap-54,0), ["R"], "Listen again")
	_keys(footer+Vector2(gap+106,0), ["Space"], "Play" if paused else "Pause")
