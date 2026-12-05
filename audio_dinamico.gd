# Nodo: Node (Gestor de audio, hijo de Mundo o Autoload)
extends Node

@export var velocidad_fade: float = 3.5

@export_group("Reproductores")
@export var player_ambiente: AudioStreamPlayer
@export var player_persecucion: AudioStreamPlayer
@export var player_estatica: AudioStreamPlayer
@export var player_pasos: AudioStreamPlayer

@export_group("Intervalos de pasos (segundos)")
@export var intervalo_caminar: float = 0.52
@export var intervalo_correr: float = 0.30

var en_persecucion: bool = false
var visor_activo: bool = false
var nivel_estatica: float = 0.0
var revelando_entidad: bool = false
var velocidad_jugador: float = 0.0
var agachado: bool = false
var temporizador_pasos: float = 0.0
var _snd_entidad: AudioStreamPlayer = null

func _ready():
	# Mientras no haya archivos de audio asignados, no intentar reproducir:
	# así el prototipo funciona en silencio sin llenar la consola de errores.
	_try_play(player_ambiente, 0.0)
	_try_play(player_persecucion, -80.0)
	_try_play(player_estatica, -80.0)
	# Paso de criatura generado por código (sin archivos externos).
	_snd_entidad = AudioStreamPlayer.new()
	_snd_entidad.stream = _crear_paso_entidad()
	_snd_entidad.volume_db = -80.0
	add_child(_snd_entidad)

func _try_play(reproductor: AudioStreamPlayer, volumen: float) -> void:
	if reproductor == null or reproductor.stream == null or reproductor.playing:
		return
	reproductor.volume_db = volumen
	reproductor.play()

func _process(delta):
	_actualizar_musica(delta)
	_actualizar_estatica(delta)
	_actualizar_pasos(delta)

func _actualizar_musica(delta: float):
	var objetivo_persecucion_db: float = 0.0 if en_persecucion else -80.0
	var objetivo_ambiente_db: float = -10.0 if en_persecucion else 0.0
	var factor: float = clampf(delta * velocidad_fade, 0.0, 1.0)

	if player_persecucion:
		player_persecucion.volume_db = lerpf(player_persecucion.volume_db, objetivo_persecucion_db, factor)

	if player_ambiente:
		player_ambiente.volume_db = lerpf(player_ambiente.volume_db, objetivo_ambiente_db, factor)

func _actualizar_estatica(delta: float):
	if not player_estatica:
		return

	var objetivo_db: float = -80.0
	if visor_activo:
		if revelando_entidad:
			# Ruido alto cuando estás revelando a la criatura/entidad
			var intensidad_segura: float = clampf(nivel_estatica, 0.0, 1.0)
			objetivo_db = lerpf(-12.0, -2.0, intensidad_segura)
		else:
			# Estática normal encendida: más que apagada, pero sin hacer tanto ruido
			objetivo_db = -26.0

	player_estatica.volume_db = lerpf(player_estatica.volume_db, objetivo_db, clampf(delta * 8.0, 0.0, 1.0))

func _actualizar_pasos(_delta: float):
	# Pasos desactivados: solo se usa estática.
	temporizador_pasos = 0.0
	return

func establecer_persecucion(activa: bool):
	en_persecucion = activa

func actualizar_visor_audio(activo: bool, estatica: float, revelando: bool = false):
	visor_activo = activo
	nivel_estatica = clampf(estatica, 0.0, 1.0)
	revelando_entidad = revelando and activo

func actualizar_movimiento_jugador(velocidad: float, esta_agachado: bool):
	velocidad_jugador = velocidad
	agachado = esta_agachado

func reproducir_ruido_entidad(nivel: float, posicion: Vector3) -> void:
	if _snd_entidad == null or _snd_entidad.stream == null:
		return
	# Estática de la criatura: más fuerte cerca, inaudible lejos.
	var jugador = get_tree().get_first_node_in_group("jugador")
	if jugador == null:
		return
	var distancia: float = jugador.global_position.distance_to(posicion)
	var distancia_max: float = 14.0
	if distancia > distancia_max:
		return
	var cercania: float = 1.0 - clampf(distancia / distancia_max, 0.0, 1.0)
	# curva suave para que se note sobre todo cuando está cerca
	cercania = cercania * cercania
	_snd_entidad.pitch_scale = randf_range(0.95, 1.05)
	_snd_entidad.volume_db = lerpf(-40.0, -8.0, clampf(cercania * clampf(nivel, 0.2, 1.0), 0.0, 1.0))
	_snd_entidad.play()

func _crear_paso_entidad() -> AudioStreamWAV:
	# Estática corta: presencia de la criatura (sin pasos).
	var sample_rate: int = 22050
	var dur: float = 0.22
	var length: int = int(sample_rate * dur)
	var data := PackedByteArray()
	data.resize(length * 2)
	for i in range(length):
		var t: float = float(i) / float(sample_rate)
		var env: float = exp(-t * 10.0)
		var ruido: float = randf_range(-1.0, 1.0) * env * 0.75
		var chispa: float = sin(TAU * 55.0 * t) * exp(-t * 18.0) * 0.12
		var val: int = int(clampf(ruido + chispa, -1.0, 1.0) * 32767.0)
		data[i * 2] = val & 0xFF
		data[i * 2 + 1] = (val >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = data
	return wav

func reiniciar() -> void:
	en_persecucion = false
	visor_activo = false
	nivel_estatica = 0.0
	revelando_entidad = false
	velocidad_jugador = 0.0
	agachado = false
	temporizador_pasos = 0.0
	if _snd_entidad:
		_snd_entidad.stop()
