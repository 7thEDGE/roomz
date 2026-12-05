extends VBoxContainer

@onready var slider: HSlider = $HSliderSensibilidad
@onready var lbl_valor: Label = $LblValor
var _slider_mando: HSlider = null
var _lbl_mando: Label = null

func _ready() -> void:
	# Sección propia de sensibilidad (separada visualmente de gráficos)
	var lbl_titulo := get_node_or_null("LblSensibilidad") as Label
	if lbl_titulo:
		lbl_titulo.text = "SENSIBILIDAD (MOUSE)"
	# slider mouse
	slider.min_value = GestorAjustes.SENSIBILIDAD_MIN
	slider.max_value = GestorAjustes.SENSIBILIDAD_MAX
	slider.step = 0.05
	slider.value = GestorAjustes.sensibilidad_camara
	slider.value_changed.connect(_on_valor_cambiado)
	GestorAjustes.sensibilidad_cambiada.connect(_on_sensibilidad_externa)
	_actualizar_texto(slider.value)

	# Mando
	var sep := HSeparator.new()
	add_child(sep)
	var lbl_t := Label.new()
	lbl_t.text = "SENSIBILIDAD (MANDO)"
	add_child(lbl_t)
	_slider_mando = HSlider.new()
	_slider_mando.min_value = GestorAjustes.SENSIBILIDAD_MANDO_MIN
	_slider_mando.max_value = GestorAjustes.SENSIBILIDAD_MANDO_MAX
	_slider_mando.step = 0.05
	_slider_mando.value = GestorAjustes.sensibilidad_mando
	_slider_mando.custom_minimum_size = Vector2(220, 0)
	_slider_mando.value_changed.connect(_on_valor_mando_cambiado)
	add_child(_slider_mando)
	_lbl_mando = Label.new()
	_lbl_mando.text = "Sensibilidad mando: %.2fx" % GestorAjustes.sensibilidad_mando
	add_child(_lbl_mando)
	if GestorAjustes.has_signal("sensibilidad_mando_cambiada"):
		GestorAjustes.sensibilidad_mando_cambiada.connect(_on_sensibilidad_mando_externa)

func _on_valor_cambiado(valor: float) -> void:
	GestorAjustes.establecer_sensibilidad(valor)
	_actualizar_texto(valor)

func _on_sensibilidad_externa(valor: float) -> void:
	if not is_equal_approx(slider.value, valor):
		slider.set_value_no_signal(valor)
	_actualizar_texto(valor)

func _on_valor_mando_cambiado(valor: float) -> void:
	if GestorAjustes.has_method("establecer_sensibilidad_mando"):
		GestorAjustes.establecer_sensibilidad_mando(valor)
	_actualizar_texto_mando(valor)

func _on_sensibilidad_mando_externa(valor: float) -> void:
	if _slider_mando and not is_equal_approx(_slider_mando.value, valor):
		_slider_mando.set_value_no_signal(valor)
	_actualizar_texto_mando(valor)

func _actualizar_texto(valor: float) -> void:
	lbl_valor.text = "Sensibilidad mouse: %.2fx" % valor

func _actualizar_texto_mando(valor: float) -> void:
	if _lbl_mando:
		_lbl_mando.text = "Sensibilidad mando: %.2fx" % valor
