# Nodo: Node3D (Nodo raíz "Mundo")
extends Node3D

# Sin anotación de tipo: estos nodos exponen métodos y propiedades propias
# que GDScript no puede resolver estáticamente sobre CharacterBody3D/Node3D, etc.
@onready var jugador = get_node_or_null("Jugador")
@onready var enemigo = get_node_or_null("EnemigoCorrupto")
@onready var visor = get_node_or_null("CamaraVisor")
@onready var portal_salida = get_node_or_null("Sala_0/Salida")
@onready var gestor = get_node_or_null("GestorEstado")
@onready var gestor_sala = get_node_or_null("GestorSalaYObjetos")
@onready var caja_musical = get_node_or_null("CajaMusical")
@onready var audio = get_node_or_null("AudioDinamico")
@onready var linterna = get_node_or_null("Jugador/Cabeza/Camera3D/Linterna")
@onready var modelo_linterna = get_node_or_null("Jugador/Cabeza/Camera3D/ModeloLinterna")
@onready var selector = get_node_or_null("SelectorObjetos")
@onready var pantalla_game_over = get_node_or_null("HUD/PantallaGameOver")
@onready var lbl_objeto = get_node_or_null("HUD/LblObjeto")
@onready var lbl_salud = get_node_or_null("HUD/LblSalud")
@onready var lbl_ruido = get_node_or_null("HUD/LblRuido")
@onready var lbl_tiempo = get_node_or_null("HUD/LblTiempo")
@onready var camara_3d = get_node_or_null("Jugador/Cabeza/Camera3D")
# Referencias fijas del sonar: antes se buscaban por ruta en cada frame.
@onready var punto_enemigo = get_node_or_null("CamaraVisor/Overlay/Sonar/PuntoEnemigo")
@onready var marca_salida = get_node_or_null("CamaraVisor/Overlay/Sonar/MarcaSalida")
var _mallas_enemigo: Array[MeshInstance3D] = []

const POSICION_EXTERIOR: Vector3 = Vector3(0, 1, 17)

# Al cruzar el portal se vuelve aquí; desde el menú se puede jugar otra sala.
@export var escena_menu_inicio: String = "res://escenas/MenuInicio.tscn"

var juego_bloqueado_por_borrado: bool = false
var _escondite_actual: Node = null
var _luz_escondite: OmniLight3D = null
var _opciones_entrada: Array = []
var _eleccion_pendiente: bool = false
var _puerta_abierta: bool = false
var _puerta_bloqueada: bool = false
var _ya_entro: bool = false
var _tween_puerta: Tween = null
# Selección de objeto en mesa (estilo Phasmophobia).
var _objeto_elegido_mesa: bool = false
var _mesa_items: Array = []

# Episodios / puntos de control
var _checkpoint_pos: Vector3 = POSICION_EXTERIOR
var _salas_sobrevividas: int = 0
var _sala_completada: bool = false
var _cargando_caja: bool = false
var _barra_caja: ProgressBar = null
var _barra_linterna: ProgressBar = null
var _lbl_linterna: Label = null
var _fondo_linterna: ColorRect = null
var _icono_linterna: TextureRect = null
# HUD objeto equipado (esquina inferior izquierda)
var _fondo_objeto: ColorRect = null
var _icono_objeto: TextureRect = null
var _barra_objeto: ProgressBar = null
var _lbl_tecla_objeto: Label = null
var _icono_obj_caja: Texture2D = null
var _icono_obj_linterna: Texture2D = null
var _icono_obj_reloj: Texture2D = null
var _modelo_reloj: Node3D = null
var _croquis_panel: Control = null
var _croquis_visible: bool = false
var _croquis_mostrar_salida_casilleros: bool = false
var _pantalla_reloj: MeshInstance3D = null
var _mat_pantalla_reloj: StandardMaterial3D = null
var _reloj_energia: float = 15.0
var _reloj_energia_max: float = 15.0
var _reloj_recarga: float = 4.0
var _reloj_usando: bool = false
var _reloj_agotado: bool = false
var _reloj_anim_t: float = 0.0
var _reloj_pos_alta: Vector3 = Vector3.ZERO
var _reloj_pos_baja: Vector3 = Vector3.ZERO
var _reloj_rot_alta: Vector3 = Vector3.ZERO
var _reloj_rot_baja: Vector3 = Vector3.ZERO
var _tiempo_restante_sala: float = 0.0
var _croquis_mapa: Control = null
var _croquis_lbl_titulo: Label = null
var _croquis_lbl_tiempo: Label = null
var _croquis_lbl_modulos: Label = null
var _croquis_pool: Array[ColorRect] = []
var _croquis_marca_jugador: ColorRect = null
var _croquis_bordes: Array[ColorRect] = []
var _animando_muerte: bool = false
# Cruceta central
var _cruceta: Control = null
# Animacion linterna
var _linterna_pos_base: Vector3 = Vector3.ZERO
var _linterna_rot_base: Vector3 = Vector3.ZERO
var _linterna_lista_base: bool = false
var _modelo_caja_mano: Node3D = null
var _caja_mano_pos_base: Vector3 = Vector3.ZERO
var _caja_mano_rot_base: Vector3 = Vector3.ZERO
var _caja_mano_lista_base: bool = false
var _manivela_mano: Node3D = null
var _tapa_mano: Node3D = null
var _lbl_pendientes: Label = null
var _fondo_pendientes: ColorRect = null
var _lbl_ayuda_terminal: Label = null
var _barra_terminal_hud: ProgressBar = null
var _fondo_ayuda_terminal: ColorRect = null
# Solo se actualiza el HUD y se avisa a la criatura cuando cambia el nivel.
var _nivel_ruido_actual: int = -1
var _nivel_ruido_escaneo: int = -1
var _texto_ruido_actual: String = ""
var _texto_objeto_actual: String = ""
var _texto_tiempo_actual: String = ""
var _enemigo_en_visor: bool = false
var _terminales_activos: Array = []
var _tiempo_texto_objeto: float = 0.0
var mat_enemigo_oscuro: StandardMaterial3D = null
var mat_enemigo_claro: StandardMaterial3D = null
var mat_enemigo_revelado: StandardMaterial3D = null
var _criatura_revelada: bool = false
var _material_revelado_aplicado: bool = false
var _panel_entidad: Control = null
var _entidad_icono: TextureRect = null
var _entidad_nombre: Label = null
var _entidad_desc: Label = null
var _entidad_estado: Label = null

# Pistas escaneables con el visor (señales residuales).
var _pistas: Array = []
var _pista_actual: Node = null
var _pistas_completadas: int = 0
# Puzzle secundario: los señuelos ahora se reparan, pero no abren el portal.
var _senuelos_completados: int = 0
var _total_senuelos: int = 3
var _lbl_pista: Label = null
var _barra_pista: ProgressBar = null
var _fondo_pista: ColorRect = null
var _mensaje_pista: String = ""
var _tiempo_mensaje_pista: float = 0.0

# Efecto de sangre al recibir golpe.
var _vigneta_sangre: ColorRect = null
var _particulas_sangre: CPUParticles2D = null
var _tiempo_sangre: float = 0.0

# Instrucciones lobby (una sola vez)
var _nota_lobby_leida: bool = false
var _nota_lobby_node: Node3D = null
var _nota_lobby_label: Label3D = null
var _nota_leyendo_progreso: float = 0.0
var _barra_leer_nota: ProgressBar = null
var _lbl_leer_nota: Label = null
var _nota_quemandose: bool = false
var _nota_papel_mesh: MeshInstance3D = null
var _osciloscopio: Line2D = null
var _tiempo_osciloscopio: float = 0.0
var _lbl_escapa: Label = null
var _tiempo_msg_escapa: float = 0.0

# Objetivo alternativo / eventos / pistas (mejoras)
var _evento_ronda: String = ""
var _requiere_fusible: bool = false
var _fusible_recogido: bool = false
var _nodo_fusible: Node3D = null
var _lbl_pista_criatura: Label3D = null
var _tension_audio_t: float = 0.0
var _tiempo_luces_alerta: float = 0.0

# HUD personaje (animación simple)
var _hud_persona: Control = null
var _hud_p_head: ColorRect = null
var _hud_p_body: ColorRect = null
var _hud_p_arm_l: ColorRect = null
var _hud_p_arm_r: ColorRect = null
var _hud_p_leg_l: ColorRect = null
var _hud_p_leg_r: ColorRect = null
var _hud_p_t: float = 0.0

func _ready():
	Engine.physics_ticks_per_second = 60
	# FPS límite se aplica desde GestorGraficos (autoload)
	if typeof(GestorGraficos) != TYPE_NIL and GestorGraficos.has_method("obtener_limite_fps"):
		Engine.max_fps = int(GestorGraficos.obtener_limite_fps())
	call_deferred("_crear_nota_instrucciones")
	call_deferred("_crear_osciloscopio")
	call_deferred("_cargar_partida_si_corresponde")
	call_deferred("_configurar_reflejos_sala")
	call_deferred("_normalizar_layout_hud")
	call_deferred("_iniciar_fade_lobby")
	call_deferred("_crear_texto_toma_objeto")
	call_deferred("_crear_modelo_reloj")
	call_deferred("_crear_croquis_reloj")
	call_deferred("_preparar_panel_entidad")
	# Los grupos se asignan aquí (no se serializan de forma fiable desde el editor).
	if jugador and not jugador.is_in_group("jugador"):
		jugador.add_to_group("jugador")
	if enemigo and not enemigo.is_in_group("criaturas"):
		enemigo.add_to_group("criaturas")
	# Cada sala tiene sus propios terminales, controles y muebles. Los grupos se
	# asignan a todos; las funciones solo usan los de la sala activa.
	for nodo in get_children():
		if nodo.name.begins_with("Sala_"):
			_asignar_grupos_en(nodo)

	_conectar(enemigo.get_node_or_null("SensorDeteccion"), "deteccion_visual_cambiada", gestor, "reportar_linea_de_vision")
	_conectar(enemigo, "golpe_a_jugador", self, "_al_recibir_golpe")
	_conectar(enemigo, "ruido_entidad_emitido", audio, "reproducir_ruido_entidad")
	_conectar(enemigo, "sacar_jugador_de_escondite", self, "_al_sacar_jugador_de_escondite")
	_conectar(gestor, "jugador_muerto", self, "_al_activar_game_over_por_muerte")
	_conectar(gestor, "enemigo_avistado", audio, "establecer_persecucion")
	_conectar(gestor, "estado_salud_cambiado", self, "_al_cambiar_salud")

	_conectar(caja_musical, "ruido_caja_emitido", self, "_al_emitir_ruido_caja")

	_conectar(gestor_sala, "animacion_borrado_iniciada", self, "_al_iniciar_borrado_sala")
	_conectar(gestor_sala, "game_over_activado", self, "_al_activar_game_over")
	_conectar(gestor_sala, "sala_iniciada", self, "_al_iniciar_sala")
	_conectar(gestor_sala, "tiempo_sala_actualizado", self, "_al_actualizar_tiempo")
	_conectar(gestor_sala, "salida_revelada_en_camara", visor, "establecer_salida_revelada")
	_conectar(gestor_sala, "tarea_puzzle_actualizada", self, "_al_actualizar_tareas")
	_conectar(gestor_sala, "croquis_revelado", self, "_al_croquis_revelado")
	_conectar(portal_salida, "portal_activado", self, "_al_activar_portal")
	_conectar(portal_salida, "portal_cruzado", self, "_al_cruzar_portal")

	# Todos los terminales del episodio cuentan una tarea del puzzle.
	for terminal in get_tree().get_nodes_in_group("terminal_datos"):
		_conectar(terminal, "datos_reparados", self, "_al_reparar_terminal")

	_conectar(visor, "entidad_revelada_cambiada", self, "_al_cambiar_revelado")
	_conectar(visor, "escaneo_actualizado", self, "_al_actualizar_escaneo")
	_conectar(visor, "sonar_actualizado", self, "_al_actualizar_sonar")
	_conectar(visor, "salida_sonar_actualizada", self, "_al_actualizar_salida_sonar")
	_conectar(selector, "objeto_elegido", self, "_al_elegir_objeto_entrada")
	_conectar(pantalla_game_over, "reintentar_sala_solicitado", self, "boton_reintentar_sala_presionado")
	_conectar(linterna, "cooldown_linterna_cambiado", self, "_al_cambiar_cooldown_linterna")

	_preparar_barra_caja()
	_preparar_hud_objeto()
	_preparar_cruceta()
	_preparar_hud_pista()
	_preparar_pistas()
	_preparar_hud_personaje()
	_actualizar_hud_objetivos()
	_preparar_efecto_sangre()
	_preparar_malla_enemigo()
	_actualizar_visibilidad_hud()

func _preparar_barra_caja() -> void:
	var hud = get_node_or_null("HUD")
	if hud == null:
		return
	# Fondo casi invisible: solo ayuda a leer las líneas del HUD mínimo.
	var fondo := ColorRect.new()
	fondo.name = "FondoHUD"
	fondo.color = Color(0.02, 0.03, 0.03, 0.32)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fondo.anchor_left = 0.0
	fondo.anchor_top = 0.0
	fondo.anchor_right = 0.0
	fondo.anchor_bottom = 0.0
	fondo.offset_left = 8.0
	fondo.offset_top = 8.0
	fondo.offset_right = 320.0
	fondo.offset_bottom = 150.0
	hud.add_child(fondo)
	hud.move_child(fondo, 0)

	_barra_caja = ProgressBar.new()
	_barra_caja.name = "BarraCaja"
	_barra_caja.min_value = 0.0
	_barra_caja.max_value = 100.0
	_barra_caja.value = 0.0
	_barra_caja.visible = false
	_barra_caja.anchor_left = 0.5
	_barra_caja.anchor_top = 1.0
	_barra_caja.anchor_right = 0.5
	_barra_caja.anchor_bottom = 1.0
	_barra_caja.offset_left = -120.0
	_barra_caja.offset_top = -120.0
	_barra_caja.offset_right = 120.0
	_barra_caja.offset_bottom = -100.0
	hud.add_child(_barra_caja)

	# Objetivos del puzzle: arriba a la izquierda. Incluye terminales, señuelos
	# y pistas escaneables para que se vea todo lo que falta por completar.
	_fondo_pendientes = ColorRect.new()
	_fondo_pendientes.name = "FondoPendientes"
	_fondo_pendientes.color = Color(0.02, 0.03, 0.03, 0.32)
	_fondo_pendientes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anclar_arriba_izquierda(_fondo_pendientes, 12.0, 12.0, 270.0, 112.0)
	_fondo_pendientes.visible = false
	hud.add_child(_fondo_pendientes)

	_lbl_pendientes = Label.new()
	_lbl_pendientes.name = "LblPendientes"
	_lbl_pendientes.add_theme_font_size_override("font_size", 13)
	_lbl_pendientes.add_theme_constant_override("line_spacing", 2)
	_lbl_pendientes.add_theme_color_override("font_color", Color(0.4, 0.9, 1.0, 1))
	_lbl_pendientes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anclar_arriba_izquierda(_lbl_pendientes, 20.0, 18.0, 262.0, 108.0)
	_lbl_pendientes.visible = false
	hud.add_child(_lbl_pendientes)
	_al_actualizar_tareas(gestor_sala.tareas_completadas if gestor_sala else 0, gestor_sala.total_tareas_puzzle if gestor_sala else 3)

	# Ayuda y progreso del terminal: centro inferior de la pantalla.
	_fondo_ayuda_terminal = ColorRect.new()
	_fondo_ayuda_terminal.name = "FondoAyudaTerminal"
	_fondo_ayuda_terminal.color = Color(0.02, 0.03, 0.03, 0.42)
	_fondo_ayuda_terminal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anclar_abajo_centro(_fondo_ayuda_terminal, 360.0, 68.0, 18.0)
	_fondo_ayuda_terminal.visible = false
	hud.add_child(_fondo_ayuda_terminal)

	_lbl_ayuda_terminal = Label.new()
	_lbl_ayuda_terminal.name = "LblAyudaTerminal"
	_lbl_ayuda_terminal.add_theme_font_size_override("font_size", 15)
	_lbl_ayuda_terminal.add_theme_color_override("font_color", Color(0.4, 0.9, 1.0, 1))
	_lbl_ayuda_terminal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_ayuda_terminal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anclar_abajo_centro(_lbl_ayuda_terminal, 348.0, 24.0, 52.0)
	_lbl_ayuda_terminal.visible = false
	hud.add_child(_lbl_ayuda_terminal)

	_barra_terminal_hud = ProgressBar.new()
	_barra_terminal_hud.name = "BarraTerminalHUD"
	_barra_terminal_hud.min_value = 0.0
	_barra_terminal_hud.max_value = 100.0
	_barra_terminal_hud.value = 0.0
	_barra_terminal_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anclar_abajo_centro(_barra_terminal_hud, 300.0, 12.0, 28.0)
	_barra_terminal_hud.visible = false
	hud.add_child(_barra_terminal_hud)

	# Recarga de la linterna: abajo a la derecha, en vertical y con icono.
	_fondo_linterna = ColorRect.new()
	_fondo_linterna.name = "FondoLinterna"
	_fondo_linterna.color = Color(0.02, 0.03, 0.03, 0.42)
	_fondo_linterna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anclar_abajo_derecha(_fondo_linterna, -150.0, -150.0, -8.0, -8.0)
	_fondo_linterna.visible = false
	hud.add_child(_fondo_linterna)

	_lbl_linterna = Label.new()
	_lbl_linterna.name = "LblLinterna"
	_lbl_linterna.add_theme_font_size_override("font_size", 10)
	_lbl_linterna.add_theme_color_override("font_color", Color(0.55, 0.9, 1.0, 1))
	_lbl_linterna.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl_linterna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anclar_abajo_derecha(_lbl_linterna, -150.0, -26.0, -76.0, -10.0)
	_lbl_linterna.visible = false
	hud.add_child(_lbl_linterna)

	_barra_linterna = ProgressBar.new()
	_barra_linterna.name = "BarraLinterna"
	_barra_linterna.min_value = 0.0
	_barra_linterna.max_value = 100.0
	_barra_linterna.value = 0.0
	_barra_linterna.fill_mode = ProgressBar.FILL_BOTTOM_TO_TOP
	_anclar_abajo_derecha(_barra_linterna, -86.0, -136.0, -72.0, -32.0)
	_barra_linterna.visible = false
	hud.add_child(_barra_linterna)

	_icono_linterna = TextureRect.new()
	_icono_linterna.name = "IconoLinterna"
	_icono_linterna.texture = _crear_icono_linterna()
	_icono_linterna.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icono_linterna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anclar_abajo_derecha(_icono_linterna, -68.0, -72.0, -20.0, -24.0)
	_icono_linterna.visible = false
	hud.add_child(_icono_linterna)

func _anclar_abajo_derecha(control: Control, left: float, top: float, right: float, bottom: float) -> void:
	control.anchor_left = 1.0
	control.anchor_top = 1.0
	control.anchor_right = 1.0
	control.anchor_bottom = 1.0
	control.offset_left = left
	control.offset_top = top
	control.offset_right = right
	control.offset_bottom = bottom

func _anclar_abajo_izquierda(control: Control, left: float, top: float, right: float, bottom: float) -> void:
	control.anchor_left = 0.0
	control.anchor_top = 1.0
	control.anchor_right = 0.0
	control.anchor_bottom = 1.0
	control.offset_left = left
	control.offset_top = top
	control.offset_right = right
	control.offset_bottom = bottom

func _anclar_arriba_izquierda(control: Control, left: float, top: float, right: float, bottom: float) -> void:
	control.anchor_left = 0.0
	control.anchor_top = 0.0
	control.anchor_right = 0.0
	control.anchor_bottom = 0.0
	control.offset_left = left
	control.offset_top = top
	control.offset_right = right
	control.offset_bottom = bottom

func _anclar_abajo_centro(control: Control, ancho: float, alto: float, margen: float) -> void:
	control.anchor_left = 0.5
	control.anchor_top = 1.0
	control.anchor_right = 0.5
	control.anchor_bottom = 1.0
	control.offset_left = -ancho * 0.5
	control.offset_top = -(margen + alto)
	control.offset_right = ancho * 0.5
	control.offset_bottom = -margen


func _preparar_hud_objeto() -> void:
	var hud = get_node_or_null("HUD")
	if hud == null:
		return
	_icono_obj_caja = _crear_icono_objeto_caja()
	_icono_obj_linterna = _crear_icono_objeto_linterna()
	_icono_obj_reloj = _crear_icono_objeto_reloj()

	# HUD del objeto: cuadro chico abajo-izquierda, icono grande y barra al lado.
	_fondo_objeto = ColorRect.new()
	_fondo_objeto.name = "FondoObjeto"
	_fondo_objeto.color = Color(0.02, 0.03, 0.03, 0.18)
	_fondo_objeto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anclar_abajo_izquierda(_fondo_objeto, 14.0, -96.0, 178.0, -14.0)
	hud.add_child(_fondo_objeto)

	_icono_objeto = TextureRect.new()
	_icono_objeto.name = "IconoObjeto"
	_icono_objeto.texture = _icono_obj_caja
	_icono_objeto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icono_objeto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anclar_abajo_izquierda(_icono_objeto, 20.0, -90.0, 96.0, -14.0)
	hud.add_child(_icono_objeto)

	_lbl_tecla_objeto = Label.new()
	_lbl_tecla_objeto.name = "LblTeclaObjeto"
	_lbl_tecla_objeto.text = "RMB"
	_lbl_tecla_objeto.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_lbl_tecla_objeto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_tecla_objeto.add_theme_font_size_override("font_size", 12)
	_lbl_tecla_objeto.add_theme_color_override("font_color", Color(0.95, 0.95, 0.95, 1))
	_lbl_tecla_objeto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anclar_abajo_izquierda(_lbl_tecla_objeto, 104.0, -88.0, 170.0, -64.0)
	hud.add_child(_lbl_tecla_objeto)

	_barra_objeto = ProgressBar.new()
	_barra_objeto.name = "BarraObjeto"
	_barra_objeto.min_value = 0.0
	_barra_objeto.max_value = 100.0
	_barra_objeto.value = 0.0
	_barra_objeto.show_percentage = false
	_barra_objeto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anclar_abajo_izquierda(_barra_objeto, 104.0, -60.0, 170.0, -46.0)
	hud.add_child(_barra_objeto)

	# La etiqueta de texto del objeto queda como pista contextual pequeña.
	if lbl_objeto:
		lbl_objeto.anchor_left = 0.0
		lbl_objeto.anchor_top = 1.0
		lbl_objeto.anchor_right = 0.0
		lbl_objeto.anchor_bottom = 1.0
		lbl_objeto.offset_left = 14.0
		lbl_objeto.offset_top = -128.0
		lbl_objeto.offset_right = 340.0
		lbl_objeto.offset_bottom = -102.0
		lbl_objeto.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		lbl_objeto.add_theme_font_size_override("font_size", 12)

