class_name Peaux
## Les peintures à trouver dans la baie. motif : 0 uni, 1 bandes, 2 damier, 3 étoiles, 4 vagues, 5 rouille, 6 camouflage, 7 circuits, 8 baleine

const LISTE := {
	"carbone": {"nom": "Carbone", "a": Color(0.06, 0.07, 0.08), "b": Color(0.20, 0.95, 0.75), "motif": 0, "led": Color(0.25, 1.0, 0.8), "ou": "Au départ"},
	"rouille": {"nom": "Ferraille", "a": Color(0.45, 0.20, 0.09), "b": Color(0.75, 0.62, 0.50), "motif": 5, "led": Color(1.0, 0.55, 0.2), "ou": "Les Forges"},
	"marin": {"nom": "Marinière", "a": Color(0.92, 0.90, 0.84), "b": Color(0.08, 0.16, 0.34), "motif": 1, "led": Color(0.5, 0.8, 1.0), "ou": "Le port"},
	"manege": {"nom": "Manège", "a": Color(0.85, 0.22, 0.18), "b": Color(0.98, 0.88, 0.62), "motif": 1, "led": Color(1.0, 0.8, 0.35), "ou": "Lunapark"},
	"damier": {"nom": "Damier", "a": Color(0.05, 0.05, 0.06), "b": Color(0.95, 0.80, 0.12), "motif": 2, "led": Color(1.0, 0.85, 0.2), "ou": "L'aérodrome"},
	"nuit": {"nom": "Nuit claire", "a": Color(0.03, 0.05, 0.16), "b": Color(0.95, 0.95, 1.0), "motif": 3, "led": Color(0.7, 0.8, 1.0), "ou": "L'observatoire"},
	"sapin": {"nom": "Sous-bois", "a": Color(0.14, 0.22, 0.12), "b": Color(0.46, 0.42, 0.24), "motif": 6, "led": Color(0.5, 1.0, 0.4), "ou": "Les Hauts-Sapins"},
	"neon": {"nom": "Néon", "a": Color(0.10, 0.02, 0.14), "b": Color(1.0, 0.15, 0.65), "motif": 7, "led": Color(1.0, 0.25, 0.8), "ou": "Le Mirage"},
	"argos": {"nom": "Transfuge", "a": Color(0.88, 0.89, 0.90), "b": Color(0.95, 0.20, 0.12), "motif": 7, "led": Color(1.0, 0.15, 0.1), "ou": "Relais d'Argos"},
	"ecume": {"nom": "Écume", "a": Color(0.10, 0.42, 0.50), "b": Color(0.86, 0.97, 0.95), "motif": 4, "led": Color(0.4, 1.0, 0.95), "ou": "Le phare"},
	"braise": {"nom": "Braise", "a": Color(0.10, 0.03, 0.02), "b": Color(1.0, 0.36, 0.05), "motif": 5, "led": Color(1.0, 0.35, 0.05), "ou": "Val-Noir"},
	"craie": {"nom": "Craie", "a": Color(0.93, 0.93, 0.90), "b": Color(0.35, 0.62, 0.72), "motif": 8, "led": Color(0.8, 0.95, 1.0), "ou": "Le barrage"},
	"or": {"nom": "Gladiateur", "a": Color(0.85, 0.62, 0.18), "b": Color(0.18, 0.10, 0.06), "motif": 2, "led": Color(1.0, 0.75, 0.2), "ou": "L'arène"},
	"vent": {"nom": "Plein vent", "a": Color(0.90, 0.93, 0.95), "b": Color(0.98, 0.48, 0.20), "motif": 4, "led": Color(1.0, 0.7, 0.3), "ou": "Quinze terrains de vol"},
	"horizon": {"nom": "Horizon", "a": Color(0.98, 0.42, 0.30), "b": Color(0.30, 0.16, 0.48), "motif": 1, "led": Color(1.0, 0.5, 0.6), "ou": "Tous les terrains de vol"},
	"cinquantedeux": {"nom": "Cinquante-Deux", "a": Color(0.05, 0.13, 0.24), "b": Color(0.35, 0.85, 1.0), "motif": 8, "led": Color(0.4, 0.8, 1.0), "ou": "Au bout de l'histoire"},
	"choeur": {"nom": "Le Chœur", "a": Color(0.12, 0.06, 0.20), "b": Color(1.0, 0.82, 0.45), "motif": 4, "led": Color(1.0, 0.85, 0.5), "ou": "Tous les échos"},
}
