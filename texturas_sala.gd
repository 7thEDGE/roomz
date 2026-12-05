# Nodo: Node3D (Sala_0)
# Aplica texturas PBR gratuitas (AmbientCG, CC0) a piso/paredes/techo/puerta/props.
# Carga JPGs en runtime (sin depender de .import) con fallback procedural.
extends Node3D

const RUTA_TEX := "res://assets/textures"

func _ready() -> void:
	var mat_pared := _mat_pbr(
		"PaintedPlaster017/PaintedPlaster017_1K-JPG_Color.jpg",
		"PaintedPlaster017/PaintedPlaster017_1K-JPG_Roughness.jpg",
		"PaintedPlaster017/PaintedPlaster017_1K-JPG_NormalGL.jpg",
		"", 0.0, Vector3(0.45, 0.45, 0.45), true
	)
	var mat_piso := _mat_pbr(
		"Concrete034/Concrete034_1K-JPG_Color.jpg",
		"Concrete034/Concrete034_1K-JPG_Roughness.jpg",
		"Concrete034/Concrete034_1K-JPG_NormalGL.jpg",
		"", 0.0, Vector3(0.35, 0.35, 0.35), true
	)
	var mat_techo := _mat_pbr(
		"PaintedPlaster017/PaintedPlaster017_1K-JPG_Color.jpg",
		"PaintedPlaster017/PaintedPlaster017_1K-JPG_Roughness.jpg",
		"PaintedPlaster017/PaintedPlaster017_1K-JPG_NormalGL.jpg",
		"", 0.0, Vector3(0.6, 0.6, 0.6), true
	)
	var mat_madera := _mat_pbr(
		"Wood049/Wood049_1K-JPG_Color.jpg",
		"Wood049/Wood049_1K-JPG_Roughness.jpg",
		"Wood049/Wood049_1K-JPG_NormalGL.jpg",
		"", 0.0, Vector3(1.2, 1.2, 1.2), false
	)
	var mat_metal := _mat_pbr(
		"Metal032/Metal032_1K-JPG_Color.jpg",
		"Metal032/Metal032_1K-JPG_Roughness.jpg",
		"Metal032/Metal032_1K-JPG_NormalGL.jpg",
		"Metal032/Metal032_1K-JPG_Metalness.jpg",
		1.0, Vector3(0.8, 0.8, 0.8), true
	)

	for nodo in find_children("*", "MeshInstance3D", true, false):
		var malla := nodo as MeshInstance3D
		if malla == null:
			continue
		var nombre_padre: String = String(malla.get_parent().name) if malla.get_parent() else ""
		var nombre_abuelo: String = ""
		if malla.get_parent() and malla.get_parent().get_parent():
			nombre_abuelo = String(malla.get_parent().get_parent().name)
		var nombre: String = String(malla.name)
		var material: StandardMaterial3D = null
		if nombre_padre.begins_with("Pared_") or nombre_padre.begins_with("MuroExterior"):
			material = mat_pared
		elif nombre_padre.begins_with("Suelo"):
			material = mat_piso
		elif nombre_padre.begins_with("Techo"):
			material = mat_techo
		elif nombre_padre == "Cuerpo" and nombre_abuelo == "Puerta":
			material = mat_madera
		elif nombre_padre.begins_with("PuertaSalida") or nombre == "PuertaVisual":
			material = mat_madera
		elif nombre_padre.begins_with("Casillero_") and nombre == "Cuerpo":
			material = mat_metal
		elif nombre_padre.begins_with("Terminal_") or nombre_padre.begins_with("Senuelo_"):
			material = mat_metal
		if material:
			malla.material_override = material
	_mejorar_modelos(mat_madera)

