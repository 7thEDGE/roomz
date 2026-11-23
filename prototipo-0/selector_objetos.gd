# Nodo: CanvasLayer (interfaz para elegir uno de los 3 objetos al entrar)
extends CanvasLayer

signal objeto_elegido(tipo_objeto: int)

const NOMBRES: Array[String] = ["Caja musical", "Linterna", "Reloj"]

@onready var contenedor: Control = $ContenedorSelector
@onready var btn0: Button = $ContenedorSelector/CenterContainer/VBoxContainer/BtnObjeto0
@onready var btn1: Button = $ContenedorSelector/CenterContainer/VBoxContainer/BtnObjeto1
@onready var btn2: Button = $ContenedorSelector/CenterContainer/VBoxContainer/BtnObjeto2

var _opciones: Array = []

func _ready() -> void:
	layer = 10
	contenedor.visible = false
	btn0.pressed.connect(_on_boton_presionado.bind(0))
	btn1.pressed.connect(_on_boton_presionado.bind(1))
	btn2.pressed.connect(_on_boton_presionado.bind(2))

func mostrar_opciones(opciones: Array) -> void:
	_opciones = opciones.duplicate()
	var botones: Array[Button] = [btn0, btn1, btn2]
	for i in range(botones.size()):
		var texto: String = "?"
		if i < _opciones.size():
			var tipo: int = int(_opciones[i])
			if tipo >= 0 and tipo < NOMBRES.size():
				texto = NOMBRES[tipo]
		botones[i].text = "%d. %s" % [i + 1, texto]
	contenedor.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	botones[0].grab_focus()

func ocultar() -> void:
	contenedor.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if not contenedor.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1: _elegir(0)
			KEY_2: _elegir(1)
			KEY_3: _elegir(2)

func _on_boton_presionado(indice: int) -> void:
	_elegir(indice)

func _elegir(indice: int) -> void:
	if indice < 0 or indice >= _opciones.size():
		return
	var tipo: int = int(_opciones[indice])
	contenedor.visible = false
	objeto_elegido.emit(tipo)