func _crear_icono_objeto_caja() -> Texture2D:
	var img := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	# Caja
	for x in range(10, 38):
		for y in range(18, 40):
			var borde := (x == 10 or x == 37 or y == 18 or y == 39)
			img.set_pixel(x, y, Color(0.85, 0.86, 0.88, 1.0) if borde else Color(0.55, 0.56, 0.58, 0.25))
	# Manivela
	for x in range(22, 26):
		for y in range(10, 18):
			img.set_pixel(x, y, Color(0.9, 0.9, 0.92, 1.0))
	for x in range(26, 34):
		for y in range(10, 13):
			img.set_pixel(x, y, Color(0.9, 0.9, 0.92, 1.0))
	return ImageTexture.create_from_image(img)

func _crear_icono_objeto_linterna() -> Texture2D:
	var img := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	# Cuerpo
	for x in range(10, 34):
		for y in range(20, 30):
			img.set_pixel(x, y, Color(0.78, 0.8, 0.84, 1.0))
	# Cabeza
	for x in range(30, 40):
		for y in range(17, 33):
			var borde := (x == 30 or x == 39 or y == 17 or y == 32)
			img.set_pixel(x, y, Color(0.9, 0.9, 0.92, 1.0) if borde else Color(0.45, 0.46, 0.5, 0.35))
	# Haz
	for x in range(40, 46):
		var y0 := 20 + (x - 40)
		var y1 := 28 - (x - 40)
		for y in range(y0, y1 + 1):
			img.set_pixel(x, y, Color(1.0, 0.95, 0.7, 0.9))
	return ImageTexture.create_from_image(img)

func _crear_modelo_reloj() -> void:
	if _modelo_reloj != null and is_instance_valid(_modelo_reloj):
		return
	var cam := get_node_or_null("Jugador/Cabeza/Camera3D")
	if cam == null:
		return
	# Smartwatch digital cuadrado, se sostiene derecho frente a la cara.
	_modelo_reloj = Node3D.new()
	_modelo_reloj.name = "ModeloReloj"
	_modelo_reloj.scale = Vector3(1.7, 1.7, 1.7)
	_reloj_pos_alta = Vector3(0.0, -0.10, -0.40)
	_reloj_pos_baja = _reloj_pos_alta + Vector3(0.10, -0.34, 0.06)
	_reloj_rot_alta = Vector3(deg_to_rad(-90.0), 0.0, 0.0)
	_reloj_rot_baja = Vector3(deg_to_rad(-55.0), deg_to_rad(-18.0), deg_to_rad(10.0))
	_modelo_reloj.position = _reloj_pos_baja
	_modelo_reloj.rotation = _reloj_rot_baja
	_modelo_reloj.visible = false
	cam.add_child(_modelo_reloj)

	# Materiales.
	var mat_carcasa := StandardMaterial3D.new()
	mat_carcasa.albedo_color = Color(0.16, 0.17, 0.19, 1.0)
	mat_carcasa.metallic = 0.85
	mat_carcasa.roughness = 0.32
	var mat_bisel := StandardMaterial3D.new()
	mat_bisel.albedo_color = Color(0.05, 0.05, 0.06, 1.0)
	mat_bisel.metallic = 0.7
	mat_bisel.roughness = 0.2
	var mat_correa := StandardMaterial3D.new()
	mat_correa.albedo_color = Color(0.07, 0.07, 0.08, 1.0)
	mat_correa.roughness = 0.9
	var mat_metal := StandardMaterial3D.new()
	mat_metal.albedo_color = Color(0.55, 0.56, 0.6, 1.0)
	mat_metal.metallic = 0.9
	mat_metal.roughness = 0.25

	# Carcasa principal.
	var cuerpo := MeshInstance3D.new()
	cuerpo.name = "Carcasa"
	var box := BoxMesh.new()
	box.size = Vector3(0.18, 0.05, 0.18)
	cuerpo.mesh = box
	cuerpo.material_override = mat_carcasa
	_modelo_reloj.add_child(cuerpo)

	# Bisel frontal (marco alrededor de la pantalla).
	for lado in [-1.0, 1.0]:
		var b1 := MeshInstance3D.new()
		var bm1 := BoxMesh.new(); bm1.size = Vector3(0.19, 0.012, 0.012)
		b1.mesh = bm1
		b1.position = Vector3(0, 0.028, 0.089 * lado)
		b1.material_override = mat_bisel
		_modelo_reloj.add_child(b1)
		var b2 := MeshInstance3D.new()
		var bm2 := BoxMesh.new(); bm2.size = Vector3(0.012, 0.012, 0.166)
		b2.mesh = bm2
		b2.position = Vector3(0.089 * lado, 0.028, 0)
		b2.material_override = mat_bisel
		_modelo_reloj.add_child(b2)

	# Pantalla digital.
	var pantalla := MeshInstance3D.new()
	pantalla.name = "PantallaReloj"
	var pbox := BoxMesh.new(); pbox.size = Vector3(0.14, 0.01, 0.14)
	pantalla.mesh = pbox
	pantalla.position = Vector3(0, 0.03, 0)
	_mat_pantalla_reloj = StandardMaterial3D.new()
	_mat_pantalla_reloj.albedo_color = Color(0.01, 0.02, 0.02, 1.0)
	_mat_pantalla_reloj.emission_enabled = true
	_mat_pantalla_reloj.emission = Color(0.2, 0.9, 0.75, 1.0)
	_mat_pantalla_reloj.emission_energy_multiplier = 0.0
	pantalla.material_override = _mat_pantalla_reloj
	_modelo_reloj.add_child(pantalla)
	_pantalla_reloj = pantalla

	# Cristal encima.
	var cristal := MeshInstance3D.new()
	var gm := BoxMesh.new(); gm.size = Vector3(0.15, 0.004, 0.15)
	cristal.mesh = gm
	cristal.position = Vector3(0, 0.038, 0)
	var mat_glass := StandardMaterial3D.new()
	mat_glass.albedo_color = Color(0.7, 0.85, 0.85, 0.1)
	mat_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_glass.metallic = 0.6
	mat_glass.roughness = 0.05
	cristal.material_override = mat_glass
	_modelo_reloj.add_child(cristal)

	# Botones laterales (corona y botón).
	var corona := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = 0.016; cm.bottom_radius = 0.016; cm.height = 0.03
	corona.mesh = cm
	corona.position = Vector3(0.1, 0, -0.04)
	corona.rotation_degrees = Vector3(0, 0, 90)
	corona.material_override = mat_metal
	_modelo_reloj.add_child(corona)
	var boton := MeshInstance3D.new()
	var btm := CylinderMesh.new(); btm.top_radius = 0.011; btm.bottom_radius = 0.011; btm.height = 0.02
	boton.mesh = btm
	boton.position = Vector3(0.1, 0, 0.05)
	boton.rotation_degrees = Vector3(0, 0, 90)
	boton.material_override = mat_metal
	_modelo_reloj.add_child(boton)

	# Correa arriba/abajo con hebilla.
	for zz in [0.15, -0.15]:
		var correa := MeshInstance3D.new()
		var c1 := BoxMesh.new(); c1.size = Vector3(0.1, 0.02, 0.12)
		correa.mesh = c1
		correa.position = Vector3(0, -0.01, zz)
		correa.material_override = mat_correa
		_modelo_reloj.add_child(correa)
	var hebilla := MeshInstance3D.new()
	var hm := BoxMesh.new(); hm.size = Vector3(0.08, 0.015, 0.025)
	hebilla.mesh = hm
	hebilla.position = Vector3(0, -0.01, 0.225)
	hebilla.material_override = mat_metal
	_modelo_reloj.add_child(hebilla)

func _crear_croquis_reloj() -> void:
	if _croquis_panel != null and is_instance_valid(_croquis_panel):
		return
	var hud := get_node_or_null("HUD")
	if hud == null:
		return
	_croquis_panel = Control.new()
	_croquis_panel.name = "CroquisReloj"
	_croquis_panel.visible = false
	_croquis_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_croquis_panel)

	var fondo := ColorRect.new()
	fondo.name = "Fondo"
	fondo.color = Color(0.01, 0.06, 0.04, 0.93)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_croquis_panel.add_child(fondo)

	var borde := ColorRect.new()
	borde.name = "Borde"
	borde.color = Color(0.2, 0.9, 0.7, 0.18)
	borde.set_anchors_preset(Control.PRESET_FULL_RECT)
	borde.offset_left = 3; borde.offset_top = 3; borde.offset_right = -3; borde.offset_bottom = -3
	borde.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_croquis_panel.add_child(borde)

	_croquis_lbl_titulo = Label.new()
	_croquis_lbl_titulo.name = "Titulo"
	_croquis_lbl_titulo.text = "RELOJ"
	_croquis_lbl_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_croquis_lbl_titulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_croquis_lbl_titulo.add_theme_color_override("font_color", Color(0.35, 1.0, 0.8, 1))
	_croquis_panel.add_child(_croquis_lbl_titulo)

	_croquis_lbl_tiempo = Label.new()
	_croquis_lbl_tiempo.name = "Tiempo"
	_croquis_lbl_tiempo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_croquis_lbl_tiempo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_croquis_lbl_tiempo.add_theme_color_override("font_color", Color(0.55, 1.0, 0.85, 1))
	_croquis_panel.add_child(_croquis_lbl_tiempo)

	_croquis_lbl_modulos = Label.new()
	_croquis_lbl_modulos.name = "Modulos"
	_croquis_lbl_modulos.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_croquis_lbl_modulos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_croquis_lbl_modulos.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35, 1))
	_croquis_panel.add_child(_croquis_lbl_modulos)

	_croquis_mapa = Control.new()
	_croquis_mapa.name = "Mapa"
	_croquis_mapa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_croquis_panel.add_child(_croquis_mapa)

	var marco := ColorRect.new()
	marco.name = "MarcoMapa"
	marco.color = Color(0.1, 0.3, 0.22, 0.3)
	marco.set_anchors_preset(Control.PRESET_FULL_RECT)
	marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_croquis_mapa.add_child(marco)

	# Pool fijo de marcas: se mueven/reutilizan, nunca se crean por frame.
	for i in range(40):
		var pm := ColorRect.new()
		pm.name = "MarcaI%d" % i
		pm.visible = false
		pm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_croquis_mapa.add_child(pm)
		_croquis_pool.append(pm)
	_croquis_marca_jugador = ColorRect.new()
	_croquis_marca_jugador.name = "MarcaJugador"
	_croquis_marca_jugador.color = Color(0.85, 0.97, 1.0, 1.0)
	_croquis_marca_jugador.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_croquis_mapa.add_child(_croquis_marca_jugador)
	for i in range(4):
		var lb := ColorRect.new()
		lb.name = "Borde%d" % i
		lb.color = Color(0.25, 0.75, 0.55, 0.45)
		lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_croquis_mapa.add_child(lb)
		_croquis_bordes.append(lb)

func _al_croquis_revelado(mostrar: bool, incluir_casilleros_y_salida: bool, _revelar_puzzle: bool) -> void:
	_croquis_mostrar_salida_casilleros = incluir_casilleros_y_salida
	if not mostrar:
		_croquis_visible = false
	_actualizar_croquis_reloj()

func _actualizar_reloj(delta: float, tipo: int, con_camara: bool) -> void:
	if _modelo_reloj == null or not is_instance_valid(_modelo_reloj):
		_crear_modelo_reloj()
		if _modelo_reloj == null:
			return
	var visible_obj: bool = tipo == 2 and _ya_entro and not con_camara and jugador != null and not bool(jugador.oculto)
	_modelo_reloj.visible = visible_obj
	if not visible_obj:
		_reloj_usando = false
		_croquis_visible = false
		_reloj_energia = minf(_reloj_energia_max, _reloj_energia + delta * _reloj_recarga)
		_actualizar_croquis_reloj()
		return

	# Mantener presionado para usarlo (no alternar).
	var quiere: bool = Input.is_action_pressed("accion_principal")
	if not quiere:
		_reloj_agotado = false
	_reloj_usando = quiere and _reloj_energia > 0.0 and not _reloj_agotado
	if _reloj_usando:
		_reloj_anim_t += delta
		_reloj_energia = maxf(0.0, _reloj_energia - delta)
		if _reloj_energia <= 0.0:
			_reloj_agotado = true
			_reloj_usando = false
	else:
		_reloj_anim_t = 0.0
		_reloj_energia = minf(_reloj_energia_max, _reloj_energia + delta * _reloj_recarga)

	# Animación de subir/bajar frente a la cara.
	var pos_obj: Vector3 = _reloj_pos_alta if _reloj_usando else _reloj_pos_baja
	var rot_obj: Vector3 = _reloj_rot_alta if _reloj_usando else _reloj_rot_baja
	var vel: float = clampf(11.0 * delta, 0.0, 1.0)
	_modelo_reloj.position = _modelo_reloj.position.lerp(pos_obj, vel)
	_modelo_reloj.rotation = _modelo_reloj.rotation.lerp(rot_obj, vel)

	# Pantalla: negra al subir, parpadeo al encender, luego contenido.
	var encendida: bool = _reloj_usando and _reloj_anim_t > 0.55
	if _mat_pantalla_reloj:
		if encendida:
			var flick: float = 0.75 + 0.25 * sin(_reloj_anim_t * 70.0) + randf() * 0.35
			_mat_pantalla_reloj.albedo_color = Color(0.15, 0.85, 0.65, 1.0)
			_mat_pantalla_reloj.emission_energy_multiplier = flick * 2.2
		elif _reloj_usando and _reloj_anim_t > 0.35:
			_mat_pantalla_reloj.albedo_color = Color(0.05, 0.3, 0.22, 1.0)
			_mat_pantalla_reloj.emission_energy_multiplier = randf() * 1.5
		else:
			_mat_pantalla_reloj.albedo_color = Color(0.01, 0.02, 0.02, 1.0)
			_mat_pantalla_reloj.emission_energy_multiplier = 0.0
	_croquis_visible = encendida
	_actualizar_croquis_reloj()
	# La barra del HUD debe seguir la energía en tiempo real.
	_actualizar_hud_objeto()

func _actualizar_croquis_reloj() -> void:
	if _croquis_panel == null or not is_instance_valid(_croquis_panel):
		return
	var mostrar: bool = _croquis_visible and _ya_entro and _modelo_reloj != null and _modelo_reloj.visible
	_croquis_panel.visible = mostrar
	if not mostrar:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null or _pantalla_reloj == null or not is_instance_valid(_pantalla_reloj):
		return
	# Rect exacto de la pantalla 3D del reloj proyectada a pantalla.
	var xf := _pantalla_reloj.global_transform
	var hx: float = 0.07
	var hz: float = 0.07
	var puntos: Array[Vector3] = [
		xf * Vector3(-hx, 0.005, -hz),
		xf * Vector3(hx, 0.005, -hz),
		xf * Vector3(-hx, 0.005, hz),
		xf * Vector3(hx, 0.005, hz)
	]
	var minv := Vector2(INF, INF)
	var maxv := Vector2(-INF, -INF)
	for p in puntos:
		var sp: Vector2 = cam.unproject_position(p)
		minv.x = minf(minv.x, sp.x); minv.y = minf(minv.y, sp.y)
		maxv.x = maxf(maxv.x, sp.x); maxv.y = maxf(maxv.y, sp.y)
	var inset: float = 2.0
	_croquis_panel.position = minv + Vector2(inset, inset)
	_croquis_panel.size = (maxv - minv) - Vector2(inset * 2.0, inset * 2.0)
	var w: float = _croquis_panel.size.x
	var h: float = _croquis_panel.size.y
	if w < 40.0 or h < 40.0:
		return
	# Layout interno escalado al tamaño de la pantalla del reloj.
	if _croquis_lbl_titulo:
		_croquis_lbl_titulo.position = Vector2(0, h * 0.01)
		_croquis_lbl_titulo.size = Vector2(w, h * 0.1)
		_croquis_lbl_titulo.add_theme_font_size_override("font_size", maxi(8, int(h * 0.07)))
		var hora_sistema := Time.get_time_dict_from_system()
		_croquis_lbl_titulo.text = "RELOJ %02d:%02d" % [int(hora_sistema.hour), int(hora_sistema.minute)]
	if _croquis_lbl_tiempo:
		_croquis_lbl_tiempo.position = Vector2(0, h * 0.1)
		_croquis_lbl_tiempo.size = Vector2(w, h * 0.15)
		_croquis_lbl_tiempo.add_theme_font_size_override("font_size", maxi(10, int(h * 0.115)))
		var total_t: int = maxi(0, ceili(_tiempo_restante_sala))
		@warning_ignore("integer_division")
		var txt_t: String = "%02d:%02d" % [total_t / 60, total_t % 60]
		_croquis_lbl_tiempo.text = txt_t
	if _croquis_lbl_modulos:
		_croquis_lbl_modulos.position = Vector2(0, h * 0.245)
		_croquis_lbl_modulos.size = Vector2(w, h * 0.09)
		_croquis_lbl_modulos.add_theme_font_size_override("font_size", maxi(8, int(h * 0.06)))
		var mod_txt := "MÓDULOS"
		if gestor_sala:
			mod_txt = "MÓDULOS %d/%d" % [int(gestor_sala.tareas_completadas), int(gestor_sala.total_tareas_puzzle)]
		_croquis_lbl_modulos.text = mod_txt
	if _croquis_mapa:
		_croquis_mapa.position = Vector2(w * 0.07, h * 0.35)
		_croquis_mapa.size = Vector2(w * 0.86, h * 0.5)
	var mapa := _croquis_mapa
	if mapa == null:
		return
	var mw: float = mapa.size.x
	var mh: float = mapa.size.y
	# Croquis completo ya revelado (GPS): todo lo fijo se muestra desde el inicio,
	# y el jugador es un punto en vivo (sin estelas ni trazos).
	var puntos_m: Array = []
	var sala = _sala_actual()
	for nodo in get_tree().get_nodes_in_group("escondites"):
		if nodo is Node3D:
			var tipo_esc := str(nodo.get_meta("tipo_escondite", ""))
			if tipo_esc == "casillero":
				puntos_m.append({"pos": nodo.global_position, "color": Color(0.3, 1.0, 0.5, 1.0), "size": 5.0})
			else:
				puntos_m.append({"pos": nodo.global_position, "color": Color(0.55, 0.8, 1.0, 1.0), "size": 4.0})
	for terminal in get_tree().get_nodes_in_group("terminal_datos"):
		if terminal is Node3D:
			var col_t := Color(1.0, 0.8, 0.25, 1.0)
			if terminal.get("completado") == true:
				col_t = Color(0.55, 0.55, 0.55, 1.0)
			puntos_m.append({"pos": (terminal as Node3D).global_position, "color": col_t, "size": 5.0})
	if sala:
		var salida = sala.get_node_or_null("Salida")
		if salida is Node3D:
			puntos_m.append({"pos": salida.global_position, "color": Color(1.0, 0.35, 0.25, 1.0), "size": 7.0})
		var puerta = sala.get_node_or_null("Puerta")
		if puerta is Node3D:
			puntos_m.append({"pos": puerta.global_position, "color": Color(0.25, 0.5, 0.9, 1.0), "size": 6.0})
	# Puntos fijos: reutiliza el pool (sin crear nodos).
	var idx := 0
	for p in puntos_m:
		if idx >= _croquis_pool.size():
			break
		var m: ColorRect = _croquis_pool[idx]
		m.visible = true
		m.color = p["color"]
		var wp: Vector3 = p["pos"]
		var s: float = p["size"]
		var px: float = remap(clampf(wp.x, -45.0, 45.0), -45.0, 45.0, 6.0, mw - 6.0)
		var py: float = remap(clampf(wp.z, -75.0, 12.0), 12.0, -75.0, 6.0, mh - 6.0)
		m.position = Vector2(px - s * 0.5, py - s * 0.5)
		m.size = Vector2(s, s)
		idx += 1
	for i in range(idx, _croquis_pool.size()):
		_croquis_pool[i].visible = false

	# Un único punto del jugador que se mueve en tiempo real (sin estela).
	if _croquis_marca_jugador and jugador:
		var wpj: Vector3 = jugador.global_position
		var pxj: float = remap(clampf(wpj.x, -45.0, 45.0), -45.0, 45.0, 6.0, mw - 6.0)
		var pyj: float = remap(clampf(wpj.z, -75.0, 12.0), 12.0, -75.0, 6.0, mh - 6.0)
		_croquis_marca_jugador.position = Vector2(pxj - 3.5, pyj - 3.5)
		_croquis_marca_jugador.size = Vector2(7, 7)
		_croquis_marca_jugador.visible = true

	# Marco del croquis: solo se redimensiona (nodos ya creados).
	if _croquis_bordes.size() == 4:
		_croquis_bordes[0].position = Vector2(4, 4); _croquis_bordes[0].size = Vector2(mw - 8, 1)
		_croquis_bordes[1].position = Vector2(4, mh - 5); _croquis_bordes[1].size = Vector2(mw - 8, 1)
		_croquis_bordes[2].position = Vector2(4, 4); _croquis_bordes[2].size = Vector2(1, mh - 8)
		_croquis_bordes[3].position = Vector2(mw - 5, 4); _croquis_bordes[3].size = Vector2(1, mh - 8)

func _crear_icono_objeto_reloj() -> Texture2D:
	var img := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var centro := Vector2(24, 24)
	for x in range(8, 41):
		for y in range(8, 41):
			var d := Vector2(x, y).distance_to(centro)
			if d <= 15.0 and d >= 13.0:
				img.set_pixel(x, y, Color(0.88, 0.9, 0.94, 1.0))
			elif d < 13.0:
				img.set_pixel(x, y, Color(0.35, 0.38, 0.42, 0.18))
	# Manecillas
	for y in range(14, 25):
		img.set_pixel(24, y, Color(0.92, 0.93, 0.95, 1.0))
	for x in range(24, 33):
		img.set_pixel(x, 24, Color(0.92, 0.93, 0.95, 1.0))
	return ImageTexture.create_from_image(img)
