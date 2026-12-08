# Nodo: Control / CanvasLayer del visor
extends CanvasLayer

signal sonar_actualizado(angulo_radianes: float, intensidad: float)
signal entidad_revelada_cambiada(revelando: bool, estatica_actual: float)
signal salida_sonar_actualizada(visible_en_sonar: bool, angulo_radianes: float, distancia: float)
signal energia_cambiada(energia_actual: float, energia_maxima: float)
signal escaneo_actualizado(progreso: float, nivel_ruido: int, completado: bool)

@export var rango_sonar: float = 20.0
@export var retraso_apertura: float = 0.35

var _tiempo_manteniendo_q: float = 0.0
@export var estatica_normal: float = 0.15
@export var estatica_revelando: float = 0.95
@export var duracion_apertura: float = 0.22
@export var velocidad_escaneo_por_seg: float = 14.0

@export_group("Energía")
@export var energia_ilimitada: bool = true
@export var energia_maxima: float = 100.0
@export var consumo_energia_por_seg: float = 10.0
@export var recarga_energia_por_seg: float = 15.0

var visor_activo: bool = false
var nivel_estatica: float = 0.0
var revelando_entidad: bool = false
var salida_revelada_en_sonar: bool = false
var energia_actual: float = energia_maxima
var _tween_apertura: Tween = null
var _estatica_rect: ColorRect = null
var _shader_estatica: ShaderMaterial = null
var _tiempo_estatica: float = 0.0
var _filtro_visor: ColorRect = null
var _shader_filtro: ShaderMaterial = null
var _luz_infrarroja: Light3D = null
var _info_entidad: Label = null
var _info_tipo_actual: int = -1
var tipo_entidad_actual: int = -1
var progreso_escaneo: float = 0.0
var escaneando: bool = false
var _escaneo_completado: bool = false
# El escaneo solo se habilita cuando el jugador ya pasó la puerta.
var puede_escanear: bool = false
var _barra_escaneo: ProgressBar = null
var _lbl_escaneo: Label = null
var _camara_jugador: Camera3D = null
var _preview_icono: TextureRect = null
var _preview_tipo: int = -999
var _preview_texturas: Dictionary = {}

@onready var overlay: Control = $Overlay
@onready var sonar: Control = $Overlay/Sonar

func _ready() -> void:
	energia_actual = energia_maxima
	# Sonar a la derecha, más grande y más arriba.
	sonar.anchor_left = 1.0
	sonar.anchor_top = 1.0
	sonar.anchor_right = 1.0
	sonar.anchor_bottom = 1.0
	sonar.offset_left = -320.0
	sonar.offset_top = -340.0
	sonar.offset_right = -20.0
	sonar.offset_bottom = -40.0
	sonar.pivot_offset = Vector2(150, 150)
	_filtro_visor = get_node_or_null("Overlay/FiltroVisor") as ColorRect
	if _filtro_visor:
		_shader_filtro = _filtro_visor.material as ShaderMaterial
	_crear_estatica_visual()
	_crear_barra_escaneo()
	_crear_info_entidad()
	_crear_preview_entidad()
	_set_visor(false)

func _crear_estatica_visual() -> void:
	if overlay == null:
		return
	# Estática generada por shader: sin imágenes ni archivos externos.
	var shader := Shader.new()
	shader.code = "shader_type canvas_item;\n" + \
		"uniform float intensidad : hint_range(0.0, 1.0) = 0.15;\n" + \
		"uniform float tiempo = 0.0;\n" + \
		"float ruido(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }\n" + \
		"void fragment() {\n" + \
		"  vec2 celda = floor(UV * vec2(300.0, 170.0));\n" + \
		"  float n = ruido(celda + floor(tiempo * 22.0));\n" + \
		"  float v = mix(0.25, 1.0, n);\n" + \
		"  COLOR = vec4(vec3(0.35, 1.0, 0.45) * v, n * intensidad * 0.45);\n" + \
		"}\n"
	_shader_estatica = ShaderMaterial.new()
	_shader_estatica.shader = shader
	_estatica_rect = ColorRect.new()
	_estatica_rect.name = "EstaticaVisual"
	# Solo dentro del cristal verde del visor (el tercio derecho de la pantalla).
	_estatica_rect.anchor_left = 0.33333334
	_estatica_rect.anchor_right = 1.0
	_estatica_rect.anchor_top = 0.0
	_estatica_rect.anchor_bottom = 1.0
	_estatica_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_estatica_rect.material = _shader_estatica
	overlay.add_child(_estatica_rect)
	# Detrás del sonar y de la ficha, pero encima del cristal verde.
	overlay.move_child(_estatica_rect, 1)

