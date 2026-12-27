class_name ModuleBaie
extends Resource
## Un bâtiment ou un objet prêt à poser : maillages par bloc et par genre, collision, lumière du ciel.

enum { MURS, DETAILS, DEDANS, FEUILLES, FEUILLES_DEDANS, CALQUES, CALQUES_DEDANS, COLLISION, FINS }

@export var infos: Dictionary
@export var mailles: Array[Dictionary]          # par bloc : genre -> ArrayMesh
@export var formes: Array[Shape3D]              # par bloc
@export var lumiere: ImageTexture
