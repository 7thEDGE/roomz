# Nodo: SpotLight3D (Linterna, hijo de Cabeza o Camera3D)
extends SpotLight3D

signal criatura_stuneada(criatura: Node, duracion_stun: float)
signal cooldown_linterna_cambiado(en_cooldown: bool, tiempo_restante: float)
signal luz_apuntando_criatura(criatura: Node, en_cara: bool)

@export var alcance_luz: float = 15.0
@export var angulo_haz_deg: float = 35.0
@export var angulo_cara_deg: float = 14.0
@export var duracion_stun: float = 3.0
@export var duracion_cooldown: float = 30.0

var linterna_encendida: bool = false
var tiempo_cooldown_restante: float = 0.0

func _ready():
	visible = false
	light_energy = 2.5

func _unhandled_input(event):
	if event.is_action_pressed("alternar_linterna"):
		linterna_encendida = !linterna_encendida
		visible = linterna_encendida
		if not linterna_encendida:
			emit_signal("luz_apuntando_criatura", null, false)

func _process(delta):
	if tiempo_cooldown_restante > 0.0:
		var estaba_en_cd = true
		tiempo_cooldown_restante = max(0.0, tiempo_cooldown_restante - delta)
		emit_signal("cooldown_linterna_cambiado", tiempo_cooldown_restante > 0.0, tiempo_cooldown_restante)
		if estaba_en_cd and tiempo_cooldown_restante == 0.0:
			emit_signal("cooldown_linterna_cambiado", false, 0.0)

func evaluar_iluminacion_criatura(criatura: Node3D):
	if not linterna_encendida or criatura == null or not is_instance_valid(criatura):
		emit_signal("luz_apuntando_criatura", criatura, false)
		return

	# El ciego no reacciona a la luz
	if criatura.get("es_ciego") == true:
		emit_signal("luz_apuntando_criatura", criatura, false)
		return

	var origen_luz = global_position
	var frente_luz = -global_transform.basis.z
	var punto_cara = criatura.global_position + Vector3.UP * 1.5

	var hacia_cara = punto_cara - origen_luz
	var distancia = hacia_cara.length()
	if distancia > alcance_luz or distancia <= 0.01:
		emit_signal("luz_apuntando_criatura", criatura, false)
		return

	var angulo_deg = rad_to_deg(frente_luz.angle_to(hacia_cara.normalized()))

	if angulo_deg <= angulo_haz_deg * 0.5:
		emit_signal("luz_apuntando_criatura", criatura, true)
		if criatura.has_method("recibir_estimulo_luz"):
			criatura.recibir_estimulo_luz(origen_luz)

	if angulo_deg <= angulo_cara_deg * 0.5 and tiempo_cooldown_restante <= 0.0:
		if criatura.has_method("aplicar_stun"):
			criatura.aplicar_stun(duracion_stun)
			tiempo_cooldown_restante = duracion_cooldown
			emit_signal("criatura_stuneada", criatura, duracion_stun)
			emit_signal("cooldown_linterna_cambiado", true, tiempo_cooldown_restante)