func _mejorar_modelos(mat_madera: StandardMaterial3D) -> void:
	# Puerta real en escena: Sala_0/Puerta/Cuerpo/Mesh
	var puerta := get_node_or_null("Puerta") as Node3D
	var cuerpo := get_node_or_null("Puerta/Cuerpo") as Node3D
	var mesh_puerta := get_node_or_null("Puerta/Cuerpo/Mesh") as MeshInstance3D
	if mesh_puerta and mesh_puerta.get_node_or_null("Manija") == null:
		var manija := MeshInstance3D.new()
		manija.name = "Manija"
		var m := BoxMesh.new()
		m.size = Vector3(0.10, 0.32, 0.10)
		manija.mesh = m
		manija.position = Vector3(1.08, 0.0, 0.16)
		var mat_manija := StandardMaterial3D.new()
		mat_manija.albedo_color = Color(0.72, 0.62, 0.28, 1.0)
		mat_manija.metallic = 0.9
		mat_manija.roughness = 0.25
		manija.material_override = mat_manija
		mesh_puerta.add_child(manija)
		var placa := MeshInstance3D.new()
		placa.name = "PlacaManija"
		var mp := BoxMesh.new()
		mp.size = Vector3(0.16, 0.45, 0.03)
		placa.mesh = mp
		placa.position = Vector3(1.08, 0.0, 0.11)
		placa.material_override = mat_manija
		mesh_puerta.add_child(placa)

	# Marco fijo (NO rota con la puerta). Va en Sala_0.
	if puerta and get_node_or_null("MarcoPuertaLobby") == null:
		var marco := Node3D.new()
		marco.name = "MarcoPuertaLobby"
		marco.position = puerta.position
		add_child(marco)
		var mat_marco := mat_madera.duplicate() as StandardMaterial3D
		mat_marco.uv1_scale = Vector3(1.0, 1.0, 1.0)
		_crear_caja_marco(marco, Vector3(-0.12, 1.8, 0.0), Vector3(0.24, 3.8, 0.35), mat_marco)
		_crear_caja_marco(marco, Vector3(3.12, 1.8, 0.0), Vector3(0.24, 3.8, 0.35), mat_marco)
		_crear_caja_marco(marco, Vector3(1.5, 3.72, 0.0), Vector3(3.48, 0.24, 0.35), mat_marco)

	# Pasillo corto para salir completo antes de que se cierre la puerta.
	if get_node_or_null("PasilloSalidaLobby") == null:
		var pasillo := Node3D.new()
		pasillo.name = "PasilloSalidaLobby"
		add_child(pasillo)
		var mat_pasillo := _mat_pbr(
			"PaintedPlaster017/PaintedPlaster017_1K-JPG_Color.jpg",
			"PaintedPlaster017/PaintedPlaster017_1K-JPG_Roughness.jpg",
			"PaintedPlaster017/PaintedPlaster017_1K-JPG_NormalGL.jpg",
			"", 0.0, Vector3(0.45, 0.45, 0.45), true
		)
		# Paredes laterales cortas del pasillo (desde z=12 hacia la sala)
		# Dejamos espacio para que la hoja de la puerta abra sin chocar.
		_crear_caja_marco(pasillo, Vector3(-2.7, 2.0, 9.5), Vector3(0.8, 4.0, 5.0), mat_pasillo)
		_crear_caja_marco(pasillo, Vector3(2.7, 2.0, 9.5), Vector3(0.8, 4.0, 5.0), mat_pasillo)
		_crear_caja_marco(pasillo, Vector3(0.0, 4.15, 9.5), Vector3(6.2, 0.3, 5.0), mat_pasillo)

	# Pantallas para terminales/senuelos (mejor silueta)
	for n in find_children("*", "StaticBody3D", true, false):
		var sb := n as StaticBody3D
		if sb == null:
			continue
		if not (String(sb.name).begins_with("Terminal_") or String(sb.name).begins_with("Senuelo_")):
			continue
		if sb.get_node_or_null("PantallaDetalle") != null:
			continue
		var pantalla := MeshInstance3D.new()
		pantalla.name = "PantallaDetalle"
		var sm := BoxMesh.new()
		sm.size = Vector3(0.55, 0.35, 0.05)
		pantalla.mesh = sm
		pantalla.position = Vector3(0.0, 0.35, 0.36)
		var mat_p := StandardMaterial3D.new()
		mat_p.albedo_color = Color(0.08, 0.18, 0.22, 1.0)
		mat_p.emission_enabled = true
		mat_p.emission = Color(0.15, 0.8, 0.9, 1.0)
		mat_p.emission_energy_multiplier = 0.5
		mat_p.roughness = 0.15
		pantalla.material_override = mat_p
		sb.add_child(pantalla)

func _crear_caja_marco(padre: Node3D, pos: Vector3, tam: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	padre.add_child(mi)
	# Colision simple para que no se atraviese.
	var sb := StaticBody3D.new()
	sb.position = pos
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = tam
	col.shape = shape
	sb.add_child(col)
	padre.add_child(sb)

func _mat_pbr(color_f: String, rough_f: String, normal_f: String, metal_f: String, metallic: float, uv_scale: Vector3, triplanar: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	var tex_color := _cargar_tex(color_f)
	var tex_rough := _cargar_tex(rough_f)
	var tex_normal := _cargar_tex(normal_f)
	var tex_metal := _cargar_tex(metal_f) if metal_f != "" else null
	if tex_color:
		mat.albedo_texture = tex_color
	if tex_rough:
		mat.roughness_texture = tex_rough
		mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		mat.roughness = 1.0
	if tex_normal:
		mat.normal_enabled = true
		mat.normal_texture = tex_normal
		mat.normal_scale = 1.0
	if tex_metal:
		mat.metallic = metallic
		mat.metallic_texture = tex_metal
		mat.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	else:
		mat.metallic = metallic
	mat.uv1_scale = uv_scale
	mat.uv1_triplanar = triplanar
	mat.uv1_world_triplanar = triplanar
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mat

func _cargar_tex(rel_path: String) -> Texture2D:
	if rel_path == "":
		return null
	var res_path := RUTA_TEX + "/" + rel_path
	# Intentar carga normal (funciona si Godot importo el recurso).
	if ResourceLoader.exists(res_path):
		var r = load(res_path)
		if r is Texture2D:
			return r
	# Fallback: cargar imagen directa desde disco (editor/prototipo).
	var abs_path := ProjectSettings.globalize_path(res_path)
	if not FileAccess.file_exists(abs_path):
		return null
	var img := Image.new()
	var err := img.load(abs_path)
	if err != OK:
		return null
	# Generar mipmaps para que se vea bien de lejos.
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
