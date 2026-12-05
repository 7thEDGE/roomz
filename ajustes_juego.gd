# Autoload: GestorAjustes
# Guarda ajustes de juego que no son gráficos (por ahora, la sensibilidad).
# La configuración se mantiene entre escenas y entre partidas.
extends Node

signal sensibilidad_cambiada(valor: float)

const RUTA_CONFIG := "user://ajustes_juego.cfg"
const SENSIBILIDAD_MIN := 0.25
const SENSIBILIDAD_MAX := 2.5
const SENSIBILIDAD_DEFECTO := 1.0

var sensibilidad_camara: float = SENSIBILIDAD_DEFECTO

func _ready() -> void:
	var config := ConfigFile.new()
	if config.load(RUTA_CONFIG) == OK:
		var valor: float = float(config.get_value("controles", "sensibilidad", SENSIBILIDAD_DEFECTO))
		sensibilidad_camara = clampf(valor, SENSIBILIDAD_MIN, SENSIBILIDAD_MAX)

func establecer_sensibilidad(valor: float) -> void:
	var nuevo: float = clampf(snappedf(valor, 0.05), SENSIBILIDAD_MIN, SENSIBILIDAD_MAX)
	if is_equal_approx(nuevo, sensibilidad_camara):
		return
	sensibilidad_camara = nuevo
	var config := ConfigFile.new()
	config.set_value("controles", "sensibilidad", sensibilidad_camara)
	config.save(RUTA_CONFIG)
	sensibilidad_cambiada.emit(sensibilidad_camara)
