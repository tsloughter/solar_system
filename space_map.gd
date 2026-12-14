extends Node3D

const Atlas = preload("res://atlas.gd")
const Model = preload("res://space_model.gd")
# Schematic positions, not celestial coordinates. A planet and its star
# share a pin, as do R136a1 and the Tarantula Nebula in the satellite galaxy.
const ANCHORS = {
	"solar": Vector3(-21, -4, 0),
	"milky": Vector3(-7, 7, -10),
	"proxima": Vector3(-22, -4, 0), "proxima_b": Vector3(-22, -4, 0),
	"kepler": Vector3(-20, -1, 0), "betelgeuse": Vector3(-24, -6, 0),
	"orion": Vector3(-26, -7, 0),
	"tarantula": Vector3(33, -11, 0), "r136": Vector3(33, -11, 0),
	"whirlpool": Vector3(-32, 12, 0), "sombrero": Vector3(2, 18, 0),
	"cigar": Vector3(32, 4, 0), "pinwheel": Vector3(13, -15, 0),
	"cartwheel": Vector3(-21, -12, 0),
}

var stops: Array[Atlas.Stop]
var galaxies: Array[Model] = []
var field := MultiMeshInstance3D.new()
var field_material := ShaderMaterial.new()
var noise: Texture2D
var universe: bool


func build(tour: Array[Atlas.Stop], texture: Texture2D, distant: bool) -> void:
	stops = tour
	noise = texture
	universe = distant
	if universe:
		# Stop zero is the whole field, not another galaxy.
		for i in range(1, stops.size()):
			galaxies.append(_make_model(i))
	else:
		# The shared planet and ring shaders take their light from the world origin.
		position = -ANCHORS.solar
		var milky := _make_model(0)
		milky.scale = Vector3.ONE*9.1
		galaxies.append(milky)
	_make_field()


func _make_model(index: int) -> Model:
	var object := Model.new()
	object.build(stops[index], noise)
	object.position = ANCHORS[stops[index].id]
	add_child(object)
	return object


func destination(index: int) -> Model:
	if universe:
		return null if index == 0 else galaxies[index-1]
	return galaxies[0] if index == 0 else _make_model(index)


func _make_field() -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = QuadMesh.new()
	batch.instance_count = 480 if universe else 1
	var rng := RandomNumberGenerator.new()
	rng.seed = 302
	for i in batch.instance_count:
		var pos: Vector3 = ANCHORS.tarantula + Vector3(0,0,-4)
		var width := 16.0
		var style := Color(.68,.19,.88,.35)
		if universe:
			pos = Vector3(rng.randf_range(-93,93), rng.randf_range(-56,56), rng.randf_range(-40,-4))
			width = 1.5+6.3*pow(rng.randf(),2.4)
			style = Color(rng.randf_range(.18,1),rng.randf(),rng.randf_range(.32,.96),rng.randf())
			var projected := pos*90.0/(90.0-pos.z)
			for galaxy in galaxies:
				if Vector2(projected.x,projected.y).distance_to(Vector2(galaxy.position.x,galaxy.position.y)) < 7:
					width = 0.0
		var basis := Basis(Vector3.BACK, rng.randf()*PI).scaled(Vector3.ONE*width)
		batch.set_instance_transform(i, Transform3D(basis, pos))
		batch.set_instance_custom_data(i, style)
	field.multimesh = batch
	field_material.shader = preload("res://shaders/galaxy_field.gdshader")
	field_material.set_shader_parameter("noise_map", noise)
	field_material.set_shader_parameter("satellite", not universe)
	field.material_override = field_material
	add_child(field)


func advance(delta: float) -> void:
	for object in get_children():
		if object is Model and object.visible:
			object.advance(delta)


func frame(camera: Camera3D, focus: Model, wide: float) -> void:
	var fit := minf(1.0, get_viewport().get_visible_rect().size.aspect()/1.55)
	var center := focus.position if focus else Vector3.ZERO
	center.z = 0
	var lift := 1.84 if focus and not focus.worlds.is_empty() else 1.12
	# Interpolate the target's screen offset, not the camera's world-space
	# pan. Otherwise the changing depth first pushes outer targets away.
	var depth := pow(9.0, wide)
	var offset := (Vector3.UP*lift).lerp(center/9.0, wide)
	camera.position = position + center - offset*depth + Vector3.BACK*10.0*depth/fit
	var amount := smoothstep(.05, .94, wide)
	if universe:
		for galaxy in galaxies:
			galaxy.fade_cloud(1.0 if galaxy == focus else amount)
	else:
		galaxies[0].fade_cloud(amount)
		amount *= 1.0-galaxies[0].reference_opacity
		if focus and not focus.milky:
			focus.visible = wide < 1.0
			focus.scale = Vector3.ONE*maxf(.001, 1.0-wide*wide)
			if focus.orbit_lines:
				focus.orbit_lines.albedo_color.a = .4*(1.0-smoothstep(.15, .68, wide))
	field.visible = amount > 0
	field_material.set_shader_parameter("brightness", amount)
