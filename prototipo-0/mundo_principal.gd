# Nodo: Node3D (Nodo raíz "Mundo")
extends Node3D

# Sin anotación de tipo: estos nodos exponen métodos y propiedades propias
# que GDScript no puede resolver estáticamente sobre CharacterBody3D/Node3D, etc.
@onready var jugador = get_node_or_null("Jugador")
@onready var enemigo = get_node_or_null("EnemigoCorrupto")
@onready var visor = get_node_or_null("CamaraVisor")
@onready var gestor = get_node_or_null("GestorEstado")
@onready var gestor_sala = get_node_or_null("GestorSalaYObjetos")
@onready var caja_musical = get_node_or_null("CajaMusical")
@onready var audio = get_node_or_null("AudioDinamico")
@onready var linterna = get_node_or_null("Jugador/Cabeza/Camera3D/Linterna")
@onready var modelo_linterna = get_node_or_null("Jugador/Cabeza/Camera3D/ModeloLinterna")
@onready var selector = get_node_or_null("SelectorObjetos")
@onready var pantalla_game_over = get_node_or_null("HUD/PantallaGameOver")
@onready var lbl_objeto = get_node_or_null("HUD/LblObjeto")
@onready var camara_3d = get_node_or_null("Jugador/Cabeza/Camera3D")

const POSICION_EXTERIOR: Vector3 = Vector3(0, 1, 18)

var juego_bloqueado_por_borrado: bool = false
var _opciones_entrada: Array = []
var _eleccion_pendiente: bool = false
var _puerta_abierta: bool = false
var _ya_entro: bool = false
var _tween_puerta: Tween = null

# Episodios / puntos de control
var _checkpoint_pos: Vector3 = POSICION_EXTERIOR
var _checkpoint_nombre: String = "Entrada"
var _muebles_registrados: Dictionary = {}
var _sala_completada: bool = false
var _cargando_caja: bool = false
var _barra_caja: ProgressBar = null
var mat_enemigo_oscuro: StandardMaterial3D = null
var mat_enemigo_claro: StandardMaterial3D = null

func _ready():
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
	_conectar(enemigo, "golpe_a_jugador", gestor, "recibir_golpe")
	_conectar(gestor, "jugador_muerto", self, "_al_activar_game_over_por_muerte")
	_conectar(gestor, "enemigo_avistado", audio, "establecer_persecucion")

	_conectar(caja_musical, "ruido_caja_emitido", self, "_al_emitir_ruido_caja")

	_conectar(gestor_sala, "animacion_borrado_iniciada", self, "_al_iniciar_borrado_sala")
	_conectar(gestor_sala, "game_over_activado", self, "_al_activar_game_over")
	_conectar(gestor_sala, "sala_iniciada", self, "_al_iniciar_sala")
	_conectar(gestor_sala, "salida_revelada_en_camara", visor, "establecer_salida_revelada")

	# Todos los terminales del episodio cuentan una tarea del puzzle.
	for terminal in get_tree().get_nodes_in_group("terminal_datos"):
		_conectar(terminal, "datos_reparados", self, "_al_reparar_terminal")

	_conectar(visor, "entidad_revelada_cambiada", self, "_al_cambiar_revelado")
	_conectar(visor, "sonar_actualizado", self, "_al_actualizar_sonar")
	_conectar(visor, "salida_sonar_actualizada", self, "_al_actualizar_salida_sonar")
	_conectar(linterna, "criatura_stuneada", self, "_al_stunear_criatura")
	_conectar(linterna, "cooldown_linterna_cambiado", self, "_al_cambiar_cooldown_linterna")
	_conectar(selector, "objeto_elegido", self, "_al_elegir_objeto_entrada")
	_conectar(pantalla_game_over, "reintentar_sala_solicitado", self, "boton_reintentar_sala_presionado")

	_preparar_barra_caja()
	_preparar_malla_enemigo()

