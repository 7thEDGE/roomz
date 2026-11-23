# Nodo: Node3D (Nodo raíz "Mundo")
extends Node3D

@onready var jugador = $Jugador
@onready var enemigo = $EnemigoCorrupto
@onready var terminal = $TerminalDatos
@onready var visor = $CamaraVisor
@onready var gestor = $GestorEstado
@onready var gestor_sala = $GestorSalaYObjetos
@onready var caja_musical = $CajaMusical
@onready var linterna = $Jugador/Cabeza/Camera3D/Linterna
@onready var nodo_sala = $SalaActual
@onready var nodo_salida = $SalaActual/Salida
@onready var pantalla_game_over = $HUD/PantallaGameOver

var juego_bloqueado_por_borrado: bool = false

func _ready():
	if enemigo and enemigo.has_node("SensorDeteccion") and gestor:
		enemigo.get_node("SensorDeteccion").deteccion_visual_cambiada.connect(gestor.reportar_linea_de_vision)

	if enemigo and gestor:
		enemigo.golpe_a_jugador.connect(gestor.recibir_golpe)

	if caja_musical:
		caja_musical.ruido_caja_emitido.connect(_al_emitir_ruido_caja)

	if gestor_sala:
		gestor_sala.animacion_borrado_iniciada.connect(_al_iniciar_borrado_sala)
		gestor_sala.game_over_activado.connect(_al_activar_game_over)
		if visor:
			gestor_sala.salida_revelada_en_camara.connect(visor.establecer_salida_revelada)

func _unhandled_input(event):
	if juego_bloqueado_por_borrado:
		return

	if event.is_action_pressed("lanzar_caja") and caja_musical and jugador:
		var frente_camara = -jugador.global_transform.basis.z
		if jugador.has_node("Cabeza/Camera3D"):
			frente_camara = -jugador.get_node("Cabeza/Camera3D").global_transform.basis.z
		caja_musical.lanzar_desde(jugador.global_position + Vector3.UP * 1.4, frente_camara)

func _al_emitir_ruido_caja(_nivel: float, posicion_ruido: Vector3):
	for criatura in get_tree().get_nodes_in_group("criaturas"):
		if criatura.has_method("recibir_estimulo_ruido"):
			if criatura.global_position.distance_to(posicion_ruido) <= caja_musical.radio_ruido:
				criatura.recibir_estimulo_ruido(posicion_ruido, caja_musical)

func _al_iniciar_borrado_sala(duracion: float):
	juego_bloqueado_por_borrado = true

	if jugador:
		jugador.set_physics_process(false)
		jugador.set_process_unhandled_input(false)
		if jugador.has_method("reproducir_animacion_borrado"):
			jugador.reproducir_animacion_borrado(duracion)

	if nodo_sala:
		if nodo_sala.has_method("reproducir_animacion_borrado"):
			nodo_sala.reproducir_animacion_borrado(duracion)
		else:
			var tween = create_tween()
			tween.set_parallel(true)
			tween.tween_property(nodo_sala, "scale", Vector3(0.01, 0.01, 0.01), duracion)
			if jugador:
				tween.tween_property(jugador, "scale", Vector3(0.01, 0.01, 0.01), duracion)

func _al_activar_game_over(_motivo: String):
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if pantalla_game_over:
		pantalla_game_over.visible = true

func boton_reintentar_sala_presionado():
	if pantalla_game_over:
		pantalla_game_over.visible = false
	if nodo_sala:
		nodo_sala.scale = Vector3.ONE
	if jugador:
		jugador.scale = Vector3.ONE
		jugador.set_physics_process(true)
		jugador.set_process_unhandled_input(true)
	juego_bloqueado_por_borrado = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	if gestor_sala and gestor_sala.has_method("reintentar_sala_actual"):
		gestor_sala.reintentar_sala_actual()

func _physics_process(_delta):
	if not jugador or juego_bloqueado_por_borrado:
		return

	var pos_jug = jugador.global_position
	var vel_jug = jugador.velocity.length()
	var frente_jug = -jugador.global_transform.basis.z

	if terminal:
		terminal.actualizar_estado_jugador(pos_jug)

	if caja_musical:
		caja_musical.actualizar_jugador(pos_jug)

	if enemigo:
		var pos_ene = enemigo.global_position
		enemigo.actualizar_datos_jugador(pos_jug, vel_jug)

		if visor:
			visor.procesar_deteccion(pos_jug, frente_jug, pos_ene)

		if linterna:
			linterna.evaluar_iluminacion_criatura(enemigo)

	if visor and nodo_salida:
		visor.procesar_salida_sonar(pos_jug, frente_jug, nodo_salida.global_position)
