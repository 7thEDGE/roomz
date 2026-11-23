# Nodo: Node (Gestor de sala, tiempo, tareas, curas, reloj, borrado y Game Over)
extends Node

enum TipoObjeto { CAJA_MUSICAL, LINTERNA, RELOJ }
enum TipoCriatura { GUARDIA, TIMIDO, CIEGO, SORDO, ESPECTRO }

signal sala_iniciada(numero_sala: int, opciones_tres_objetos: Array[TipoObjeto], criatura_sala: TipoCriatura, tiempo_restante: float)
signal objeto_elegido_cambiado(objeto_actual: TipoObjeto)
signal curas_cambiadas(cantidad_curas: int, maximo_curas: int)
signal tarea_puzzle_actualizada(tareas_completadas: int, total_tareas: int)
signal puzzle_completado()
signal salida_revelada_en_camara(revelada: bool)
signal tiempo_sala_actualizado(segundos_restantes: float)
signal tiempo_sala_agotado()
signal animacion_borrado_iniciada(duracion_segundos: float)
signal game_over_activado(motivo: String)
signal croquis_revelado(mostrar: bool, incluir_casilleros_y_salida: bool, revelar_puzzle: bool)

@export var max_curas: int = 3
@export var curas_al_iniciar_sala: int = 1
@export var tiempo_limite_sala: float = 180.0
@export var total_tareas_puzzle: int = 3
@export var duracion_animacion_borrado: float = 1.8
@export var esta_escondido: bool = false

var numero_sala: int = 0
var curas_en_stock: int = 0
var opciones_inicio_sala: Array[TipoObjeto] = []
var ultima_combinacion_objetos: Array[TipoObjeto] = []
var objeto_actual: TipoObjeto = TipoObjeto.LINTERNA
var criatura_actual: TipoCriatura = TipoCriatura.GUARDIA
var ultima_criatura: TipoCriatura = TipoCriatura.GUARDIA
var tiene_historial_previo: bool = false

var tiempo_restante_sala: float = 0.0
var sala_activa: bool = false
var borrando_sala: bool = false
var en_game_over: bool = false
var tareas_completadas: int = 0
var esta_puzzle_completo: bool = false
var salida_visible_en_sonar: bool = false

func _ready():
	iniciar_nueva_sala(1, false)

func iniciar_nueva_sala(nuevo_numero_sala: int, evitar_repetir_anterior: bool = false):
	numero_sala = nuevo_numero_sala
	sala_activa = true
	borrando_sala = false
	en_game_over = false
	tiempo_restante_sala = tiempo_limite_sala
	tareas_completadas = 0
	esta_puzzle_completo = false
	salida_visible_en_sonar = false

	# Curas apilables entre salas hasta un máximo de 3
	curas_en_stock = min(max_curas, curas_en_stock + curas_al_iniciar_sala)
	emit_signal("curas_cambiadas", curas_en_stock, max_curas)

	_sortear_criatura_y_objetos(evitar_repetir_anterior)

	emit_signal("objeto_elegido_cambiado", objeto_actual)
	emit_signal("croquis_revelado", false, false, false)
	emit_signal("salida_revelada_en_camara", false)
	emit_signal("tarea_puzzle_actualizada", tareas_completadas, total_tareas_puzzle)
	emit_signal("sala_iniciada", numero_sala, opciones_inicio_sala, criatura_actual, tiempo_restante_sala)

func reintentar_sala_actual():
	iniciar_nueva_sala(numero_sala, true)

