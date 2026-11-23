# Nodo: Node (Gestor de estado, hijo de Mundo)
extends Node

enum EstadoSalud { SANO, GOLPEADO, MUERTO }

signal estado_salud_cambiado(nuevo_estado: EstadoSalud, integridad_actual: float)
signal enemigo_avistado(en_persecucion: bool)

var estado_salud: EstadoSalud = EstadoSalud.SANO
var integridad_ia: float = 100.0
var enemigo_en_vista: bool = false

func _ready():
	_aplicar_estado(EstadoSalud.SANO)

func recibir_golpe():
	match estado_salud:
		EstadoSalud.SANO:
			_aplicar_estado(EstadoSalud.GOLPEADO)
		EstadoSalud.GOLPEADO:
			_aplicar_estado(EstadoSalud.MUERTO)
		EstadoSalud.MUERTO:
			pass

func curar_un_estado():
	match estado_salud:
		EstadoSalud.GOLPEADO:
			_aplicar_estado(EstadoSalud.SANO)
		EstadoSalud.SANO, EstadoSalud.MUERTO:
			pass

func _aplicar_estado(nuevo_estado: EstadoSalud):
	estado_salud = nuevo_estado
	match estado_salud:
		EstadoSalud.SANO:
			integridad_ia = 100.0
		EstadoSalud.GOLPEADO:
			integridad_ia = 50.0
		EstadoSalud.MUERTO:
			integridad_ia = 0.0

	emit_signal("estado_salud_cambiado", estado_salud, integridad_ia)

func reportar_linea_de_vision(ve_al_enemigo: bool):
	if ve_al_enemigo != enemigo_en_vista:
		enemigo_en_vista = ve_al_enemigo
		emit_signal("enemigo_avistado", enemigo_en_vista)