func _preparar_barra_caja() -> void:
	var hud = get_node_or_null("HUD")
	if hud == null:
		return
	_barra_caja = ProgressBar.new()
	_barra_caja.name = "BarraCaja"
	_barra_caja.min_value = 0.0
	_barra_caja.max_value = 100.0
	_barra_caja.value = 0.0
	_barra_caja.position = Vector2(18, 76)
	_barra_caja.size = Vector2(230, 18)
	_barra_caja.visible = false
	hud.add_child(_barra_caja)

func _preparar_malla_enemigo() -> void:
	if enemigo == null:
		return
	var malla = enemigo.get_node_or_null("Mesh")
	if malla == null:
		return
	# Siempre se ve, pero como una mancha casi negra.
	mat_enemigo_oscuro = StandardMaterial3D.new()
	mat_enemigo_oscuro.albedo_color = Color(0.035, 0.035, 0.045, 1)
	mat_enemigo_oscuro.emission = Color(0.02, 0.02, 0.03, 1)
	mat_enemigo_oscuro.emission_enabled = true
	# Dentro del visor se revela como contorno rojo reconocible.
	mat_enemigo_claro = StandardMaterial3D.new()
	mat_enemigo_claro.albedo_color = Color(0.85, 0.06, 0.06, 1)
	mat_enemigo_claro.emission = Color(1.0, 0.12, 0.12, 1)
	mat_enemigo_claro.emission_enabled = true
	mat_enemigo_claro.emission_energy_multiplier = 2.0
	malla.material_override = mat_enemigo_oscuro
	malla.visible = true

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
		if nodo.name.begins_with("Terminal_"):
			if not nodo.is_in_group("terminal_datos"):
				nodo.add_to_group("terminal_datos")
		elif nodo.name.begins_with("Mueble_"):
			if not nodo.is_in_group("mueble_registrable"):
				nodo.add_to_group("mueble_registrable")

func _al_iniciar_sala(_numero: int, opciones: Array, criatura: int, _tiempo: float) -> void:
	_opciones_entrada = opciones.duplicate()
	# El gestor sortea la criatura; el nodo entidad debe adoptar ese tipo.
	if enemigo != null and enemigo.has_method("configurar_tipo"):
		enemigo.configurar_tipo(criatura)
	_activar_sala(criatura)
	_sincronizar_objeto()

# ---------- Controles ----------
# Q (cámara) lo gestiona el propio CamaraVisor: herramienta fija e irremplazable.
# Clic derecho: única acción del objeto. E: interactuar (reparar, recoger, rebuscar).
# Caja musical: mantén clic derecho para cargar (barra) y suelta para lanzar.
# Linterna: mantén clic derecho para apuntar. Reloj: un clic derecho muestra el croquis.
func _process(delta):
	if not jugador or juego_bloqueado_por_borrado or _eleccion_pendiente or not _ya_entro:
		return
	if gestor_sala == null:
		return
	var tipo: int = int(gestor_sala.objeto_actual)

	# Con la cámara desplegada (Q mantenido) la linterna se guarda por completo.
	var con_camara: bool = visor != null and visor.visor_activo
	if modelo_linterna:
		modelo_linterna.visible = (tipo == 1 and not con_camara)
	if linterna:
		if con_camara:
			linterna.apuntar(false)
		elif tipo == 1:
			linterna.apuntar(Input.is_action_pressed("accion_principal"))

	if not con_camara and tipo == 0 and caja_musical:
		if Input.is_action_pressed("accion_principal"):
			caja_musical.apuntar(delta)
			_cargando_caja = true
			if _barra_caja:
				_barra_caja.visible = true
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
	if gestor_sala == null:
		return

	var tipo: int = int(gestor_sala.objeto_actual)
	if event.is_action_pressed("accion_principal"):
		# La linterna y la caja se gestionan en _process (mantener/soltar).
		if tipo == 2:
			gestor_sala.usar_reloj()
	elif event.is_action_pressed("interactuar"):
		_interactuar()
	_actualizar_texto_objeto()

