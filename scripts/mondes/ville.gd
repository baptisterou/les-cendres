extends RefCounted
## La ville-horloge : les rouages emportent Bernard, les pistons montent, le cadran tourne.

func batir(n: Niveau) -> void:
	n.depart = Vector2(0, 0.5)
	n.but = Rect2(4.6, 86.4, 5.2, 3.5)
	n.lune = false
	n.aide_y = Vector2(8, 80)
	n.zones = [
		{"y": -99.0, "nom": "La rue des Retards", "mot": "Ici, il est toujours moins cinq."},
		{"y": 15.5, "nom": "Les rouages", "mot": "Chaque dent pousse la suivante. Sauf toi."},
		{"y": 34.0, "nom": "Les pistons", "mot": "La vapeur ne demande jamais l'heure."},
		{"y": 53.0, "nom": "Le grand cadran", "mot": "Tourne avec lui, ou tombe entre deux heures."},
		{"y": 69.0, "nom": "Le carillon", "mot": "Un seul coup, et la marée saura quand venir."},
	]
	n._bords(-15, 25, 115)
	n._p("paves", 0, [-15, -3, 25, -3, 25, 0.0, -15, 0.0])
	n._boite("auvent", 1, 4.6, 2.3, 2.8, 0.5, 0.0)
	n._boite("toit", 0, 10.2, 2.6, 4.2, 4.6, 0.0)
	n._boite("cheminee", 0, 11.4, 5.7, 0.9, 1.6, 0.0)
	n._boite("balcon", 2, 5.8, 7.6, 2.8, 0.45, 0.0)
	n._rouage(1.4, 9.6, 1.5, 0.8)
	n._boite("balcon", 2, -3.4, 12.2, 2.8, 0.45, 0.0)
	n._boite("balcon", 2, 0.8, 14.8, 2.8, 0.45, 0.0)
	# les rouages
	n._rouage(5.4, 17.4, 1.4, -0.9)
	n._rouage(9.8, 19.8, 1.6, 0.8)
	n._rouage(14.0, 22.6, 1.3, -1.1)
	n._boite("balcon", 2, 17.4, 25.4, 2.8, 0.45, 0.0)
	n._rouage(12.6, 27.4, 1.7, 0.7)
	n._oursin(9.8, 28.4, 0.45, 0.0, 1.4, 4.0)
	n._rouage(7.2, 30.0, 1.3, -1.0)
	n._boite("balcon", 2, 2.4, 32.6, 2.8, 0.45, 0.0)
	# les pistons
	n._boite("piston", 2, -1.6, 35.6, 2.2, 0.8, 0.0, Niveau.bouge(0.0, 1.3, 4.0))
	n._boite("piston", 2, -5.6, 38.6, 2.2, 0.8, 0.0, Niveau.bouge(0.0, 1.3, 4.0, 0.5))
	n._boite("balcon", 2, -1.6, 41.8, 2.6, 0.45, 0.0)
	n._boite("piston", 2, 3.2, 44.0, 2.0, 0.8, 0.0, Niveau.bouge(0.0, 1.5, 3.6, 0.25))
	n._friable("tuile", 1, 7.2, 46.4, 2.0, 0.35)
	n._oursin(9.4, 46.6, 0.45, 0.0, 1.5, 3.8)
	n._boite("pendule", 2, 11.8, 48.6, 2.2, 0.5, 0.0, Niveau.bouge(1.8, 0.0, 5.0))
	n._boite("balcon", 2, 17.0, 51.4, 2.8, 0.45, 0.0)
	# le cadran
	n._boite("balcon", 2, 13.0, 53.9, 2.0, 0.45, 0.0)
	for i in 4:
		n._boite("aiguille", 2, 7.4, 59.4, 3.0, 0.55, 0.0, Niveau.bouge(4.8, 0.0, 18.0, i * 0.25, 0.0, 4.8))
	n._oursin(7.4, 59.4, 0.7)
	n._boite("balcon", 2, 11.8, 66.4, 2.4, 0.45, 0.0)
	# le carillon
	n._friable("tuile", 1, 7.4, 68.8, 1.9, 0.35)
	n._rouage(3.0, 71.0, 1.2, 1.3)
	n._oursin(0.6, 73.2, 0.45, 1.4, 0.0, 3.4)
	n._boite("balcon", 2, -1.6, 74.4, 2.2, 0.45, 0.0)
	n._boite("piston", 2, 2.8, 77.4, 1.9, 0.8, 0.0, Niveau.bouge(0.0, 1.4, 3.2))
	n._rouage(7.6, 80.0, 1.2, -1.5)
	n._oursin(9.7, 82.4, 0.45, 0.0, 1.2, 3.2)
	n._friable("tuile", 1, 11.6, 82.6, 1.8, 0.35)
	n._boite("cloche", 2, 7.2, 85.9, 4.4, 0.7, 0.0)
	n._lanternes([[5.8, 7.85], [0.8, 15.05], [17.4, 25.65], [2.4, 32.85], [-1.6, 42.05], [17.0, 51.65], [11.8, 66.65], [-1.6, 74.65]])
