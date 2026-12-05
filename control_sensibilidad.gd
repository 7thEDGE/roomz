# Va dentro del panel de ajustes, en un VBoxContainer.
# El slider modifica y guarda la sensibilidad de cámara al instante.
extends VBoxContainer

@onready var slider: HSlider = $HSliderSensibilidad
@onready var lbl_valor: Label = $LblValor

func _ready() -> void:
	slider.min_value = GestorAjustes.SENSIBILIDAD_MIN
	slider.max_value = GestorAjustes.SENSIBILIDAD_MAX
	slider.step = 0.05
	slider.value = GestorAjustes.sensibilidad_camara
	slider.value_changed.connect(_on_valor_cambiado)
	GestorAjustes.sensibilidad_cambiada.connect(_on_sensibilidad_externa)
	_actualizar_texto(slider.value)

func _on_valor_cambiado(valor: float) -> void:
	GestorAjustes.establecer_sensibilidad(valor)
	_actualizar_texto(valor)

func _on_sensibilidad_externa(valor: float) -> void:
	if not is_equal_approx(slider.value, valor):
		slider.set_value_no_signal(valor)
	_actualizar_texto(valor)

func _actualizar_texto(valor: float) -> void:
	lbl_valor.text = "Sensibilidad: %.2fx" % valor
