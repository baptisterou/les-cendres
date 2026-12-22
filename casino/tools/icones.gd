extends SceneTree
# Pictogrammes : dessinés en SVG ici, rendus en PNG. godot --headless -s tools/icones.gd
const S := 'stroke="#fff" stroke-width="6" stroke-linecap="round" stroke-linejoin="round" fill="none"'
const I := {
	"construire": '<path fill="#fff" d="M14 18 L34 8 L48 14 L52 22 L44 26 L40 22 L36 26 L26 20 L18 26 Z"/><path fill="#fff" d="M30 27 L37 32 L20 57 Q14 60 11 54 Z"/>',
	"personnel": '<circle cx="24" cy="20" r="10" fill="#fff"/><path fill="#fff" d="M6 54 Q6 34 24 34 Q42 34 42 54 Z"/><circle cx="45" cy="24" r="8" fill="#fff"/><path fill="#fff" d="M46 54 Q47 42 40 36 Q58 32 59 54 Z"/>',
	"gestion": '<rect x="8" y="34" width="12" height="22" rx="3" fill="#fff"/><rect x="26" y="22" width="12" height="34" rx="3" fill="#fff"/><rect x="44" y="8" width="12" height="48" rx="3" fill="#fff"/>',
	"carnet": '<path fill="#fff" d="M30 14 Q18 6 6 10 L6 50 Q18 46 30 54 Z M34 14 Q46 6 58 10 L58 50 Q46 46 34 54 Z"/>',
	"pause": '<rect x="14" y="10" width="13" height="44" rx="4" fill="#fff"/><rect x="37" y="10" width="13" height="44" rx="4" fill="#fff"/>',
	"jouer": '<path fill="#fff" d="M16 10 Q16 6 20 8 L52 29 Q56 32 52 35 L20 56 Q16 58 16 54 Z"/>',
	"vite2": '<path fill="#fff" d="M6 14 L30 32 L6 50 Z M32 14 L58 32 L32 50 Z"/>',
	"vite3": '<path fill="#fff" d="M2 16 L20 32 L2 48 Z M22 16 L40 32 L22 48 Z M42 16 L62 32 L42 48 Z"/>',
	"clients": '<circle cx="32" cy="18" r="12" fill="#fff"/><path fill="#fff" d="M10 58 Q10 34 32 34 Q54 34 54 58 Z"/>',
	"etoile": '<path fill="#fff" d="M32 5 L40 23 L60 25 L45 38 L50 58 L32 47 L14 58 L19 38 L4 25 L24 23 Z"/>',
	"trefle": '<circle cx="32" cy="18" r="12" fill="#fff"/><circle cx="19" cy="35" r="12" fill="#fff"/><circle cx="45" cy="35" r="12" fill="#fff"/><path fill="#fff" d="M29 30 H35 Q35 50 42 58 H22 Q29 50 29 30 Z"/>',
	"coeur": '<path fill="#fff" d="M32 56 C4 36 6 10 20 10 Q28 10 32 20 Q36 10 44 10 C58 10 60 36 32 56 Z"/>',
	"piece": '<circle cx="32" cy="32" r="25" fill="#fff"/><path d="M41 22 A13 13 0 1 0 41 42 M18 29 H34 M18 36 H32" stroke="#000" stroke-width="5" stroke-linecap="round" fill="none"/>',
	"verre": '<path fill="#fff" d="M8 10 H56 L35 36 V50 H46 V57 H18 V50 H29 V36 Z"/>',
	"faim": '<path fill="#fff" d="M12 6 V24 Q12 30 17 31 V56 Q20 60 23 56 V31 Q28 30 28 24 V6 H24 V22 H22 V6 H18 V22 H16 V6 Z M50 6 Q38 10 38 32 H45 V56 Q48 60 51 56 V6 Z"/>',
	"wc": '<circle cx="18" cy="12" r="7" fill="#fff"/><path fill="#fff" d="M9 22 H27 V40 H23 V58 H13 V40 H9 Z"/><circle cx="46" cy="12" r="7" fill="#fff"/><path fill="#fff" d="M46 20 L58 44 H51 V58 H41 V44 H34 Z"/>',
	"note": '<path fill="#fff" d="M24 10 L54 4 V42 A9 8 0 1 1 47 35 V18 L31 21 V50 A9 8 0 1 1 24 43 Z"/>',
	"fache": '<circle cx="32" cy="32" r="26" fill="#fff"/><path d="M16 20 L26 26 M48 20 L38 26 M20 46 Q32 34 44 46" stroke="#000" stroke-width="5" stroke-linecap="round" fill="none"/><circle cx="24" cy="31" r="3.5"/><circle cx="40" cy="31" r="3.5"/>',
	"attente": '<path fill="#fff" d="M12 6 H52 V13 H48 Q48 25 36 32 Q48 39 48 51 H52 V58 H12 V51 H16 Q16 39 28 32 Q16 25 16 13 H12 Z"/>',
	"oeil": '<path fill="#fff" d="M3 32 Q32 4 61 32 Q32 60 3 32 Z"/><circle cx="32" cy="32" r="11"/><circle cx="36" cy="28" r="4" fill="#fff"/>',
	"cle": '<path fill="#fff" d="M54 14 L44 24 L38 18 L48 8 Q36 4 29 12 Q24 18 27 26 L8 45 Q4 50 9 55 Q14 60 19 56 L38 37 Q46 40 52 34 Q59 26 54 14 Z"/>',
	"tourner": '<path d="M50 20 A22 22 0 1 0 54 36" ' + S + '/><path fill="#fff" d="M56 6 V26 H36 Z"/>',
	"valider": '<path d="M10 34 L26 50 L54 16" stroke="#fff" stroke-width="10" stroke-linecap="round" stroke-linejoin="round" fill="none"/>',
	"fermer": '<path d="M14 14 L50 50 M50 14 L14 50" stroke="#fff" stroke-width="9" stroke-linecap="round" fill="none"/>',
	"deplacer": '<path fill="#fff" d="M32 2 L42 14 H36 V28 H50 V22 L62 32 L50 42 V36 H36 V50 H42 L32 62 L22 50 H28 V36 H14 V42 L2 32 L14 22 V28 H28 V14 H22 Z"/>',
	"ameliorer": '<path fill="#fff" d="M32 4 L58 32 H43 V46 H21 V32 H6 Z"/><rect x="21" y="51" width="22" height="8" rx="3" fill="#fff"/>',
	"agrandir": '<path d="M8 22 V8 H22 M42 8 H56 V22 M56 42 V56 H42 M22 56 H8 V42 M24 32 H40 M32 24 V40" ' + S + '/>',
	"propre": '<path fill="#fff" d="M46 4 L52 8 L36 32 L42 36 L34 58 Q18 58 8 48 L24 28 L30 30 Z"/>',
	"horloge": '<circle cx="32" cy="32" r="26" fill="#fff"/><path d="M32 16 V33 L43 40" stroke="#000" stroke-width="5" stroke-linecap="round" stroke-linejoin="round" fill="none"/>',
	"cadenas": '<path d="M20 30 V20 A12 12 0 0 1 44 20 V30" ' + S + '/><rect x="11" y="28" width="42" height="30" rx="7" fill="#fff"/>',
	"jeux": '<rect x="6" y="14" width="34" height="34" rx="8" transform="rotate(-10 23 31)" fill="#fff"/><circle cx="15" cy="24" r="3.5"/><circle cx="23" cy="31" r="3.5"/><circle cx="31" cy="38" r="3.5"/><path fill="#fff" d="M46 24 Q58 26 57 36 L53 54 Q51 59 45 58 L30 54 L42 50 Q47 48 47 42 Z"/>',
	"deco": '<path fill="#fff" d="M30 34 Q8 34 8 12 Q28 12 32 28 Q36 6 56 8 Q56 30 34 34 V42 H46 L42 60 H22 L18 42 H30 Z"/>',
	"agent": '<path fill="#fff" d="M8 14 H56 V50 H8 Z"/><circle cx="32" cy="32" r="9"/><circle cx="16" cy="22" r="3"/><circle cx="48" cy="42" r="3"/>',
	"vendre": '<path fill="#fff" d="M34 6 H56 V28 L30 58 Q27 60 24 57 L6 39 Q4 36 6 34 Z"/><circle cx="46" cy="16" r="5"/>',
	"plus": '<path d="M32 12 V52 M12 32 H52" stroke="#fff" stroke-width="10" stroke-linecap="round" fill="none"/>',
	"reputation": '<path fill="#fff" d="M6 18 L20 30 L32 8 L44 30 L58 18 L52 48 H12 Z"/><rect x="12" y="51" width="40" height="7" rx="3" fill="#fff"/>',
	"porte": '<path fill="#fff" d="M12 58 V20 Q12 6 32 6 Q52 6 52 20 V58 Z"/><path d="M32 8 V58" stroke="#000" stroke-width="4"/><circle cx="25" cy="36" r="3.5"/><circle cx="39" cy="36" r="3.5"/>',
	"cible": '<circle cx="32" cy="32" r="25" ' + S + '/><circle cx="32" cy="32" r="12" fill="#fff"/>',
}

func _initialize() -> void:
	for k in I:
		var im := Image.new()
		im.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="64" height="64">' + I[k].replace("#000", "#3a2450").replace('r="3.5"/>', 'r="3.5" fill="#3a2450"/>').replace('<circle cx="32" cy="32" r="11"/>', '<circle cx="32" cy="32" r="11" fill="#3a2450"/>').replace('<circle cx="32" cy="32" r="9"/>', '<circle cx="32" cy="32" r="9" fill="#3a2450"/>').replace('r="3"/>', 'r="3" fill="#3a2450"/>').replace('<circle cx="46" cy="16" r="5"/>', '<circle cx="46" cy="16" r="5" fill="#3a2450"/>') + '</svg>', 2.0)
		im.save_png("res://assets/icones/%s.png" % k)
	quit()
