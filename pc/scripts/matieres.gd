class_name Matieres
## Les matières partagées par tout le monde.

static var _bati: ShaderMaterial
static var feuilles: ShaderMaterial
static var calques: ShaderMaterial
static var arbres: ShaderMaterial
static var _par_module := {}

static func prepare() -> void:
	if _bati:
		return
	_bati = ShaderMaterial.new()
	_bati.shader = load("res://shaders/bati.gdshader")
	_bati.set_shader_parameter("couleurs", load("res://assets/matieres/couleur.png"))
	_bati.set_shader_parameter("reliefs", load("res://assets/matieres/relief.png"))
	_bati.set_shader_parameter("bruit", load("res://assets/matieres/bruit.png"))
	_bati.set_shader_parameter("rugosites", rugosites())
	feuilles = ShaderMaterial.new()
	feuilles.shader = load("res://shaders/feuilles.gdshader")
	feuilles.set_shader_parameter("planche", load("res://assets/matieres/decoupes.png"))
	arbres = ShaderMaterial.new()
	arbres.shader = load("res://shaders/arbres.gdshader")
	arbres.set_shader_parameter("planche", load("res://assets/matieres/decoupes.png"))
	calques = ShaderMaterial.new()
	calques.shader = load("res://shaders/calques.gdshader")
	calques.set_shader_parameter("planche", load("res://assets/matieres/decoupes.png"))

static func bati(m: ModuleBaie) -> ShaderMaterial:
	prepare()
	if not _par_module.has(m):
		var x: ShaderMaterial = _bati.duplicate()
		if m and m.lumiere:
			x.set_shader_parameter("lumiere", m.lumiere)
		_par_module[m] = x
	return _par_module[m]


## La rugosité mesurée des matières scannées (tools/monde/scans.py) : 32 dalles de 256 px. Sans le fichier, une dalle neutre.
static func rugosites() -> Texture2DArray:
	var n := 256
	var f := "res://assets/matieres/rugosite.bin"
	var d := FileAccess.get_file_as_bytes(f) if FileAccess.file_exists(f) else PackedByteArray()
	var im: Array[Image] = []
	for k in 32:
		var i: Image
		if d.size() == 32 * n * n:
			i = Image.create_from_data(n, n, false, Image.FORMAT_R8, d.slice(k * n * n, (k + 1) * n * n))
		else:
			i = Image.create(n, n, false, Image.FORMAT_R8)
			i.fill(Color(0.5, 0.5, 0.5))
		i.generate_mipmaps()
		im.append(i)
	var t := Texture2DArray.new()
	t.create_from_images(im)
	return t
