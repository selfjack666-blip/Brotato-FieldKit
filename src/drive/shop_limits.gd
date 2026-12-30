extends "res://ui/menus/shop/shop_items_container.gd"

# Existing offers (including locked and saved cards) can outlive a slot.
# Check again on the native signal, before either payment or a steal roll.
func fieldkit_blocked(card):
	if card.item_data==null or not ItemService.fieldkit_stakes.has(card.item_data.my_id_hash):
		return false
	return ItemService.fieldkit_full(card.item_data.my_id_hash,player_index) or RunData.get_remaining_max_nb_item(card.item_data,player_index)<=0


func fieldkit_refresh():
	for card in _shop_items:
		if card.active and fieldkit_blocked(card):
			card._button.disabled=true
			card._steal_button.disabled=true
			var cn=TranslationServer.get_locale().begins_with("zh")
			var conflict=ItemService.fieldkit_conflict(card.item_data.my_id_hash,player_index)
			card._button.set_text(("互斥" if cn else "Conflict") if conflict else ("极限已满" if cn else "Slots full"))


func set_shop_items(items_data: Array) -> void:
	.set_shop_items(items_data)
	fieldkit_refresh()


func reload_shop_items() -> void:
	.reload_shop_items()
	fieldkit_refresh()


func on_shop_item_buy_button_pressed(shop_item: ShopItem) -> void:
	if not shop_item.active or fieldkit_blocked(shop_item):
		return
	.on_shop_item_buy_button_pressed(shop_item)
	fieldkit_refresh()


func on_shop_item_steal_button_pressed(shop_item: ShopItem) -> void:
	if not shop_item.active or fieldkit_blocked(shop_item):
		return
	.on_shop_item_steal_button_pressed(shop_item)
	fieldkit_refresh()
