# Nodo: Node (Gestor global o hijo de Mundo)
extends Node

signal corrupcion_cambiada(valor_actual: float)
signal enemigo_avistado(en_persecucion: bool)

var integridad_ia: float = 100.0
var bajo_corrupcion: bool = false
var enemigo_en_vista: bool = false

@export var tasa_dano_corrupcion: float = 12.0
@export var tasa_reparacion: float = 5.0

func _process(delta):
	if bajo_corrupcion:
		integridad_ia = max(0.0, integridad_ia - tasa_dano_corrupcion * delta)
	else:
		integridad_ia = min(100.0, integridad_ia + tasa_reparacion * delta)

	emit_signal("corrupcion_cambiada", integridad_ia)

func reportar_linea_de_vision(ve_al_enemigo: bool):
	# Solo dispara el cambio si el estado visual realmente cambió
	if ve_al_enemigo != enemigo_en_vista:
		enemigo_en_vista = ve_al_enemigo
		emit_signal("enemigo_avistado", enemigo_en_vista)
