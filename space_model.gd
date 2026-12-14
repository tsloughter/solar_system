extends Node3D

const Atlas = preload("res://atlas.gd")
const System = preload("res://system.gd")
# Compressed distances and enlarged planets keep all eight orbits readable together.
const ORBITS = [0.0, .94, 1.35, 1.82, 2.26, 2.89, 3.63, 4.28, 4.85]
const RADII = [.52, .086, .134, .15, .108, .30, .222, .18, .17]
const START = [0.0, .3, 2.45, -2.51, 1.22, -.48, 2.84, -1.88, .52]

var pivot := Node3D.new()
var worlds: Array[MeshInstance3D] = []
var orbit_lines: StandardMaterial3D
var tilt := Vector2.ZERO
var picture_size := Vector2.ZERO
var materials: Array[ShaderMaterial] = []
var spin := 0.0
var clock := 0.0
var milky := false
var rendered: Node3D
var reference: MeshInstance3D
var reference_opacity := 0.0
var image_path: String


func build(stop: Atlas.Stop, noise: Texture2D) -> void:
	add_child(pivot)
	match stop.id:
		"solar":
			_make_solar_system(noise)
		"proxima", "betelgeuse", "r136":
			var tint := Vector3(1, .24, .085)
			if stop.id == "r136":
				tint = Vector3(.45, .74, 1.15)
			elif stop.id == "betelgeuse":
				tint = Vector3(.95, .14, .025)
			var radius := 1.86 if stop.id == "proxima" else 2.4
			_star(pivot, tint, noise, Vector3.ZERO, radius, stop.id == "betelgeuse")
			spin = .055
		"proxima_b", "kepler":
			var gas := stop.id == "kepler"
			var planet := _sphere(pivot)
			var atmosphere := _material(planet, preload("res://shaders/exoplanet.gdshader"), noise)
			atmosphere.set_shader_parameter("gas", gas)
			var primary := Vector3(-3.5, 1.0, 1.95)
			atmosphere.set_shader_parameter("sunward", primary.normalized())
			_star(self, Vector3(1, .73, .38) if gas else Vector3(1, .23, .07), noise, primary, .44)
			if gas:
				_star(self, Vector3(1, .18, .04), noise, Vector3(-2.8, .68, 1.95), .2)
			spin = .085
		_:
			milky = stop.id == "milky"
			_make_cloud(stop, noise)
	advance(0)


func _make_solar_system(noise: Texture2D) -> void:
	var system := preload("res://assets/solar.glb").instantiate()
	pivot.add_child(system)
	pivot.rotation_order = EULER_ORDER_XYZ
	worlds = System.prepare_worlds(system, noise)
	for rock in [system.get_node("Rock0"), system.get_node("Rock1"), system.get_node("Rock2")]:
		rock.hide()
	var paths := ImmediateMesh.new()
	orbit_lines = StandardMaterial3D.new()
	orbit_lines.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	orbit_lines.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	orbit_lines.albedo_color = Color("95c5ff66")
	for i in worlds.size():
		worlds[i].scale = Vector3.ONE*RADII[i]
		if i == 0:
			continue
		worlds[i].material_override.set_shader_parameter("fill_light", .36)
		paths.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, orbit_lines)
		for j in 257:
			paths.surface_add_vertex(Vector3.RIGHT.rotated(Vector3.UP, TAU*j/256)*ORBITS[i])
		paths.surface_end()
	var tracks := MeshInstance3D.new()
	tracks.mesh = paths
	pivot.add_child(tracks)


func _sphere(parent: Node3D) -> MeshInstance3D:
	var shape := SphereMesh.new()
	shape.radius = 1
	shape.height = 2
	shape.radial_segments = 144
	shape.rings = 80
	var globe := MeshInstance3D.new()
	globe.mesh = shape
	globe.scale = Vector3.ONE*2.31
	parent.add_child(globe)
	return globe


func _material(target: MeshInstance3D, shader: Shader, noise: Texture2D) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("noise_map", noise)
	target.material_override = material
	materials.append(material)
	return material


func _star(parent: Node3D, tint: Vector3, noise: Texture2D,
		offset: Vector3, radius: float, supergiant := false) -> void:
	var star := _sphere(parent)
	star.position = offset
	star.scale = Vector3.ONE*radius
	var fire := _material(star, preload("res://shaders/world.gdshader"), noise)
	fire.set_shader_parameter("surface", preload("res://assets/maps/sun.jpg"))
	fire.set_shader_parameter("plasma", preload("res://assets/maps/plasma.jpg"))
	fire.set_shader_parameter("star_tint", tint)
	fire.set_shader_parameter("supergiant", supergiant)
	var halo := MeshInstance3D.new()
	halo.mesh = QuadMesh.new()
	halo.mesh.size = Vector2.ONE*6
	star.add_child(halo)
	var glow := _material(halo, preload("res://shaders/halo.gdshader"), noise)
	glow.set_shader_parameter("solar", true)
	glow.set_shader_parameter("star_tint", tint)


