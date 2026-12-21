## Les données du jeu : véhicules, métiers, logements, entreprises, tenues.
extends RefCounted

## Véhicules : vitesse max, accélération, maniabilité, solidité, textures.
const CARS := {
	"scooter": {"name": "Scooter", "max": 540.0, "acc": 620.0, "turn": 3.8, "hp": 60.0, "tex": ["scooter_0", "scooter_1"], "two": true},
	"citadine": {"name": "Citadine", "max": 610.0, "acc": 480.0, "turn": 3.0, "hp": 90.0, "n": 6},
	"berline": {"name": "Berline", "max": 670.0, "acc": 470.0, "turn": 2.8, "hp": 110.0, "n": 6},
	"suv": {"name": "SUV", "max": 640.0, "acc": 430.0, "turn": 2.5, "hp": 160.0, "n": 6},
	"sport": {"name": "Sportive", "max": 880.0, "acc": 720.0, "turn": 3.3, "hp": 100.0, "n": 6},
	"pickup": {"name": "Pick-up", "max": 610.0, "acc": 410.0, "turn": 2.4, "hp": 160.0, "n": 6},
	"van": {"name": "Fourgon", "max": 550.0, "acc": 350.0, "turn": 2.1, "hp": 180.0, "n": 6},
	"taxi": {"name": "Taxi", "max": 680.0, "acc": 480.0, "turn": 2.8, "hp": 130.0, "tex": ["car_taxi"]},
	"police": {"name": "Voiture de police", "max": 790.0, "acc": 580.0, "turn": 3.0, "hp": 180.0, "tex": ["car_police"]},
	"ambulance": {"name": "Ambulance", "max": 660.0, "acc": 430.0, "turn": 2.3, "hp": 200.0, "tex": ["car_ambulance"]},
	"depanneuse": {"name": "Dépanneuse", "max": 580.0, "acc": 370.0, "turn": 2.0, "hp": 240.0, "tex": ["car_depanneuse"]},
	"bus": {"name": "Bus", "max": 470.0, "acc": 250.0, "turn": 1.6, "hp": 320.0, "tex": ["car_bus"]},
	"livraison": {"name": "Camionnette", "max": 540.0, "acc": 340.0, "turn": 2.0, "hp": 180.0, "tex": ["car_livraison"]},
	"pizza": {"name": "Scooter Pizza Bella", "max": 560.0, "acc": 640.0, "turn": 3.9, "hp": 60.0, "tex": ["scooter_pizza"], "two": true},
	"gold": {"name": "Sportive dorée", "max": 960.0, "acc": 800.0, "turn": 3.5, "hp": 120.0, "tex": ["car_sport_gold"]},
}
## Circulation : modèles qu'on croise dans les rues.
const TRAFFIC := ["citadine", "citadine", "berline", "berline", "suv", "pickup", "van", "taxi", "sport", "citadine", "berline", "livraison", "bus", "scooter"]

## Métiers. `poi` : où on s'inscrit. `car` : le véhicule de service.
const JOBS := {
	"pizza": {"name": "Livreur de pizzas", "poi": "pizzeria", "car": "pizza", "tasks": 5, "col": "#e8463a",
		"pitch": "Livre les pizzas encore chaudes. Plus tu es rapide, plus le pourboire est gros."},
	"journaux": {"name": "Livreur de journaux", "poi": "kiosque", "car": "scooter", "tasks": 1, "col": "#2f8f6f",
		"pitch": "Passe devant chaque maison de la tournée : tu lances le journal tout seul."},
	"taxi": {"name": "Chauffeur de taxi", "poi": "depot_taxi", "car": "taxi", "tasks": 4, "col": "#e8b830",
		"pitch": "Arrête-toi près des clients qui lèvent la main, puis emmène-les vite et sans casse."},
	"depanneur": {"name": "Dépanneur", "poi": "garage", "car": "depanneuse", "tasks": 3, "col": "#ff8a1a",
		"pitch": "Va chercher les voitures en panne et ramène-les au garage."},
	"ambulancier": {"name": "Ambulancier", "poi": "hopital", "car": "ambulance", "tasks": 3, "col": "#e23b3b",
		"pitch": "Récupère les blessés et fonce à l'hôpital. Chaque seconde compte."},
	"policier": {"name": "Policier", "poi": "commissariat", "car": "police", "tasks": 3, "col": "#2f6bff",
		"pitch": "Prends le suspect en chasse et percute-le jusqu'à ce qu'il s'arrête."},
	"gangster": {"name": "Gangster", "poi": "planque", "car": "", "tasks": 3, "col": "#5a5f66",
		"pitch": "Vols de voitures, braquages, colis louches. Ça paie gros, mais la police te traquera."},
}
const JOB_ORDER := ["pizza", "journaux", "taxi", "depanneur", "ambulancier", "policier", "gangster"]