func _sortear_criatura_y_objetos(evitar_repetir_anterior: bool):
	var criaturas_posibles: Array[TipoCriatura] = [
		TipoCriatura.GUARDIA,
		TipoCriatura.TIMIDO,
		TipoCriatura.CIEGO,
		TipoCriatura.SORDO,
		TipoCriatura.ESPECTRO
	]

	if evitar_repetir_anterior and tiene_historial_previo and criaturas_posibles.size() > 1:
		criaturas_posibles.erase(ultima_criatura)

	criatura_actual = criaturas_posibles.pick_random()

	var pool: Array[TipoObjeto] = [
		TipoObjeto.CAJA_MUSICAL,
		TipoObjeto.LINTERNA,
		TipoObjeto.RELOJ
	]

	var nuevas_opciones: Array[TipoObjeto] = []
	var intentos := 0
	while intentos < 12:
		nuevas_opciones.clear()
		for i in range(3):
			nuevas_opciones.append(pool.pick_random())

		if not (evitar_repetir_anterior and tiene_historial_previo and nuevas_opciones == ultima_combinacion_objetos):
			break
		intentos += 1

	opciones_inicio_sala = nuevas_opciones
	objeto_actual = opciones_inicio_sala[0]

	ultima_criatura = criatura_actual
	ultima_combinacion_objetos = opciones_inicio_sala.duplicate()
	tiene_historial_previo = true

func elegir_objeto_inicio_sala(indice: int) -> bool:
	if indice < 0 or indice >= opciones_inicio_sala.size():
		return false
	objeto_actual = opciones_inicio_sala[indice]
	if objeto_actual != TipoObjeto.RELOJ:
		emit_signal("croquis_revelado", false, false, false)
	emit_signal("objeto_elegido_cambiado", objeto_actual)
	return true

func _process(delta):
	if not sala_activa or borrando_sala or en_game_over:
		return

	if tiempo_restante_sala > 0.0:
		tiempo_restante_sala = max(0.0, tiempo_restante_sala - delta)
		emit_signal("tiempo_sala_actualizado", tiempo_restante_sala)
		if tiempo_restante_sala <= 0.0:
			sala_activa = false
			emit_signal("tiempo_sala_agotado")
			_iniciar_secuencia_borrado_y_game_over()

func _iniciar_secuencia_borrado_y_game_over():
	if borrando_sala:
		return
	borrando_sala = true
	emit_signal("animacion_borrado_iniciada", duracion_animacion_borrado)

	await get_tree().create_timer(duracion_animacion_borrado).timeout

	borrando_sala = false
	en_game_over = true
	emit_signal("game_over_activado", "El tiempo de la sala se agotó. La simulación borró la sala y al personaje.")

func completar_tarea_puzzle():
	if esta_puzzle_completo or not sala_activa:
		return

	tareas_completadas = min(total_tareas_puzzle, tareas_completadas + 1)
	emit_signal("tarea_puzzle_actualizada", tareas_completadas, total_tareas_puzzle)

	if tareas_completadas >= total_tareas_puzzle:
		esta_puzzle_completo = true
		salida_visible_en_sonar = true
		emit_signal("puzzle_completado")
		emit_signal("salida_revelada_en_camara", true)

func usar_reloj() -> bool:
	if objeto_actual != TipoObjeto.RELOJ:
		return false
	# Revela croquis con casilleros y salida, pero nunca el puzzle
	emit_signal("croquis_revelado", true, true, false)
	return true

func recoger_cura_en_sala(cantidad: int = 1) -> bool:
	if cantidad <= 0 or curas_en_stock >= max_curas:
		return false
	curas_en_stock = min(max_curas, curas_en_stock + cantidad)
	emit_signal("curas_cambiadas", curas_en_stock, max_curas)
	return true

func intentar_curar(gestor_estado: Node) -> bool:
	if gestor_estado == null:
		return false
	# No se puede curar dentro de casilleros ni debajo de muebles
	if esta_escondido:
		return false
	if curas_en_stock <= 0:
		return false
	if gestor_estado.get("estado_salud") != 1: # 1 = EstadoSalud.GOLPEADO
		return false

	curas_en_stock -= 1
	if gestor_estado.has_method("curar_un_estado"):
		gestor_estado.curar_un_estado()

	emit_signal("curas_cambiadas", curas_en_stock, max_curas)
	return true
