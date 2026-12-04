# Nodo: Node (EfectosCamara)
# Añade halos suaves en las bombillas (destellos de luz) delante de la cámara.
# Sin partículas en movimiento para evitar problemas de rendimiento/crash.
extends Node

@export var tamano_halo: float = 1.1

var _textura_halo: Texture2D = null

func _ready() -> void:
	_textura_halo = _crear_textura_radial(64, 2.2)
	_crear_halos_bombillas()

func _crear_halos_bombillas() -> void:
	var raiz := get_parent()
	if raiz == null:
		return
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
		# Halo suave y fijo (sin movimiento).
		_agregar_halo(bombillo, luz.position, tamano_halo, Color(1.0, 0.78, 0.48, 0.14))
		_agregar_halo(bombillo, luz.position, tamano_halo * 0.35, Color(1.0, 0.92, 0.72, 0.22))

func _agregar_halo(padre: Node3D, posicion: Vector3, tamano: float, color: Color) -> void:
	var halo := MeshInstance3D.new()
	halo.name = "HaloCamara"
	var quad := QuadMesh.new()
	quad.size = Vector2(tamano, tamano)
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
	quad.material = mat
	halo.mesh = quad
	halo.position = posicion
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(halo)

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
