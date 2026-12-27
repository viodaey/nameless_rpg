extends Node
## Holds the items and captured monsters. The first PARTY_SIZE monsters fight.

const PARTY_SIZE := 3

signal changed

## Index = the key used in the "drops" dictionary of each map
var item_id: Array[item] = [
	load("res://inventory/items/potion.tres"),
	load("res://inventory/items/basicCaptureCard.tres"),
	load("res://inventory/items/apple.tres"),
	load("res://inventory/items/ether.tres"),
	load("res://inventory/items/reviveHerb.tres"),
	load("res://inventory/items/greatCaptureCard.tres"),
]
var itemInventory: inventory
var drops: Dictionary


func _ready() -> void:
	reset()

func reset() -> void:
	itemInventory = inventory.new()
	var start: inventory = load("res://inventory/playerInventory.tres")
	for s in start.list:
		add_item(s._item, s.amount)

func add_item(_item: item, amount: int = 1) -> void:
	for s in itemInventory.list:
		if s._item == _item:
			s.amount += amount
			changed.emit()
			return
	var slot := invSlot.new()
	slot._item = _item
	slot.amount = amount
	itemInventory.list.append(slot)
	changed.emit()

func sub_item(_item: item, amount: int = 1) -> void:
	for s in itemInventory.list:
		if s._item == _item:
			s.amount -= amount
			if s.amount <= 0:
				itemInventory.list.erase(s)
			changed.emit()
			return

func count(_item: item) -> int:
	for s in itemInventory.list:
		if s._item == _item:
			return s.amount
	return 0

## The items that dropped for a group of this size
func roll_drops(enemies: int) -> Array[item]:
	var dropped: Array[item] = []
	for i in enemies:
		for d in drops:
			if item_id[d].effects.has("Capture") and not player.can_capture():
				continue
			if randi_range(1, 100) <= drops[d]:
				dropped.append(item_id[d])
	return dropped

## Nobody gets capture cards before they know what those are for
func useful(it: item) -> item:
	return item_id[0] if it.effects.has("Capture") and not player.can_capture() else it

func party() -> Array[monSlot]:
	return itemInventory.monsterlist.slice(0, PARTY_SIZE)

func add_monster(m: monSlot) -> void:
	itemInventory.monsterlist.append(m)
	changed.emit()

func swap_monsters(a: int, b: int) -> void:
	var l := itemInventory.monsterlist
	var t := l[a]
	l[a] = l[b]
	l[b] = t
	changed.emit()

func release_monster(i: int) -> void:
	itemInventory.monsterlist.remove_at(i)
	changed.emit()

func to_dict() -> Dictionary:
	var items := []
	for s in itemInventory.list:
		items.append({"item": s._item.resource_path, "amount": s.amount})
	return {
		"items": items,
		"monsters": itemInventory.monsterlist.map(func(m): return m.to_dict()),
	}

func from_dict(d: Dictionary) -> void:
	itemInventory = inventory.new()
	for i in d["items"]:
		if ResourceLoader.exists(i["item"]):
			add_item(load(i["item"]), int(i["amount"]))
	for m in d["monsters"]:
		var slot := monSlot.from_dict(m)
		if slot:
			add_monster(slot)
