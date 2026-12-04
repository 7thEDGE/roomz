extends Control

@onready var boton_graficos: Button = $BotonCambiarGraficos # Ajusta la ruta a tu botón

func _ready() -> void:
	actualizar_texto_boton()

func actualizar_texto_boton() -> void:
	if GestorGraficos.es_modo_compatible():
		boton_graficos.text = "Gráficos: Modo Compatible (Cambiar a Realista)"
	else:
		boton_graficos.text = "Gráficos: Modo Realista (Cambiar a Compatible)"

func _on_boton_cambiar_graficos_pressed() -> void:
	# Si está en compatible (true), pasa a realista (false), y viceversa
	var ir_a_compatible := not GestorGraficos.es_modo_compatible()
	GestorGraficos.cambiar_modo_grafico(ir_a_compatible)