func _preparar_cruceta() -> void:
	var hud = get_node_or_null("HUD")
	if hud == null:
		return
	_cruceta = Control.new()
	_cruceta.name = "Cruceta"
	_cruceta.anchor_left = 0.5
	_cruceta.anchor_top = 0.5
	_cruceta.anchor_right = 0.5
	_cruceta.anchor_bottom = 0.5
	_cruceta.offset_left = -10.0
	_cruceta.offset_top = -10.0
	_cruceta.offset_right = 10.0
	_cruceta.offset_bottom = 10.0
	_cruceta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_cruceta)

	var h := ColorRect.new()
	h.color = Color(1, 1, 1, 0.75)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.position = Vector2(2, 9)
	h.size = Vector2(16, 2)
	_cruceta.add_child(h)
	var v := ColorRect.new()
	v.color = Color(1, 1, 1, 0.75)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.position = Vector2(9, 2)
	v.size = Vector2(2, 16)
	_cruceta.add_child(v)

func _actualizar_cruceta() -> void:
	if _cruceta == null:
		return
	var camara_activa: bool = visor != null and bool(visor.visor_activo)
	_cruceta.visible = _ya_entro and not camara_activa and not get_tree().paused and not (jugador != null and jugador.oculto) and not juego_bloqueado_por_borrado and not _eleccion_pendiente
	# En lobby antes de entrar también puede verse para apuntar a objetos.
	if not _ya_entro and not camara_activa and not juego_bloqueado_por_borrado and not _eleccion_pendiente:
		_cruceta.visible = true

func _agregar_mueble_lobby(padre: Node3D, pos: Vector3, tam: Vector3, color: Color) -> void:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	m.mesh = bm
	m.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.8
	m.material_override = mat
	padre.add_child(m)

func _crear_icono_linterna() -> ImageTexture:
	# Icono dibujado por código: sin archivos externos.
	var img := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for x in range(21, 30):
		for y in range(18, 42):
			img.set_pixel(x, y, Color(0.32, 0.35, 0.4, 1))
	for x in range(16, 34):
		for y in range(9, 21):
			img.set_pixel(x, y, Color(0.55, 0.58, 0.62, 1))
	for x in range(18, 32):
		for y in range(6, 14):
			img.set_pixel(x, y, Color(1.0, 0.85, 0.45, 1))
	return ImageTexture.create_from_image(img)

# ---------- Pistas escaneables (señales residuales) ----------
func _preparar_hud_pista() -> void:
	var hud = get_node_or_null("HUD")
	if hud == null:
		return

	_fondo_pista = ColorRect.new()
	_fondo_pista.name = "FondoPista"
	_fondo_pista.color = Color(0.02, 0.03, 0.03, 0.45)
	_fondo_pista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fondo_pista.anchor_left = 0.5
	_fondo_pista.anchor_top = 0.0
	_fondo_pista.anchor_right = 0.5
	_fondo_pista.anchor_bottom = 0.0
	_fondo_pista.offset_left = -235.0
	_fondo_pista.offset_top = 52.0
	_fondo_pista.offset_right = 235.0
	_fondo_pista.offset_bottom = 100.0
	_fondo_pista.visible = false
	hud.add_child(_fondo_pista)

	_lbl_pista = Label.new()
	_lbl_pista.name = "LblPista"
	_lbl_pista.add_theme_font_size_override("font_size", 14)
	_lbl_pista.add_theme_color_override("font_color", Color(0.5, 0.9, 1.0, 1))
	_lbl_pista.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_pista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lbl_pista.anchor_left = 0.5
	_lbl_pista.anchor_top = 0.0
	_lbl_pista.anchor_right = 0.5
	_lbl_pista.anchor_bottom = 0.0
	_lbl_pista.offset_left = -230.0
	_lbl_pista.offset_top = 58.0
	_lbl_pista.offset_right = 230.0
	_lbl_pista.offset_bottom = 78.0
	_lbl_pista.visible = false
	hud.add_child(_lbl_pista)

	_barra_pista = ProgressBar.new()
	_barra_pista.name = "BarraPista"
	_barra_pista.min_value = 0.0
	_barra_pista.max_value = 100.0
	_barra_pista.value = 0.0
	_barra_pista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barra_pista.anchor_left = 0.5
	_barra_pista.anchor_top = 0.0
	_barra_pista.anchor_right = 0.5
	_barra_pista.anchor_bottom = 0.0
	_barra_pista.offset_left = -150.0
	_barra_pista.offset_top = 82.0
	_barra_pista.offset_right = 150.0
	_barra_pista.offset_bottom = 90.0
	_barra_pista.visible = false
	hud.add_child(_barra_pista)

func _preparar_pistas() -> void:
	_pistas.clear()
	for pista in get_tree().get_nodes_in_group("pistas_escaneables"):
		if pista.has_signal("pista_completada"):
			_pistas.append(pista)
			_conectar(pista, "pista_completada", self, "_al_completar_pista")

func _procesar_pistas(delta: float) -> void:
	if _tiempo_mensaje_pista > 0.0:
		_tiempo_mensaje_pista = maxf(0.0, _tiempo_mensaje_pista - delta)
		if _tiempo_mensaje_pista <= 0.0:
			_mensaje_pista = ""
			_actualizar_hud_pista(0.0)

	if not _ya_entro or visor == null or not visor.visor_activo or not visor.puede_escanear:
		if _pista_actual != null and is_instance_valid(_pista_actual):
			_pista_actual.dejar_de_escanear()
		_pista_actual = null
		_actualizar_hud_pista(0.0)
		return
	if jugador == null or jugador.oculto or camara_3d == null:
		if _pista_actual != null and is_instance_valid(_pista_actual):
			_pista_actual.dejar_de_escanear()
		_pista_actual = null
		_actualizar_hud_pista(0.0)
		return

	# Se elige la pista más centrada en la vista y con línea de visión real.
	var mejor: Node = null
	var mejor_angulo: float = deg_to_rad(16.0)
	var origen: Vector3 = camara_3d.global_position
	var frente: Vector3 = -camara_3d.global_transform.basis.z
	var espacio := get_world_3d().direct_space_state
	for pista in _pistas:
		if not is_instance_valid(pista) or pista.completada:
			continue
		var hacia: Vector3 = pista.global_position - origen
		var distancia: float = hacia.length()
		if distancia <= 0.2 or distancia > float(pista.rango_escaneo):
			continue
		var angulo: float = frente.angle_to(hacia / distancia)
		if angulo > mejor_angulo:
			continue
		var consulta := PhysicsRayQueryParameters3D.create(origen, pista.global_position)
		consulta.collision_mask = 1
		var excluir: Array[RID] = [jugador.get_rid()]
		consulta.exclude = excluir
		var resultado: Dictionary = espacio.intersect_ray(consulta)
		if not resultado.is_empty():
			continue
		mejor = pista
		mejor_angulo = angulo

	if mejor == null:
		if _pista_actual != null and is_instance_valid(_pista_actual):
			_pista_actual.dejar_de_escanear()
		_pista_actual = null
		_actualizar_hud_pista(0.0)
		return

	if _pista_actual != null and _pista_actual != mejor and is_instance_valid(_pista_actual):
		_pista_actual.dejar_de_escanear()
	_pista_actual = mejor
	mejor.escanear(delta)
	_actualizar_hud_pista(mejor.progreso)

func _actualizar_hud_pista(progreso: float) -> void:
	if _lbl_pista == null or _barra_pista == null or _fondo_pista == null:
		return
	var escaneando: bool = _ya_entro and progreso > 0.0 and progreso < 100.0
	var hay_mensaje: bool = _tiempo_mensaje_pista > 0.0 and _mensaje_pista != ""
	var mostrar: bool = escaneando or hay_mensaje
	_fondo_pista.visible = mostrar
	_lbl_pista.visible = mostrar
	_barra_pista.visible = escaneando
	if not mostrar:
		return
	if hay_mensaje:
		_lbl_pista.text = _mensaje_pista
		_lbl_pista.add_theme_color_override("font_color", Color(0.45, 1.0, 0.55, 1))
	else:
		_lbl_pista.text = "PISTA · ESCANEANDO %d%%" % int(round(progreso))
		_lbl_pista.add_theme_color_override("font_color", Color(0.5, 0.9, 1.0, 1))
		_barra_pista.value = progreso

func _al_completar_pista(indice_senuelo: int, texto_pista: String) -> void:
	_pistas_completadas += 1
	_marcar_senuelo(indice_senuelo)
	_mensaje_pista = "%s · SEÑUELO LOCALIZADO" % texto_pista
	_tiempo_mensaje_pista = 5.0
	if _pistas.size() > 0 and _pistas_completadas >= _pistas.size():
		_mensaje_pista = "LOS 3 SEÑUELOS ESTÁN LOCALIZADOS"
		_tiempo_mensaje_pista = 7.0
	_actualizar_hud_objetivos()
	_actualizar_hud_pista(0.0)

# El señuelo localizado queda con una luz ámbar tenue: ahora es un objetivo
# secundario reparable, no un terminal muerto.
func _marcar_senuelo(indice: int) -> void:
	var senuelo = get_node_or_null("Sala_0/Senuelo_%d" % indice)
	if senuelo == null:
		return
	var malla = senuelo.get_node_or_null("Mesh") as MeshInstance3D
	if malla:
		# Guardamos el material original para restaurarlo al reiniciar la sala.
		if not senuelo.has_meta("mat_original_senuelo"):
			senuelo.set_meta("mat_original_senuelo", malla.material_override)
		var original = senuelo.get_meta("mat_original_senuelo")
		var mat: StandardMaterial3D
		if original is StandardMaterial3D:
			mat = original.duplicate()
		else:
			mat = StandardMaterial3D.new()
			mat.albedo_color = Color(0.16, 0.15, 0.12, 1)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.55, 0.15, 1)
		mat.emission_energy_multiplier = 0.9
		malla.material_override = mat
	if senuelo.get_node_or_null("LuzSenuelo") == null:
		var luz := OmniLight3D.new()
		luz.name = "LuzSenuelo"
		luz.light_color = Color(1.0, 0.55, 0.15, 1)
		luz.light_energy = 0.7
		luz.omni_range = 3.2
		luz.omni_attenuation = 1.7
		luz.shadow_enabled = false
		luz.position = Vector3(0, 1.7, 0)
		senuelo.add_child(luz)

func _limpiar_senuelos_marcados() -> void:
	for indice in range(1, 4):
		var senuelo = get_node_or_null("Sala_0/Senuelo_%d" % indice)
		if senuelo == null:
			continue
		var luz = senuelo.get_node_or_null("LuzSenuelo")
		if luz:
			luz.queue_free()
		var malla = senuelo.get_node_or_null("Mesh") as MeshInstance3D
		if malla:
			if senuelo.has_meta("mat_original_senuelo"):
				malla.material_override = senuelo.get_meta("mat_original_senuelo")
				senuelo.remove_meta("mat_original_senuelo")
			else:
				# Material original del .tscn (ya está aplicado si nunca se marcó).
				pass

func _actualizar_visibilidad_hud() -> void:
	var hud = get_node_or_null("HUD")
	if hud == null:
		return
	for nombre in ["LblRuido", "LblObjeto", "LblTiempo", "LblPendientes", "FondoPendientes", "FondoHUD"]:
		var nodo = hud.get_node_or_null(nombre)
		if nodo:
			nodo.visible = _ya_entro
	# HUD objeto (estilo DBH) solo dentro de la sala
	for nombre in ["FondoObjeto", "IconoObjeto", "LblTeclaObjeto", "BarraObjeto"]:
		var nodo = hud.get_node_or_null(nombre)
		if nodo:
			nodo.visible = _ya_entro
	if _panel_entidad and is_instance_valid(_panel_entidad):
		_panel_entidad.visible = _ya_entro
	if not _ya_entro and _barra_caja:
		_barra_caja.visible = false
	if not _ya_entro:
		_al_actualizar_ayuda_objetivo(null)
	if linterna:
		_al_cambiar_cooldown_linterna(linterna.tiempo_cooldown_restante > 0.0, linterna.tiempo_cooldown_restante)

func _al_actualizar_ayuda_objetivo(objetivo) -> void:
	if _lbl_ayuda_terminal == null or _barra_terminal_hud == null or _fondo_ayuda_terminal == null:
		return
	var mostrar: bool = _ya_entro and jugador != null and not jugador.oculto
	mostrar = mostrar and objetivo != null and is_instance_valid(objetivo) and objetivo.get("jugador_cerca") == true
	if not mostrar:
		_lbl_ayuda_terminal.visible = false
		_barra_terminal_hud.visible = false
		_fondo_ayuda_terminal.visible = false
		return

	var es_portal: bool = objetivo == portal_salida
	var es_senuelo: bool = objetivo.get("es_senuelo") == true
	var terminado: bool = (objetivo.get("activado") == true) if es_portal else (objetivo.get("completado") == true)
	var texto: String
	if es_portal:
		if terminado:
			texto = "PORTAL ACTIVO · SALIDA ABIERTA"
		elif objetivo.get("puede_activar") != true:
			texto = "REPARA LOS 3 TERMINALES PARA ABRIR EL PORTAL"
		else:
			texto = "CLIC IZQUIERDO · ABRIR PORTAL"
	elif es_senuelo:
		texto = "SEÑUELO REPARADO" if terminado else "CLIC IZQUIERDO · REPARAR SEÑUELO"
	else:
		texto = "TERMINAL REPARADO" if terminado else "CLIC IZQUIERDO · REPARAR TERMINAL"

	if _lbl_ayuda_terminal.text != texto:
		_lbl_ayuda_terminal.text = texto
	_lbl_ayuda_terminal.visible = true
	_fondo_ayuda_terminal.visible = true
	_barra_terminal_hud.visible = not terminado and (not es_portal or objetivo.get("puede_activar") == true)
	_barra_terminal_hud.value = clampf(float(objetivo.get("progreso")), 0.0, 100.0)

func _al_actualizar_tareas(_completadas: int, _total: int) -> void:
	_actualizar_hud_objetivos()

# Bloque de objetivos del HUD. Se actualiza con cualquier puzzle:
# terminales principales, señuelos reparables y pistas escaneables.
func _actualizar_hud_objetivos() -> void:
	if _lbl_pendientes == null:
		return
	var total_terminales: int = int(gestor_sala.total_tareas_puzzle) if gestor_sala else 3
	var terminales: int = int(gestor_sala.tareas_completadas) if gestor_sala else 0
	var total_pistas: int = _pistas.size()
	var texto: String = "OBJETIVOS\nTERMINALES %d/%d\nSEÑUELOS %d/%d\nPISTAS %d/%d" % [
		terminales, total_terminales,
		_senuelos_completados, _total_senuelos,
		_pistas_completadas, total_pistas
	]
	if _requiere_fusible:
		texto += "\nFUSIBLE %s" % ("OK" if _fusible_recogido else "PENDIENTE")
	if _lbl_pendientes.text != texto:
		_lbl_pendientes.text = texto

func _al_cambiar_cooldown_linterna(en_cooldown: bool, tiempo_restante: float) -> void:
	# La recarga/cooldown se muestra en el bloque del objeto (abajo izquierda).
	if _barra_linterna == null or _lbl_linterna == null:
		_actualizar_hud_objeto()
		return
	for nodo in [_fondo_linterna, _lbl_linterna, _barra_linterna, _icono_linterna]:
		if nodo:
			nodo.visible = false
	_barra_linterna.value = 0.0
	_actualizar_hud_objeto()

func _preparar_malla_enemigo() -> void:
	if enemigo == null:
		return
	# La cápsula vieja queda oculta; la criatura se construye con varias piezas.
	var malla_base = enemigo.get_node_or_null("Mesh")
	if malla_base:
		malla_base.visible = false
	# Siempre se ve, pero como una mancha casi negra.
	mat_enemigo_oscuro = StandardMaterial3D.new()
	mat_enemigo_oscuro.albedo_color = Color(0.035, 0.035, 0.045, 1)
	mat_enemigo_oscuro.emission = Color(0.02, 0.02, 0.03, 1)
	mat_enemigo_oscuro.emission_enabled = true
	# Dentro del visor se revela con el color del tipo de criatura.
	mat_enemigo_claro = StandardMaterial3D.new()
	mat_enemigo_claro.albedo_color = Color(0.85, 0.06, 0.06, 1)
	mat_enemigo_claro.emission = Color(1.0, 0.12, 0.12, 1)
	mat_enemigo_claro.emission_enabled = true
	mat_enemigo_claro.emission_energy_multiplier = 2.0
	# Material permanente tras escanear: visible sin visor, pero más tenue.
	mat_enemigo_revelado = StandardMaterial3D.new()
	mat_enemigo_revelado.albedo_color = Color(0.4, 0.06, 0.06, 1)
	mat_enemigo_revelado.emission = Color(0.8, 0.12, 0.12, 1)
	mat_enemigo_revelado.emission_enabled = true
	mat_enemigo_revelado.emission_energy_multiplier = 0.9

	# Colisión y sensor acordes a una criatura de ~3.3 m de alto.
	var col = enemigo.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if col:
		var cap := CapsuleShape3D.new()
		cap.radius = 0.45
		cap.height = 3.3
		col.shape = cap
		col.position = Vector3(0, 0.65, 0)
	var sensor = enemigo.get_node_or_null("SensorDeteccion")
	if sensor:
		sensor.position.y = 2.0

	var forma := Node3D.new()
	forma.name = "FormaEnemigo"
	enemigo.add_child(forma)
	_mallas_enemigo.clear()

	var torso := CapsuleMesh.new()
	torso.radius = 0.24
	torso.height = 1.65
	var cabeza := SphereMesh.new()
	cabeza.radius = 0.27
	cabeza.height = 0.54
	var hombros := BoxMesh.new()
	hombros.size = Vector3(0.78, 0.14, 0.3)
	var caderas := BoxMesh.new()
	caderas.size = Vector3(0.5, 0.14, 0.26)
	var brazo := CapsuleMesh.new()
	brazo.radius = 0.085
	brazo.height = 1.55
	var pierna := CapsuleMesh.new()
	pierna.radius = 0.12
	pierna.height = 1.25

	# Figura delgada y encorvada (sin modelos externos por ahora).
	_mallas_enemigo.append(_crear_parte_enemigo(forma, "Tronco", torso, Vector3(0, 0.95, -0.18), Vector3(25, 0, 0)))
	_mallas_enemigo.append(_crear_parte_enemigo(forma, "Hombros", hombros, Vector3(0, 1.52, -0.32), Vector3(18, 0, 0)))
	_mallas_enemigo.append(_crear_parte_enemigo(forma, "Cabeza", cabeza, Vector3(0, 1.95, -0.48), Vector3(18, 0, 0)))
	_mallas_enemigo.append(_crear_parte_enemigo(forma, "Caderas", caderas, Vector3(0, 0.05, -0.04)))
	_mallas_enemigo.append(_crear_parte_enemigo(forma, "BrazoIzq", brazo, Vector3(-0.48, 0.78, -0.18), Vector3(12, 0, 10)))
	_mallas_enemigo.append(_crear_parte_enemigo(forma, "BrazoDer", brazo, Vector3(0.48, 0.78, -0.18), Vector3(12, 0, -10)))
	_mallas_enemigo.append(_crear_parte_enemigo(forma, "PiernaIzq", pierna, Vector3(-0.16, -0.52, 0)))
	_mallas_enemigo.append(_crear_parte_enemigo(forma, "PiernaDer", pierna, Vector3(0.16, -0.52, 0)))

	# Ojos rojos apagados por defecto: entidad.gd los enciende solo si te ve.
	var ojo_mesh := SphereMesh.new()
	ojo_mesh.radius = 0.05
	ojo_mesh.height = 0.1
	var mat_ojos := StandardMaterial3D.new()
	mat_ojos.albedo_color = Color(1.0, 0.05, 0.05, 1)
	mat_ojos.emission = Color(1.0, 0.02, 0.02, 1)
	mat_ojos.emission_enabled = true
	mat_ojos.emission_energy_multiplier = 4.0
	var ojo_izq := _crear_parte_enemigo(forma, "OjoIzq", ojo_mesh, Vector3(-0.1, 1.98, -0.74), Vector3(18, 0, 0))
	var ojo_der := _crear_parte_enemigo(forma, "OjoDer", ojo_mesh, Vector3(0.1, 1.98, -0.74), Vector3(18, 0, 0))
	ojo_izq.material_override = mat_ojos
	ojo_der.material_override = mat_ojos
	ojo_izq.visible = false
	ojo_der.visible = false