## Logements : chacun a son adresse dans la ville.
const HOUSES := [
	{"id": "chambre", "name": "Chambre de bonne", "price": 0, "at": Vector2i(0, 0)},
	{"id": "studio", "name": "Studio en Vieille Ville", "price": 3000, "at": Vector2i(-1, 2)},
	{"id": "appart", "name": "Appartement avec balcon", "price": 18000, "at": Vector2i(3, -3)},
	{"id": "loft", "name": "Loft du Port", "price": 75000, "at": Vector2i(-7, 15)},
	{"id": "villa", "name": "Villa avec piscine", "price": 300000, "at": Vector2i(9, -7)},
	{"id": "penthouse", "name": "Penthouse du Centre", "price": 1200000, "at": Vector2i(1, -1)},
]

## Entreprises : on peut racheter chaque commerce de ce type, partout en ville.
const BUSINESS := {
	"cafe": {"name": "Café", "price": 12000, "income": 300},
	"pizzeria": {"name": "Pizzeria", "price": 25000, "income": 650},
	"superette": {"name": "Supérette", "price": 30000, "income": 750},
	"garage": {"name": "Garage", "price": 45000, "income": 1000},
	"depot_taxi": {"name": "Compagnie de taxis", "price": 70000, "income": 1500},
	"hotel": {"name": "Hôtel", "price": 160000, "income": 3300},
	"club": {"name": "Boîte de nuit", "price": 400000, "income": 8000},
	"concession": {"name": "Concession auto", "price": 900000, "income": 17000},
}

## Voitures à acheter à la concession.
const SHOP_CARS := [
	{"kind": "scooter", "price": 600}, {"kind": "citadine", "price": 4000}, {"kind": "berline", "price": 9000},
	{"kind": "van", "price": 12000}, {"kind": "pickup", "price": 15000}, {"kind": "suv", "price": 24000},
	{"kind": "sport", "price": 65000}, {"kind": "gold", "price": 250000},
]

## Tenues à la boutique de mode.
const SKINS := [
	{"id": "player", "name": "Tenue de départ", "price": 0}, {"id": "skin_sport", "name": "Survêtement", "price": 150},
	{"id": "skin_casquette", "name": "Casquette et sweat", "price": 300}, {"id": "skin_hoodie", "name": "Hoodie violet", "price": 450},
	{"id": "skin_hawai", "name": "Chemise hawaïenne", "price": 800}, {"id": "skin_cuir", "name": "Blouson de cuir", "price": 2500},
	{"id": "skin_rasta", "name": "Bonnet tricolore", "price": 1200}, {"id": "skin_costume", "name": "Costume trois-pièces", "price": 9000},
	{"id": "skin_dore", "name": "Tenue en or", "price": 50000},
]

const GANG_LINES := [
	"Le patron veut une belle voiture. Trouve-la, ramène-la sans une rayure.",
	"La supérette du coin a une caisse bien pleine. Fais vite.",
	"Un colis à livrer. Ne pose pas de questions, et ne traîne pas.",
]
