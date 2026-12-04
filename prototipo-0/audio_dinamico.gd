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

func _actualizar_pasos(delta: float):
	if not player_pasos or agachado or velocidad_jugador < 0.5:
		temporizador_pasos = 0.0
		return

	var es_corriendo: bool = velocidad_jugador > 5.2
	var intervalo: float = intervalo_correr if es_corriendo else intervalo_caminar

	temporizador_pasos += delta
	if temporizador_pasos >= intervalo:
		temporizador_pasos = 0.0
		player_pasos.pitch_scale = randf_range(0.94, 1.06)
		player_pasos.volume_db = -3.0 if es_corriendo else -11.0
		player_pasos.play()

func establecer_persecucion(activa: bool):
	en_persecucion = activa

func actualizar_visor_audio(activo: bool, estatica: float, revelando: bool = false):
	visor_activo = activo
	nivel_estatica = clampf(estatica, 0.0, 1.0)
	revelando_entidad = revelando and activo

func actualizar_movimiento_jugador(velocidad: float, esta_agachado: bool):
	velocidad_jugador = velocidad
	agachado = esta_agachado

func reproducir_ruido_entidad(nivel: float, _posicion: Vector3) -> void:
	if _snd_entidad == null or _snd_entidad.stream == null:
		return
	_snd_entidad.pitch_scale = randf_range(0.92, 1.08)
	_snd_entidad.volume_db = lerpf(-24.0, -9.0, clampf(nivel, 0.0, 1.0))
	_snd_entidad.play()

func _crear_paso_entidad() -> AudioStreamWAV:
	# Golpe bajo y apagado: suena a criatura moviéndose, no a paso del jugador.
	var sample_rate: int = 22050
	var dur: float = 0.16
	var length: int = int(sample_rate * dur)
	var data := PackedByteArray()
	data.resize(length * 2)
	for i in range(length):
		var t: float = float(i) / float(sample_rate)
		var fase: float = TAU * (72.0 * t - 30.0 * t * t)
		var tono: float = sin(fase) * exp(-t * 20.0) * 0.55
		var ruido: float = randf_range(-1.0, 1.0) * exp(-t * 45.0) * 0.18
		var val: int = int(clampf(tono + ruido, -1.0, 1.0) * 32767.0)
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