func _crear_parte_enemigo(raiz: Node3D, nombre: String, mesh: Mesh, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var parte := MeshInstance3D.new()
	parte.name = nombre
	parte.mesh = mesh
	parte.position = pos
	parte.rotation_degrees = rot_deg
	parte.material_override = mat_enemigo_oscuro
	raiz.add_child(parte)
	return parte

func _aplicar_color_criatura() -> void:
	if enemigo == null or mat_enemigo_claro == null:
		return
	var tipo: int = int(enemigo.get("tipo_criatura")) if enemigo.get("tipo_criatura") != null else 0
	var colores: Array[Color] = [
		Color(0.2, 0.9, 0.3, 1),   # Guardia: verde
		Color(1.0, 0.85, 0.2, 1),  # Tímido: amarillo
		Color(0.3, 0.55, 1.0, 1),  # Ciego: azul
		Color(1.0, 0.45, 0.1, 1),  # Sordo: naranja
		Color(0.8, 0.3, 1.0, 1),   # Espectro: morado
	]
	var c: Color = colores[tipo] if tipo >= 0 and tipo < colores.size() else Color(1, 0.1, 0.1, 1)
	mat_enemigo_claro.albedo_color = c
	mat_enemigo_claro.emission = c
	if mat_enemigo_revelado:
		mat_enemigo_revelado.albedo_color = c.darkened(0.45)
		mat_enemigo_revelado.emission = c
		mat_enemigo_revelado.emission_energy_multiplier = 0.9

func _personalizar_malla_enemigo(tipo: int) -> void:
	if enemigo == null:
		return
	var forma := enemigo.get_node_or_null("FormaEnemigo") as Node3D
	if forma == null:
		return
	forma.rotation_degrees.x = 0.0
	match tipo:
		0: # Guardia: robusto
			forma.scale = Vector3(1.15, 1.06, 1.15)
		1: # Tímido: delgado y encorvado
			forma.scale = Vector3(0.85, 0.92, 0.85)
		2: # Ciego: alto y flaco
			forma.scale = Vector3(0.9, 1.1, 0.9)
		3: # Sordo: ancho y agachado
			forma.scale = Vector3(1.25, 0.95, 1.25)
			forma.rotation_degrees.x = 10.0
		4: # Espectro: alargado
			forma.scale = Vector3(0.95, 1.15, 0.95)
	if tipo == 1:
		var cabeza := forma.get_node_or_null("Cabeza") as Node3D
		if cabeza:
			cabeza.position.y -= 0.15

func _preparar_panel_entidad() -> void:
	var hud := get_node_or_null("HUD")
	if hud == null or (_panel_entidad and is_instance_valid(_panel_entidad)):
		return
	_panel_entidad = Control.new()
	_panel_entidad.name = "PanelEntidad"
	_anclar_abajo_derecha(_panel_entidad, -310.0, -130.0, -18.0, -18.0)
	hud.add_child(_panel_entidad)

	var fondo := ColorRect.new()
	fondo.name = "Fondo"
	fondo.color = Color(0.02, 0.03, 0.03, 0.18)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel_entidad.add_child(fondo)

	_entidad_icono = TextureRect.new()
	_entidad_icono.name = "IconoEntidad"
	_entidad_icono.position = Vector2(10, 16)
	_entidad_icono.size = Vector2(64, 64)
	_entidad_icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_entidad_icono.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel_entidad.add_child(_entidad_icono)

	_entidad_nombre = Label.new()
	_entidad_nombre.name = "NombreEntidad"
	_entidad_nombre.position = Vector2(84, 8)
	_entidad_nombre.size = Vector2(200, 22)
	_entidad_nombre.add_theme_font_size_override("font_size", 16)
	_entidad_nombre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel_entidad.add_child(_entidad_nombre)

	_entidad_desc = Label.new()
	_entidad_desc.name = "DescEntidad"
	_entidad_desc.position = Vector2(84, 32)
	_entidad_desc.size = Vector2(200, 56)
	_entidad_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_entidad_desc.add_theme_font_size_override("font_size", 12)
	_entidad_desc.add_theme_color_override("font_color", Color(0.8, 0.85, 0.85, 0.95))
	_entidad_desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel_entidad.add_child(_entidad_desc)

	_entidad_estado = Label.new()
	_entidad_estado.name = "EstadoEntidad"
	_entidad_estado.position = Vector2(84, 92)
	_entidad_estado.size = Vector2(200, 18)
	_entidad_estado.add_theme_font_size_override("font_size", 10)
	_entidad_estado.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel_entidad.add_child(_entidad_estado)
	_panel_entidad.visible = false
	_actualizar_panel_entidad()

func _actualizar_panel_entidad() -> void:
	if _entidad_nombre == null:
		return
	var tipo: int = 0
	if enemigo != null and enemigo.get("tipo_criatura") != null:
		tipo = int(enemigo.get("tipo_criatura"))
	var nombres: Array[String] = ["GUARDIA", "TÍMIDO", "CIEGO", "SORDO", "ESPECTRO"]
	var descs: Array[String] = [
		"Revisa escondites.\nNo te quedes mucho tiempo.",
		"Huye del ruido.\nLa caja musical lo asusta.",
		"Caza por sonido.\nCamina despacio.",
		"No oye nada.\nTe detecta por la vista.",
		"Se desfasa en el tiempo.\nNo confíes en dónde lo viste.",
	]
	var colores: Array[Color] = [
		Color(0.2, 0.9, 0.3, 1), Color(1.0, 0.85, 0.2, 1), Color(0.3, 0.55, 1.0, 1),
		Color(1.0, 0.45, 0.1, 1), Color(0.8, 0.3, 1.0, 1)
	]
	var i: int = clampi(tipo, 0, nombres.size() - 1)
	if not _criatura_revelada:
		# Antes de escanear no se revela el tipo: hay que analizarla con el visor.
		_entidad_nombre.text = "DESCONOCIDA"
		_entidad_nombre.add_theme_color_override("font_color", Color(0.65, 0.65, 0.68, 1))
		_entidad_desc.text = "Escanéala con el visor (Q)\npara identificarla."
		_entidad_icono.texture = _icono_entidad_hud(tipo, false)
		_entidad_estado.text = "SIN ANALIZAR"
		_entidad_estado.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7, 0.8))
		return
	_entidad_nombre.text = nombres[i]
	_entidad_nombre.add_theme_color_override("font_color", colores[i])
	_entidad_desc.text = descs[i]
	_entidad_icono.texture = _icono_entidad_hud(tipo, true)
	_entidad_estado.text = "ANALIZADA"
	_entidad_estado.add_theme_color_override("font_color", Color(0.3, 1.0, 0.5, 1))

func _icono_entidad_hud(tipo: int, revelado: bool) -> Texture2D:
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var colores: Array[Color] = [
		Color(0.2, 0.9, 0.3, 1), Color(1.0, 0.85, 0.2, 1), Color(0.3, 0.55, 1.0, 1),
		Color(1.0, 0.45, 0.1, 1), Color(0.8, 0.3, 1.0, 1)
	]
	var i: int = clampi(tipo, 0, 4)
	var c: Color = colores[i] if revelado else Color(0.5, 0.5, 0.53, 1)
	var cuerpo: Color = c.darkened(0.2)
	var brillo: Color = c.lightened(0.5)
	# Cabeza.
	for y in range(3, 11):
		for x in range(12, 20):
			if Vector2(float(x) - 15.5, float(y) - 6.5).length() < 4.3:
				img.set_pixel(x, y, cuerpo)
	# Torso.
	for y in range(11, 23):
		for x in range(11, 21):
			img.set_pixel(x, y, cuerpo)
	# Brazos (ancho según tipo).
	var extra: int = 5
	match i:
		0: extra = 5
		1: extra = 3
		2: extra = 4
		3: extra = 6
		4: extra = 4
	for lado in [-1, 1]:
		for y in range(12, 22):
			for k in range(2):
				var bx: int = 15 + lado * (extra + k)
				if bx >= 0 and bx < 32:
					img.set_pixel(bx, y, cuerpo)
	# Piernas o cola de espectro.
	if i != 4:
		for y in range(23, 31):
			for x in range(12, 15):
				img.set_pixel(x, y, cuerpo)
			for x in range(17, 20):
				img.set_pixel(x, y, cuerpo)
	else:
		for y in range(23, 31):
			var ancho: int = 8 - (y - 23)
			for x in range(15 - ancho, 15 + ancho + 1):
				if x >= 0 and x < 32:
					img.set_pixel(x, y, Color(c.r, c.g, c.b, maxf(0.15, 1.0 - float(y - 23) / 8.0)))
	# Ojos: el ciego lleva banda.
	if revelado:
		if i == 2:
			for x in range(12, 20):
				img.set_pixel(x, 6, c.lightened(0.2))
		else:
			img.set_pixel(14, 6, brillo)
			img.set_pixel(17, 6, brillo)
		if i == 3:
			# Auriculares del sordo.
			for y in range(5, 9):
				img.set_pixel(10, y, c)
				img.set_pixel(21, y, c)
	else:
		# Signo de interrogación.
		var q := Color(0.85, 0.85, 0.9, 1)
		for x in range(14, 18):
			img.set_pixel(x, 13, q)
		img.set_pixel(17, 14, q)
		img.set_pixel(16, 15, q)
		img.set_pixel(15, 16, q)
		img.set_pixel(15, 17, q)
		img.set_pixel(15, 19, q)
	return ImageTexture.create_from_image(img)

func _conectar(origen: Object, senal: StringName, destino: Object, metodo: StringName) -> void:
	if origen == null or destino == null:
		return
	if not origen.has_signal(senal):
		return
	if not destino.has_method(metodo):
		return
	if origen.is_connected(senal, Callable(destino, metodo)):
		return
	origen.connect(senal, Callable(destino, metodo))

func _asignar_grupos_en(raiz: Node) -> void:
	for nodo in raiz.find_children("*", "", true, false):
		if nodo.name.begins_with("Terminal_") or nodo.name.begins_with("Senuelo_"):
			if not nodo.is_in_group("terminal_datos"):
				nodo.add_to_group("terminal_datos")
			# La ronda de la criatura incluye terminales y señuelos.
			if not nodo.is_in_group("patrulla_terminal"):
				nodo.add_to_group("patrulla_terminal")
		if nodo.has_meta("tipo_escondite"):
			if not nodo.is_in_group("escondites"):
				nodo.add_to_group("escondites")

func _al_iniciar_sala(_numero: int, opciones: Array, criatura: int, tiempo: float) -> void:
	_opciones_entrada = opciones.duplicate()
	# El gestor sortea la criatura; el nodo entidad debe adoptar ese tipo.
	if enemigo != null and enemigo.has_method("configurar_tipo"):
		enemigo.configurar_tipo(criatura)
	_criatura_revelada = false
	_material_revelado_aplicado = false
	_personalizar_malla_enemigo(criatura)
	_aplicar_color_criatura()
	_actualizar_panel_entidad()
	_activar_sala(criatura)
	_sincronizar_objeto()
	if visor:
		visor.tipo_entidad_actual = criatura
		if visor.has_method("reiniciar_escaneo"):
			visor.reiniciar_escaneo()
	# El contador arranca en cuanto empieza la sala (lo emite el gestor).
	_al_actualizar_tiempo(tiempo)
	_aplicar_evento_ronda()

func _al_actualizar_tiempo(segundos_restantes: float) -> void:
	_tiempo_restante_sala = segundos_restantes
	if lbl_tiempo == null:
		return
	var total: int = maxi(0, ceili(segundos_restantes))
	@warning_ignore("integer_division")
	var texto: String = "%02d:%02d" % [total / 60, total % 60]
	if texto != _texto_tiempo_actual:
		_texto_tiempo_actual = texto
		lbl_tiempo.text = texto
		# Últimos 30 segundos: avisa sin gritar, solo cambia el color.
		lbl_tiempo.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4, 1) if total <= 30 else Color(0.82, 0.92, 0.86, 1))

# ---------- Controles ----------
# Q (cámara) lo gestiona el propio CamaraVisor: herramienta fija e irremplazable.
# Clic derecho: acción del objeto. Clic izquierdo: reparar terminales (mantener).
# Caja musical: mantén clic derecho para cargar (barra) y suelta para lanzar.
# Linterna: mantén clic derecho para apuntar. Reloj: un clic derecho muestra el croquis.
func _process(delta):
	_actualizar_sangre(delta)
	_actualizar_hud_objeto()
	_actualizar_cruceta()
	if not jugador or juego_bloqueado_por_borrado or _eleccion_pendiente or not _ya_entro:
		return
	if gestor_sala == null:
		return
	var tipo: int = int(gestor_sala.objeto_actual)

	# Refresca la pista de texto 4 veces por segundo en vez de en cada evento.
	_tiempo_texto_objeto += delta
	if _tiempo_texto_objeto >= 0.25:
		_tiempo_texto_objeto = 0.0
		_actualizar_texto_objeto()

	# Con la cámara desplegada (Q mantenido) la linterna se guarda por completo.
	# Dentro de un escondite no se usa el visor: se mira con la cámara en tercera persona.
	var con_camara: bool = visor != null and visor.visor_activo
	# La visión nocturna la gestiona CamaraVisor al encenderse/apagarse.
	if modelo_linterna:
		modelo_linterna.visible = (tipo == 1 and not con_camara and not jugador.oculto)
		if not _linterna_lista_base:
			_linterna_pos_base = modelo_linterna.position
			_linterna_rot_base = modelo_linterna.rotation
			_linterna_lista_base = true
	if linterna:
		if con_camara or jugador.oculto:
			linterna.apuntar(false)
		elif tipo == 1:
			linterna.apuntar(Input.is_action_pressed("accion_principal"))
	# Animacion subir/bajar linterna al usarla.
	if modelo_linterna and _linterna_lista_base:
		var apuntando: bool = (tipo == 1 and not con_camara and jugador != null and not bool(jugador.oculto) and Input.is_action_pressed("accion_principal"))
		var pos_obj: Vector3 = _linterna_pos_base if apuntando else (_linterna_pos_base + Vector3(0.05, -0.28, 0.08))
		var rot_obj: Vector3 = _linterna_rot_base if apuntando else (_linterna_rot_base + Vector3(deg_to_rad(28.0), deg_to_rad(-8.0), deg_to_rad(6.0)))
		var vel_lerp: float = 10.0 * delta
		modelo_linterna.position = modelo_linterna.position.lerp(pos_obj, clampf(vel_lerp, 0.0, 1.0))
		modelo_linterna.rotation = modelo_linterna.rotation.lerp(rot_obj, clampf(vel_lerp, 0.0, 1.0))

	# Caja musical en mano: mismo modelo que la lanzable, con manivela animada.
	_actualizar_caja_mano(delta, tipo, con_camara)
	_actualizar_reloj(delta, tipo, con_camara)

	if jugador.oculto:
		# Dentro del escondite no se usan objetos ni el visor; solo se mira alrededor.
		if _cargando_caja and caja_musical:
			_cargando_caja = false
			caja_musical.cancelar_carga()
		if _barra_caja:
			_barra_caja.visible = false
			_barra_caja.value = 0.0
		for nodo in [_fondo_linterna, _lbl_linterna, _barra_linterna, _icono_linterna]:
			if nodo:
				nodo.visible = false
		return

	if not con_camara and tipo == 0 and caja_musical:
		if Input.is_action_pressed("accion_principal"):
			caja_musical.apuntar(delta)
			_cargando_caja = true
			if _barra_caja:
				_barra_caja.visible = false
				_barra_caja.value = caja_musical.porcentaje_carga
		elif _cargando_caja:
			_cargando_caja = false
			if _barra_caja:
				_barra_caja.visible = false
				_barra_caja.value = 0.0
			var camara: Node3D = jugador.get_node_or_null("Cabeza/Camera3D")
			var frente: Vector3 = -camara.global_transform.basis.z if camara else -jugador.global_transform.basis.z
			caja_musical.lanzar_desde(jugador.global_position + Vector3.UP * 1.4, frente)

func _unhandled_input(event):
	if juego_bloqueado_por_borrado or _eleccion_pendiente or not _ya_entro:
		return
	if event.is_action_pressed("esconderse"):
		_alternar_escondite()
		return
	if jugador and jugador.oculto:
		return
	if gestor_sala == null:
		return

	var tipo: int = int(gestor_sala.objeto_actual)
	# Recoger la caja se atiende aquí, no solo desde su _process: así funciona
	# aunque el jugador acabe de llegar en este mismo frame.
	if tipo == 0 and caja_musical and is_instance_valid(caja_musical) and caja_musical.has_method("puede_recoger"):
		var quiere_recoger: bool = event.is_action_pressed("interactuar") or event.is_action_pressed("accion_principal")
		if quiere_recoger and caja_musical.puede_recoger():
			caja_musical.actualizar_jugador(jugador.global_position)
			if caja_musical.jugador_cerca:
				caja_musical.recoger_y_cargar()
				_cargando_caja = false
				if _barra_caja:
					_barra_caja.visible = false
					_barra_caja.value = 0.0
				_actualizar_texto_objeto()
				return
	# Linterna, caja y reloj se gestionan en _process (mantener/soltar).

func _alternar_escondite() -> void:
	if jugador == null:
		return
	if jugador.oculto:
		jugador.salir_escondite()
		_apagar_luz_escondite()
		_escondite_actual = null
		if gestor_sala:
			gestor_sala.esta_escondido = false
		# Al salir, el ruido vuelve a depender de cómo te mueves.
		_nivel_ruido_actual = -1
		_actualizar_indicador_ruido(0.0, false, false)
		if linterna:
			_al_cambiar_cooldown_linterna(linterna.tiempo_cooldown_restante > 0.0, linterna.tiempo_cooldown_restante)
		_actualizar_texto_objeto()
		return

	var mejor: Node = null
	var mejor_dist: float = 1.8
	for nodo in get_tree().get_nodes_in_group("escondites"):
		var d: float = jugador.global_position.distance_to(nodo.global_position)
		if d < mejor_dist:
			mejor_dist = d
			mejor = nodo
	if mejor == null:
		return

	var tipo_esc: String = str(mejor.get_meta("tipo_escondite", "casillero"))
	var pos_dest: Vector3 = mejor.global_position
	var ocultar_cuerpo: bool = false
	var mirar_a: Vector3 = mejor.global_position

	# Colocarse cerca del escondite (no teletransportarse al centro) y mirar hacia él.
	var dir = (jugador.global_position - mejor.global_position)
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.1 else -mejor.global_transform.basis.z

	if tipo_esc == "mueble":
		pos_dest = mejor.global_position + dir * 0.9
		pos_dest.y = jugador.global_position.y
		ocultar_cuerpo = true
	else:
		# Casillero: el modelo entra dentro; la colisión se apaga en jugador.gd.
		pos_dest = mejor.global_position
		pos_dest.y = jugador.global_position.y
		ocultar_cuerpo = false

	_escondite_actual = mejor
	if gestor_sala:
		gestor_sala.esta_escondido = true
	# Luz tenue hacia fuera del casillero: permite ver si la criatura se fue.
	# No avisa a la criatura; solo ilumina.
	_encender_luz_escondite(mejor, dir)
	jugador.entrar_escondite(pos_dest, ocultar_cuerpo, mirar_a)
	if enemigo and enemigo.has_method("perder_vision_jugador"):
		enemigo.perder_vision_jugador()
	# El HUD no se actualiza en _physics_process mientras estás oculto.
	_actualizar_indicador_ruido(0.0, false, false)
	_actualizar_texto_objeto()