func _make_cloud(stop: Atlas.Stop, noise: Texture2D) -> void:
	var frame: Vector3i = Atlas.FRAMES[stop.id]
	image_path = "res://assets/space/%s.jpg" % stop.id
	rendered = Node3D.new()
	var height := 7.6 if milky else 5.95
	picture_size = Vector2(frame.x,frame.y)*(height/frame.y)
	pivot.add_child(rendered)
	var disk := MeshInstance3D.new()
	disk.mesh = QuadMesh.new()
	disk.mesh.size = picture_size
	var surface := _material(disk, preload("res://shaders/nebula.gdshader"), noise)
	surface.set_shader_parameter("shape", frame.z)
	rendered.add_child(disk)

	var field := MultiMeshInstance3D.new()
	var stars := MultiMesh.new()
	stars.transform_format = MultiMesh.TRANSFORM_3D
	stars.use_custom_data = true
	stars.mesh = QuadMesh.new()
	stars.instance_count = 18000
	var rng := RandomNumberGenerator.new()
	rng.seed = stop.id.hash()
	for i in stars.instance_count:
		var uv := Vector2(rng.randf_range(.06,.94), rng.randf_range(.06,.94))
		var depth := rng.randfn(0, .22 if milky else .45)
		stars.set_instance_transform(i, Transform3D(Basis.IDENTITY, _image_point(uv, depth)))
		stars.set_instance_custom_data(i, Color(uv.x, uv.y, rng.randf(), rng.randf()))
	field.multimesh = stars
	var sparkle := ShaderMaterial.new()
	sparkle.shader = preload("res://shaders/stardust.gdshader")
	sparkle.set_shader_parameter("shape", frame.z)
	field.material_override = sparkle
	materials.append(sparkle)
	rendered.add_child(field)


func show_reference(enabled: bool) -> void:
	if enabled and not reference:
		reference = MeshInstance3D.new()
		reference.mesh = QuadMesh.new()
		reference.mesh.size = picture_size
		if milky:
			reference.position = Vector3(.77,.44,0)
			reference.scale = Vector3.ONE*.83
		var photo := StandardMaterial3D.new()
		photo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		photo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		photo.render_priority = 1
		photo.albedo_texture = load(image_path)
		reference.material_override = photo
		pivot.add_child(reference)
	if reference:
		fade_reference(1.0 if enabled else 0.0)


func fade_reference(opacity: float) -> void:
	reference_opacity = opacity
	reference.material_override.albedo_color.a = opacity
	reference.visible = opacity > 0.0
	rendered.visible = opacity < 1.0


func fade_cloud(amount: float) -> void:
	visible = amount > 0
	# The tilted Milky Way extends past the edges of its reference image.
	if milky:
		amount *= 1.0-reference_opacity
	for material in materials:
		material.set_shader_parameter("brightness", amount)


func _image_point(uv: Vector2, depth := 0.0) -> Vector3:
	var xy := (uv - Vector2(.5, .5))*picture_size
	return Vector3(xy.x, -xy.y, depth)


func marker(camera: Camera3D, feature: Atlas.Landmark) -> Rect2:
	var point := _image_point(feature.uv)
	var center := camera.unproject_position(pivot.to_global(point))
	var edge := camera.unproject_position(pivot.to_global(point + Vector3.RIGHT*feature.width*picture_size.x))
	var side := maxf(48, center.distance_to(edge))
	return Rect2(center - Vector2.ONE*side/2, Vector2.ONE*side)


func turn(amount: Vector2) -> void:
	tilt += amount
	if not worlds.is_empty():
		tilt.y = clampf(tilt.y, -.30, .20)
	elif picture_size != Vector2.ZERO:
		tilt = tilt.clampf(-.48, .48)
	else:
		tilt.y = clampf(tilt.y, -1.5, 1.5)
	advance(0)


func advance(delta: float) -> void:
	clock += delta
	for material in materials:
		material.set_shader_parameter("clock", clock)
	pivot.rotation = Vector3(tilt.y, tilt.x + spin*clock, 0)
	if not worlds.is_empty():
		pivot.rotation.x += .59
		# Keep Neptune's path above the caption as the orbit plane opens up.
		pivot.scale = Vector3.ONE/(1.0+1.4*maxf(0, tilt.y))
		System.spin_worlds(worlds, clock)
		for i in range(1, worlds.size()):
			var angle: float = START[i] + clock*.36/pow(ORBITS[i], 1.25)
			worlds[i].position = Vector3.RIGHT.rotated(Vector3.UP, angle)*ORBITS[i]
	elif milky:
		rendered.rotation = Vector3(-.68, 0, clock*.022)
