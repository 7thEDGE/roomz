# Nodo: SpotLight3D (Linterna, hijo de Cabeza o Camera3D)
extends SpotLight3D

signal criatura_stuneada(criatura: Node, duracion_stun: float)
signal cooldown_linterna_cambiado(en_cooldown: bool, tiempo_restante: float)
signal luz_apuntando_criatura(criatura: Node, en_cara: bool)

@export var alcance_luz: float = 15.0
@export var angulo_haz_deg: float = 35.0
@export var angulo_cara_deg: float = 14.0
@export var duracion_stun: float = 4.0
@export var duracion_cooldown: float = 50.0
@export var tiempo_para_cegar: float = 1.2

const ENERGIA_NORMAL: float = 14.0
# Brillo reducido mientras se recarga; vuelve a ENERGIA_NORMAL al estar lista.
const ENERGIA_RECARGA: float = 3.0

@onready var lente = get_parent().get_node_or_null("ModeloLinterna/Lente")

var linterna_encendida: bool = false
var tiempo_cooldown_restante: float = 0.0
var _tiempo_parpadeo: float = 0.0
var _snd_click: AudioStreamPlayer = null
var _tiempo_apuntando_ojos: float = 0.0

func _ready():
	visible = false
	light_color = Color(1.0, 0.96, 0.88, 1.0)
	light_energy = ENERGIA_NORMAL
	light_volumetric_fog_energy = 1.0
	shadow_enabled = true
	_configurar_modelo()
	_actualizar_lente(false)
	_snd_click = AudioStreamPlayer.new()
	_snd_click.stream = _crear_click()
	_snd_click.volume_db = -8.0
	add_child(_snd_click)

# Apuntar como en Dead by Daylight: se mantiene pulsado el botón.
func apuntar(activo: bool) -> void:
	if linterna_encendida == activo:
		return
	linterna_encendida = activo
	visible = activo
	_actualizar_lente(activo)
	_reproducir_click(activo)
	if not activo:
		luz_apuntando_criatura.emit(null, false)
	_sincronizar_luz()

func _configurar_modelo() -> void:
	# La luz solo afecta a la capa 1; el modelo se pone en la capa 2 para que su
	# propio haz no lo ilumine. La cámara sigue viéndolo porque ve todas las capas.
	light_cull_mask = 1
	var camara := get_parent()
	var modelo := camara.get_node_or_null("ModeloLinterna") as Node3D
	if modelo == null:
		return
	for malla in modelo.find_children("*", "MeshInstance3D", true, false):
		malla.layers = 2
	var lente_nodo := modelo.get_node_or_null("Lente") as Node3D
	if lente_nodo:
		# Origen de luz justo delante de la lente: el modelo queda detrás.
		position = camara.to_local(lente_nodo.global_position) + Vector3(0, 0, -0.05)

func _actualizar_lente(encendida: bool) -> void:
	_actualizar_brillo_lente(0.8 if encendida else 0.0)

func _actualizar_brillo_lente(valor: float) -> void:
	if lente == null or lente.material_override == null:
		return
	var mat: StandardMaterial3D = lente.material_override
	mat.emission_energy_multiplier = valor

func _process(delta):
	if tiempo_cooldown_restante > 0.0:
		tiempo_cooldown_restante = maxf(0.0, tiempo_cooldown_restante - delta)
		cooldown_linterna_cambiado.emit(tiempo_cooldown_restante > 0.0, tiempo_cooldown_restante)

	# Al cegar a la criatura, la linterna se apaga y enciende a golpes.
	if _tiempo_parpadeo > 0.0:
		_tiempo_parpadeo = maxf(0.0, _tiempo_parpadeo - delta)
		if _tiempo_parpadeo > 0.0:
			light_energy = ENERGIA_NORMAL * randf_range(0.15, 1.0)
			_actualizar_brillo_lente(randf_range(0.05, 0.9))
			return
	_sincronizar_luz()