func _interactuar() -> void:
	# Los terminales y la caja comprueban E por sí mismos. Aquí solo rebuscamos muebles.
	for mueble in get_tree().get_nodes_in_group("mueble_registrable"):
		var id: int = mueble.get_instance_id()
		if _muebles_registrados.has(id):
			continue
		if jugador.global_position.distance_to(mueble.global_position) <= 2.6:
			_muebles_registrados[id] = true
			if gestor_sala and gestor_sala.has_method("recoger_cura_en_sala"):
				gestor_sala.recoger_cura_en_sala(1)
			break

func _actualizar_texto_objeto() -> void:
	if lbl_objeto == null or gestor_sala == null:
		return
	var nombres: Array[String] = ["CAJA MUSICAL", "LINTERNA", "RELOJ"]
	var tipo: int = int(gestor_sala.objeto_actual)
	var instruccion: String
	if tipo == 0:
		instruccion = "mantener para cargar, soltar para lanzar"
	elif tipo == 1:
		instruccion = "mantener para apuntar"
	else:
		instruccion = "pulsar para ver el croquis"
	lbl_objeto.text = "Episodio 1 | Punto: %s\nObjeto: %s\nClic derecho: %s\nQ mantener: cámara | E: interactuar | Ctrl: agacharse | Shift: correr" % [_checkpoint_nombre, nombres[tipo], instruccion]

func _al_emitir_ruido_caja(_nivel: float, posicion_ruido: Vector3):
	for criatura in get_tree().get_nodes_in_group("criaturas"):
		if criatura.has_method("recibir_estimulo_ruido"):
			if criatura.global_position.distance_to(posicion_ruido) <= caja_musical.radio_ruido:
				criatura.recibir_estimulo_ruido(posicion_ruido, caja_musical)

func _al_reparar_terminal(_nombre_nodo: String) -> void:
	if gestor_sala and gestor_sala.has_method("completar_tarea_puzzle"):
		gestor_sala.completar_tarea_puzzle()
	# El checkpoint solo aparece al terminar la sala (puzzle completo).
	if gestor_sala and gestor_sala.esta_puzzle_completo and not _sala_completada:
		_sala_completada = true
		var sala = _sala_actual()
		var salida = sala.get_node_or_null("Salida") if sala else null
		_checkpoint_pos = salida.global_position + Vector3(0, 1, 3) if salida else Vector3(0, 1, -24)
		_checkpoint_nombre = "Salida de la sala"
		_actualizar_texto_objeto()

func _al_cambiar_revelado(revelando: bool, estatica: float) -> void:
	if audio and audio.has_method("actualizar_visor_audio"):
		var activo: bool = visor.visor_activo if visor else false
		audio.actualizar_visor_audio(activo, estatica, revelando)

func _al_actualizar_sonar(angulo: float, intensidad: float) -> void:
	# El punto se desplaza alrededor del círculo; no gira sobre sí mismo.
	var punto = visor.get_node_or_null("Overlay/Sonar/PuntoEnemigo") if visor else null
	if punto:
		punto.visible = intensidad > 0.0
		punto.position = Vector2(-sin(angulo), -cos(angulo)) * 42.0
		punto.modulate.a = 0.45 + 0.55 * intensidad

func _al_actualizar_salida_sonar(visible_en_sonar: bool, angulo: float, _distancia: float) -> void:
	var marca = visor.get_node_or_null("Overlay/Sonar/MarcaSalida") if visor else null
	if marca:
		marca.visible = visible_en_sonar
		marca.position = Vector2(-sin(angulo), -cos(angulo)) * 42.0

func _al_stunear_criatura(_criatura: Node, _duracion: float) -> void:
	pass

func _al_cambiar_cooldown_linterna(_en_cooldown: bool, _tiempo: float) -> void:
	pass

# ---------- Salas por tipo de criatura ----------
# 0=Guardia, 1=Tímido, 2=Ciego, 3=Sordo, 4=Espectro.
func _sala_actual() -> Node:
	var tipo: int = int(gestor_sala.criatura_actual) if gestor_sala else 0
	return get_node_or_null("Sala_" + str(tipo))

