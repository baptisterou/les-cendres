extends RefCounted
## Le volcan qui ronfle : la lave monte derrière, les geysers soufflent en cadence, la croûte cède.

func batir(n: Niveau) -> void:
	n.depart = Vector2(0, 0.5)
	n.but = Rect2(1.8, 89.0, 6.0, 3.5)
	n.lune = false
	n.aide_y = Vector2(5, 78)
	n.lave = {"y": -9.0, "v": 0.42, "ecart": 15.0}
	n.zones = [
		{"y": -99.0, "nom": "La coulée froide", "mot": "Il ronfle. Tant qu'il ronfle, tout va bien."},
		{"y": 17.0, "nom": "Les geysers", "mot": "Il souffle, il s'arrête. Compte."},
		{"y": 36.0, "nom": "La croûte", "mot": "Ne reste pas. Rien ne reste, ici."},
		{"y": 57.0, "nom": "La cheminée", "mot": "Il a cessé de ronfler."},
		{"y": 74.0, "nom": "Le cratère", "mot": "Son cœur est là. Il a froid, tout au fond."},
	]
	n._bords(-15, 25, 115)
	n._p("cendre", 0, [-15, -3, 25, -3, 25, 1.4, 18, 0.2, 9, 0.0, -6, 0.0, -11, 0.4, -15, 1.8])
	n._boite("basalte", 0, 4.4, 1.6, 2.6, 0.9)
	n._boite("basalte", 0, 8.8, 4.0, 2.6, 0.8)
	n._boite("basalte", 0, 13.2, 6.4, 2.8, 0.8)
	n._boite("basalte", 0, 9.2, 9.0, 2.2, 0.7)
	n._oursin(7.0, 11.2, 0.42, 0.0, 1.8, 3.6)
	n._boite("basalte", 0, 4.6, 11.4, 2.3, 0.7)
	n._boite("basalte", 0, 0.2, 14.0, 2.4, 0.7)
	n._boite("basalte", 0, -4.2, 16.6, 2.8, 0.8)
	# les geysers
	n._courant(-1.6, 16.8, 1.0, 24.0, 0.0, 1.0, 52.0, 4.0)
	n._boite("basalte", 0, 3.6, 23.2, 2.6, 0.7)
	n._boite("basalte", 0, 7.6, 21.4, 1.8, 0.6)
	n._courant(6.4, 22.4, 8.8, 30.4, 0.0, 1.0, 52.0, 4.0, 0.5)
	n._oursin(9.6, 32.2, 0.42, 1.2, 0.0, 4.0)
	n._boite("basalte", 0, 12.2, 29.8, 2.4, 0.7)
	n._boite("obsidienne", 3, 16.4, 32.4, 3.0, 0.7)
	n._boite("basalte", 0, 12.0, 35.0, 2.6, 0.7)
	# la croûte
	n._friable("croute", 0, 7.6, 37.2, 2.2, 0.45)
	n._friable("croute", 0, 3.4, 39.4, 2.2, 0.45)
	n._friable("croute", 0, -0.8, 41.8, 2.2, 0.45)
	n._boite("basalte", 0, -5.2, 44.0, 2.4, 0.7)
	n._friable("croute", 0, -0.8, 46.4, 2.0, 0.45)
	n._oursin(1.4, 48.4, 0.42, 0.0, 1.8, 3.4)
	n._friable("croute", 0, 3.6, 48.6, 2.0, 0.45)
	n._boite("basalte", 0, 7.8, 51.0, 2.1, 0.7)
	n._boite("obsidienne", 3, 12.4, 53.4, 2.6, 0.6)
	n._boite("basalte", 0, 16.8, 55.8, 2.6, 0.7)
	# la cheminée
	n._p("paroi", 6, [8.4, 57.6, 9.6, 57.2, 9.9, 60.0, 9.6, 66.0, 10.0, 72.0, 9.2, 73.2, 8.2, 72.8, 7.8, 65.0])
	n._p("paroi", 6, [15.6, 60.4, 16.8, 60.0, 17.6, 66.0, 17.2, 74.0, 16.2, 74.4, 15.4, 73.0, 15.7, 66.0])
	n._boite("basalte", 0, 12.8, 58.2, 1.8, 0.55)
	n._boite("basalte", 0, 10.6, 61.0, 1.6, 0.5)
	n._boite("basalte", 0, 14.8, 63.4, 1.6, 0.5)
	n._oursin(12.7, 64.6, 0.40, 1.1, 0.0, 3.6)
	n._boite("basalte", 0, 10.5, 66.0, 1.6, 0.5)
	n._boite("basalte", 0, 14.8, 68.6, 1.6, 0.5)
	n._oursin(12.7, 70.0, 0.40, 1.1, 0.0, 3.2, 0.3)
	n._boite("basalte", 0, 10.8, 71.4, 1.7, 0.5)
	# le cratère
	n._courant(11.6, 72.4, 14.0, 78.6, 0.0, 1.0, 52.0, 3.6)
	n._boite("basalte", 0, 8.2, 76.4, 2.0, 0.6)
	n._friable("croute", 0, 4.0, 78.6, 1.9, 0.45)
	n._oursin(1.8, 80.4, 0.42, 0.0, 1.6, 3.2)
	n._boite("basalte", 0, -0.6, 81.0, 2.2, 0.6)
	n._boite("radeau", 0, 4.4, 83.4, 2.0, 0.6, 0.0, Niveau.bouge(1.8, 0.0, 5.0))
	n._friable("croute", 0, 9.4, 85.6, 1.9, 0.45)
	n._oursin(7.6, 87.6, 0.42, 1.0, 0.0, 3.2)
	n._boite("coeur", 0, 4.6, 88.4, 4.0, 0.8, 0.0)
	n._lanternes([[13.2, 6.8], [-4.4, 17.0], [3.6, 23.55], [12.0, 35.35], [-5.4, 44.35], [16.8, 56.15], [10.8, 71.65], [-0.6, 81.3]])
