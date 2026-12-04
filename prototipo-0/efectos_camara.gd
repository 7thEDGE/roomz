# Nodo: Node (EfectosCamara)
# Añade destellos suaves y polvo en suspensión delante de la cámara.
# Los halos de las bombillas y las motas solo se notan con luz, así que no
# rompen la oscuridad del terror.
extends Node

@export var cantidad_polvo: int = 14
@export var tamano_halo: float = 1.25

var _camara: Camera3D = null
var _linterna: Node = null
var _polvo: CPUParticles3D = null
var _destello: TextureRect = null
var _textura_halo: ImageTexture = null
var _intensidad_destello: float = 0.0
var _linterna_antes: bool = false

func _ready() -> void:
	var raiz := get_parent()
	_camara = raiz.get_node_or_null("Jugador/Cabeza/Camera3D") as Camera3D
	_linterna = raiz.get_node_or_null("Jugador/Cabeza/Camera3D/Linterna")
	_textura_halo = _crear_textura_radial(96, 2.1)
	_crear_polvo()
	_crear_halos_bombillas()
	_crear_destello_pantalla()

func _process(delta: float) -> void:
	if _destello:
		_intensidad_destello = maxf(0.0, _intensidad_destello - delta * 2.2)
		_destello.modulate.a = _intensidad_destello

	if _linterna == null or _camara == null:
		return
	var encendida: bool = bool(_linterna.get("linterna_encendida"))
	# Pequeño fogonazo al encender la linterna: refuerza la sensación de lente.
	if encendida and not _linterna_antes:
		_intensidad_destello = 0.14
	_linterna_antes = encendida

	# Partículas fijas y muy sutiles: solo se ven cuando hay luz.
	if _polvo:
		var visible_polvo := encendida or _visor_activo()
		_polvo.visible = visible_polvo
		_polvo.emitting = visible_polvo

func _visor_activo() -> bool:
	var visor := get_parent().get_node_or_null("CamaraVisor")
	return visor != null and bool(visor.get("visor_activo"))

func _crear_polvo() -> void:
	if _camara == null:
		return
	_polvo = CPUParticles3D.new()
	_polvo.name = "PolvoCamara"
	_polvo.amount = cantidad_polvo
	_polvo.lifetime = 6.0
	_polvo.preprocess = 1.0
	_polvo.local_coords = true
	_polvo.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_polvo.emission_box_extents = Vector3(2.0, 1.2, 1.8)
	_polvo.direction = Vector3(0, 0, -1)
	_polvo.spread = 0.0
	_polvo.gravity = Vector3.ZERO
	_polvo.initial_velocity_min = 0.0
	_polvo.initial_velocity_max = 0.0
	_polvo.scale_amount_min = 0.006
	_polvo.scale_amount_max = 0.012
	# Muy sutiles y quietas para no tapar la vista ni causar problemas.
	_polvo.color = Color(1.0, 0.92, 0.78, 0.10)
	_polvo.randomness = 0.0
	_polvo.position = Vector3(0, 0, -2.0)
	_polvo.emitting = false
	_polvo.visible = false
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	quad.material = _crear_material_halo(Color(1.0, 0.9, 0.75, 0.12))
	_polvo.mesh = quad
	_camara.add_child(_polvo)

func _crear_halos_bombillas() -> void:
	var raiz := get_parent()
	var sala := raiz.get_node_or_null("Sala_0")
	if sala == null:
		return
	for nodo in sala.find_children("Bombillo_*", "", true, false):
		var bombillo := nodo as Node3D
		if bombillo == null:
			continue
		var luz := bombillo.get_node_or_null("Luz") as OmniLight3D
		if luz == null:
			continue
		# Halos suaves en la bombilla (destello de lente/luz), sin partículas.
		_agregar_halo(bombillo, luz.position, tamano_halo, Color(1.0, 0.78, 0.48, 0.18))
		_agregar_halo(bombillo, luz.position, tamano_halo * 0.35, Color(1.0, 0.92, 0.72, 0.28))

func _agregar_halo(padre: Node3D, posicion: Vector3, tamano: float, color: Color) -> void:
	var halo := MeshInstance3D.new()
	halo.name = "HaloCamara"
	var quad := QuadMesh.new()
	quad.size = Vector2(tamano, tamano)
	quad.material = _crear_material_halo(color)
	halo.mesh = quad
	halo.position = posicion
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(halo)

func _crear_material_halo(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _textura_halo
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_receive_shadows = true
	mat.no_depth_test = false
	return mat

func _crear_destello_pantalla() -> void:
	var capa := CanvasLayer.new()
	capa.name = "CapaDestellos"
	capa.layer = 0
	add_child(capa)
	_destello = TextureRect.new()
	_destello.name = "DestelloCamara"
	_destello.texture = _textura_halo
	_destello.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_destello.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_destello.stretch_mode = TextureRect.STRETCH_SCALE
	_destello.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_destello.modulate = Color(1, 1, 1, 0)
	capa.add_child(_destello)

func _crear_textura_radial(tam: int, potencia: float) -> ImageTexture:
	var img := Image.create(tam, tam, false, Image.FORMAT_RGBA8)
	var centro := Vector2(float(tam) * 0.5, float(tam) * 0.5)
	var radio: float = float(tam) * 0.5
	for y in range(tam):
		for x in range(tam):
			var d: float = Vector2(float(x), float(y)).distance_to(centro) / radio
			var a: float = pow(clampf(1.0 - d, 0.0, 1.0), potencia)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)