func _crear_barra_escaneo() -> void:
	if overlay == null:
		return
	_lbl_escaneo = Label.new()
	_lbl_escaneo.name = "LblEscaneo"
	_lbl_escaneo.anchor_left = 0.34
	_lbl_escaneo.anchor_right = 1.0
	_lbl_escaneo.anchor_top = 1.0
	_lbl_escaneo.anchor_bottom = 1.0
	_lbl_escaneo.offset_left = 16.0
	_lbl_escaneo.offset_right = -16.0
	_lbl_escaneo.offset_top = -186.0
	_lbl_escaneo.offset_bottom = -166.0
	_lbl_escaneo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_escaneo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lbl_escaneo.add_theme_font_size_override("font_size", 13)
	_lbl_escaneo.add_theme_color_override("font_color", Color(0.5, 1.0, 0.55, 1))
	_lbl_escaneo.visible = false
	overlay.add_child(_lbl_escaneo)

	_barra_escaneo = ProgressBar.new()
	_barra_escaneo.name = "BarraEscaneo"
	_barra_escaneo.min_value = 0.0
	_barra_escaneo.max_value = 100.0
	_barra_escaneo.value = 0.0
	_barra_escaneo.show_percentage = false
	_barra_escaneo.anchor_left = 0.34
	_barra_escaneo.anchor_right = 1.0
	_barra_escaneo.anchor_top = 1.0
	_barra_escaneo.anchor_bottom = 1.0
	_barra_escaneo.offset_left = 16.0
	_barra_escaneo.offset_right = -16.0
	_barra_escaneo.offset_top = -164.0
	_barra_escaneo.offset_bottom = -146.0
	_barra_escaneo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barra_escaneo.visible = false
	overlay.add_child(_barra_escaneo)

func _crear_info_entidad() -> void:
	if overlay == null:
		return
	_info_entidad = Label.new()
	_info_entidad.name = "InfoEntidad"
	_info_entidad.anchor_left = 0.0
	_info_entidad.anchor_right = 1.0
	_info_entidad.anchor_top = 1.0
	_info_entidad.anchor_bottom = 1.0
	_info_entidad.offset_left = 18.0
	_info_entidad.offset_right = -150.0
	_info_entidad.offset_top = -150.0
	_info_entidad.offset_bottom = -18.0
	_info_entidad.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_info_entidad.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_info_entidad.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_entidad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info_entidad.add_theme_font_size_override("font_size", 13)
	_info_entidad.visible = false
	overlay.add_child(_info_entidad)

func _crear_preview_entidad() -> void:
	if overlay == null:
		return
	_preview_icono = TextureRect.new()
	_preview_icono.name = "PreviewEntidad"
	_preview_icono.anchor_left = 1.0
	_preview_icono.anchor_top = 1.0
	_preview_icono.anchor_right = 1.0
	_preview_icono.anchor_bottom = 1.0
	_preview_icono.offset_left = -140.0
	_preview_icono.offset_top = -170.0
	_preview_icono.offset_right = -18.0
	_preview_icono.offset_bottom = -48.0
	_preview_icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview_icono.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_icono.visible = false
	overlay.add_child(_preview_icono)

