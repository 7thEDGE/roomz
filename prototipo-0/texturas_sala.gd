# Nodo: Node3D (Sala_0)
# Genera texturas procedurales para piso, paredes y techo sin archivos externos.
# Usa ruido de Godot para crear albedo, rugosidad y mapa de normales.
extends Node3D

const TAM_TEX: int = 256
const ESCALA_TEX: float = 0.22

var _ruido_base := FastNoiseLite.new()
var _ruido_detalle := FastNoiseLite.new()

func _ready() -> void:
	_configurar_ruido()
	var mat_pared := _crear_material(
		Color(0.31, 0.32, 0.30, 1.0),
		Color(0.10, 0.10, 0.095, 1.0),
		0.03,
		0.92
	)
	var mat_piso := _crear_material(
		Color(0.28, 0.27, 0.25, 1.0),
		Color(0.085, 0.075, 0.065, 1.0),
		0.08,
		0.86
	)
	var mat_techo := _crear_material(
		Color(0.22, 0.23, 0.23, 1.0),
		Color(0.075, 0.075, 0.075, 1.0),
		0.02,
		0.96
	)
	for nodo in find_children("*", "MeshInstance3D", true, false):
		var malla := nodo as MeshInstance3D
		if malla == null or malla.get_parent() == null:
			continue
		var nombre: String = String(malla.get_parent().name)
		var material: StandardMaterial3D = null
		if nombre.begins_with("Pared_") or nombre.begins_with("MuroExterior"):
			material = mat_pared
		elif nombre.begins_with("Suelo"):
			material = mat_piso
		elif nombre.begins_with("Techo"):
			material = mat_techo
		if material:
			malla.material_override = material

func _configurar_ruido() -> void:
	_ruido_base.seed = 202604
	_ruido_base.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_ruido_base.frequency = 0.012
	_ruido_base.fractal_type = FastNoiseLite.FRACTAL_FBM
	_ruido_base.fractal_octaves = 5
	_ruido_base.fractal_gain = 0.52
	_ruido_base.fractal_lacunarity = 2.1

	_ruido_detalle.seed = 91173
	_ruido_detalle.noise_type = FastNoiseLite.TYPE_VALUE
	_ruido_detalle.frequency = 0.09
	_ruido_detalle.fractal_type = FastNoiseLite.FRACTAL_FBM
	_ruido_detalle.fractal_octaves = 2

func _crear_material(base: Color, mancha: Color, metalico: float, rugosidad: float) -> StandardMaterial3D:
	var altura := PackedFloat32Array()
	altura.resize(TAM_TEX * TAM_TEX)
	var idx: int = 0
	for y in range(TAM_TEX):
		for x in range(TAM_TEX):
			var n_base: float = _ruido_base.get_noise_2d(float(x), float(y)) * 0.5 + 0.5
			var n_det: float = _ruido_detalle.get_noise_2d(float(x), float(y)) * 0.5 + 0.5
			altura[idx] = clampf(n_base * 0.72 + n_det * 0.28, 0.0, 1.0)
			idx += 1

	var img_albedo := Image.create(TAM_TEX, TAM_TEX, false, Image.FORMAT_RGB8)
	var img_rugosidad := Image.create(TAM_TEX, TAM_TEX, false, Image.FORMAT_RGB8)
	var img_normal := Image.create(TAM_TEX, TAM_TEX, false, Image.FORMAT_RGB8)

	for y in range(TAM_TEX):
		for x in range(TAM_TEX):
			var i: int = y * TAM_TEX + x
			var h: float = altura[i]
			var hx: float = altura[y * TAM_TEX + ((x + 1) % TAM_TEX)]
			var hy: float = altura[((y + 1) % TAM_TEX) * TAM_TEX + x]
			var dx: float = (hx - h) * 7.0
			var dy: float = (hy - h) * 7.0
			var n := Vector3(-dx, -dy, 1.0).normalized()
			img_normal.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5))

			# Manchas grandes de humedad/suciedad y micrograno.
			var suciedad: float = smoothstep(0.34, 0.84, h)
			var micro: float = _ruido_detalle.get_noise_2d(float(x) * 2.3, float(y) * 2.3) * 0.5 + 0.5
			var color: Color = base.lerp(mancha, clampf(suciedad * 0.85 + (1.0 - micro) * 0.15, 0.0, 1.0))
			if micro > 0.78:
				color = color.darkened(0.22)
			img_albedo.set_pixel(x, y, color)

			var r: float = clampf((rugosidad + (h - 0.5) * 0.32) * 255.0, 0.0, 255.0)
			img_rugosidad.set_pixel(x, y, Color8(int(r), int(r), int(r)))

	img_albedo.generate_mipmaps()
	img_rugosidad.generate_mipmaps()
	img_normal.generate_mipmaps()

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img_albedo)
	mat.roughness_texture = ImageTexture.create_from_image(img_rugosidad)
	mat.normal_enabled = true
	mat.normal_texture = ImageTexture.create_from_image(img_normal)
	mat.normal_scale = 0.9
	mat.metallic = metalico
	mat.roughness = 1.0
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3(ESCALA_TEX, ESCALA_TEX, ESCALA_TEX)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mat