func _activar_sala(tipo: int) -> void:
	for i in range(5):
		var sala = get_node_or_null("Sala_" + str(i))
		if sala:
			sala.visible = i == tipo
			# Apartar las salas inactivas evita que sus puertas y muros bloqueen al jugador.
			sala.position = Vector3.ZERO if i == tipo else Vector3(0, -1000, 0)
			sala.set_process(i == tipo)
			sala.set_physics_process(i == tipo)
	_checkpoint_pos = POSICION_EXTERIOR
	_checkpoint_nombre = "Entrada"
	_sala_completada = false
	_cargando_caja = false
	if _barra_caja:
		_barra_caja.visible = false
		_barra_caja.value = 0.0
	_muebles_registrados.clear()
	_ya_entro = false
	_eleccion_pendiente = false
	_puerta_abierta = false
	if jugador:
		jugador.global_position = POSICION_EXTERIOR
	if enemigo:
		enemigo.global_position = Vector3(10, 1, -20)
		enemigo.estado_actual = 0
		enemigo.velocity = Vector3.ZERO
	# Los terminales de la sala anterior pueden haber quedado completados.
	for terminal in get_tree().get_nodes_in_group("terminal_datos"):
		if terminal.has_method("reiniciar"):
			terminal.reiniciar()
	_actualizar_texto_objeto()

