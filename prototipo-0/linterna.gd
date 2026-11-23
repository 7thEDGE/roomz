# Nodo: SpotLight3D (Linterna, hijo de Cabeza o Camera3D)
extends SpotLight3D

signal criatura_stuneada(criatura: Node, duracion_stun: float)
signal cooldown_linterna_cambiado(en_cooldown: bool, tiempo_restante: float)
signal luz_apuntando_criatura(criatura: Node, en_cara: bool)

@export var alcance_luz: float = 15.0
@export var angulo_haz_deg: float = 35.0
@export var angulo_cara_deg: float = 14.0
@export var duracion_stun: float = 4.0
@export var duracion_cooldown: float = 30.0

const ENERGIA_NORMAL: float = 8.0

@onready var lente = get_parent().get_node_or_null("ModeloLinterna/Lente")

var linterna_encendida: bool = false
var tiempo_cooldown_restante: float = 0.0

func _ready():
	visible = false
	light_energy = ENERGIA_NORMAL
	_actualizar_lente(false)

# Apuntar como en Dead by Daylight: se mantiene pulsado el botón.
func apuntar(activo: bool) -> void:
	if linterna_encendida == activo:
		return
	linterna_encendida = activo
	visible = activo
	_actualizar_lente(activo)
	if not activo:
		luz_apuntando_criatura.emit(null, false)

func _actualizar_lente(encendida: bool) -> void:
	if lente == null or lente.material_override == null:
		return
	var mat: StandardMaterial3D = lente.material_override
	mat.emission_energy_multiplier = 0.8 if encendida else 0.0

func _process(delta):
	if tiempo_cooldown_restante <= 0.0:
		return
	tiempo_cooldown_restante = maxf(0.0, tiempo_cooldown_restante - delta)
	cooldown_linterna_cambiado.emit(tiempo_cooldown_restante > 0.0, tiempo_cooldown_restante)

func evaluar_iluminacion_criatura(criatura: Node3D):
	if not linterna_encendida or criatura == null or not is_instance_valid(criatura):
		luz_apuntando_criatura.emit(criatura, false)
		return

	# El ciego no reacciona a la luz
	if criatura.get("es_ciego") == true:
		luz_apuntando_criatura.emit(criatura, false)
		return

	var origen_luz: Vector3 = global_position
	var frente_luz: Vector3 = -global_transform.basis.z
	var punto_cara: Vector3 = criatura.global_position + Vector3.UP * 1.5

	var hacia_cara: Vector3 = punto_cara - origen_luz
	var distancia: float = hacia_cara.length()
	if distancia > alcance_luz or distancia <= 0.01:
		luz_apuntando_criatura.emit(criatura, false)
		return

	var angulo_deg: float = rad_to_deg(frente_luz.angle_to(hacia_cara.normalized()))

	if angulo_deg <= angulo_haz_deg * 0.5:
		luz_apuntando_criatura.emit(criatura, true)
		if criatura.has_method("recibir_estimulo_luz"):
			criatura.recibir_estimulo_luz(origen_luz)

	if angulo_deg <= angulo_cara_deg * 0.5 and tiempo_cooldown_restante <= 0.0:
		if criatura.has_method("aplicar_stun"):
			criatura.aplicar_stun(duracion_stun)
			tiempo_cooldown_restante = duracion_cooldown
			criatura_stuneada.emit(criatura, duracion_stun)
			cooldown_linterna_cambiado.emit(true, tiempo_cooldown_restante)

func reiniciar() -> void:
	linterna_encendida = false
	visible = false
	light_energy = ENERGIA_NORMAL
	_actualizar_lente(false)
	tiempo_cooldown_restante = 0.0
	cooldown_linterna_cambiado.emit(false, 0.0)
	luz_apuntando_criatura.emit(null, false)