# El Guardia llega al casillero donde perdió al jugador y lo saca de un tirón.
func _al_sacar_jugador_de_escondite(escondite: Node3D) -> void:
	if jugador == null or not jugador.oculto or _escondite_actual == null:
		return
	if escondite != null and _escondite_actual != escondite:
		return
	jugador.salir_escondite(true)
	_apagar_luz_escondite()
	_escondite_actual = null
	if gestor_sala:
		gestor_sala.esta_escondido = false
	_nivel_ruido_actual = -1
	_actualizar_indicador_ruido(0.0, false, false)
	if linterna:
		_al_cambiar_cooldown_linterna(linterna.tiempo_cooldown_restante > 0.0, linterna.tiempo_cooldown_restante)

	# Animación del Guardia: te agarra y te lanza contra la pared más cercana.
	if jugador:
		var p: Vector3 = jugador.global_position
		var candidatos: Array[Vector3] = [
			Vector3(-40.5, p.y, p.z), # pared izq
			Vector3(40.5, p.y, p.z),  # pared der
			Vector3(p.x, p.y, -74.5), # fondo
			Vector3(p.x, p.y, 10.5)   # frente
		]
		var mejor: Vector3 = p
		var mejor_d: float = 99999.0
		for c in candidatos:
			var d: float = p.distance_to(c)
			if d < mejor_d:
				mejor_d = d
				mejor = c + (p - c).normalized() * 1.2
		mejor.y = p.y

		# Punto de agarre: justo delante del guardia.
		var hacia_guardia := Vector3.ZERO
		if enemigo and is_instance_valid(enemigo):
			hacia_guardia = enemigo.global_position - p
			hacia_guardia.y = 0.0
		if hacia_guardia.length() < 0.1:
			hacia_guardia = Vector3.FORWARD
		hacia_guardia = hacia_guardia.normalized()
		var punto_agarre: Vector3 = (enemigo.global_position - hacia_guardia * 1.1) if enemigo else p
		punto_agarre.y = p.y

		# El jugador no se mueve solo durante el agarre.
		jugador.set_physics_process(false)

		# Animación del guardia: se lanza, agarra con ambos brazos y lanza.
		if enemigo and is_instance_valid(enemigo):
			var pos_guardia: Vector3 = enemigo.global_position
			var lunge: Vector3 = _mantener_dentro_sala(pos_guardia - hacia_guardia * 0.6, 2.0)
			lunge.y = pos_guardia.y
			var twg := create_tween()
			twg.tween_property(enemigo, "global_position", lunge, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			for nombre_brazo in ["FormaEnemigo/BrazoIzq", "FormaEnemigo/BrazoDer"]:
				var brazo := enemigo.get_node_or_null(nombre_brazo) as Node3D
				if brazo:
					var rot0: Vector3 = brazo.rotation
					var twb := create_tween()
					twb.tween_property(brazo, "rotation:x", rot0.x - 1.6, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
					twb.tween_property(brazo, "rotation:x", rot0.x + 0.5, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
					twb.tween_property(brazo, "rotation:x", rot0.x, 0.25)

		# Jalón hacia el guardia y lanzamiento.
		var tw := create_tween()
		tw.tween_property(jugador, "global_position", punto_agarre, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func():
			if jugador == null or not is_instance_valid(jugador):
				return
			jugador.set_physics_process(true)
			var dir_lanzar: Vector3 = mejor - jugador.global_position
			dir_lanzar.y = 0.0
			dir_lanzar = dir_lanzar.normalized() if dir_lanzar.length() > 0.1 else hacia_guardia
			jugador.velocity = dir_lanzar * 15.0 + Vector3.UP * 5.5
			# El golpe cuenta al estrellarse contra la pared.
			_esperar_impacto_pared(mejor)
		)

	_actualizar_texto_objeto()

func _esperar_impacto_pared(objetivo: Vector3) -> void:
	var t := 0.0
	while t < 2.0:
		await get_tree().physics_frame
		if jugador == null or not is_instance_valid(jugador):
			return
		t += get_physics_process_delta_time()
		if jugador.global_position.distance_to(objetivo) < 1.8:
			break
		if jugador.is_on_wall() or jugador.get_slide_collision_count() > 0:
			break
	# Golpe al estrellarse.
	if jugador and is_instance_valid(jugador):
		jugador.recibir_impacto_golpe(objetivo)
	if gestor and gestor.has_method("recibir_golpe"):
		gestor.recibir_golpe()
	# Tras el impacto, el guardia queda aturdido 5s.
	if enemigo and is_instance_valid(enemigo) and enemigo.has_method("aplicar_stun"):
		enemigo.aplicar_stun(5.0)

# Se enciende solo mientras estás escondido. Es una luz muda: nadie la recibe
# como estímulo, así que esconderte delata tan poco como antes.
func _encender_luz_escondite(escondite: Node3D, dir_salida: Vector3) -> void:
	_apagar_luz_escondite()
	if escondite == null:
		return
	_luz_escondite = escondite.get_node_or_null("LuzEscondite") as OmniLight3D
	if _luz_escondite == null:
		_luz_escondite = OmniLight3D.new()
		_luz_escondite.name = "LuzEscondite"
		_luz_escondite.shadow_enabled = false
		escondite.add_child(_luz_escondite)
	_luz_escondite.light_color = Color(1.0, 0.86, 0.66, 1.0)
	_luz_escondite.light_energy = 2.7
	_luz_escondite.omni_range = 9.0
	_luz_escondite.omni_attenuation = 1.6
	# En un casillero la puerta está en +Z local: poner la luz en el umbral
	# ilumina al jugador y al mueble por dentro, y deja ver la zona de fuera.
	var frente: Vector3 = escondite.global_transform.basis.z.normalized()
	var salida: Vector3 = frente
	if str(escondite.get_meta("tipo_escondite", "casillero")) != "casillero":
		salida = dir_salida.normalized() if dir_salida.length() > 0.01 else frente
	_luz_escondite.global_position = escondite.global_position + Vector3.UP * 1.2 + salida * 0.55
	_luz_escondite.visible = true

func _apagar_luz_escondite() -> void:
	if _luz_escondite and is_instance_valid(_luz_escondite):
		_luz_escondite.visible = false
	_luz_escondite = null

func _actualizar_hud_objeto() -> void:
	if _icono_objeto == null or _barra_objeto == null or _lbl_tecla_objeto == null:
		return
	if not _ya_entro or gestor_sala == null:
		for n in [_fondo_objeto, _icono_objeto, _barra_objeto, _lbl_tecla_objeto]:
			if n:
				n.visible = false
		return
	for n in [_fondo_objeto, _icono_objeto, _barra_objeto, _lbl_tecla_objeto]:
		if n:
			n.visible = true

	var tipo: int = int(gestor_sala.objeto_actual)
	var icono: Texture2D = _icono_obj_caja
	var tecla := "RMB"
	var mostrar_barra := true
	var valor_barra := 0.0
	var color_barra := Color(0.92, 0.94, 0.96, 1.0) # blanco normal
	var agotado := false

	if tipo == 0:
		icono = _icono_obj_caja
		tecla = "RMB"
		# Barra de carga de la caja musical (se llena mientras mantienes).
		var pct := 0.0
		if caja_musical and is_instance_valid(caja_musical):
			pct = clampf(float(caja_musical.porcentaje_carga), 0.0, 100.0)
			# Si la caja esta lanzada en el suelo (sin cargar), mostrar vacia.
			if caja_musical.has_method("puede_recoger") and caja_musical.puede_recoger():
				pct = 0.0
				agotado = true
				tecla = "E/RMB"
		valor_barra = pct
		mostrar_barra = true
		color_barra = Color(0.92, 0.94, 0.96, 1.0)
	elif tipo == 1:
		icono = _icono_obj_linterna
		tecla = "RMB"
		# Linterna: barra muestra disponibilidad/cooldown de cegado.
		var cd := 0.0
		var total := 30.0
		if linterna and is_instance_valid(linterna):
			cd = maxf(float(linterna.tiempo_cooldown_restante), 0.0)
			total = maxf(float(linterna.duracion_cooldown), 0.01)
		if cd > 0.0:
			valor_barra = clampf((1.0 - cd / total) * 100.0, 0.0, 100.0)
			color_barra = Color(1.0, 0.35, 0.35, 1.0) # rojo: bloqueo temporal/recarga
			agotado = false
		else:
			valor_barra = 100.0
			color_barra = Color(0.92, 0.94, 0.96, 1.0)
		mostrar_barra = true
	else:
		icono = _icono_obj_reloj
		tecla = "RMB"
		# Reloj: misma barra que linterna/caja, muestra la energia restante.
		mostrar_barra = true
		valor_barra = clampf(100.0 * _reloj_energia / _reloj_energia_max, 0.0, 100.0)
		agotado = _reloj_energia <= 0.01
		color_barra = Color(1.0, 0.35, 0.35, 1.0) if valor_barra < 30.0 else Color(0.92, 0.94, 0.96, 1.0)

	_icono_objeto.texture = icono
	_icono_objeto.modulate = Color(0.45, 0.45, 0.45, 0.55) if agotado else Color(1, 1, 1, 1)
	_lbl_tecla_objeto.text = tecla
	_lbl_tecla_objeto.modulate = Color(0.6, 0.6, 0.6, 0.7) if agotado else Color(1, 1, 1, 1)
	_barra_objeto.visible = mostrar_barra
	_barra_objeto.value = valor_barra
	# Color de relleno de la barra.
	var fill := _barra_objeto.get_theme_stylebox("fill").duplicate() if _barra_objeto.get_theme_stylebox("fill") else StyleBoxFlat.new()
	if fill is StyleBoxFlat:
		(fill as StyleBoxFlat).bg_color = color_barra
		_barra_objeto.add_theme_stylebox_override("fill", fill)
	var bg := _barra_objeto.get_theme_stylebox("background").duplicate() if _barra_objeto.get_theme_stylebox("background") else StyleBoxFlat.new()
	if bg is StyleBoxFlat:
		(bg as StyleBoxFlat).bg_color = Color(0.12, 0.13, 0.14, 0.8)
		_barra_objeto.add_theme_stylebox_override("background", bg)

func _actualizar_texto_objeto() -> void:
	_actualizar_hud_objeto()
	if lbl_objeto == null or gestor_sala == null:
		return
		# Pista contextual pequeña (el objeto equipado se muestra en el bloque inferior izquierdo).
	var texto: String = ""
	var i: int = clampi(int(gestor_sala.objeto_actual), 0, 2)
	if jugador and jugador.oculto:
		texto = "Espacio: salir"
	else:
		if i == 0 and caja_musical and is_instance_valid(caja_musical):
			if caja_musical.has_method("puede_recoger") and caja_musical.puede_recoger() and caja_musical.jugador_cerca:
				texto = "E / clic der.: recoger"
			elif caja_musical.has_method("puede_reparar") and caja_musical.puede_reparar() and caja_musical.jugador_cerca:
				texto = "E: reparar caja"
		if _hay_escondite_cerca():
			texto += ("\n" if texto != "" else "") + "Espacio: esconderse"
	if texto != _texto_objeto_actual:
		_texto_objeto_actual = texto
		lbl_objeto.text = texto

func _hay_escondite_cerca() -> bool:
	if jugador == null:
		return false
	for nodo in get_tree().get_nodes_in_group("escondites"):
		if jugador.global_position.distance_to(nodo.global_position) < 1.8:
			return true
	return false

func _actualizar_indicador_ruido(vel_jug: float, agachado: bool, usando_visor: bool = false) -> void:
	if lbl_ruido == null:
		return
	var nivel: int = 0
	if jugador and jugador.oculto:
		# Escondido: sano suena bajo; herido suena medio (te delata un poco más).
		var herido: bool = gestor != null and int(gestor.estado_salud) != 0
		nivel = 1 if herido else 0
	elif _nivel_ruido_escaneo >= 0:
		# Escaneo: 0-70% medio, 70-90% alto, 90-100% muy alto.
		nivel = _nivel_ruido_escaneo
	elif usando_visor:
		nivel = 1
	elif agachado or vel_jug < 0.5:
		nivel = 0
	elif vel_jug < 5.2:
		nivel = 1
	else:
		nivel = 2

	var textos: Array[String] = ["RUIDO BAJO", "RUIDO MEDIO", "RUIDO ALTO", "RUIDO MUY ALTO"]
	var colores: Array[Color] = [
		Color(0.5, 1.0, 0.5, 1),
		Color(1.0, 0.9, 0.3, 1),
		Color(1.0, 0.35, 0.35, 1),
		Color(1.0, 0.12, 0.12, 1)
	]
	var i: int = clampi(nivel, 0, 3)
	var texto: String = textos[i]
	var color: Color = colores[i]
	# Evita reescribir la etiqueta 60 veces por segundo con el mismo texto.
	if texto != _texto_ruido_actual:
		_texto_ruido_actual = texto
		lbl_ruido.text = texto
		lbl_ruido.add_theme_color_override("font_color", color)
	# Solo avisa al cambiar de nivel: correr no debe dar la posición exacta cada frame.
	if nivel != _nivel_ruido_actual:
		_nivel_ruido_actual = nivel
		if enemigo and enemigo.has_method("recibir_nivel_ruido_jugador"):
			enemigo.recibir_nivel_ruido_jugador(nivel, jugador.global_position)

func _al_emitir_ruido_caja(_nivel: float, posicion_ruido: Vector3):
	if enemigo == null or not enemigo.has_method("recibir_estimulo_ruido"):
		return
	var radio: float = float(caja_musical.radio_ruido)
	if gestor_sala:
		var tipo := int(gestor_sala.criatura_actual)
		# El ciego oye mejor; el tímido también reacciona fuerte; el sordo ignora ruido.
		match tipo:
			2: radio = maxf(radio, 140.0) # ciego
			1: radio = maxf(radio, 120.0) # timido
			_: radio = maxf(radio, 100.0)
	if enemigo.global_position.distance_to(posicion_ruido) <= radio:
		enemigo.recibir_estimulo_ruido(posicion_ruido, caja_musical)

func _al_reparar_terminal(_nombre_nodo: String) -> void:
	# Todos los módulos son iguales: cualquiera reparado cuenta.
	# Se necesita el 80% para abrir el portal.
	if gestor_sala and gestor_sala.has_method("completar_tarea_puzzle"):
		gestor_sala.completar_tarea_puzzle()
	_actualizar_hud_objetivos()

func _al_reparar_senuelo(nombre_nodo: String) -> void:
	_senuelos_completados = mini(_total_senuelos, _senuelos_completados + 1)
	_actualizar_hud_objetivos()
	if _senuelos_completados >= _total_senuelos:
		_mensaje_pista = "PUZZLE SECUNDARIO COMPLETO · 3/3 SEÑUELOS"
		_tiempo_mensaje_pista = 6.0
	else:
		_mensaje_pista = "%s · SEÑUELO REPARADO %d/%d" % [nombre_nodo, _senuelos_completados, _total_senuelos]
		_tiempo_mensaje_pista = 4.0
	_actualizar_hud_pista(0.0)

func _actualizar_pista_criatura() -> void:
	# Pista de criatura en pared desactivada (pedido del usuario).
	if _lbl_pista_criatura and is_instance_valid(_lbl_pista_criatura):
		_lbl_pista_criatura.visible = false
		_lbl_pista_criatura.text = ""
	return

func _limpiar_fusible() -> void:
	if _nodo_fusible and is_instance_valid(_nodo_fusible):
		_nodo_fusible.queue_free()
	_nodo_fusible = null

func _spawn_fusible() -> void:
	_limpiar_fusible()
	var sala = _sala_actual()
	if sala == null:
		return
	var n := Node3D.new()
	n.name = "FusibleEvento"
	n.position = _mantener_dentro_sala(Vector3(randf_range(-20,20), 0.5, randf_range(-55,-10)), 2.0)
	sala.add_child(n)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(0.2,0.1,0.35)
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.9,0.7,0.2,1)
	m.emission_enabled = true
	m.emission = Color(1.0,0.7,0.2,1)
	m.emission_energy_multiplier = 2.0
	mi.material_override = m
	n.add_child(mi)
	_nodo_fusible = n

func _actualizar_fusible() -> void:
	if not _requiere_fusible or _fusible_recogido or _nodo_fusible == null or not is_instance_valid(_nodo_fusible):
		return
	if jugador == null:
		return
	if jugador.global_position.distance_to(_nodo_fusible.global_position) < 2.0:
		_mostrar_mensaje_puerta("[E] Recoger fusible")
		if Input.is_action_just_pressed("interactuar"):
			_fusible_recogido = true
			_nodo_fusible.visible = false
			_mensaje_pista = "FUSIBLE RECOGIDO - ya puedes activar la salida"
			_tiempo_mensaje_pista = 4.0
			_actualizar_hud_objetivos()

func _disparar_evento_tv() -> void:
	var sala = _sala_actual()
	if sala == null:
		return
	# atraer criatura a un punto aleatorio (simula TV/ruido)
	if enemigo and enemigo.has_method("recibir_estimulo_ruido") and jugador:
		var pos: Vector3 = jugador.global_position + Vector3(randf_range(-18,18), 0, randf_range(-18,18))
		enemigo.recibir_estimulo_ruido(pos, null)

func _aplicar_evento_ronda() -> void:
	_evento_ronda = ["luces", "ruido", "tv", "fusible"][randi() % 4]
	_requiere_fusible = false
	_fusible_recogido = false
	_limpiar_fusible()
	match _evento_ronda:
		"luces":
			_tiempo_luces_alerta = 8.0
			_mensaje_pista = "EVENTO: fallos eléctricos"
			_tiempo_mensaje_pista = 4.0
		"ruido":
			_disparar_evento_tv()
			_mensaje_pista = "EVENTO: ruido extraño en la sala"
			_tiempo_mensaje_pista = 4.0
		"tv":
			_disparar_evento_tv()
			_mensaje_pista = "EVENTO: una señal atrae a la criatura"
			_tiempo_mensaje_pista = 4.0
		"fusible":
			_requiere_fusible = true
			_spawn_fusible()
			_mensaje_pista = "EVENTO: falta un fusible para activar la salida"
			_tiempo_mensaje_pista = 5.0
	_actualizar_pista_criatura()
	_actualizar_hud_objetivos()

func _al_activar_portal() -> void:
	# El puzzle ya está completo: abrir el portal activa la salida y el checkpoint.
	if _requiere_fusible and not _fusible_recogido:
		_mensaje_pista = "NECESITAS UN FUSIBLE PARA ACTIVAR LA SALIDA"
		_tiempo_mensaje_pista = 4.0
		return
	if not gestor_sala or not gestor_sala.has_method("activar_salida"):
		return
	if not gestor_sala.activar_salida():
		return
	_sala_completada = true
	var sala = _sala_actual()
	var salida = sala.get_node_or_null("Salida") if sala else null
	_checkpoint_pos = salida.global_position + Vector3(0, 1, 4.5) if salida else Vector3(0, 1, -36)
	_actualizar_texto_objeto()
	_al_actualizar_ayuda_objetivo(portal_salida)

func _al_cruzar_portal() -> void:
	# El jugador entró en el portal abierto: se acabó la sala, vuelta al menú.
	if juego_bloqueado_por_borrado:
		return
	juego_bloqueado_por_borrado = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _lbl_ayuda_terminal:
		_lbl_ayuda_terminal.text = "SALIDA ALCANZADA · VOLVIENDO AL MENÚ"
		_lbl_ayuda_terminal.visible = true
	if jugador:
		jugador.set_physics_process(false)
	await get_tree().create_timer(0.7).timeout
	get_tree().change_scene_to_file(escena_menu_inicio)

func _al_cambiar_revelado(revelando: bool, estatica: float) -> void:
	if audio and audio.has_method("actualizar_visor_audio"):
		var activo: bool = visor.visor_activo if visor else false
		audio.actualizar_visor_audio(activo, estatica, revelando)

func _al_actualizar_escaneo(_progreso: float, nivel: int, completado: bool) -> void:
	# -1 = no hay escaneo activo; 1/2/3 = medio/alto/muy alto.
	_nivel_ruido_escaneo = nivel
	if completado and not _criatura_revelada:
		_criatura_revelada = true
		_actualizar_panel_entidad()

func _al_actualizar_sonar(angulo: float, intensidad: float) -> void:
	# El punto se desplaza alrededor del círculo; no gira sobre sí mismo.
	if punto_enemigo:
		punto_enemigo.visible = intensidad > 0.0
		punto_enemigo.position = Vector2(-sin(angulo), -cos(angulo)) * 70.0
		punto_enemigo.modulate.a = 0.45 + 0.55 * intensidad

func _al_actualizar_salida_sonar(visible_en_sonar: bool, angulo: float, _distancia: float) -> void:
	if marca_salida:
		marca_salida.visible = visible_en_sonar
		marca_salida.position = Vector2(-sin(angulo), -cos(angulo)) * 70.0

func _al_recibir_golpe() -> void:
	# Escondido la criatura no puede alcanzarte, aunque ya viniera persiguiéndote.
	if juego_bloqueado_por_borrado or (jugador and jugador.oculto):
		return
	if gestor and int(gestor.estado_salud) == 2:
		return
	if gestor and gestor.has_method("recibir_golpe"):
		gestor.recibir_golpe()

func _preparar_efecto_sangre() -> void:
	var hud = get_node_or_null("HUD")
	if hud == null:
		return
	_vigneta_sangre = ColorRect.new()
	_vigneta_sangre.name = "VignetaSangre"
	_vigneta_sangre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vigneta_sangre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vigneta_sangre.color = Color(0.6, 0.0, 0.0, 0.0)
	hud.add_child(_vigneta_sangre)

	_particulas_sangre = CPUParticles2D.new()
	_particulas_sangre.name = "ParticulasSangre"
	_particulas_sangre.emitting = false
	_particulas_sangre.one_shot = true
	_particulas_sangre.amount = 28
	_particulas_sangre.lifetime = 0.6
	_particulas_sangre.explosiveness = 0.9
	_particulas_sangre.spread = 180.0
	_particulas_sangre.gravity = Vector2(0, 220)
	_particulas_sangre.initial_velocity_min = 120.0
	_particulas_sangre.initial_velocity_max = 320.0
	_particulas_sangre.scale_amount_min = 2.0
	_particulas_sangre.scale_amount_max = 5.0
	_particulas_sangre.color = Color(0.75, 0.02, 0.02, 0.9)
	_particulas_sangre.position = Vector2(576, 324)
	hud.add_child(_particulas_sangre)

func _mostrar_sangre() -> void:
	_tiempo_sangre = 1.2
	if _vigneta_sangre:
		_vigneta_sangre.color = Color(0.55, 0.0, 0.0, 0.45)
	if _particulas_sangre:
		var vp := get_viewport().get_visible_rect().size
		_particulas_sangre.position = vp * 0.5
		_particulas_sangre.restart()
		_particulas_sangre.emitting = true

func _actualizar_sangre(delta: float) -> void:
	if _tiempo_sangre <= 0.0:
		return
	_tiempo_sangre = maxf(0.0, _tiempo_sangre - delta)
	if _vigneta_sangre:
		var a := clampf(_tiempo_sangre / 1.2, 0.0, 1.0) * 0.45
		_vigneta_sangre.color = Color(0.55, 0.0, 0.0, a)

func _al_cambiar_salud(estado: int, _integridad: float) -> void:
	# Golpeado o muerto: suena el golpe en el jugador (SANO no suena).
	if estado >= 1 and jugador and jugador.has_method("reproducir_golpe"):
		jugador.reproducir_golpe()
		_mostrar_sangre()
	# Después de golpearte, la entidad se queda 5s stuneada (no ciega).
	if estado == 1 and enemigo and enemigo.has_method("aplicar_stun"):
		enemigo.aplicar_stun(5.0)
	if estado >= 2 and not juego_bloqueado_por_borrado:
		juego_bloqueado_por_borrado = true
		if jugador:
			jugador.set_physics_process(false)
			jugador.set_process_unhandled_input(false)
		# Animación de muerte: la cámara cae y la criatura se marcha.
		_iniciar_animacion_muerte()
	if lbl_salud == null:
		return
	var textos: Array[String] = ["SANO", "GOLPEADO", "MUERTO"]
	var colores: Array[Color] = [Color(0.4, 1.0, 0.4, 1), Color(1.0, 0.85, 0.2, 1), Color(1.0, 0.3, 0.3, 1)]
	var i: int = clampi(estado, 0, 2)
	lbl_salud.text = textos[i]
	lbl_salud.add_theme_color_override("font_color", colores[i])

# ---------- Sala ----------
# Ahora solo hay un mapa. Sigue siendo aleatorio el objeto y la criatura.
func _sala_actual() -> Node:
	return get_node_or_null("Sala_0")

func _mantener_dentro_sala(pos: Vector3, margen: float = 1.2) -> Vector3:
	# Límites seguros (sala + lobby). Si algo queda fuera/pegado a pared, se mete hacia adentro.
	var min_x := -39.0 + margen
	var max_x := 39.0 - margen
	var min_z := -73.0 + margen
	var max_z := 24.0 - margen
	pos.x = clampf(pos.x, min_x, max_x)
	pos.z = clampf(pos.z, min_z, max_z)
	return pos

func _corregir_objetos_fuera_de_sala() -> void:
	var sala = _sala_actual()
	if sala == null:
		return
	# Solo props generados por código. NUNCA mover muros/estructura de la escena
	# (antes esto empujaba Pared_4 encima de la Salida).
	for nombre in ["MesaObjetos", "FusibleEvento", "CasilleroExtra1", "CasilleroExtra2"]:
		var n := sala.get_node_or_null(nombre)
		if n is Node3D:
			var p: Vector3 = (n as Node3D).global_position
			var p2 := _mantener_dentro_sala(p, 2.0)
			if p2.distance_to(p) > 0.01:
				(n as Node3D).global_position = p2

func _asegurar_casilleros_extra() -> void:
	var sala = _sala_actual()
	if sala == null:
		return
	if sala.get_node_or_null("CasilleroExtra1") != null:
		return
	var posiciones := [Vector3(-10, 0, -30), Vector3(12, 0, -42)]
	var idx := 1
	for pos in posiciones:
		var n := Node3D.new()
		n.name = "CasilleroExtra%d" % idx
		n.position = _mantener_dentro_sala(pos, 1.5)
		n.set_meta("tipo_escondite", "casillero")
		n.add_to_group("escondites")
		sala.add_child(n)

		var body := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(1.2, 2.2, 1.2)
		body.mesh = box
		body.position = Vector3(0, 1.1, 0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.28, 0.29, 0.33, 1.0)
		mat.roughness = 0.85
		mat.metallic = 0.15
		body.material_override = mat
		n.add_child(body)

		var puerta := MeshInstance3D.new()
		var pbox := BoxMesh.new(); pbox.size = Vector3(1.02, 2.0, 0.06)
		puerta.mesh = pbox
		puerta.position = Vector3(0, 1.1, 0.58)
		var mat2 := StandardMaterial3D.new()
		mat2.albedo_color = Color(0.22, 0.23, 0.27, 1.0)
		mat2.roughness = 0.7
		mat2.metallic = 0.2
		puerta.material_override = mat2
		n.add_child(puerta)

		var ranura := MeshInstance3D.new()
		var rbox := BoxMesh.new(); rbox.size = Vector3(0.06, 0.5, 0.02)
		ranura.mesh = rbox
		ranura.position = Vector3(0.35, 1.1, 0.62)
		var mat3 := StandardMaterial3D.new()
		mat3.albedo_color = Color(0.7, 0.7, 0.72, 1.0)
		mat3.metallic = 0.6
		ranura.material_override = mat3
		n.add_child(ranura)

		# Colisión sólida simple (no bloquea entrar porque el jugador desactiva colisión al ocultarse)
		var sb := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(1.2, 2.2, 1.2)
		col.shape = shape
		col.position = Vector3(0, 1.1, 0)
		sb.add_child(col)
		n.add_child(sb)

		idx += 1

func _asegurar_pasillo_corto() -> void:
	var sala = _sala_actual()
	if sala == null or sala.get_node_or_null("PasilloCorto") != null:
		return
	var pasillo := Node3D.new()
	pasillo.name = "PasilloCorto"
	sala.add_child(pasillo)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.16, 0.15, 0.14, 1.0)
	mat.roughness = 0.95
	# Dos paredes laterales cortas entre la puerta (z=12) y la sala (z=7).
	for lado in [-1, 1]:
		var x: float = 1.9 * float(lado)
		var cuerpo := StaticBody3D.new()
		cuerpo.name = "Lado_%s" % ("Izq" if lado < 0 else "Der")
		cuerpo.position = Vector3(x, 2.0, 9.5)
		pasillo.add_child(cuerpo)
		var col := CollisionShape3D.new()
		var forma := BoxShape3D.new()
		forma.size = Vector3(0.2, 4.0, 5.0)
		col.shape = forma
		cuerpo.add_child(col)
		var malla := MeshInstance3D.new()
		var caja := BoxMesh.new()
		caja.size = Vector3(0.2, 4.0, 5.0)
		malla.mesh = caja
		malla.material_override = mat
		cuerpo.add_child(malla)
	# Techo bajo del pasillo
	var techo := StaticBody3D.new()
	techo.name = "Techo"
	techo.position = Vector3(0, 4.0, 9.5)
	pasillo.add_child(techo)
	var col_t := CollisionShape3D.new()
	var forma_t := BoxShape3D.new()
	forma_t.size = Vector3(4.0, 0.2, 5.0)
	col_t.shape = forma_t
	techo.add_child(col_t)
	var malla_t := MeshInstance3D.new()
	var caja_t := BoxMesh.new()
	caja_t.size = Vector3(4.0, 0.2, 5.0)
	malla_t.mesh = caja_t
	malla_t.material_override = mat
	techo.add_child(malla_t)

func _activar_sala(_tipo_criatura: int) -> void:
	_terminales_activos.clear()
	var sala = _sala_actual()
	if sala:
		sala.visible = true
		sala.position = Vector3.ZERO
		sala.set_process(true)
		sala.set_physics_process(true)
		_asegurar_casilleros_extra()
		_asegurar_pasillo_corto()
		_corregir_objetos_fuera_de_sala()
		_sincronizar_enemigo_activo()
		for terminal in sala.find_children("Terminal_*", "", true, false):
			terminal.set_process(true)
			_terminales_activos.append(terminal)
		# Los señuelos también son reparables: entran en la lista de objetivos
		# para que el HUD muestre su progreso y su ayuda contextual.
		for senuelo in sala.find_children("Senuelo_*", "", true, false):
			senuelo.set_process(true)
			_terminales_activos.append(senuelo)
	# 80% de los módulos: todos son iguales, el jugador elige cuáles reparar.
	if gestor_sala:
		var total_modulos := _terminales_activos.size()
		gestor_sala.total_tareas_puzzle = maxi(1, int(ceil(float(total_modulos) * 0.8)))
		gestor_sala.tareas_completadas = 0
		gestor_sala.esta_puzzle_completo = false
		gestor_sala.tarea_puzzle_actualizada.emit(gestor_sala.tareas_completadas, gestor_sala.total_tareas_puzzle)
	_checkpoint_pos = POSICION_EXTERIOR
	_sala_completada = false
	_cargando_caja = false
	_apagar_luz_escondite()
	if visor:
		visor.puede_escanear = false
	_escondite_actual = null
	if gestor_sala:
		gestor_sala.esta_escondido = false
	if _barra_caja:
		_barra_caja.visible = false
		_barra_caja.value = 0.0
	# Fuerza a repintar el HUD de ruido en la sala nueva.
	_nivel_ruido_actual = -1
	_texto_ruido_actual = ""
	_ya_entro = false
	_eleccion_pendiente = false
	_puerta_abierta = false
	_puerta_bloqueada = false
	_objeto_elegido_mesa = false
	_sincronizar_enemigo_activo()
	_limpiar_mesa_objetos()
	_actualizar_visibilidad_hud()
	if jugador:
		jugador.oculto = false
		jugador.set_physics_process(true)
		jugador.global_position = POSICION_EXTERIOR
		_mirar_hacia_mesa()
	if enemigo:
		# Spawn LEJOS del lobby y libre de paredes/objetos.
		enemigo.global_position = _buscar_spawn_entidad()
		enemigo.estado_actual = 0
		enemigo.velocity = Vector3.ZERO
	_aplicar_color_criatura()
	# Los terminales de la sala anterior pueden haber quedado completados.
	for terminal in get_tree().get_nodes_in_group("terminal_datos"):
		if terminal.has_method("reiniciar"):
			terminal.reiniciar()
	if portal_salida and portal_salida.has_method("reiniciar"):
		portal_salida.reiniciar()
	# Las pistas y las marcas de señuelos también se reinician con la sala.
	_pistas_completadas = 0
	_senuelos_completados = 0
	_pista_actual = null
	_mensaje_pista = ""
	_tiempo_mensaje_pista = 0.0
	for pista in _pistas:
		if is_instance_valid(pista) and pista.has_method("reiniciar"):
			pista.reiniciar()
	_limpiar_senuelos_marcados()
	_actualizar_hud_pista(0.0)
	_actualizar_hud_objetivos()
	_actualizar_texto_objeto()

# ---------- Entrada a la sala ----------
func _abrir_selector() -> void:
	# Ya no se usa selector UI: la elección es en la mesa del lobby.
	_preparar_mesa_objetos()

func _limpiar_mesa_objetos() -> void:
	for item in _mesa_items:
		var nodo = item.get("nodo")
		if nodo and is_instance_valid(nodo):
			nodo.get_parent().remove_child(nodo)
			nodo.queue_free()
	_mesa_items.clear()
	var sala = _sala_actual()
	if sala:
		var vieja = sala.get_node_or_null("MesaObjetos")
		if vieja:
			vieja.queue_free()

func _preparar_mesa_objetos() -> void:
	# Crea una mesa simple y 3 objetos elegibles en el lobby.
	# Siempre a un lado del lobby, pegada a pared y lejos de la puerta.
	if not _mesa_items.is_empty():
		return
	var sala = _sala_actual()
	if sala == null:
		return
	var mesa := Node3D.new()
	mesa.name = "MesaObjetos"
	# Más hacia adentro del lobby para no traspasar pared
	mesa.position = _mantener_dentro_sala(Vector3(-2.8, 0, 20.8), 3.0)
	sala.add_child(mesa)

	# Tablero de mesa (más grande para separar objetos y lámpara)
	var tablero := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(4.6, 0.12, 1.4)
	tablero.mesh = box
	tablero.position = Vector3(0, 0.95, 0)
	var mat_mesa := StandardMaterial3D.new()
	mat_mesa.albedo_color = Color(0.36, 0.23, 0.13, 1)
	tablero.material_override = mat_mesa
	mesa.add_child(tablero)
	# Patas
	for p in [Vector3(-2.1,0.45,-0.6), Vector3(2.1,0.45,-0.6), Vector3(-2.1,0.45,0.6), Vector3(2.1,0.45,0.6)]:
		var pata := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.12, 0.9, 0.12)
		pata.mesh = pm
		pata.position = p
		pata.material_override = mat_mesa
		mesa.add_child(pata)

	# Colisión de la mesa
	var sb_mesa := StaticBody3D.new()
	var col_mesa := CollisionShape3D.new()
	var shape_mesa := BoxShape3D.new()
	shape_mesa.size = Vector3(4.6, 1.0, 1.4)
	col_mesa.shape = shape_mesa
	col_mesa.position = Vector3(0, 0.5, 0)
	sb_mesa.add_child(col_mesa)
	mesa.add_child(sb_mesa)

	# Muebles simples alrededor (decoracion, no estorban puerta)
	_agregar_mueble_lobby(mesa, Vector3(-2.1, 0.45, -1.2), Vector3(0.7, 0.9, 0.7), Color(0.28, 0.2, 0.14, 1))
	_agregar_mueble_lobby(mesa, Vector3(2.7, 0.35, 0.2), Vector3(0.9, 0.7, 0.9), Color(0.22, 0.22, 0.24, 1))
	_agregar_mueble_lobby(mesa, Vector3(2.75, 0.85, 0.2), Vector3(0.7, 0.18, 0.7), Color(0.30, 0.22, 0.15, 1))

	# Lampara de lobby (unica luz principal del lobby) - separada de los objetos
	var lampara := Node3D.new()
	lampara.name = "LamparaLobby"
	# Encima de la mesa (tablero a y~1.0)
	lampara.position = Vector3(1.7, 1.0, -0.35)
	mesa.add_child(lampara)
	var base_l := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.12
	bm.bottom_radius = 0.18
	bm.height = 1.2
	base_l.mesh = bm
	base_l.position = Vector3(0, 0.6, 0)
	var mat_l := StandardMaterial3D.new()
	mat_l.albedo_color = Color(0.25, 0.25, 0.27, 1)
	mat_l.metallic = 0.6
	mat_l.roughness = 0.35
	base_l.material_override = mat_l
	lampara.add_child(base_l)
	var pantalla := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 0.18
	sm.bottom_radius = 0.34
	sm.height = 0.34
	pantalla.mesh = sm
	pantalla.position = Vector3(0, 1.32, 0)
	var mat_p := StandardMaterial3D.new()
	mat_p.albedo_color = Color(0.95, 0.9, 0.75, 1)
	mat_p.emission_enabled = true
	mat_p.emission = Color(1.0, 0.88, 0.62, 1)
	mat_p.emission_energy_multiplier = 0.4
	pantalla.material_override = mat_p
	lampara.add_child(pantalla)
	var luz := OmniLight3D.new()
	luz.name = "LuzMesaLobby"
	luz.position = Vector3(0, 1.55, 0)
	luz.light_color = Color(1.0, 0.86, 0.62, 1)
	luz.light_energy = 1.1
	luz.light_indirect_energy = 0.2
	luz.omni_range = 7.5
	luz.omni_attenuation = 1.6
	luz.shadow_enabled = true
	lampara.add_child(luz)

	var nombres := ["Caja musical", "Linterna", "Reloj"]
	var offsets := [ -1.5, -0.45, 0.6 ]
	for i in range(mini(3, _opciones_entrada.size())):
		var tipo: int = int(_opciones_entrada[i])
		var item := Node3D.new()
		item.name = "ObjetoMesa_%d" % i
		item.position = Vector3(offsets[i], 1.18, 0)
		mesa.add_child(item)

		var mesh := MeshInstance3D.new()
		mesh.name = "Mesh"
		mesh.mesh = _mesh_para_objeto(tipo)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = _color_para_objeto(tipo)
		mat.emission_enabled = true
		mat.emission = _color_para_objeto(tipo)
		mat.emission_energy_multiplier = 0.2
		mesh.material_override = mat
		item.add_child(mesh)

		var label := Label3D.new()
		label.name = "Label"
		label.text = "%s\n[E] Elegir" % nombres[tipo]
		label.font_size = 28
		label.position = Vector3(0, 0.45, 0)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate = Color(0.95, 0.95, 0.9, 1)
		item.add_child(label)

		_mesa_items.append({"tipo": tipo, "nodo": item, "label": label, "mesh": mesh})

