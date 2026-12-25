extends RefCounted
## La forêt des champignons : les chapeaux renvoient, les feuilles cèdent, le vent pousse.

func batir(n: Niveau) -> void:
	n.depart = Vector2(0, 0.5)
	n.but = Rect2(-0.6, 81.6, 6.2, 3.5)
	n.lune = false
	n.aide_y = Vector2(12, 78)
	n.zones = [
		{"y": -99.0, "nom": "La clairière", "mot": "Personne n'a jamais vu le haut des arbres."},
		{"y": 15.0, "nom": "Les grands chapeaux", "mot": "Ici, même la pluie rebondit."},
		{"y": 33.0, "nom": "La canopée", "mot": "Les feuilles ne tiennent jamais longtemps parole."},
		{"y": 53.0, "nom": "Le couloir du vent", "mot": "Il cherche la sortie, lui aussi."},
		{"y": 70.0, "nom": "Le nid", "mot": "Grand-Vent dort là-haut, le bec sous l'aile."},
	]
	n._bords(-15, 25, 110)
	n._p("sousbois", 0, [-15, -3, 25, -3, 25, 1.4, 18, 0.3, 9, 0.0, -6, 0.0, -11, 0.4, -15, 1.8])
	n._boite("souche", 1, 5.2, 0.8, 2.4, 1.7)
	n._boite("champignon", 4, 9.6, 1.9, 2.4, 0.7, 0.0, {"teinte": 0, "pied": 2.2})
	n._boite("branche", 1, 13.6, 5.4, 3.6, 0.6, -3.0)
	n._boite("branche", 1, 8.4, 7.4, 3.0, 0.55, 4.0)
	n._boite("champignon", 4, 3.6, 6.6, 2.2, 0.7, 0.0, {"teinte": 1, "pied": 1.6})
	n._boite("branche", 1, -1.8, 10.2, 3.4, 0.6, 0.0)
	n._boite("branche", 1, -5.6, 12.8, 2.4, 0.5, 6.0)
	n._boite("branche", 1, -1.4, 15.6, 2.6, 0.55, 0.0)
	# les chapeaux
	n._boite("champignon", 4, 3.4, 16.2, 2.3, 0.7, 0.0, {"teinte": 2, "pied": 1.6})
	n._boite("champignon", 4, 7.6, 18.6, 2.3, 0.7, 0.0, {"teinte": 0, "pied": 1.6})
	n._boite("champignon", 4, 11.6, 21.0, 2.3, 0.7, 0.0, {"teinte": 1, "pied": 1.6})
	n._boite("branche", 1, 16.0, 23.6, 3.2, 0.6, 0.0)
	n._friable("feuille", 1, 11.8, 25.8, 2.4, 0.35)
	n._friable("feuille", 1, 8.0, 28.2, 2.4, 0.35)
	n._oursin(5.8, 31.4, 0.42, 1.0, 0.0, 4.5)
	n._friable("feuille", 1, 4.0, 30.0, 2.4, 0.35)
	n._boite("branche", 1, -0.4, 32.2, 3.2, 0.6, 0.0)
	# la canopée
	n._boite("branche", 1, 4.4, 34.8, 2.4, 0.5, 5.0)
	n._oursin(6.6, 37.6, 0.42, 0.0, 1.3, 4.0)
	n._friable("feuille", 1, 9.0, 37.2, 2.2, 0.35)
	n._boite("branche", 1, 13.4, 39.4, 2.8, 0.55, 0.0)
	n._boite("champignon", 4, 17.2, 40.4, 2.0, 0.7, 0.0, {"teinte": 2, "pied": 1.2})
	n._friable("feuille", 1, 9.2, 41.6, 2.6, 0.35)
	n._boite("branche", 1, 13.0, 44.0, 2.8, 0.5, 0.0)
	n._friable("feuille", 1, 8.8, 46.0, 2.6, 0.35)
	n._oursin(6.6, 49.8, 0.42, 1.0, 0.0, 4.5)
	n._boite("branche", 1, 4.2, 48.0, 2.8, 0.5, -5.0)
	n._friable("feuille", 1, 0.2, 50.2, 2.6, 0.35)
	n._boite("branche", 1, -3.8, 52.4, 3.0, 0.6, 0.0)
	# le vent
	n._courant(-2.0, 53.6, 11.0, 60.6, 1.0, 0.0, 9.0)
	n._boite("branche", 1, 1.0, 55.0, 2.2, 0.5, 0.0)
	n._boite("branche", 1, 6.8, 57.4, 2.0, 0.5, 0.0)
	n._oursin(7.4, 57.95, 0.36)
	n._boite("branche", 1, 13.2, 59.4, 2.8, 0.6, 0.0)
	n._courant(-1.0, 61.0, 12.0, 68.0, -1.0, 0.0, 9.0)
	n._boite("branche", 1, 9.4, 62.2, 2.0, 0.5, 0.0)
	n._friable("feuille", 1, 4.4, 64.8, 2.2, 0.35)
	n._oursin(2.0, 66.8, 0.42, 0.0, 1.2, 4.0)
	n._boite("branche", 1, -1.6, 67.2, 2.8, 0.6, 0.0)
	# le nid
	n._boite("champignon", 4, 2.6, 69.0, 1.9, 0.7, 0.0, {"teinte": 0, "pied": 1.2})
	n._oursin(5.0, 71.6, 0.42, 1.0, 0.0, 3.6)
	n._boite("branche", 1, 7.4, 72.6, 2.0, 0.5, 0.0)
	n._friable("feuille", 1, 11.4, 75.0, 2.4, 0.35)
	n._boite("branche", 1, 7.8, 77.6, 2.3, 0.5, 0.0)
	n._oursin(4.8, 79.0, 0.42, 0.0, 1.2, 3.6)
	n._p("nid", 1, [-0.8, 80.2, 0.2, 79.5, 4.6, 79.5, 5.6, 80.2, 5.9, 81.4, 5.4, 81.5, 4.6, 80.9, 0.2, 80.9, -0.6, 81.5, -1.1, 81.4])
	n._lanternes([[13.4, 5.7], [-2.0, 10.5], [15.8, 23.9], [-0.6, 32.5], [13.4, 39.7], [-4.0, 52.7], [13.4, 59.7], [-1.8, 67.5]])
