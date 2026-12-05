# Nodo: Node (Micro-fallos eléctricos de la sala)
# Cada cierto tiempo, 1-3 bombillos parpadean durante unos segundos. Es solo
# ambiente: no afecta a las criaturas, al ruido ni a la mecánica del puzzle.
extends Node

@export var intervalo_min: float = 26.0
@export var intervalo_max: float = 52.0
@export var duracion_min: float = 2.0
@export var duracion_max: float = 4.5
@export var max_luces_por_fallo: int = 3

var _luces: Array[Light3D] = []
var _energias: Dictionary = {}
var _tiempo_para_fallo: float = 0.0
var _activo: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_recoger_luces()
	_reiniciar_temporizador()

func _recoger_luces() -> void:
	_luces.clear()
	_energias.clear()
	var sala := get_parent().get_node_or_null("Sala_0")
	if sala == null:
		return
	for nodo in sala.find_children("Bombillo_*", "", true, false):
		var luz := nodo.get_node_or_null("Luz") as Light3D
		if luz:
			_luces.append(luz)
			_energias[luz] = luz.light_energy

func _reiniciar_temporizador() -> void:
	_tiempo_para_fallo = randf_range(intervalo_min, intervalo_max)

func _process(delta: float) -> void:
	if _activo:
		return
	var mundo := get_parent()
	if mundo != null:
		# Solo dentro de la sala y con el juego en marcha.
		if mundo.get("_ya_entro") != true:
			return
		if mundo.get("juego_bloqueado_por_borrado") == true:
			return
	_tiempo_para_fallo -= delta
	if _tiempo_para_fallo <= 0.0:
		_reiniciar_temporizador()
		provocar_fallo()

func provocar_fallo() -> void:
	if _activo or _luces.is_empty():
		return
	_activo = true

	var candidatas: Array = _luces.duplicate()
	candidatas.shuffle()
	var cantidad: int = randi_range(1, mini(max_luces_por_fallo, candidatas.size()))
	var seleccion: Array = candidatas.slice(0, cantidad)
	var duracion: float = randf_range(duracion_min, duracion_max)
	var transcurrido: float = 0.0

	while transcurrido < duracion:
		var mundo := get_parent()
		if mundo != null:
			# Si se sale de la sala o se reinicia, se corta y se restaura la luz.
			if mundo.get("_ya_entro") != true or mundo.get("juego_bloqueado_por_borrado") == true:
				break
		for luz in seleccion:
			if is_instance_valid(luz):
				var base: float = _energias.get(luz, luz.light_energy)
				luz.light_energy = base * randf_range(0.02, 0.35)
		var apagado: float = randf_range(0.05, 0.14)
		await get_tree().create_timer(apagado, false).timeout
		for luz in seleccion:
			if is_instance_valid(luz):
				var base: float = _energias.get(luz, luz.light_energy)
				luz.light_energy = base * randf_range(0.75, 1.0)
		var pausa: float = randf_range(0.08, 0.28)
		await get_tree().create_timer(pausa, false).timeout
		transcurrido += apagado + pausa

	for luz in seleccion:
		if is_instance_valid(luz):
			luz.light_energy = _energias.get(luz, luz.light_energy)
	_activo = false