func _mesh_para_objeto(tipo: int) -> Mesh:
	match tipo:
		0:
			var m := BoxMesh.new()
			m.size = Vector3(0.38, 0.24, 0.28)
			return m
		1:
			var m := CylinderMesh.new()
			m.top_radius = 0.06
			m.bottom_radius = 0.08
			m.height = 0.42
			return m
		_:
			var m := CylinderMesh.new()
			m.top_radius = 0.14
			m.bottom_radius = 0.14
			m.height = 0.05
			return m

func _color_para_objeto(tipo: int) -> Color:
	match tipo:
		0:
			return Color(0.75, 0.45, 0.2, 1)
		1:
			return Color(0.9, 0.9, 0.7, 1)
		_:
			return Color(0.7, 0.8, 0.95, 1)

func _resetear_mesa_objetos() -> void:
	for item in _mesa_items:
		var tipo := int(item.get("tipo", -1))
		var label = item.get("label")
		if label:
			var nombres := {0: "Caja Musical", 1: "Linterna", 2: "Camara/Visor"}
			label.text = "%s\n[E] Elegir" % nombres.get(tipo, "Objeto")
			label.visible = true
			label.modulate = Color(0.95, 0.95, 0.9, 1.0)
		var mesh = item.get("mesh")
		if mesh and mesh.material_override:
			var base := _color_para_objeto(tipo)
			mesh.material_override.albedo_color = base
			mesh.material_override.emission = base
			mesh.material_override.emission_energy_multiplier = 0.8

func _actualizar_mesa_objetos(_delta: float) -> void:
	if _objeto_elegido_mesa or _mesa_items.is_empty() or jugador == null:
		return
	var pos_j: Vector3 = jugador.global_position
	var cam := get_viewport().get_camera_3d()
	var cercano: Dictionary = {}
	var mejor_score := 9999.0
	for item in _mesa_items:
		var nodo = item.get("nodo")
		if nodo == null or not is_instance_valid(nodo):
			continue
		var d: float = pos_j.distance_to(nodo.global_position)
		var label = item.get("label")
		if label:
			label.visible = d < 3.2
		if cam == null or d > 4.0:
			continue
		# "Cruceta encima": detecta el objeto mas cercano al centro de la pantalla.
		var origen := cam.global_position
		var dir := -cam.global_transform.basis.z
		var to_item: Vector3 = nodo.global_position - origen
		var along := to_item.dot(dir)
		if along <= 0.1:
			continue
		var closest: Vector3 = origen + dir * along
		var dist_ray: float = closest.distance_to(nodo.global_position)
		if dist_ray < 0.35 and along < 4.5:
			var score := dist_ray + along * 0.02
			if score < mejor_score:
				mejor_score = score
				cercano = item
	# resaltar objeto apuntado por la cruceta
	for item in _mesa_items:
		var mesh = item.get("mesh")
		if mesh and mesh.material_override:
			var base: Color = _color_para_objeto(int(item.get("tipo", 0)))
			var sel: bool = (item == cercano)
			mesh.material_override.emission_energy_multiplier = 2.2 if sel else 0.2
			mesh.material_override.albedo_color = base.lightened(0.35) if sel else base
		var label = item.get("label")
		if label and item == cercano:
			label.modulate = Color(1.0, 1.0, 0.85, 1.0)
		elif label:
			label.modulate = Color(0.95, 0.95, 0.9, 1.0)
	if cercano.is_empty():
		return
	if Input.is_action_just_pressed("interactuar"):
		_elegir_objeto_mesa(int(cercano.get("tipo", 0)))

func _elegir_objeto_mesa(tipo_objeto: int) -> void:
	if _objeto_elegido_mesa:
		return
	_objeto_elegido_mesa = true
	var indice: int = _opciones_entrada.find(tipo_objeto)
	if gestor_sala and indice >= 0:
		gestor_sala.elegir_objeto_inicio_sala(indice)
	# Ocultar/no intercambiables: se dejan visibles pero sin interacción.
	for item in _mesa_items:
		var label = item.get("label")
		var t := int(item.get("tipo", -1))
		if label:
			label.text = "Elegido" if t == tipo_objeto else "Bloqueado"
		var mesh = item.get("mesh")
		if mesh and mesh.material_override and t != tipo_objeto:
			mesh.material_override.emission_energy_multiplier = 0.0
			mesh.material_override.albedo_color = Color(0.25, 0.25, 0.25, 1)
	_sincronizar_objeto()
	var txt_obj := _sala_actual().get_node_or_null("TextoTomaObjeto") if _sala_actual() else null
	if txt_obj:
		txt_obj.visible = false
	_mostrar_mensaje_puerta("Objeto elegido. Acércate a la puerta y pulsa E.")

func _mostrar_mensaje_puerta(texto: String) -> void:
	_mensaje_pista = texto
	_tiempo_mensaje_pista = 3.0
	_actualizar_hud_pista(0.0)

func _al_elegir_objeto_entrada(tipo_objeto: int) -> void:
	# Compatibilidad: si algo llama al selector viejo, redirige.
	_elegir_objeto_mesa(tipo_objeto)

# Solo el objeto elegido est� activo: los dem�s no responden ni se ven.
func _mantener_enemigo_en_sala() -> void:
	if enemigo == null or not is_instance_valid(enemigo):
		return
	var p: Vector3 = enemigo.global_position
	# Antes de entrar: confinada a la zona profunda (nunca cerca del lobby).
	# Después: dentro de la sala, sin pasar al pasillo de entrada.
	var limite_z := 4.0 if _ya_entro else -25.0
	var corregido := _mantener_dentro_sala(p, 2.0)
	if corregido.z > limite_z:
		corregido.z = limite_z
	if corregido.distance_to(p) > 0.05:
		enemigo.global_position = corregido

func _mirar_hacia_mesa() -> void:
	if jugador == null:
		return
	var mesa_pos: Vector3 = Vector3(-2.8, jugador.global_position.y, 20.8)
	var dir: Vector3 = mesa_pos - jugador.global_position
	dir.y = 0.0
	if dir.length() > 0.1:
		jugador.rotation.y = atan2(-dir.x, -dir.z)

func _buscar_spawn_entidad() -> Vector3:
	# Busca un punto LEJOS del lobby y realmente libre (cápsula completa, sin paredes/objetos).
	var espacio := get_world_3d().direct_space_state if is_inside_tree() else null
	var libres: Array[Vector3] = []
	for z in range(-68, -26, 6):
		for x in range(-34, 35, 6):
			var p := _mantener_dentro_sala(Vector3(float(x), 1.2, float(z)), 3.0)
			if p.z > -25.0:
				continue
			if espacio == null:
				libres.append(p)
				continue
			var forma := CapsuleShape3D.new()
			forma.radius = 0.55
			forma.height = 3.5
			var consulta := PhysicsShapeQueryParameters3D.new()
			consulta.shape = forma
			# La cápsula real de la entidad está centrada a +0.65 sobre el origen.
			consulta.transform = Transform3D(Basis(), p + Vector3(0, 0.65, 0))
			consulta.collision_mask = 0xFFFFFFFF
			if enemigo is CollisionObject3D:
				consulta.exclude = [(enemigo as CollisionObject3D).get_rid()]
			if espacio.intersect_shape(consulta, 1).is_empty():
				libres.append(p)
	if libres.is_empty():
		return _mantener_dentro_sala(Vector3(0, 1.2, -58), 3.0)
	libres.shuffle()
	return libres[0]

func _sincronizar_enemigo_activo() -> void:
	if enemigo == null:
		return
	# Activa siempre (patrulla) salvo game over; se la confina lejos del lobby aparte.
	var activo := not juego_bloqueado_por_borrado
	enemigo.visible = activo
	enemigo.set_physics_process(activo)
	enemigo.set_process(activo)
	if not activo:
		enemigo.velocity = Vector3.ZERO

func _crear_modelo_caja_mano() -> void:
	if _modelo_caja_mano != null and is_instance_valid(_modelo_caja_mano):
		return
	if caja_musical == null or not is_instance_valid(caja_musical):
		return
	var modelo_mundo := caja_musical.get_node_or_null("ModeloCaja")
	if modelo_mundo == null:
		return
	var cam := get_node_or_null("Jugador/Cabeza/Camera3D")
	if cam == null:
		return
	_modelo_caja_mano = modelo_mundo.duplicate(Node.DUPLICATE_USE_INSTANTIATION) as Node3D
	if _modelo_caja_mano == null:
		return
	_modelo_caja_mano.name = "ModeloCajaMano"
	_modelo_caja_mano.scale = Vector3(0.5, 0.5, 0.5)
	_modelo_caja_mano.position = Vector3(0.24, -0.28, -0.48)
	# Girada 90°: el lado izquierdo (manivela) mira a la cámara y el giro de la
	# perilla se ve de frente (círculo completo), no de canto.
	_modelo_caja_mano.rotation_degrees = Vector3(8, 90, 0)
	_modelo_caja_mano.visible = false
	cam.add_child(_modelo_caja_mano)
	_manivela_mano = _modelo_caja_mano.get_node_or_null("Manivela") as Node3D
	_tapa_mano = _modelo_caja_mano.get_node_or_null("BisagraTapa") as Node3D
	_caja_mano_pos_base = _modelo_caja_mano.position
	_caja_mano_rot_base = _modelo_caja_mano.rotation
	_caja_mano_lista_base = true

func _actualizar_caja_mano(delta: float, tipo: int, con_camara: bool) -> void:
	if _modelo_caja_mano == null or not is_instance_valid(_modelo_caja_mano):
		_crear_modelo_caja_mano()
		if _modelo_caja_mano == null:
			return
	var visible_obj: bool = tipo == 0 and _ya_entro and not con_camara and jugador != null and not bool(jugador.oculto)
	var en_mano: bool = caja_musical != null and is_instance_valid(caja_musical) and int(caja_musical.estado_caja) == 0
	_modelo_caja_mano.visible = visible_obj and en_mano
	if not _modelo_caja_mano.visible:
		return
	var cargando: bool = Input.is_action_pressed("accion_principal")
	var pos_obj: Vector3 = _caja_mano_pos_base if cargando else (_caja_mano_pos_base + Vector3(0.04, -0.28, 0.10))
	var rot_obj: Vector3 = _caja_mano_rot_base if cargando else (_caja_mano_rot_base + Vector3(deg_to_rad(24.0), deg_to_rad(-10.0), deg_to_rad(10.0)))
	var vel_lerp: float = 11.0 * delta
	_modelo_caja_mano.position = _modelo_caja_mano.position.lerp(pos_obj, clampf(vel_lerp, 0.0, 1.0))
	_modelo_caja_mano.rotation = _modelo_caja_mano.rotation.lerp(rot_obj, clampf(vel_lerp, 0.0, 1.0))
	# Manivela: gira rápido mientras se recarga; la tapa se entreabre.
	if _manivela_mano:
		_manivela_mano.rotation.x += delta * (14.0 if cargando else 1.2)
	if _tapa_mano:
		var angulo: float = deg_to_rad(28.0) if cargando else 0.0
		_tapa_mano.rotation.x = lerp(_tapa_mano.rotation.x, angulo, clampf(delta * 8.0, 0.0, 1.0))

