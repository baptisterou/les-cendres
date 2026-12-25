extends RefCounted
## Le Grand Récif : sous l'eau, tout flotte. Les colonnes de bulles portent ou repoussent.

func batir(n: Niveau) -> void:
	n.depart = Vector2(0, 0.5)
	n.but = Rect2(4.5, 72.2, 9.5, 4.0)
	n.pesanteur = 0.58
	n.lune = false
	n.vbond = 10.4
	n.vchute = 8.5
	n.aide_y = Vector2(10, 70)
	n.zones = [
		{"y": -99.0, "nom": "Le jardin de sable", "mot": "Sous l'eau, tomber ressemble à voler."},
		{"y": 16.0, "nom": "Les courants", "mot": "Laisse-toi porter. Pas partout."},
		{"y": 33.0, "nom": "Le galion endormi", "mot": "Il rêve encore de pirates."},
		{"y": 50.0, "nom": "Le bal des méduses", "mot": "Elles n'ont jamais su s'arrêter de danser."},
		{"y": 66.0, "nom": "La baleine", "mot": "Elle a oublié sa chanson. Rappelle-la-lui."},
	]
	n._bords(-15, 25, 100)
	n._p("fond", 0, [-15, -3, 25, -3, 25, 1.2, 19, 0.2, 9, 0.0, -6, 0.0, -11, 0.3, -15, 1.6])
	n._p("recif", 0, [4.0, -0.3, 4.4, 1.3, 5.4, 1.8, 6.9, 1.7, 7.8, -0.3])
	n._boite("corail", 0, 10.4, 3.5, 3.0, 0.55, 4.0, {"teinte": 0})
	n._boite("corail", 0, 6.2, 6.1, 2.6, 0.55, -5.0, {"teinte": 1})
	n._boite("corail", 0, 1.6, 8.2, 3.0, 0.6, 0.0, {"teinte": 2})
	n._bulle(-2.6, 10.4)
	n._boite("corail", 0, -5.0, 12.4, 2.6, 0.55, 3.0, {"teinte": 3})
	n._courant(-1.6, 11.6, 1.0, 19.4, 0.0, 1.0, 30.0)
	n._boite("corail", 0, 3.8, 18.2, 3.0, 0.6, 0.0, {"teinte": 0})
	# les courants
	n._courant(5.6, 19.0, 10.6, 22.6, 1.0, 0.0, 14.0)
	n._boite("corail", 0, 12.6, 20.4, 2.6, 0.55, 0.0, {"teinte": 1})
	n._courant(14.8, 20.6, 17.4, 29.0, 0.0, 1.0, 30.0)
	n._oursin(12.9, 24.6, 0.45, 1.0, 0.0, 5.0)
	n._boite("corail", 0, 18.8, 27.4, 2.8, 0.6, 0.0, {"teinte": 2})
	n._boite("corail", 0, 13.6, 29.6, 2.4, 0.55, 0.0, {"teinte": 1})
	n._boite("corail", 0, 9.8, 31.8, 2.2, 0.55, 0.0, {"teinte": 0})
	n._courant(5.6, 28.6, 8.4, 34.4, 0.0, -1.0, 10.0)
	n._boite("corail", 0, 3.6, 32.0, 3.2, 0.55, 0.0, {"teinte": 3})
	n._boite("corail", 0, -0.6, 34.4, 2.8, 0.6, 0.0, {"teinte": 0})
	# le galion
	n._boite("epave", 1, 4.2, 36.6, 3.2, 0.5, 8.0)
	n._oursin(5.4, 37.4)
	n._boite("epave", 1, 9.0, 39.2, 3.2, 0.5, -6.0)
	n._boite("epave", 1, 13.6, 41.8, 2.6, 0.55, 0.0)
	n._oursin(11.0, 43.6, 0.45, 1.6, 0.0, 5.0)
	n._boite("epave", 1, 9.4, 45.2, 2.8, 0.5, 5.0)
	n._bulle(6.2, 47.6, 0.0, 0.8, 5.0)
	n._boite("epave", 1, 2.0, 49.4, 2.8, 0.55, 0.0)
	# les méduses
	n._rond("meduse", 4, 5.6, 52.2, 0.85, Niveau.bouge(0.6, 0.3, 6.0))
	n._rond("meduse", 4, 9.2, 55.0, 0.85, Niveau.bouge(0.6, 0.3, 5.0, 0.4))
	n._rond("meduse", 4, 5.2, 58.4, 0.85, Niveau.bouge(0.5, 0.4, 6.0, 0.7))
	n._boite("corail", 0, -2.6, 52.4, 2.4, 0.55, 0.0, {"teinte": 2})
	n._bulle(8.6, 57.8, 0.0, 0.5, 5.0)
	n._boite("corail", 0, 1.8, 55.4, 2.8, 0.55, 0.0, {"teinte": 1})
	n._boite("corail", 0, 11.2, 60.2, 2.4, 0.6, 0.0, {"teinte": 2})
	n._boite("tortue", 0, 5.4, 62.6, 3.0, 0.8, 0.0, Niveau.bouge(1.9, 0.0, 7.0))
	n._boite("corail", 0, -0.6, 65.0, 2.6, 0.55, 0.0, {"teinte": 3})
	n._oursin(-3.0, 67.0, 0.45, 1.2, 0.0, 4.0)
	n._boite("corail", 0, 1.0, 68.4, 2.8, 0.6, 0.0, {"teinte": 0})
	n._p("baleine", 0, [3.6, 70.6, 5.0, 69.6, 9.0, 69.2, 13.0, 69.8, 15.6, 71.4, 14.4, 72.2, 11.0, 72.7, 7.4, 72.7, 4.6, 72.0])
	n._lanternes([[1.6, 8.5], [3.8, 18.5], [18.8, 27.7], [-0.6, 34.7], [13.6, 42.1], [1.4, 49.7], [11.4, 60.5], [0.6, 68.7]])
