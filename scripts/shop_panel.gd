extends PanelContainer
## Майстерня Ліри в головному меню: модулі для R-0B за зібрані гайки.
## Список модулів і ціни — у Game.MODULES, назви й описи — у texts.gd (MOD_<ID>_NAME / _DESC).

signal closed

const ICONS := preload("res://assets/modules.png")
const BOLT := preload("res://assets/bolt.png")
const PART := preload("res://assets/part.png")

var _wallet: Label
var _list: VBoxContainer
var _back: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	add_child(box)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	box.add_child(head)
	var title := Label.new()
	title.text = "SHOP_TITLE"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_color_override("font_color", Color("feae34"))
	head.add_child(title)
	var bolt_icon := TextureRect.new()
	bolt_icon.texture = BOLT
	bolt_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	head.add_child(bolt_icon)
	_wallet = Label.new()
	_wallet.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_wallet.add_theme_color_override("font_color", Color("feae34"))
	head.add_child(_wallet)

	var hint := Label.new()
	hint.text = "SHOP_HINT"
	hint.add_theme_color_override("font_color", Color("8b9bb4"))
	box.add_child(hint)

	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 2)
	box.add_child(_list)

	_back = Button.new()
	_back.text = "MENU_BACK"
	_back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_back.pressed.connect(close)
	box.add_child(_back)


func open() -> void:
	visible = true
	_refresh()
	var first := _list.get_child(0).get_child(2) as Button if _list.get_child_count() > 0 else null
	if first and not first.disabled:
		first.grab_focus()
	else:
		_back.grab_focus()


func close() -> void:
	Game.sfx("click")
	visible = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _refresh(focus_id := "") -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_wallet.text = str(Game.wallet)
	# Звичайні модулі за гайки + нагорода за всі деталі R-0A в кінці списку
	for m in Game.MODULES + [{"id": Game.PART_MODULE, "reward": true}]:
		var reward: bool = m.get("reward", false)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		_list.add_child(row)

		var icon := TextureRect.new()
		if reward:
			icon.texture = PART
		else:
			var atlas := AtlasTexture.new()
			atlas.atlas = ICONS
			atlas.region = Rect2(m.frame * 12, 0, 12, 12)
			icon.texture = atlas
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		row.add_child(icon)

		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		col.custom_minimum_size = Vector2(190, 0)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL   # кнопки ціни — рівно по правому краю
		row.add_child(col)
		var owned := Game.has_module(m.id)
		var name_label := Label.new()
		name_label.text = "MOD_%s_NAME" % m.id.to_upper()
		name_label.add_theme_color_override("font_color", Color("3ec94a") if owned else Color("feae34"))
		col.add_child(name_label)
		var desc := Label.new()
		desc.text = "MOD_%s_DESC" % m.id.to_upper()
		if reward and not owned and not Game.all_parts_found():
			desc.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			desc.text = tr("MOD_R0A_LOCKED") % [Game.parts.size(), Game.level_count()]
			name_label.add_theme_color_override("font_color", Color("2ce8f5"))
		desc.add_theme_color_override("font_color", Color("c0cbdc"))
		col.add_child(desc)

		var buy := Button.new()
		buy.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		buy.custom_minimum_size = Vector2(50, 0)
		buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if owned:
			buy.text = tr("SHOP_OWNED")
			buy.disabled = true
		elif reward:
			buy.text = tr("SHOP_CLAIM")
			buy.disabled = not Game.all_parts_found()
		else:
			buy.text = str(m.cost)
			if Game.wallet < m.cost:
				buy.modulate = Color(1, 1, 1, 0.55)   # не вистачає гайок — кнопка бліда
		buy.pressed.connect(_on_claim if reward else _on_buy.bind(m.id))
		row.add_child(buy)
		if m.id == focus_id:
			buy.grab_focus.call_deferred()
	_recenter.call_deferred()


func _on_buy(id: String) -> void:
	if Game.buy_module(id):
		_refresh()
		_back.grab_focus()
	else:
		_refresh(id)


func _on_claim() -> void:
	Game.claim_part_module()
	_refresh()
	_back.grab_focus()


## Після зміни вмісту вікно знову ставимо по центру екрана.
func _recenter() -> void:
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