func _sincronizar_objeto() -> void:
	if gestor_sala == null:
		return
	var tipo: int = int(gestor_sala.objeto_actual)
	_cargando_caja = false
	if _barra_caja:
		_barra_caja.visible = false
		_barra_caja.value = 0.0
	var en_sala := _ya_entro
	if modelo_linterna:
		modelo_linterna.visible = en_sala and (tipo == 1)
	if linterna:
		linterna.reiniciar()
		linterna.set_process(en_sala and tipo == 1)
		if tipo != 1:
			linterna.apuntar(false)
	if caja_musical:
		# reiniciar tambien apaga la musica si la caja estaba sonando.
		caja_musical.reiniciar()
		caja_musical.set_process(en_sala and tipo == 0)
		caja_musical.visible = en_sala and (tipo == 0)
	if _modelo_reloj:
		_modelo_reloj.visible = en_sala and (tipo == 2)
		if tipo != 2:
			_modelo_reloj.position = _reloj_pos_baja
			_modelo_reloj.rotation = _reloj_rot_baja
	if tipo != 2:
		_reloj_usando = false
		_reloj_anim_t = 0.0
		_croquis_visible = false
		_actualizar_croquis_reloj()
	_actualizar_texto_objeto()


func _crear_osciloscopio() -> void:
	var hud := get_node_or_null("HUD")
	if hud == null or (_osciloscopio and is_instance_valid(_osciloscopio)):
		return
	var cont := Control.new()
	cont.name = "ContOsciloscopio"
	cont.anchor_left = 0.0
	cont.anchor_top = 0.0
	cont.anchor_right = 0.0
	cont.anchor_bottom = 0.0
	cont.offset_left = 16.0
	cont.offset_top = 16.0
	cont.offset_right = 196.0
	cont.offset_bottom = 76.0
	cont.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(cont)

	var fondo := ColorRect.new()
	fondo.name = "FondoOsciloscopio"
	fondo.color = Color(0.02,0.04,0.05,0.45)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cont.add_child(fondo)

	_osciloscopio = Line2D.new()
	_osciloscopio.name = "Osciloscopio"
	_osciloscopio.position = Vector2(4, 36)
	_osciloscopio.width = 2.0
	_osciloscopio.default_color = Color(0.3, 1.0, 0.5, 0.9)
	_osciloscopio.antialiased = true
	for i in range(40):
		_osciloscopio.add_point(Vector2(i * 4.2, 0))
	cont.add_child(_osciloscopio)
	# asegurar que lbl_salud se vea en lobby
	if lbl_salud:
		lbl_salud.visible = true
		lbl_salud.anchor_left = 0.0
		lbl_salud.anchor_top = 0.0
		lbl_salud.anchor_right = 0.0
		lbl_salud.anchor_bottom = 0.0
		lbl_salud.offset_left = 20.0
		lbl_salud.offset_top = 82.0
		lbl_salud.offset_right = 220.0
		lbl_salud.offset_bottom = 110.0

func _iniciar_fade_lobby() -> void:
	var hud := get_node_or_null("HUD")
	if hud == null:
		return
	var f := ColorRect.new()
	f.name = "FadeLobby"
	f.color = Color(0,0,0,1)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	f.offset_left = 0; f.offset_top = 0; f.offset_right = 0; f.offset_bottom = 0
	hud.add_child(f)
	var tw := create_tween()
	tw.tween_property(f, "color:a", 0.0, 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func():
		if is_instance_valid(f):
			f.queue_free()
	)

func _crear_texto_toma_objeto() -> void:
	var sala = _sala_actual()
	if sala == null or sala.get_node_or_null("TextoTomaObjeto") != null:
		return
	var n := Node3D.new()
	n.name = "TextoTomaObjeto"
	# Detrás de la mesa, cerca de la pared del lobby (visible, sin traspasar)
	n.position = _mantener_dentro_sala(Vector3(-2.8, 2.15, 22.8), 1.2)
	n.rotation_degrees = Vector3(0, 180, 0)
	sala.add_child(n)
	var lbl := Label3D.new()
	lbl.text = "AGARRA UN OBJETO\n↓"
	lbl.font_size = 44
	lbl.modulate = Color(0.85, 0.12, 0.12, 1)
	lbl.outline_modulate = Color(0,0,0,1)
	lbl.outline_size = 10
	lbl.no_depth_test = false
	n.add_child(lbl)

func _configurar_reflejos_sala() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam and cam.environment:
		# SSR solo en Forward+ (no Compatibility)
		if not (typeof(GestorGraficos) != TYPE_NIL and GestorGraficos.has_method("es_modo_compatible") and GestorGraficos.es_modo_compatible()):
			cam.environment.ssr_enabled = true
	# asegurar ReflectionProbe en sala
	var sala = _sala_actual()
	if sala and sala.get_node_or_null("ReflectionProbeSala") == null:
		var rp := ReflectionProbe.new()
		rp.name = "ReflectionProbeSala"
		rp.size = Vector3(90, 20, 110)
		rp.position = Vector3(0, 3, -20)
		rp.box_projection = true
		rp.interior = true
		sala.add_child(rp)

func _mk_hud_parte(w: float, h: float, c: Color) -> ColorRect:
	var r := ColorRect.new()
	r.size = Vector2(w, h)
	r.color = c
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hud_persona.add_child(r)
	return r

func _preparar_hud_personaje() -> void:
	var hud := get_node_or_null("HUD")
	if hud == null or (_hud_persona and is_instance_valid(_hud_persona)):
		return
	_hud_persona = Control.new()
	_hud_persona.name = "HudPersona"
	_hud_persona.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_hud_persona)
	# Pixel-art simple (bloques) - blanco
	var c := Color(1, 1, 1, 1)
	_hud_p_head = _mk_hud_parte(6,6, c)
	_hud_p_body = _mk_hud_parte(6,8, c)
	_hud_p_arm_l = _mk_hud_parte(2,6, c)
	_hud_p_arm_r = _mk_hud_parte(2,6, c)
	_hud_p_leg_l = _mk_hud_parte(2,6, c)
	_hud_p_leg_r = _mk_hud_parte(2,6, c)

func _actualizar_hud_personaje(delta: float) -> void:
	if _hud_persona == null or not is_instance_valid(_hud_persona) or jugador == null:
		return
	_hud_p_t += delta
	var moviendo: bool = Vector2(jugador.velocity.x, jugador.velocity.z).length() > 0.2 and jugador.is_on_floor()
	var agachado := bool(jugador.get("agachado_actual"))
	var corriendo: bool = moviendo and Input.is_action_pressed("correr") and not agachado
	var vel := 12.0 if corriendo else (7.0 if moviendo else 2.0)
	var paso := 3.5 if corriendo else (2.0 if moviendo else 0.0)
	var bob := 0.0
	if moviendo:
		bob = -2.0 if (corriendo and int(floor(_hud_p_t * vel)) % 2 == 0) else (-1.0 if int(floor(_hud_p_t * vel)) % 2 == 0 else 0.0)
	elif int(floor(_hud_p_t * 2.0)) % 2 == 0:
		bob = -1.0
	else:
		bob = 0.0
	var base := Vector2(0,0)
	var cuerpo_y := 8.0 + (5.0 if agachado else 0.0) + bob
	var cabeza_y := cuerpo_y - 7.0
	var swing := 0.0
	if moviendo:
		swing = paso if int(floor(_hud_p_t * vel)) % 2 == 0 else -paso
	# pose base
	_hud_p_head.position = base + Vector2(1, cabeza_y)
	_hud_p_body.position = base + Vector2(1, cuerpo_y)
	_hud_p_arm_l.position = base + Vector2(-1, cuerpo_y + 1 + swing)
	_hud_p_arm_r.position = base + Vector2(7, cuerpo_y + 1 - swing)
	_hud_p_leg_l.position = base + Vector2(1, cuerpo_y + 8 + swing)
	_hud_p_leg_r.position = base + Vector2(5, cuerpo_y + 8 - swing)

	if agachado:
		# Agachado: más bajo y compacto
		_hud_p_body.size = Vector2(6,5)
		_hud_p_head.size = Vector2(6,5)
		_hud_p_leg_l.size = Vector2(2,3)
		_hud_p_leg_r.size = Vector2(2,3)
		_hud_p_arm_l.size = Vector2(2,4)
		_hud_p_arm_r.size = Vector2(2,4)
		_hud_p_head.position = base + Vector2(1, cuerpo_y - 5.0)
		_hud_p_arm_l.position = base + Vector2(-1, cuerpo_y + 2)
		_hud_p_arm_r.position = base + Vector2(7, cuerpo_y + 2)
		_hud_p_leg_l.position = base + Vector2(1, cuerpo_y + 5)
		_hud_p_leg_r.position = base + Vector2(5, cuerpo_y + 5)
	elif corriendo:
		# Corriendo: más inclinado y con zancada grande
		_hud_p_body.size = Vector2(6,8)
		_hud_p_head.size = Vector2(6,6)
		_hud_p_leg_l.size = Vector2(2,7)
		_hud_p_leg_r.size = Vector2(2,7)
		_hud_p_arm_l.size = Vector2(2,7)
		_hud_p_arm_r.size = Vector2(2,7)
		_hud_p_head.position = base + Vector2(2, cabeza_y)
		_hud_p_body.position = base + Vector2(2, cuerpo_y)
		_hud_p_arm_l.position = base + Vector2(-1, cuerpo_y + swing * 0.5)
		_hud_p_arm_r.position = base + Vector2(7, cuerpo_y - swing * 0.5)
		_hud_p_leg_l.position = base + Vector2(1, cuerpo_y + 8 + swing)
		_hud_p_leg_r.position = base + Vector2(5, cuerpo_y + 8 - swing)
	elif moviendo:
		# Caminando: swing medio
		_hud_p_body.size = Vector2(6,8)
		_hud_p_head.size = Vector2(6,6)
		_hud_p_leg_l.size = Vector2(2,6)
		_hud_p_leg_r.size = Vector2(2,6)
		_hud_p_arm_l.size = Vector2(2,6)
		_hud_p_arm_r.size = Vector2(2,6)
	else:
		# Quieto: erguido, respiración suave
		_hud_p_body.size = Vector2(6,8)
		_hud_p_head.size = Vector2(6,6)
		_hud_p_leg_l.size = Vector2(2,6)
		_hud_p_leg_r.size = Vector2(2,6)
		_hud_p_arm_l.size = Vector2(2,6)
		_hud_p_arm_r.size = Vector2(2,6)
		_hud_p_arm_l.position = base + Vector2(-1, cuerpo_y + 1)
		_hud_p_arm_r.position = base + Vector2(7, cuerpo_y + 1)
		_hud_p_leg_l.position = base + Vector2(1, cuerpo_y + 8)
		_hud_p_leg_r.position = base + Vector2(5, cuerpo_y + 8)

	# Muñeco totalmente blanco (con leve diferencia de brillo por estado)
	var c := Color(1.0, 1.0, 1.0, 1.0)
	if corriendo:
		c = Color(1.0, 1.0, 1.0, 1.0)
	elif agachado:
		c = Color(0.85, 0.85, 0.85, 1.0)
	elif moviendo:
		c = Color(0.95, 0.95, 0.95, 1.0)
	else:
		c = Color(0.9, 0.9, 0.9, 1.0)
	_hud_p_head.color = Color(1,1,1,1)
	_hud_p_body.color = c
	_hud_p_arm_l.color = c
	_hud_p_arm_r.color = c
	_hud_p_leg_l.color = c
	_hud_p_leg_r.color = c

func _normalizar_layout_hud() -> void:
	var hud := get_node_or_null("HUD")
	if hud == null:
		return
	# Layout HUD (anclado, compatible con resoluciones)
	# Bloque salud/osciloscopio/ruido: inferior izquierda, subido para no tapar objetivos
	var base_left := 24.0
	var base_bottom := -140.0
	var fondo = hud.get_node_or_null("FondoHUD")
	if fondo and fondo is Control:
		fondo.anchor_left = 0.0; fondo.anchor_top = 1.0; fondo.anchor_right = 0.0; fondo.anchor_bottom = 1.0
		fondo.offset_left = base_left - 8.0
		fondo.offset_top = base_bottom - 126.0
		fondo.offset_right = base_left + 250.0
		fondo.offset_bottom = base_bottom + 6.0
		fondo.color = Color(0.02, 0.03, 0.03, 0.28)

	var cont_osc = hud.get_node_or_null("ContOsciloscopio")
	if cont_osc and cont_osc is Control:
		cont_osc.anchor_left = 0.0; cont_osc.anchor_top = 1.0; cont_osc.anchor_right = 0.0; cont_osc.anchor_bottom = 1.0
		cont_osc.offset_left = base_left
		cont_osc.offset_top = base_bottom - 118.0
		cont_osc.offset_right = base_left + 180.0
		cont_osc.offset_bottom = base_bottom - 62.0

	if _hud_persona and is_instance_valid(_hud_persona):
		_hud_persona.anchor_left = 0.0
		_hud_persona.anchor_top = 1.0
		_hud_persona.anchor_right = 0.0
		_hud_persona.anchor_bottom = 1.0
		_hud_persona.offset_left = base_left + 188.0
		_hud_persona.offset_top = base_bottom - 118.0
		_hud_persona.offset_right = base_left + 236.0
		_hud_persona.offset_bottom = base_bottom - 58.0
		_hud_persona.scale = Vector2(1.7, 1.7)

	if lbl_salud and is_instance_valid(lbl_salud):
		lbl_salud.anchor_left = 0.0
		lbl_salud.anchor_top = 1.0
		lbl_salud.anchor_right = 0.0
		lbl_salud.anchor_bottom = 1.0
		lbl_salud.offset_left = base_left
		lbl_salud.offset_top = base_bottom - 52.0
		lbl_salud.offset_right = base_left + 180.0
		lbl_salud.offset_bottom = base_bottom - 28.0

	if lbl_salud:
		lbl_salud.visible = true
		lbl_salud.anchor_left = 0.0; lbl_salud.anchor_top = 1.0; lbl_salud.anchor_right = 0.0; lbl_salud.anchor_bottom = 1.0
		lbl_salud.offset_left = base_left + 4.0
		lbl_salud.offset_top = base_bottom - 56.0
		lbl_salud.offset_right = base_left + 200.0
		lbl_salud.offset_bottom = base_bottom - 34.0
		lbl_salud.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		lbl_salud.add_theme_font_size_override("font_size", 16)

	if lbl_ruido:
		lbl_ruido.anchor_left = 0.0; lbl_ruido.anchor_top = 1.0; lbl_ruido.anchor_right = 0.0; lbl_ruido.anchor_bottom = 1.0
		lbl_ruido.offset_left = base_left + 4.0
		lbl_ruido.offset_top = base_bottom - 30.0
		lbl_ruido.offset_right = base_left + 240.0
		lbl_ruido.offset_bottom = base_bottom - 8.0
		lbl_ruido.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		lbl_ruido.add_theme_font_size_override("font_size", 14)

	# El HUD de objeto principal es el estilo DBH abajo-derecha; ocultamos duplicado texto
	if lbl_objeto:
		lbl_objeto.visible = false

	# Tiempo: pequeño arriba derecha (no estorba)
	if lbl_tiempo:
		lbl_tiempo.anchor_left = 1.0; lbl_tiempo.anchor_top = 0.0; lbl_tiempo.anchor_right = 1.0; lbl_tiempo.anchor_bottom = 0.0
		lbl_tiempo.offset_left = -140.0; lbl_tiempo.offset_top = 14.0; lbl_tiempo.offset_right = -18.0; lbl_tiempo.offset_bottom = 38.0
		lbl_tiempo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		lbl_tiempo.add_theme_font_size_override("font_size", 16)

	# Personaje animado (estado de movimiento, pixel art)
	_preparar_hud_personaje()
	if _hud_persona and is_instance_valid(_hud_persona):
		_hud_persona.anchor_left = 0.0
		_hud_persona.anchor_top = 1.0
		_hud_persona.anchor_right = 0.0
		_hud_persona.anchor_bottom = 1.0
		_hud_persona.offset_left = base_left + 190.0
		_hud_persona.offset_top = base_bottom - 108.0
		_hud_persona.offset_right = base_left + 230.0
		_hud_persona.offset_bottom = base_bottom - 70.0

func _aplicar_ajustes_calidad() -> void:
	var sombras := true
	var reflejos := true
	if typeof(GestorGraficos) != TYPE_NIL:
		if GestorGraficos.has_method("obtener_sombras"): sombras = GestorGraficos.obtener_sombras()
		if GestorGraficos.has_method("obtener_reflejos"): reflejos = GestorGraficos.obtener_reflejos()
	# sombras en luces
	for n in get_tree().get_nodes_in_group(""):
		pass
	# aplicar globalmente a luces conocidas
	for l in find_children("*", "Light3D", true, false):
		(l as Light3D).shadow_enabled = sombras
	# reflejos SSR / reflection probes
	var cam := get_viewport().get_camera_3d()
	if cam and cam.environment:
		cam.environment.ssr_enabled = reflejos and not GestorGraficos.es_modo_compatible()
	for rp in find_children("*", "ReflectionProbe", true, false):
		(rp as ReflectionProbe).visible = reflejos
	# auto ajuste simple
	if Engine.get_frames_per_second() > 0 and Engine.get_frames_per_second() < 35:
		if sombras:
			sombras = false
			for l2 in find_children("*", "Light3D", true, false):
				(l2 as Light3D).shadow_enabled = false

func _mostrar_mensaje_escapa() -> void:
	var hud := get_node_or_null("HUD")
	if hud == null:
		return
	if _lbl_escapa == null or not is_instance_valid(_lbl_escapa):
		_lbl_escapa = Label.new()
		_lbl_escapa.name = "LblEscapa"
		_lbl_escapa.anchor_left = 0.0
		_lbl_escapa.anchor_right = 1.0
		_lbl_escapa.anchor_top = 0.2
		_lbl_escapa.anchor_bottom = 0.35
		_lbl_escapa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_lbl_escapa.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_lbl_escapa.add_theme_font_size_override("font_size", 64)
		_lbl_escapa.add_theme_color_override("font_color", Color(1.0, 0.95, 0.9, 1.0))
		_lbl_escapa.add_theme_constant_override("outline_size", 6)
		_lbl_escapa.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hud.add_child(_lbl_escapa)
	var total := 300.0
	if gestor_sala and "tiempo_limite_sala" in gestor_sala:
		total = float(gestor_sala.tiempo_limite_sala)
	var mins := int(floor(total / 60.0))
	var secs := int(int(total) % 60)
	_lbl_escapa.text = "ESCAPA  %d:%02d" % [mins, secs]
	_lbl_escapa.modulate = Color(1,1,1,1)
	_lbl_escapa.visible = true
	_tiempo_msg_escapa = 2.5

func _actualizar_mensaje_escapa(delta: float) -> void:
	if _lbl_escapa == null or not is_instance_valid(_lbl_escapa) or not _lbl_escapa.visible:
		return
	_tiempo_msg_escapa -= delta
	if _tiempo_msg_escapa <= 0.8:
		_lbl_escapa.modulate.a = maxf(0.0, _tiempo_msg_escapa / 0.8)
	if _tiempo_msg_escapa <= 0.0:
		_lbl_escapa.visible = false

func _actualizar_osciloscopio(delta: float) -> void:
	if _osciloscopio == null or not is_instance_valid(_osciloscopio):
		return
	_tiempo_osciloscopio += delta
	var herido := gestor != null and int(gestor.estado_salud) != 0
	var cerca := false
	var persecucion := false
	if jugador and enemigo and is_instance_valid(enemigo):
		cerca = jugador.global_position.distance_to(enemigo.global_position) < 12.0
		persecucion = ("estado_actual" in enemigo and int(enemigo.estado_actual) == 2) or ("jugador_visto" in enemigo and bool(enemigo.jugador_visto))

	var bpm := 72.0
	var amp := 5.0
	var color := Color(0.3, 1.0, 0.5, 0.9) # normal
	if persecucion and herido:
		bpm = 165.0; amp = 18.0; color = Color(1.0, 0.2, 0.15, 0.98)
	elif persecucion:
		bpm = 145.0; amp = 15.0; color = Color(1.0, 0.35, 0.2, 0.96)
	elif herido and cerca:
		bpm = 135.0; amp = 14.0; color = Color(1.0, 0.45, 0.2, 0.95)
	elif herido:
		bpm = 110.0; amp = 10.0; color = Color(1.0, 0.8, 0.2, 0.95)
	elif cerca:
		bpm = 105.0; amp = 9.0; color = Color(0.45, 0.95, 1.0, 0.95)

	_osciloscopio.default_color = color
	var freq := bpm / 60.0
	for i in range(_osciloscopio.get_point_count()):
		var x := i * 4.2
		var t := _tiempo_osciloscopio * freq + float(i) * 0.08
		# pulso tipo latido (pico + pequeña réplica)
		var fase := fposmod(t, 1.0)
		var y := 0.0
		if fase < 0.08:
			y = -amp
		elif fase < 0.16:
			y = amp * 0.85
		elif fase < 0.24:
			y = -amp * 0.25
		elif fase < 0.40:
			y = amp * 0.18
		else:
			y = sin(t * TAU) * (amp * 0.08)
		_osciloscopio.set_point_position(i, Vector2(x, y))

func _crear_nota_instrucciones() -> void:
	var sala = _sala_actual()
	if sala == null:
		return
	if _nota_lobby_node and is_instance_valid(_nota_lobby_node):
		return
	_nota_lobby_node = Node3D.new()
	_nota_lobby_node.name = "NotaInstrucciones"
	# Al lado de la mesa, en la pared izquierda del lobby.
	_nota_lobby_node.position = Vector3(-6.05, 2.45, 20.4)
	_nota_lobby_node.rotation_degrees = Vector3(0, 90, 0)
	sala.add_child(_nota_lobby_node)

	# Solo texto en la pared (sin papel flotando)
	_nota_papel_mesh = null
	_nota_lobby_label = Label3D.new()
	_nota_lobby_label.font_size = 42
	_nota_lobby_label.modulate = Color(0.85, 0.82, 0.75, 1)
	_nota_lobby_label.outline_modulate = Color(0,0,0,1)
	_nota_lobby_label.outline_size = 8
	_nota_lobby_label.position = Vector3(0, 0, 0.01)
	_nota_lobby_node.add_child(_nota_lobby_label)
	_actualizar_texto_nota_dinamico(true)