# ---------- Entrada a la sala ----------
func _abrir_selector() -> void:
	if _opciones_entrada.is_empty():
		return
	_eleccion_pendiente = true
	if jugador:
		jugador.set_physics_process(false)
		jugador.set_process_unhandled_input(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if selector and selector.has_method("mostrar_opciones"):
		selector.mostrar_opciones(_opciones_entrada)

func _al_elegir_objeto_entrada(tipo_objeto: int) -> void:
	if not _eleccion_pendiente:
		return
	_eleccion_pendiente = false

	var indice: int = _opciones_entrada.find(tipo_objeto)
	if gestor_sala and indice >= 0:
		gestor_sala.elegir_objeto_inicio_sala(indice)

	if selector and selector.has_method("ocultar"):
		selector.ocultar()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if jugador:
		jugador.set_physics_process(true)
		jugador.set_process_unhandled_input(true)

	_sincronizar_objeto()
	_animar_puerta(true)

# Solo el objeto elegido está activo: los demás no responden ni se ven.
func _sincronizar_objeto() -> void:
	if gestor_sala == null:
		return
	var tipo: int = int(gestor_sala.objeto_actual)
	_cargando_caja = false
	if _barra_caja:
		_barra_caja.visible = false
		_barra_caja.value = 0.0
	if modelo_linterna:
		modelo_linterna.visible = (tipo == 1)
	if linterna:
		linterna.reiniciar()
		linterna.set_process(tipo == 1)
		if tipo != 1:
			linterna.apuntar(false)
	if caja_musical:
		if tipo == 0:
			caja_musical.reiniciar()
			caja_musical.set_process(true)
		else:
			caja_musical.set_process(false)
			caja_musical.visible = false
	_actualizar_texto_objeto()

func _animar_puerta(abrir: bool) -> void:
	var sala = _sala_actual()
	if sala == null:
		return
	var puerta = sala.get_node_or_null("Puerta")
	if puerta == null:
		return
	if _tween_puerta and _tween_puerta.is_running():
		_tween_puerta.kill()
	var altura_destino: float = -1.6 if abrir else 1.5
	_tween_puerta = create_tween()
	_tween_puerta.tween_property(puerta, "position:y", altura_destino, 0.7)
	_tween_puerta.set_trans(Tween.TRANS_CUBIC)
	_tween_puerta.set_ease(Tween.EASE_IN_OUT)
	_puerta_abierta = abrir

# ---------- Borrado / Game Over ----------
func _al_iniciar_borrado_sala(duracion: float):
	juego_bloqueado_por_borrado = true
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
	if gestor_sala and gestor_sala.has_method("forzar_game_over"):
		gestor_sala.forzar_game_over("El personaje ha muerto. La simulación se ha detenido.")
	else:
		_al_activar_game_over("El personaje ha muerto. La simulación se ha detenido.")

func boton_reintentar_sala_presionado():
	if pantalla_game_over and pantalla_game_over.has_method("ocultar_game_over"):
		pantalla_game_over.ocultar_game_over()
	elif pantalla_game_over:
		pantalla_game_over.visible = false

	var sala = _sala_actual()
	if sala:
		sala.scale = Vector3.ONE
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
	_eleccion_pendiente = false
	_puerta_abierta = false
	_opciones_entrada.clear()
	_animar_puerta(false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	for nodo in [visor, caja_musical, linterna, audio]:
		if nodo != null and nodo.has_method("reiniciar"):
			nodo.reiniciar()
	if _sala_completada:
		visor.establecer_salida_revelada(true)
	else:
		for terminal in get_tree().get_nodes_in_group("terminal_datos"):
			if terminal.has_method("reiniciar"):
				terminal.reiniciar()

	if gestor and gestor.has_method("reiniciar"):
		gestor.reiniciar()

	if _sala_completada:
		# La sala ya terminó: conservamos puzzle, objeto y criatura.
		if gestor_sala and gestor_sala.has_method("reanudar_sala_actual"):
			gestor_sala.reanudar_sala_actual()
	elif gestor_sala and gestor_sala.has_method("reintentar_sala_actual"):
		gestor_sala.reintentar_sala_actual()
	_sincronizar_objeto()

func _physics_process(_delta):
	if not jugador or juego_bloqueado_por_borrado:
		return

	var pos_jug = jugador.global_position

	# La puerta abierta indica que ya se eligió: evita reabrir el selector.
	if not _ya_entro and not _eleccion_pendiente and not _puerta_abierta:
		if absf(pos_jug.x) <= 2.4 and pos_jug.z >= 10.0 and pos_jug.z <= 13.8:
			_abrir_selector()

	if _puerta_abierta and not _ya_entro and pos_jug.z < 10.2:
		_ya_entro = true
		_animar_puerta(false)

	if _eleccion_pendiente:
		return

	var vel_jug = jugador.velocity.length()
	var frente_jug = -jugador.global_transform.basis.z

	for terminal in get_tree().get_nodes_in_group("terminal_datos"):
		if terminal.has_method("actualizar_estado_jugador"):
			terminal.actualizar_estado_jugador(pos_jug)

	if caja_musical and int(gestor_sala.objeto_actual) == 0:
		caja_musical.actualizar_jugador(pos_jug)

	if audio and audio.has_method("actualizar_movimiento_jugador"):
		audio.actualizar_movimiento_jugador(vel_jug, jugador.agachado_actual)

	if enemigo:
		var pos_ene = enemigo.global_position
		# Agacharse no genera ningún estímulo de ruido para la criatura.
		var vel_ruido: float = 0.0 if jugador.agachado_actual else vel_jug
		enemigo.actualizar_datos_jugador(pos_jug, vel_ruido)

		if visor:
			visor.procesar_deteccion(pos_jug, frente_jug, pos_ene)

		# La mancha siempre está ahí; el visor revela solo dentro de su zona (derecha 2/3).
		var malla = enemigo.get_node_or_null("Mesh")
		if malla:
			var en_visor: bool = false
			if visor and visor.visor_activo and camara_3d:
				var punto: Vector3 = pos_ene + Vector3.UP * 1.0
				var hacia: Vector3 = punto - camara_3d.global_position
				var frente_cam: Vector3 = -camara_3d.global_transform.basis.z
				if frente_cam.dot(hacia) > 0.0:
					var pantalla: Vector2 = camara_3d.unproject_position(punto)
					var tam: Vector2 = get_viewport().get_visible_rect().size
					var encuadre := Rect2(Vector2(tam.x / 3.0, 0.0), Vector2(tam.x * 2.0 / 3.0, tam.y))
					en_visor = encuadre.has_point(pantalla)
			malla.material_override = mat_enemigo_claro if en_visor else mat_enemigo_oscuro

		if linterna:
			linterna.evaluar_iluminacion_criatura(enemigo)

	var sala = _sala_actual()
	var salida = sala.get_node_or_null("Salida") if sala else null
	if visor and salida:
		visor.procesar_salida_sonar(pos_jug, frente_jug, salida.global_position)
