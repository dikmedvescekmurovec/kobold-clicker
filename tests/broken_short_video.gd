extends "res://tests/short.gd"
## Short: my first sword was broken (`shorts-scenarios.md` #10). The Broken Sword worn, its card up; a fight where
## it never swings and the clicks do it all; back in the bag its first Transmutation ("+1 Damage", the script's
## sure thing) and its Augmentation ("+1 Attack Speed", the swing it never had), told nothing; then the same land,
## nobody clicking, the sword swinging on its own under the payoff.

const ENV := "grass"
const SPOT := Vector2i(2, 0)
const TRANSMUTE := "Orb of Transmutation"
const AUGMENT := "Orb of Augmentation"

var sword: Item


func _run() -> void:
	var inventory: Inventory = await _open_main("broken")
	inventory.first_sword_taken = true
	inventory.first_orb_taken = true
	inventory.kills = 30
	var rng := RandomNumberGenerator.new()
	rng.seed = WORLD_SEED
	sword = Item.rolled(LootTable.FIRST_DROP, ItemRarity.Rarity.COMMON, rng, 1)
	inventory.equipment.worn[Equipment.Socket.WEAPON] = sword
	inventory.add_orb(TRANSMUTE, 1)
	inventory.add_orb(AUGMENT, 1)
	main._sync_character()
	_no_banners()
	await _open_bag()
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	_pointer = _spot(sword)
	await _card_up()
	caption_middle = 0.12
	await create_timer(0.3).timeout

	_start()
	_say("free sword.\nslightly broken", "")
	await create_timer(1.8).timeout
	main._close_left_pages()
	_fights_only()
	var fight := _armed(Encounter.farm(SPOT, ENV))
	fight.roster_rng.seed = WORLD_SEED
	_fight(fight, ENV, "plain", 1, "morning", Characters.FIRST, SPOT)
	caption_middle = 0.26
	_say("it can't swing yet.\ni believe in it", "")
	await _standing(fight)
	await _glide(_enemy_spot(), 0.3)
	for click in 9:
		await _click(0.05, 0.22)
	_say("", "")

	# The two orbs, told nothing.
	_leave_fight()
	main._show_corner(true)
	await _open_bag()
	caption_middle = 0.12
	_pointer = _spot(sword)
	await _card_up()
	for orb: String in [TRANSMUTE, AUGMENT]:
		await _glide(_orb_spot(orb), GLIDE)
		await _click()
		await _glide(_spot(sword), GLIDE)
		await _click(0.08, 0.15)
		Juice.burst(_cursor.get_parent(), _pointer, ItemRarity.BORDER_COLORS[sword.rarity], 28, 170.0, 4.0, 0.6)
		await create_timer(0.9).timeout
	print("The sword's lines: ", sword.mod_lines())

	# The same land, nobody clicking.
	main._close_left_pages()
	_fights_only()
	var again := _armed(Encounter.farm(SPOT, ENV))
	again.roster_rng.seed = WORLD_SEED + 1
	_fight(again, ENV, "plain", 1, "morning", Characters.FIRST, SPOT)
	_away()
	caption_middle = 0.26
	await _standing(again)
	await create_timer(1.0).timeout
	_say("+1 attack speed.\nit swings by ITSELF", "")
	await create_timer(3.0).timeout
	await _end_card(whole)
	await _end()
