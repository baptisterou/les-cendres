## Les quartiers de Grisaille : chacun a sa palette, ses bâtiments et ses lieux.
extends RefCounted

const D := {
	"faubourgs": {"name": "Les Faubourgs", "lot": Color("4a443d"), "roofs": [Color("5b4a42"), Color("4d4540"), Color("635850")], "h": [20.0, 36.0], "split": [2, 4], "ruin": 0.25, "trees": 0.5, "kind": "maisons"},
	"vieille_ville": {"name": "La Vieille Ville", "lot": Color("3e3935"), "roofs": [Color("6b4a3c"), Color("5e4236"), Color("4f3b33")], "h": [28.0, 46.0], "split": [3, 5], "ruin": 0.3, "trees": 0.1, "kind": "tuiles"},
	"centre": {"name": "Le Centre Mort", "lot": Color("393735"), "roofs": [Color("4b4f55"), Color("41454a"), Color("55575a")], "h": [40.0, 80.0], "split": [1, 2], "ruin": 0.2, "trees": 0.05, "kind": "tours"},
	"docks": {"name": "Les Docks Rouillés", "lot": Color("3a3632"), "roofs": [Color("6d4a36"), Color("4c5458"), Color("7a5a3c")], "h": [14.0, 26.0], "split": [1, 2], "ruin": 0.3, "trees": 0.0, "kind": "entrepots"},
	"fourneaux": {"name": "Les Hauts-Fourneaux", "lot": Color("2c2826"), "roofs": [Color("3a3330"), Color("332d2a"), Color("463c36")], "h": [24.0, 44.0], "split": [1, 2], "ruin": 0.35, "trees": 0.0, "kind": "usines"},
	"noyee": {"name": "La Ville Noyée", "lot": Color("2f3534"), "roofs": [Color("3e4a48"), Color("37403f"), Color("4a5553")], "h": [16.0, 36.0], "split": [1, 3], "ruin": 0.45, "trees": 0.15, "kind": "noyee"},
	"parc": {"name": "Le Parc des Cendres", "lot": Color("3d3a33"), "roofs": [Color("4d4540")], "h": [8.0, 14.0], "split": [1, 1], "ruin": 0.6, "trees": 1.0, "kind": "parc"},
}

const ORDER := ["faubourgs", "vieille_ville", "centre", "docks", "fourneaux", "noyee", "parc"]

static var _noise: FastNoiseLite


static func at_block(seed: int, bx: int, by: int) -> String:
	if _noise == null or _noise.seed != seed:
		_noise = FastNoiseLite.new()
		_noise.seed = seed
		_noise.frequency = 0.045
		_noise.noise_type = FastNoiseLite.TYPE_CELLULAR
		_noise.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
	# Le point de départ est toujours dans les Faubourgs.
	if absi(bx) <= 2 and absi(by) <= 2:
		return "faubourgs"
	var v := _noise.get_noise_2d(bx, by) * 0.5 + 0.5
	return ORDER[clampi(int(v * ORDER.size()), 0, ORDER.size() - 1)]
