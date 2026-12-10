extends "res://tests/short.gd"
## Short: reroll the shop (`shorts-scenarios.md` #87). The nearest gear merchant's shelf; Restock pressed a press a
## beat (its price climbing) until an Epic or better stands on it, or `MOST` presses; that piece picked and Buy
## pressed, as a player would. The stock is the game's own rolls. The payoff names it, its price and the presses.

const MOST := 12


func _run() -> void:
	var inventory: Inventory = await _open_main("restock")
	inventory.first_sword_taken = true
	inventory.first_orb_taken = true
	inventory.kills = 5000
	inventory.level = 30
	inventory.items.clear()
	inventory.gold = 1e8
	_earn_quietly()
	_no_banners()
	main._sync_character()
	var page: TownPage = await _enter_town(_town_with(TownServices.GEAR))
	for button: Button in main._corner_buttons():
		button.modulate.a = 0.0
	var whole := Rect2(Vector2.ZERO, root.size)
	_show(whole)
	var tab := _button_in(page, func(b: Button) -> bool: return b.tooltip_text == TownServices.label(TownServices.GEAR))
	if tab != null:
		tab.pressed.emit()
	_away()
	caption_middle = 0.5
	await create_timer(0.5).timeout

	_start()
	_say("this shop\nsells garbage", "")
	await create_timer(1.2).timeout
	var presses := 0
	while _best(page) == null and presses < MOST:
		var restock := _button_in(page, func(b: Button) -> bool: return b.text.begins_with("Restock"))
		await _glide(restock.get_global_rect().get_center(), 0.25 if presses > 0 else 0.4)
		await _click(0.06, 0.35)
		presses += 1
		if presses == 1:
			_say("paying them to try\nagain. and again", "")
	_say("", "")
	var piece := _best(page)
	if piece == null:
		push_error("No Epic in %d restocks" % presses)
		await _end()
		return
	var price := TownPrices.buy_price(piece)
	await _glide(_spot(piece), 0.4)
	await _click(0.06, 0.3)
	var buy := _button_in(page, func(b: Button) -> bool: return b.text.begins_with("Buy"))
	await _glide(buy.get_global_rect().get_center(), 0.35)
	await _click(0.06, 0.2)
	_away()
	print("Bought %s for %s after %d restocks" % [piece.display_name(), price, presses])
	await create_timer(0.6).timeout
	_say("%s: %s gold,\n%d rerolls. bargain" % [piece.display_name().to_lower(), BigNumber.format(price), presses], "")
	await create_timer(2.8).timeout
	await _end_card(whole)
	await _end()


## The best Epic-or-better piece on the open shelf, or null.
func _best(page: TownPage) -> Item:
	var best: Item = null
	for item: Item in VendorStock.items(page._drawer):
		if item != null and item.rarity >= ItemRarity.Rarity.ELITE and (best == null or item.rarity > best.rarity):
			best = item
	return best
