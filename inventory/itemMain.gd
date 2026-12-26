extends Resource

class_name item

@export var _name: String = ''
@export var description: String = ''
@export var texture: Texture2D
@export var isConsume: bool = true
## "Heal": hp, "Mana": mp, "Revive": share of max hp, "Capture": card power (0-100)
@export var effects: Dictionary
@export var isTargetSelf: bool