func _texto_instrucciones_dinamico() -> String:
	var usar = "Clic Der"
	var reparar = "Clic Izq"
	var interactuar = "E"
	var correr = "Shift"
	var agacharse = "Ctrl"
	var camara = "Q"
	var saltar = "Espacio"
	if typeof(GestorAjustes) != TYPE_NIL:
		usar = GestorAjustes.icono("accion_principal")
		reparar = GestorAjustes.icono("accion_secundaria")
		interactuar = GestorAjustes.icono("interactuar")
		correr = GestorAjustes.icono("correr")
		agacharse = GestorAjustes.icono("agacharse")
		camara = GestorAjustes.icono("camara")
		# saltar/esconderse: usa acción "saltar" si existe en icono, si no fallback
		if GestorAjustes.has_method("icono"):
			var s = GestorAjustes.icono("saltar")
			if s != "SALTAR":
				saltar = s
	return "INSTRUCCIONES\n\nWASD  Mover\n%s  Correr   |   %s  Agacharse\n%s  Cámara/Visor\n%s  Usar objeto\n%s  Reparar / Confirmar\n%s  Interactuar\n%s  Esconderse / Salir\n\nObjetivo: repara módulos y abre la salida" % [correr, agacharse, camara, usar, reparar, interactuar, saltar]

func _actualizar_texto_nota_dinamico(forzar: bool = false) -> void:
	if _nota_lobby_label == null or not is_instance_valid(_nota_lobby_label):
		return
	if _nota_quemandose:
		return
	var txt := _texto_instrucciones_dinamico()
	if forzar or _nota_lobby_label.text != txt:
		_nota_lobby_label.text = txt

func _quemar_nota_instrucciones() -> void:
	if _nota_lobby_node == null or not is_instance_valid(_nota_lobby_node) or _nota_quemandose:
		return
	_nota_quemandose = true
	var tw := create_tween()
	tw.set_parallel(true)
	if _nota_papel_mesh and is_instance_valid(_nota_papel_mesh):
		var mat := _nota_papel_mesh.material_override as StandardMaterial3D
		if mat:
			mat = mat.duplicate()
			_nota_papel_mesh.material_override = mat
			mat.emission_enabled = true
			tw.tween_property(mat, "albedo_color", Color(0.15, 0.08, 0.05, 1.0), 0.35)
			tw.tween_property(mat, "emission", Color(1.0, 0.35, 0.05, 1.0), 0.2)
			tw.tween_property(mat, "emission_energy_multiplier", 3.0, 0.2)
			tw.tween_property(mat, "emission_energy_multiplier", 0.0, 0.6).set_delay(0.2)
			tw.tween_property(mat, "albedo_color", Color(0.05, 0.04, 0.04, 0.0), 0.8).set_delay(0.35)
	if _nota_lobby_label and is_instance_valid(_nota_lobby_label):
		tw.tween_property(_nota_lobby_label, "modulate", Color(0.1,0.05,0.03,0.0), 0.35)
	tw.tween_property(_nota_lobby_node, "scale", Vector3(1.0, 0.1, 1.0), 0.9).set_delay(0.2)
	tw.tween_property(_nota_lobby_node, "position:y", _nota_lobby_node.position.y - 0.25, 0.9).set_delay(0.2)
	tw.set_parallel(false)
	tw.tween_callback(func():
		if _nota_lobby_node and is_instance_valid(_nota_lobby_node):
			_nota_lobby_node.visible = false
	)

func _asegurar_barra_leer_nota() -> void:
	if _barra_leer_nota != null and is_instance_valid(_barra_leer_nota):
		return
	var hud := get_node_or_null("HUD")
	if hud == null:
		return
	_lbl_leer_nota = Label.new()
	_lbl_leer_nota.name = "LblLeerNota"
	_lbl_leer_nota.text = "Leyendo instrucciones..."
	_lbl_leer_nota.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_leer_nota.anchor_left = 0.5
	_lbl_leer_nota.anchor_right = 0.5
	_lbl_leer_nota.anchor_top = 0.5
	_lbl_leer_nota.anchor_bottom = 0.5
	_lbl_leer_nota.offset_left = -140
	_lbl_leer_nota.offset_right = 140
	_lbl_leer_nota.offset_top = 28
	_lbl_leer_nota.offset_bottom = 50
	_lbl_leer_nota.add_theme_font_size_override("font_size", 16)
	_lbl_leer_nota.visible = false
	hud.add_child(_lbl_leer_nota)

	_barra_leer_nota = ProgressBar.new()
	_barra_leer_nota.name = "BarraLeerNota"
	_barra_leer_nota.min_value = 0.0
	_barra_leer_nota.max_value = 1.0
	_barra_leer_nota.value = 0.0
	_barra_leer_nota.show_percentage = false
	_barra_leer_nota.anchor_left = 0.5
	_barra_leer_nota.anchor_right = 0.5
	_barra_leer_nota.anchor_top = 0.5
	_barra_leer_nota.anchor_bottom = 0.5
	_barra_leer_nota.offset_left = -160
	_barra_leer_nota.offset_right = 160
	_barra_leer_nota.offset_top = 54
	_barra_leer_nota.offset_bottom = 72
	_barra_leer_nota.visible = false
	hud.add_child(_barra_leer_nota)

func _actualizar_barra_leer_nota(visible_barra: bool) -> void:
	if _barra_leer_nota and is_instance_valid(_barra_leer_nota):
		_barra_leer_nota.visible = visible_barra
		_barra_leer_nota.value = _nota_leyendo_progreso
	if _lbl_leer_nota and is_instance_valid(_lbl_leer_nota):
		_lbl_leer_nota.visible = visible_barra
	if not visible_barra and _nota_leyendo_progreso <= 0.0 and _barra_leer_nota and is_instance_valid(_barra_leer_nota):
		_barra_leer_nota.value = 0.0

func _cargar_partida_si_corresponde() -> void:
	var flag := "user://continuar.flag"
	if not FileAccess.file_exists(flag):
		return
	# consumir flag
	DirAccess.remove_absolute(ProjectSettings.globalize_path(flag))
	var cfg := ConfigFile.new()
	if cfg.load("user://partida.cfg") != OK:
		return
	_salas_sobrevividas = int(cfg.get_value("progreso", "salas_sobrevividas", _salas_sobrevividas))
	var cx = float(cfg.get_value("progreso", "checkpoint_x", _checkpoint_pos.x))
	var cy = float(cfg.get_value("progreso", "checkpoint_y", _checkpoint_pos.y))
	var cz = float(cfg.get_value("progreso", "checkpoint_z", _checkpoint_pos.z))
	_checkpoint_pos = Vector3(cx, cy, cz)
	_nota_lobby_leida = bool(cfg.get_value("progreso", "instrucciones_leidas", _nota_lobby_leida))
	_objeto_elegido_mesa = bool(cfg.get_value("progreso", "objeto_elegido", _objeto_elegido_mesa))
	_evento_ronda = str(cfg.get_value("progreso", "evento_ronda", _evento_ronda))
	_requiere_fusible = bool(cfg.get_value("progreso", "requiere_fusible", _requiere_fusible))
	_fusible_recogido = bool(cfg.get_value("progreso", "fusible_recogido", _fusible_recogido))
	# aplicar estado basico
	if jugador and is_instance_valid(jugador):
		jugador.global_position = _checkpoint_pos
		if _checkpoint_pos == POSICION_EXTERIOR:
			_mirar_hacia_mesa()
	_ya_entro = _checkpoint_pos != POSICION_EXTERIOR
	if _nota_lobby_leida and _nota_lobby_node and is_instance_valid(_nota_lobby_node):
		_nota_lobby_node.visible = false
	_actualizar_visibilidad_hud()
	_sincronizar_objeto()
	_sincronizar_enemigo_activo()
	_actualizar_hud_objetivos()
	_mostrar_mensaje_puerta("Partida cargada")

func _guardar_partida_auto() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progreso", "salas_sobrevividas", _salas_sobrevividas)
	cfg.set_value("progreso", "checkpoint_x", _checkpoint_pos.x)
	cfg.set_value("progreso", "checkpoint_y", _checkpoint_pos.y)
	cfg.set_value("progreso", "checkpoint_z", _checkpoint_pos.z)
	cfg.set_value("progreso", "instrucciones_leidas", _nota_lobby_leida)
	if gestor_sala:
		cfg.set_value("progreso", "objeto_actual", int(gestor_sala.objeto_actual))
		cfg.set_value("progreso", "criatura_actual", int(gestor_sala.criatura_actual))
	cfg.set_value("progreso", "objeto_elegido", _objeto_elegido_mesa)
	cfg.set_value("progreso", "evento_ronda", _evento_ronda)
	cfg.set_value("progreso", "requiere_fusible", _requiere_fusible)
	cfg.set_value("progreso", "fusible_recogido", _fusible_recogido)
	cfg.save("user://partida.cfg")
	_mensaje_pista = "Guardado automático"
	_tiempo_mensaje_pista = 1.5

func _actualizar_puerta(delta: float) -> void:
	var sala = _sala_actual()
	if sala == null or jugador == null:
		return
	var puerta = sala.get_node_or_null("Puerta")
	if puerta == null:
		return

	# Instrucciones en pared (solo visual, sin interacción)
	_actualizar_texto_nota_dinamico()
	if _nota_lobby_node and is_instance_valid(_nota_lobby_node):
		_nota_lobby_node.visible = not _ya_entro
	_actualizar_barra_leer_nota(false)

	# Abrir con E (solo si ya eligió objeto y la puerta no está bloqueada).
	if not _ya_entro and not _puerta_bloqueada and not _puerta_abierta:
		var dist: float = jugador.global_position.distance_to(puerta.global_position + Vector3(1.5, 0, 0))
		if dist < 2.2:
			if _objeto_elegido_mesa:
				_mostrar_mensaje_puerta("Pulsa E para abrir la puerta")
				if Input.is_action_just_pressed("interactuar"):
					_animar_puerta(true)
			else:
				_mostrar_mensaje_puerta("Elige un objeto en la mesa primero")
	# Hint de escondite cercano (feedback claro)
	if _ya_entro and jugador and not jugador.oculto and not juego_bloqueado_por_borrado:
		var cerca_escondite := false
		for nodo in get_tree().get_nodes_in_group("escondites"):
			if nodo is Node3D and jugador.global_position.distance_to(nodo.global_position) < 1.8:
				cerca_escondite = true
				break
		if cerca_escondite and _tiempo_mensaje_pista <= 0.0:
			_mensaje_pista = "ESPACIO: esconderte / salir"
			_tiempo_mensaje_pista = 0.2

	# Al pasar por la puerta y salir del pasillo corto, se cierra y se bloquea.
	# (z mas bajo = ya esta bien adentro de la sala, lejos de la hoja)
	if _puerta_abierta and not _ya_entro and jugador.global_position.z < 7.2:
		var puerta_n := _sala_actual().get_node_or_null("Puerta") if _sala_actual() else null
		var dist_puerta := 99.0
		if puerta_n:
			dist_puerta = jugador.global_position.distance_to(puerta_n.global_position)
		# No cerrar encima del jugador.
		if dist_puerta > 2.2:
			_ya_entro = true
			if visor:
				visor.puede_escanear = true
			_actualizar_visibilidad_hud()
			_sincronizar_objeto()
			_sincronizar_enemigo_activo()
			_animar_puerta(false)
			_puerta_bloqueada = true
			_mostrar_mensaje_escapa()
			_guardar_partida_auto()

func _animar_puerta(abrir: bool) -> void:
	var sala = _sala_actual()
	if sala == null:
		return
	var puerta = sala.get_node_or_null("Puerta")
	if puerta == null:
		return
	if _tween_puerta and _tween_puerta.is_running():
		_tween_puerta.kill()
	# Bisagra: rota en Y. Abre hacia afuera del lobby (hacia la sala), no hacia adentro.
	var rot_destino := 90.0 if abrir else 0.0
	var dur := 0.8 if abrir else 0.95
	_tween_puerta = create_tween()
	_tween_puerta.tween_property(puerta, "rotation_degrees:y", rot_destino, dur)
	_tween_puerta.set_trans(Tween.TRANS_CUBIC)
	_tween_puerta.set_ease(Tween.EASE_IN_OUT)
	_puerta_abierta = abrir

# ---------- Borrado / Game Over ----------
func _al_iniciar_borrado_sala(duracion: float):
	juego_bloqueado_por_borrado = true
	_apagar_luz_escondite()
	if visor and visor.visor_activo:
		visor.reiniciar()

	if jugador:
		jugador.set_physics_process(false)
		jugador.set_process_unhandled_input(false)
		if jugador.has_method("reproducir_animacion_borrado"):
			jugador.reproducir_animacion_borrado(duracion)

	var sala = _sala_actual()
	if sala:
		var tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(sala, "scale", Vector3(0.01, 0.01, 0.01), duracion)
		if jugador:
			tween.tween_property(jugador, "scale", Vector3(0.01, 0.01, 0.01), duracion)

func _iniciar_animacion_muerte() -> void:
	if _animando_muerte:
		return
	_animando_muerte = true
	# La criatura deja de golpear y se marcha.
	if enemigo and is_instance_valid(enemigo):
		if enemigo.has_method("perder_vision_jugador"):
			enemigo.perder_vision_jugador()
		var dir_huida := Vector3(randf_range(-1.0, 1.0), 0.0, -1.0).normalized()
		var destino_huida := _mantener_dentro_sala(enemigo.global_position + dir_huida * 30.0, 3.0)
		enemigo.set("estado_actual", 0)
		enemigo.set("punto_patrulla", destino_huida)
		enemigo.set("objetivo_posicion", destino_huida)
	# La cámara del jugador cae al piso.
	var cam := get_node_or_null("Jugador/Cabeza/Camera3D") as Camera3D
	if cam and jugador:
		var destino: Vector3 = jugador.global_position + Vector3(0.18, 0.24, 0.28)
		var tw := create_tween()
		tw.tween_property(cam, "global_position", destino, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(cam, "rotation_degrees", Vector3(-72.0, cam.rotation_degrees.y, 84.0), 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_interval(1.0)
		tw.tween_callback(_terminar_animacion_muerte)
	else:
		get_tree().create_timer(0.1).timeout.connect(_terminar_animacion_muerte)

func _terminar_animacion_muerte() -> void:
	if gestor_sala and gestor_sala.has_method("forzar_game_over"):
		gestor_sala.forzar_game_over("El personaje ha muerto. La simulación se ha detenido.")
	else:
		_al_activar_game_over("El personaje ha muerto. La simulación se ha detenido.")

func _al_activar_game_over(motivo: String):
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if visor and visor.visor_activo:
		visor.reiniciar()
	if pantalla_game_over == null:
		return
	if pantalla_game_over.has_method("mostrar_game_over"):
		pantalla_game_over.mostrar_game_over(motivo)
	else:
		pantalla_game_over.visible = true

func _al_activar_game_over_por_muerte() -> void:
	# Si está corriendo la animación de muerte, el game over se muestra al final.
	if _animando_muerte:
		return
	if gestor_sala and gestor_sala.has_method("forzar_game_over"):
		gestor_sala.forzar_game_over("El personaje ha muerto. La simulación se ha detenido.")
	else:
		_al_activar_game_over("El personaje ha muerto. La simulación se ha detenido.")

func boton_reintentar_sala_presionado():
	_animando_muerte = false
	_criatura_revelada = false
	_material_revelado_aplicado = false
	_actualizar_panel_entidad()
	if pantalla_game_over and pantalla_game_over.has_method("ocultar_game_over"):
		pantalla_game_over.ocultar_game_over()
	elif pantalla_game_over:
		pantalla_game_over.visible = false

	var sala = _sala_actual()
	if sala:
		sala.scale = Vector3.ONE
	_apagar_luz_escondite()
	if visor:
		visor.puede_escanear = false
	if jugador:
		jugador.scale = Vector3.ONE
		# El episodio se reanuda desde el último punto de control.
		jugador.global_position = _checkpoint_pos
		jugador.set_physics_process(true)
		jugador.set_process_unhandled_input(true)
		if jugador.has_method("reiniciar"):
			jugador.reiniciar()
	juego_bloqueado_por_borrado = false
	_ya_entro = _checkpoint_pos != POSICION_EXTERIOR
	_actualizar_visibilidad_hud()
	_eleccion_pendiente = false
	_puerta_abierta = false
	_puerta_bloqueada = false
	if not _sala_completada:
		_objeto_elegido_mesa = false
		_resetear_mesa_objetos()
		_limpiar_fusible()
		_requiere_fusible = false
		_fusible_recogido = false
		# volver a mostrar opciones en mesa al reintentar desde lobby
		if _opciones_entrada.is_empty() and gestor_sala and gestor_sala.has_method("obtener_opciones_objeto"):
			_opciones_entrada = gestor_sala.obtener_opciones_objeto()
	_animar_puerta(false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	for nodo in [visor, caja_musical, linterna, audio]:
		if nodo != null and nodo.has_method("reiniciar"):
			nodo.reiniciar()
	if _sala_completada:
		visor.establecer_salida_revelada(true)
		if portal_salida and portal_salida.has_method("reactivar"):
			portal_salida.reactivar()
	else:
		for terminal in get_tree().get_nodes_in_group("terminal_datos"):
			if terminal.has_method("reiniciar"):
				terminal.reiniciar()
		if portal_salida and portal_salida.has_method("reiniciar"):
			portal_salida.reiniciar()

	if gestor and gestor.has_method("reiniciar"):
		gestor.reiniciar()

	if _sala_completada:
		# La sala ya terminó: conservamos puzzle, objeto y criatura.
		if gestor_sala and gestor_sala.has_method("reanudar_sala_actual"):
			gestor_sala.reanudar_sala_actual()
	elif gestor_sala and gestor_sala.has_method("reintentar_sala_actual"):
		gestor_sala.reintentar_sala_actual()
	_sincronizar_objeto()
	var txt_obj := _sala_actual().get_node_or_null("TextoTomaObjeto") if _sala_actual() else null
	if txt_obj:
		txt_obj.visible = not _objeto_elegido_mesa and not _ya_entro

func _physics_process(delta):
	if not jugador or juego_bloqueado_por_borrado:
		return
	_actualizar_osciloscopio(delta)
	_actualizar_mensaje_escapa(delta)
	_actualizar_hud_personaje(delta)
	if jugador.oculto:
		return

	var pos_jug = jugador.global_position

	# Preparar mesa de objetos en lobby y permitir elegir con E.
	if not _objeto_elegido_mesa and not _opciones_entrada.is_empty():
		_preparar_mesa_objetos()
	_actualizar_mesa_objetos(delta)
	_actualizar_puerta(delta)
	_actualizar_fusible()
	_mantener_enemigo_en_sala()

	# Solo cuenta lo que se mueve por el suelo: caer no debe sonar como correr.
	var vel_jug: float = Vector2(jugador.velocity.x, jugador.velocity.z).length()
	var frente_jug = -jugador.global_transform.basis.z

	var objetivo_cerca = null
	for terminal in _terminales_activos:
		if is_instance_valid(terminal) and terminal.has_method("actualizar_estado_jugador"):
			terminal.actualizar_estado_jugador(pos_jug)
			if objetivo_cerca == null and terminal.get("jugador_cerca") == true:
				objetivo_cerca = terminal

	# El portal solo se puede abrir cuando ya están reparados los tres terminales.
	if portal_salida and is_instance_valid(portal_salida) and portal_salida.has_method("actualizar_estado_jugador"):
		var puede: bool = _ya_entro and gestor_sala != null and gestor_sala.sala_activa and gestor_sala.esta_puzzle_completo and not _sala_completada
		portal_salida.actualizar_estado_jugador(pos_jug, puede)
		if objetivo_cerca == null and portal_salida.get("jugador_cerca") == true:
			objetivo_cerca = portal_salida
	_al_actualizar_ayuda_objetivo(objetivo_cerca)

	if caja_musical and int(gestor_sala.objeto_actual) == 0:
		caja_musical.actualizar_jugador(pos_jug)

	var usando_visor: bool = visor != null and visor.visor_activo
	# El visor puede abrirse en el lobby, pero no escanea hasta pasar la puerta.
	if visor:
		visor.puede_escanear = _ya_entro
	_procesar_pistas(delta)
	# Detectar antes de actualizar HUD y sensor: el ruido corresponde a este frame.
	if enemigo and visor:
		visor.procesar_deteccion(pos_jug, frente_jug, enemigo.global_position)
	_actualizar_indicador_ruido(vel_jug, jugador.agachado_actual, usando_visor)
	if audio and audio.has_method("actualizar_movimiento_jugador"):
		audio.actualizar_movimiento_jugador(vel_jug, jugador.agachado_actual)

	if enemigo:
		var pos_ene = enemigo.global_position
		# Agacharse no genera ruido, salvo que se esté usando la cámara.
		var vel_ruido: float = 0.0 if jugador.agachado_actual else vel_jug
		if usando_visor:
			# Sin ver a la criatura queda medio (4.0). Al verla manda el porcentaje.
			var lvl: int = _nivel_ruido_escaneo if _nivel_ruido_escaneo >= 0 else 1
			if lvl >= 3:
				vel_ruido = 7.0
			elif lvl == 2:
				vel_ruido = 5.5
			else:
				vel_ruido = 4.0
		enemigo.actualizar_datos_jugador(pos_jug, vel_ruido)

		# La mancha siempre está ahí; el visor revela solo dentro de su zona (derecha 2/3).
		if _mallas_enemigo.size() > 0:
			var en_visor: bool = false
			if visor and visor.visor_activo and camara_3d:
				var punto: Vector3 = pos_ene + Vector3.UP * 1.8
				var hacia: Vector3 = punto - camara_3d.global_position
				var frente_cam: Vector3 = -camara_3d.global_transform.basis.z
				if frente_cam.dot(hacia) > 0.0:
					var pantalla: Vector2 = camara_3d.unproject_position(punto)
					var tam: Vector2 = get_viewport().get_visible_rect().size
					var encuadre := Rect2(Vector2(tam.x / 3.0, 0.0), Vector2(tam.x * 2.0 / 3.0, tam.y))
					en_visor = encuadre.has_point(pantalla)
			if en_visor != _enemigo_en_visor or _criatura_revelada != _material_revelado_aplicado:
				_enemigo_en_visor = en_visor
				_material_revelado_aplicado = _criatura_revelada
				for malla in _mallas_enemigo:
					if en_visor:
						malla.material_override = mat_enemigo_claro
					elif _criatura_revelada:
						malla.material_override = mat_enemigo_revelado
					else:
						malla.material_override = mat_enemigo_oscuro

		if linterna:
			linterna.evaluar_iluminacion_criatura(enemigo)

	var sala = _sala_actual()
	var salida = sala.get_node_or_null("Salida") if sala else null
	if visor and salida:
		visor.procesar_salida_sonar(pos_jug, frente_jug, salida.global_position)
