extends Node3D

const NAMES = ["Sun", "Mercury", "Venus", "Earth", "Mars", "Jupiter", "Saturn", "Uranus", "Neptune"]
const MAPS = ["sun", "mercury", "venus_atmosphere", "earth_daymap", "mars", "jupiter", "saturn", "uranus", "neptune"]
const TILT = [0.127, 0.0, -0.05, 0.41, 0.44, -0.055, 0.467, 1.71, 0.49]
const SPIN = [0.026, 0.038, -0.042, 0.057, 0.055, 0.07, 0.065, 0.055, 0.065]
const PHASE = [0.0, 1.0, 0.0, -0.35, 1.16, -0.43, 0.0, 0.0, 0.44]
const AIR = [
	Vector3.ZERO, Vector3(.13,.12,.10), Vector3(.90,.62,.26), Vector3(.14,.55,1),
	Vector3(.68,.26,.10), Vector3(.47,.39,.34), Vector3(.57,.45,.26),
	Vector3(.21,.83,.95), Vector3(.12,.35,1),
]
const RINGS = preload("res://assets/maps/rings.png")

var worlds: Array[MeshInstance3D] = []
var dust := ShaderMaterial.new()
var _clock := 0.0


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1248
	worlds = prepare_worlds(self, noise_texture(rng))
	get_world_3d().environment = make_sky()
	_make_belt(rng)
	make_dust(self, rng, dust, AABB(Vector3(-30, -15, -20), Vector3(475, 43, 60)), 14000)
	advance(0.0)


static func prepare_worlds(root: Node3D, noise: Texture2D) -> Array[MeshInstance3D]:
	var bodies: Array[MeshInstance3D] = []
	for i in NAMES.size():
		var world: MeshInstance3D = root.get_node(NAMES[i])
		bodies.append(world)
		world.rotation_order = EULER_ORDER_ZXY
		var surface := ShaderMaterial.new()
		surface.shader = preload("res://shaders/world.gdshader")
		surface.set_shader_parameter("surface", load("res://assets/maps/%s.jpg" % MAPS[i]))
		surface.set_shader_parameter("body", i)
		surface.set_shader_parameter("noise_map", noise)
		surface.set_shader_parameter("air", AIR[i])
		if i == 0:
			surface.set_shader_parameter("plasma", preload("res://assets/maps/plasma.jpg"))
		elif i == 3:
			surface.set_shader_parameter("clouds", preload("res://assets/maps/earth_clouds.jpg"))
			surface.set_shader_parameter("lights", preload("res://assets/maps/earth_nightmap.jpg"))
		elif i == 6:
			surface.set_shader_parameter("rings", RINGS)
			var rings := ShaderMaterial.new()
			rings.shader = preload("res://shaders/rings.gdshader")
			rings.set_shader_parameter("rings", RINGS)
			world.get_node("Rings").material_override = rings
		world.material_override = surface

		var halo := MeshInstance3D.new()
		halo.name = "Halo"
		halo.mesh = QuadMesh.new()
		halo.mesh.size = Vector2.ONE * (6.5 if i == 0 else 2.8)
		var glow := ShaderMaterial.new()
		glow.shader = preload("res://shaders/halo.gdshader")
		glow.set_shader_parameter("solar", i == 0)
		glow.set_shader_parameter("air", AIR[i])
		glow.set_shader_parameter("noise_map", noise)
		halo.material_override = glow
		world.add_child(halo)
	return bodies


func advance(delta: float) -> void:
	_clock += delta
	spin_worlds(worlds, _clock)


static func spin_worlds(bodies: Array[MeshInstance3D], clock: float) -> void:
	for i in bodies.size():
		var world := bodies[i]
		world.rotation = Vector3(0, SPIN[i]*clock - PHASE[i] - 0.59, TILT[i])
		world.material_override.set_shader_parameter("clock", clock)
	bodies[0].get_node("Halo").material_override.set_shader_parameter("clock", clock)


static func noise_texture(rng: RandomNumberGenerator) -> ImageTexture:
	var bytes := PackedByteArray()
	bytes.resize(256*256*2)
	for i in bytes.size():
		bytes[i] = rng.randi() & 255
	var image := Image.create_from_data(256, 256, false, Image.FORMAT_RG8, bytes)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


static func make_sky() -> Environment:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/sky.gdshader")
	material.set_shader_parameter("galaxy", preload("res://assets/panorama.jpg"))
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	environment.sky.sky_material = material
	environment.sky_rotation = Vector3(0.15, 1.9, 0.36)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("667088")
	return environment


static func _instances(parent: Node3D, mesh: Mesh, material: Material, count: int) -> MultiMesh:
	var group := MultiMeshInstance3D.new()
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = count
	group.multimesh = batch
	group.material_override = material
	parent.add_child(group)
	return batch


func _make_belt(rng: RandomNumberGenerator) -> void:
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.look_at(Vector3(1, -0.2, -0.1))
	for rock in [$Rock0, $Rock1, $Rock2]:
		rock.hide()
		var stone := StandardMaterial3D.new()
		stone.albedo_color = Color("746457")
		stone.roughness = 1
		var batch := _instances(self, rock.mesh, stone, 350)
		for i in batch.instance_count:
			var pos := Vector3(rng.randf_range(179, 201), rng.randfn(0, 3.6), rng.randf_range(-65, 65))
			var radius := 0.04 + 0.35*pow(rng.randf(), 5)
			var spin := Basis.from_euler(Vector3(rng.randf()*TAU, rng.randf()*TAU, rng.randf()*TAU))
			batch.set_instance_transform(i, Transform3D(spin.scaled(Vector3.ONE*radius), pos))


static func make_dust(parent: Node3D, rng: RandomNumberGenerator, dust: ShaderMaterial,
		region: AABB, count: int) -> void:
	dust.shader = preload("res://shaders/dust.gdshader")
	var batch := _instances(parent, QuadMesh.new(), dust, count)
	for i in batch.instance_count:
		var pos := region.position + Vector3(rng.randf(), rng.randf(), rng.randf())*region.size
		batch.set_instance_transform(i, Transform3D(Basis.IDENTITY, pos))
