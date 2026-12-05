# Nodo: Node3D (Pista escaneable con el visor)
# Ahora es una frase/nota ilegible en la pared: hay que buscarla y escanearla.
extends Node3D

signal pista_completada(indice_senuelo: int, texto_pista: String)

@export var indice_senuelo: int = 1
@export var texto_pista: String = "REGISTRO DE MANTENIMIENTO"
@export var color_pista: Color = Color(0.7, 0.68, 0.62, 1.0)
@export var velocidad_escaneo: float = 25.0
@export var rango_escaneo: float = 12.0

var progreso: float = 0.0
var completada: bool = false
var siendo_escaneada: bool = false

var _malla: MeshInstance3D = null
var _material: StandardMaterial3D = null
var _anillo: MeshInstance3D = null
var _luz: OmniLight3D = null
var _tiempo: float = 0.0
var _y_base: float = 0.0
var _label: Label3D = null

func _ready() -> void:
	add_to_group("pistas_escaneables")
	_y_base = position.y
	_crear_visual()

func _process(delta: float) -> void:
	_tiempo += delta
	# Sin flotar/rotar como bola. Solo un leve "ruido" visual al escanear.
	if siendo_escaneada and _label:
		_label.modulate.a = 0.55 + sin(_tiempo * 18.0) * 0.1
	elif _label and not completada:
		_label.modulate.a = 0.38

func _crear_visual() -> void:
	# Placa/papel pegado a la pared
	_malla = MeshInstance3D.new()
	_malla.name = "Placa"
	var box := BoxMesh.new()
	box.size = Vector3(0.75, 0.35, 0.02)
	_malla.mesh = box
	_material = StandardMaterial3D.new()
	_material.albedo_color = Color(0.42, 0.39, 0.34, 0.9)
	_material.roughness = 1.0
	_malla.material_override = _material
	add_child(_malla)

	_label = Label3D.new()
	_label.name = "TextoIlegible"
	_label.text = _texto_ilegible(texto_pista)
	_label.position = Vector3(0, 0, 0.02)
	_label.font_size = 18
	_label.modulate = Color(0.15, 0.12, 0.1, 0.38)
	_label.outline_modulate = Color(0,0,0,0)
	_label.width = 120.0
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_label)

	# Sin luz llamativa (hay que buscarla). Solo una ayuda minima casi nula.
	_luz = null
	_anillo = null

func _texto_ilegible(base: String) -> String:
	var letras := "xX/\\|-=~#%?*"
	var out := ""
	var n := maxi(10, base.length())
	for i in range(n):
		if i % 6 == 5:
			out += " "
		else:
			out += letras[randi() % letras.length()]
	return out

func escanear(delta: float) -> void:
	if completada:
		return
	siendo_escaneada = true
	progreso = minf(100.0, progreso + velocidad_escaneo * delta)
	_aplicar_estado_visual()
	if progreso >= 100.0:
		completada = true
		_aplicar_estado_visual()
		pista_completada.emit(indice_senuelo, texto_pista)

func dejar_de_escanear() -> void:
	siendo_escaneada = false

func reiniciar() -> void:
	progreso = 0.0
	completada = false
	siendo_escaneada = false
	_aplicar_estado_visual()

func _aplicar_estado_visual() -> void:
	if _material == null:
		return
	if completada:
		_material.albedo_color = Color(0.3, 0.45, 0.35, 1.0)
		if _label:
			_label.text = texto_pista
			_label.modulate = Color(0.75, 1.0, 0.8, 0.9)
	else:
		var t: float = clampf(progreso / 100.0, 0.0, 1.0)
		_material.albedo_color = Color(0.42 + t*0.1, 0.39, 0.34, 0.9)
		if _label:
			_label.modulate = Color(0.2, 0.18, 0.15, 0.35 + t * 0.25)
