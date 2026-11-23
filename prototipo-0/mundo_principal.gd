# Nodo: Node3D (Nodo raíz "Mundo")
extends Node3D

@onready var jugador = $Jugador
@onready var enemigo = $EnemigoCorrupto
@onready var terminal = $TerminalDatos
@onready var visor = $CamaraVisor
@onready var gestor = $GestorEstado

func _ready():
	# Conectar confirmación visual del enemigo con el gestor de música y estado
	if enemigo and enemigo.has_node("SensorDeteccion") and gestor:
		enemigo.get_node("SensorDeteccion").deteccion_visual_cambiada.connect(gestor.reportar_linea_de_vision)

func _physics_process(_delta):
	if not jugador:
		return

	var pos_jug = jugador.global_position
	var vel_jug = jugador.velocity.length()
	var frente_jug = -jugador.global_transform.basis.z

	# Actualizar terminal de reparación
	if terminal:
		terminal.actualizar_estado_jugador(pos_jug)

	# Actualizar entidad corrupta, visor sonar y daño por cercanía
	if enemigo:
		var pos_ene = enemigo.global_position
		enemigo.actualizar_datos_jugador(pos_jug, vel_jug)

		if visor:
			visor.procesar_deteccion(pos_jug, frente_jug, pos_ene)

		if gestor:
			# Si el enemigo está a menos de 3.5 metros, aplica desgaste por corrupción
			gestor.bajo_corrupcion = pos_jug.distance_to(pos_ene) <= 3.5