# Mantiene el brillo acorde al cooldown: tenue recargando, completa cuando ya
# puede volver a cegar.
func _sincronizar_luz() -> void:
	if _tiempo_parpadeo > 0.0:
		return
	if tiempo_cooldown_restante > 0.0:
		light_energy = ENERGIA_RECARGA
		_actualizar_brillo_lente(0.2 if linterna_encendida else 0.0)
	else:
		light_energy = ENERGIA_NORMAL
		_actualizar_lente(linterna_encendida)

func evaluar_iluminacion_criatura(criatura: Node3D):
	if not linterna_encendida or criatura == null or not is_instance_valid(criatura):
		luz_apuntando_criatura.emit(criatura, false)
		return

	# El ciego no reacciona a la luz.
	if criatura.get("es_ciego") == true:
		_tiempo_apuntando_ojos = maxf(0.0, _tiempo_apuntando_ojos - get_process_delta_time() * 2.0)
		if criatura.has_method("recibir_molestia_luz"):
			criatura.recibir_molestia_luz(false)
		luz_apuntando_criatura.emit(criatura, false)
		return

	var origen_luz: Vector3 = global_position
	var frente_luz: Vector3 = -global_transform.basis.z
	var punto_cara: Vector3 = criatura.global_position + Vector3.UP * 2.2
	var forma = criatura.get_node_or_null("FormaEnemigo")
	if forma:
		var cabeza = forma.get_node_or_null("Cabeza")
		if cabeza:
			punto_cara = (cabeza as Node3D).global_position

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
		_tiempo_apuntando_ojos = minf(tiempo_para_cegar, _tiempo_apuntando_ojos + get_process_delta_time())
		# Mientras se está cegando, la entidad se vuelve más lenta.
		if criatura.has_method("aplicar_ralentizacion"):
			criatura.aplicar_ralentizacion(0.2, 0.35)
		if criatura.has_method("recibir_molestia_luz"):
			criatura.recibir_molestia_luz(true)
		if _tiempo_apuntando_ojos >= tiempo_para_cegar:
			if criatura.has_method("aplicar_stun"):
				criatura.aplicar_stun(duracion_stun, true)
				_tiempo_parpadeo = 1.2
				tiempo_cooldown_restante = duracion_cooldown
				criatura_stuneada.emit(criatura, duracion_stun)
				cooldown_linterna_cambiado.emit(true, tiempo_cooldown_restante)
				_tiempo_apuntando_ojos = 0.0
	else:
		_tiempo_apuntando_ojos = maxf(0.0, _tiempo_apuntando_ojos - get_process_delta_time() * 2.0)
		if criatura != null and criatura.has_method("recibir_molestia_luz"):
			criatura.recibir_molestia_luz(false)

func reiniciar() -> void:
	linterna_encendida = false
	visible = false
	light_energy = ENERGIA_NORMAL
	_actualizar_lente(false)
	_tiempo_parpadeo = 0.0
	_tiempo_apuntando_ojos = 0.0
	tiempo_cooldown_restante = 0.0
	cooldown_linterna_cambiado.emit(false, 0.0)
	luz_apuntando_criatura.emit(null, false)

func _reproducir_click(encendida: bool) -> void:
	if _snd_click == null:
		return
	_snd_click.pitch_scale = 1.15 if encendida else 0.85
	_snd_click.play()

func _crear_click() -> AudioStreamWAV:
	# Click corto generado por código (sin archivos externos).
	var sample_rate: int = 22050
	var dur: float = 0.045
	var length: int = int(sample_rate * dur)
	var data := PackedByteArray()
	data.resize(length * 2)
	for i in range(length):
		var t: float = float(i) / float(sample_rate)
		var env: float = exp(-t * 90.0)
		var noise: float = randf_range(-1.0, 1.0)
		var tone: float = sin(TAU * 1800.0 * t) * 0.4
		var sample: float = clampf((noise * 0.7 + tone) * env, -1.0, 1.0)
		var val: int = int(sample * 32767.0)
		data[i * 2] = val & 0xFF
		data[i * 2 + 1] = (val >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = data
	return wav