func _icono_entidad(tipo: int) -> Texture2D:
	var t := clampi(tipo, 0, 4)
	if _preview_texturas.has(t):
		return _preview_texturas[t]
	var img := Image.create(96, 96, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var colores: Array[Color] = [Color(0.2, 0.9, 0.35, 1), Color(1.0, 0.92, 0.3, 1), Color(0.3, 0.65, 1.0, 1), Color(1.0, 0.55, 0.2, 1), Color(0.7, 0.4, 1.0, 1)]
	var c: Color = colores[t]
	# cuerpo
	for x in range(34, 62):
		for y in range(36, 78):
			img.set_pixel(x, y, c)
	# cabeza
	for x in range(38, 58):
		for y in range(16, 36):
			img.set_pixel(x, y, c)
	# ojos
	for x in range(42, 46):
		for y in range(24, 28):
			img.set_pixel(x, y, Color(0.05,0.05,0.05,1))
	for x in range(50, 54):
		for y in range(24, 28):
			img.set_pixel(x, y, Color(0.05,0.05,0.05,1))
	# piernas
	for x in range(38, 46):
		for y in range(78, 92):
			img.set_pixel(x, y, c)
	for x in range(50, 58):
		for y in range(78, 92):
			img.set_pixel(x, y, c)
	# detalle por tipo
	if t == 0:
		for x in range(36, 60):
			for y in range(12, 16):
				img.set_pixel(x, y, Color(0.1,0.1,0.1,1))
	elif t == 2:
		for x in range(40, 56):
			for y in range(24, 28):
				img.set_pixel(x, y, Color(0.1,0.1,0.1,1))
	elif t == 3:
		for x in range(30, 38):
			for y in range(20, 34):
				img.set_pixel(x, y, Color(0.1,0.1,0.1,1))
		for x in range(58, 66):
			for y in range(20, 34):
				img.set_pixel(x, y, Color(0.1,0.1,0.1,1))
	elif t == 4:
		for x in range(44, 52):
			for y in range(6, 10):
				img.set_pixel(x, y, c)
	var tex := ImageTexture.create_from_image(img)
	_preview_texturas[t] = tex
	return tex

func _actualizar_preview_entidad(revelando: bool, tipo: int) -> void:
	if _preview_icono == null:
		return
	var mostrar := revelando and visor_activo
	_preview_icono.visible = mostrar
	if not mostrar:
		return
	_preview_tipo = tipo
	_preview_icono.texture = _icono_entidad(tipo)

func mostrar_info_entidad(_revelando: bool, tipo: int) -> void:
	# La info de la entidad ahora solo se muestra en el HUD derecho (tras escanear).
	if _info_entidad:
		_info_entidad.visible = false
	_actualizar_preview_entidad(false, tipo)
	return
	if not _info_entidad.visible:
		_info_tipo_actual = -1
		return
	if tipo == _info_tipo_actual:
		return
	_info_tipo_actual = tipo
	var nombres: Array[String] = ["GUARDIA (verde)", "TÍMIDO (amarillo)", "CIEGO (azul)", "SORDO (naranja)", "ESPECTRO (morado)"]
	var colores: Array[Color] = [Color(0.4, 1.0, 0.45, 1), Color(1.0, 0.92, 0.3, 1), Color(0.4, 0.7, 1.0, 1), Color(1.0, 0.6, 0.28, 1), Color(0.75, 0.45, 1.0, 1)]
	var descs: Array[String] = [
		"Vigila rutas y abre escondites. Acertijo: si su mirada te encuentra, rompe su mirada con luz y desaparece de su camino.",
		"Le teme al ruido fuerte. Acertijo: no grites con tus pasos; acercate en silencio y deja que un estruendo lo aleje.",
		"No ve, pero caza por sonido. Acertijo: cuando el mundo haga ruido, tu silencio sera tu abrigo.",
		"No oye, pero sus ojos castigan. Acertijo: lo que no escucha no lo llama; escondete donde su mirada no termine la historia.",
		"Pierde tu rastro y aparece donde no esperas. Acertijo: si lo miras de frente no huyas en linea recta; rompe su certeza y cambia tu sombra de lugar."
	]
	var i: int = clampi(tipo, 0, 4)
	_info_entidad.text = "%s\n%s" % [nombres[i], descs[i]]
	_info_entidad.add_theme_color_override("font_color", colores[i])

# 0-70% = medio, 70-90% = alto, 90-100% = muy alto. Fuera de escaneo devuelve -1.
func nivel_ruido_escaneo() -> int:
	# Terminado el escaneo, el ruido vuelve a medio aunque sigas mirando.
	if _escaneo_completado or not visor_activo or not escaneando or not puede_escanear:
		return -1
	if progreso_escaneo < 70.0:
		return 1
	if progreso_escaneo < 90.0:
		return 2
	return 3

func reiniciar_escaneo() -> void:
	progreso_escaneo = 0.0
	escaneando = false
	_escaneo_completado = false
	_info_tipo_actual = -1
	if _barra_escaneo:
		_barra_escaneo.value = 0.0
		_barra_escaneo.visible = false
	if _lbl_escaneo:
		_lbl_escaneo.visible = false
	mostrar_info_entidad(false, -1)
	escaneo_actualizado.emit(0.0, -1, false)

func _actualizar_escaneo(delta: float) -> void:
	if visor_activo and escaneando and progreso_escaneo < 100.0:
		# Si te mueves, escanear tarda mucho mas: obliga a acechar quieto.
		var factor_mov := 1.0
		var jugador = get_tree().get_first_node_in_group("jugador")
		if jugador and jugador is CharacterBody3D:
			var vel := (jugador as CharacterBody3D).velocity
			vel.y = 0.0
			if vel.length() > 0.4:
				factor_mov = 0.2
		progreso_escaneo = minf(100.0, progreso_escaneo + velocidad_escaneo_por_seg * delta * factor_mov)
		if progreso_escaneo >= 100.0 and not _escaneo_completado:
			_escaneo_completado = true
			# Identidad descubierta: el ruido y la estatica bajan a medio ya mismo.
			escaneando = false
			revelando_entidad = false
			nivel_estatica = estatica_normal
			mostrar_info_entidad(true, tipo_entidad_actual)
			sonar_actualizado.emit(0.0, 0.0)
			entidad_revelada_cambiada.emit(false, nivel_estatica)

	var visible_barra: bool = visor_activo and escaneando and not _escaneo_completado
	if _barra_escaneo:
		_barra_escaneo.visible = visible_barra
		_barra_escaneo.value = progreso_escaneo
	if _lbl_escaneo:
		_lbl_escaneo.visible = visible_barra
		_lbl_escaneo.text = "ESCANEO CRIATURA %d%%" % int(progreso_escaneo)
	escaneo_actualizado.emit(progreso_escaneo, nivel_ruido_escaneo(), _escaneo_completado)

func _actualizar_estatica_visual(delta: float) -> void:
	if _shader_estatica == null:
		return
	_tiempo_estatica += delta
	_shader_estatica.set_shader_parameter("tiempo", _tiempo_estatica)
	_shader_estatica.set_shader_parameter("intensidad", nivel_estatica if visor_activo else 0.0)
	if _shader_filtro:
		_shader_filtro.set_shader_parameter("progreso_escaneo", clampf(progreso_escaneo / 100.0, 0.0, 1.0))
		_shader_filtro.set_shader_parameter("intensidad_ruido_base", 0.04 + nivel_estatica * 0.18)

func _process(delta: float) -> void:
	# La cámara ya no se alterna con un toque: se mantiene Q para mirar por ella.
	# Al soltar Q se guarda y vuelve la vista normal.
	# Dentro de escondites se usa la vista en tercera persona, no el visor.
	var jugador = get_tree().get_first_node_in_group("jugador")
	var oculto: bool = jugador != null and jugador.get("oculto") == true
	# No se puede abrir la cámara mientras se repara un módulo.
	var reparando := Input.is_action_pressed("reparar_terminal") and _hay_modulo_cerca(jugador)
	var quiere_visor: bool = Input.is_action_pressed("alternar_camara") and not get_tree().paused and not reparando
	if quiere_visor and not energia_ilimitada and energia_actual <= 0.0:
		quiere_visor = false
	# Delay de apertura: hay que mantener Q un momento.
	if quiere_visor and not visor_activo:
		_tiempo_manteniendo_q += delta
		if _tiempo_manteniendo_q < retraso_apertura:
			quiere_visor = false
	else:
		_tiempo_manteniendo_q = 0.0
	# Al entrar en un escondite el visor se guarda, aunque se siga manteniendo Q.
	var debe_estar_activo: bool = quiere_visor and not oculto
	if debe_estar_activo != visor_activo:
		_set_visor(debe_estar_activo)

	# La estática y el escaneo siguen vivos aunque la energía sea ilimitada.
	_actualizar_estatica_visual(delta)
	_actualizar_escaneo(delta)

	if energia_ilimitada:
		return

	if visor_activo:
		energia_actual = maxf(0.0, energia_actual - consumo_energia_por_seg * delta)
		if energia_actual <= 0.0:
			_set_visor(false)
	else:
		energia_actual = minf(energia_maxima, energia_actual + recarga_energia_por_seg * delta)
	energia_cambiada.emit(energia_actual, energia_maxima)

func _set_visor(activo: bool) -> void:
	visor_activo = activo
	visible = activo
	revelando_entidad = false
	nivel_estatica = estatica_normal if activo else 0.0
	if not activo:
		escaneando = false
		# Al cerrar visor: no perder progreso, pero limpiar ruido para que no quede pegado.
		escaneo_actualizado.emit(progreso_escaneo, -1, _escaneo_completado)
		if _barra_escaneo:
			_barra_escaneo.visible = false
		if _lbl_escaneo:
			_lbl_escaneo.visible = false
	if _estatica_rect:
		_estatica_rect.visible = activo
	if _filtro_visor:
		_filtro_visor.visible = activo
	_actualizar_luz_infrarroja(activo)

	# Animación de apertura: aparece el cristal verde y el sonar se expande.
	if _tween_apertura and _tween_apertura.is_running():
		_tween_apertura.kill()
	if activo:
		overlay.modulate.a = 0.0
		sonar.scale = Vector2(0.72, 0.72)
		_tween_apertura = create_tween()
		_tween_apertura.set_parallel(true)
		_tween_apertura.tween_property(overlay, "modulate:a", 1.0, duracion_apertura).set_ease(Tween.EASE_OUT)
		_tween_apertura.tween_property(sonar, "scale", Vector2.ONE, duracion_apertura).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		overlay.modulate.a = 1.0
		sonar.scale = Vector2.ONE

	# La visión nocturna va aquí, no en MundoPrincipal: así se enciende y se
	# apaga exactamente con el visor, sin depender del orden de los _process.
	var jugador = get_tree().get_first_node_in_group("jugador")
	if jugador != null:
		# Con el visor abierto: visión nocturna y solo paso de caminar.
		if jugador.has_method("configurar_luz_nocturna"):
			jugador.configurar_luz_nocturna(activo)
		if jugador.has_method("configurar_camara"):
			jugador.configurar_camara(activo)

	if activo and _escaneo_completado:
		mostrar_info_entidad(true, tipo_entidad_actual)
	else:
		mostrar_info_entidad(false, -1)
	escaneo_actualizado.emit(progreso_escaneo, nivel_ruido_escaneo(), _escaneo_completado)
	sonar_actualizado.emit(0.0, 0.0)
	entidad_revelada_cambiada.emit(false, nivel_estatica)
	if not activo:
		salida_sonar_actualizada.emit(false, 0.0, 0.0)

func establecer_salida_revelada(revelada: bool):
	salida_revelada_en_sonar = revelada
	if not salida_revelada_en_sonar:
		salida_sonar_actualizada.emit(false, 0.0, 0.0)

# El porcentaje solo avanza cuando la cámara ve realmente a la criatura:
# debe estar dentro del campo de visión y no haber muros entre ambos.
func _criatura_visible(pos_enemigo: Vector3) -> bool:
	if _camara_jugador == null:
		var jugador = get_tree().get_first_node_in_group("jugador")
		if jugador:
			_camara_jugador = jugador.get_node_or_null("Cabeza/Camera3D") as Camera3D
	if _camara_jugador == null:
		return false

	var origen: Vector3 = _camara_jugador.global_position
	var objetivo: Vector3 = pos_enemigo + Vector3.UP * 2.0
	var hacia: Vector3 = objetivo - origen
	var distancia: float = hacia.length()
	if distancia <= 0.01:
		return false

	var frente: Vector3 = -_camara_jugador.global_transform.basis.z
	var angulo_grados: float = rad_to_deg(frente.angle_to(hacia.normalized()))
	if angulo_grados > _camara_jugador.fov * 0.6:
		return false

	# CanvasLayer no tiene mundo 3D; se lo pedimos a la cámara del jugador.
	var mundo: World3D = _camara_jugador.get_world_3d()
	if mundo == null:
		return false
	var consulta := PhysicsRayQueryParameters3D.create(origen, objetivo)
	var excluidos: Array = []
	var jugador = get_tree().get_first_node_in_group("jugador")
	if jugador:
		excluidos.append(jugador)
	excluidos.append(_camara_jugador)
	consulta.exclude = excluidos
	var resultado: Dictionary = mundo.direct_space_state.intersect_ray(consulta)
	if resultado.is_empty():
		return true
	var criatura = get_tree().get_first_node_in_group("criaturas")
	return criatura != null and resultado.get("collider") == criatura

func procesar_deteccion(pos_jugador: Vector3, frente_jugador: Vector3, pos_enemigo: Vector3):
	if not visor_activo:
		return

	# Antes de pasar la puerta no hay escaneo ni pistas de la entidad.
	if not puede_escanear:
		escaneando = false
		revelando_entidad = false
		nivel_estatica = estatica_normal
		sonar_actualizado.emit(0.0, 0.0)
		entidad_revelada_cambiada.emit(false, nivel_estatica)
		escaneo_actualizado.emit(progreso_escaneo, -1, _escaneo_completado)
		return

	# Ya identificada: se mantiene el 100%, pero ruido y estática vuelven a medio.
	if _escaneo_completado:
		escaneando = false
		revelando_entidad = false
		nivel_estatica = estatica_normal
		sonar_actualizado.emit(0.0, 0.0)
		entidad_revelada_cambiada.emit(false, nivel_estatica)
		escaneo_actualizado.emit(progreso_escaneo, -1, true)
		return

	var vector_hacia_enemigo: Vector3 = pos_enemigo - pos_jugador
	vector_hacia_enemigo.y = 0.0
	var distancia: float = vector_hacia_enemigo.length()

	# Escaneando: el progreso no se pierde al dejar de apuntar.
	# La distancia no lo corta: basta con que la cámara vea a la criatura.
	# Requiere estar relativamente cerca para escanear (ni muy lejos ni encima).
	var visible: bool = _criatura_visible(pos_enemigo) and distancia <= 42.0
	escaneando = visible
	revelando_entidad = visible

	var dir_enemigo: Vector3 = vector_hacia_enemigo.normalized() if distancia > 0.01 else Vector3.FORWARD
	var frente_plano: Vector3 = Vector3(frente_jugador.x, 0.0, frente_jugador.z).normalized()
	var angulo: float = frente_plano.signed_angle_to(dir_enemigo, Vector3.UP)

	# Sonar: muestra la dirección cuando la criatura está dentro del rango,
	# aunque no esté centrada en la cámara. El escaneo sí requiere verla.
	var intensidad_sonar: float = 0.0
	if distancia <= rango_sonar:
		intensidad_sonar = clampf(1.0 - (distancia / rango_sonar), 0.15, 1.0)
	sonar_actualizado.emit(angulo, intensidad_sonar)

	if not visible:
		# Sin visión real: ruido medio fijo y estática normal, aunque haya porcentaje guardado.
		nivel_estatica = estatica_normal
		entidad_revelada_cambiada.emit(false, nivel_estatica)
	else:
		# Solo al mirar a la criatura la estática depende del porcentaje.
		nivel_estatica = lerpf(0.45, estatica_revelando, maxf(intensidad_sonar, progreso_escaneo / 100.0))
		entidad_revelada_cambiada.emit(true, nivel_estatica)

	# Avisa en el mismo frame: nivel -1 = medio cuando no se ve; 1/2/3 al verla.
	escaneo_actualizado.emit(progreso_escaneo, nivel_ruido_escaneo(), _escaneo_completado)

func procesar_salida_sonar(pos_jugador: Vector3, frente_jugador: Vector3, pos_salida: Vector3):
	# Solo se muestra en el sonar si el visor está encendido y el portal ya se activó
	if not visor_activo or not salida_revelada_en_sonar:
		salida_sonar_actualizada.emit(false, 0.0, 0.0)
		return

	var vector_salida: Vector3 = pos_salida - pos_jugador
	vector_salida.y = 0.0
	var distancia: float = vector_salida.length()
	if distancia <= 0.01:
		salida_sonar_actualizada.emit(true, 0.0, 0.0)
		return

	var frente_plano: Vector3 = Vector3(frente_jugador.x, 0.0, frente_jugador.z).normalized()
	var angulo: float = frente_plano.signed_angle_to(vector_salida.normalized(), Vector3.UP)
	salida_sonar_actualizada.emit(true, angulo, distancia)

func _actualizar_luz_infrarroja(activo: bool) -> void:
	if _luz_infrarroja == null or not is_instance_valid(_luz_infrarroja):
		_luz_infrarroja = null
		var jugador = get_tree().get_first_node_in_group("jugador")
		if jugador:
			var camara := jugador.get_node_or_null("Cabeza/Camera3D") as Node3D
			if camara:
				_luz_infrarroja = camara.get_node_or_null("LuzInfrarroja") as Light3D
				if _luz_infrarroja == null:
					var omni := OmniLight3D.new()
					omni.name = "LuzInfrarroja"
					omni.light_color = Color(0.6, 1.0, 0.7, 1)
					omni.light_energy = 0.35
					omni.omni_range = 10.0
					omni.omni_attenuation = 1.8
					omni.shadow_enabled = false
					camara.add_child(omni)
					_luz_infrarroja = omni
	if _luz_infrarroja:
		_luz_infrarroja.visible = activo

func _hay_modulo_cerca(jugador: Node) -> bool:
	if jugador == null:
		return false
	for nodo in get_tree().get_nodes_in_group("terminal_datos"):
		if nodo != null and is_instance_valid(nodo) and nodo.get("jugador_cerca") == true and nodo.get("completado") != true:
			return true
	return false

func reiniciar() -> void:
	energia_actual = energia_maxima
	salida_revelada_en_sonar = false
	reiniciar_escaneo()
	_set_visor(false)
