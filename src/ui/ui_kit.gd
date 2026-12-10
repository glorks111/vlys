class_name UiKit
extends RefCounted
## Koddan kurulan ekranlar (mağaza, karakter seçimi) için ortak stil ve ikon yardımcıları.

const OUTLINE := Color("2b1d2e")
const CARD_BG := Color("3a2c48")
const GOLD := Color("ffd84a")


static func card_style(border: Color, lighten: float = 0.0, width: int = 6, bg: Color = CARD_BG) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg.lightened(lighten)
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(18)
	sb.set_content_margin_all(10)
	sb.shadow_color = Color(0, 0, 0, 0.3)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 4)
	return sb


static func label(text: String, size: int = 24, color: Color = Color.WHITE, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", OUTLINE)
	l.add_theme_constant_override("outline_size", maxi(4, size / 5))
	return l


static func button(text: String, size: int = 26, min_size := Vector2(0, 64), color: Color = Color("5a4570")) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_stylebox_override("normal", card_style(color.lightened(0.25), 0.0, 4, color))
	b.add_theme_stylebox_override("hover", card_style(color.lightened(0.4), 0.08, 4, color))
	b.add_theme_stylebox_override("pressed", card_style(color.lightened(0.4), 0.18, 4, color))
	b.add_theme_stylebox_override("disabled", card_style(Color("4a4250"), 0.0, 4, Color("2e2735")))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b


## Ortalanmış Node2D ikon taşıyan kutu (Control boyutu değişince ortalar)
static func icon_box(node: Node2D, min_size: Vector2, offset := Vector2.ZERO) -> Control:
	var c := Control.new()
	c.custom_minimum_size = min_size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(node)
	var recenter := func() -> void: node.position = c.size * 0.5 + offset * node.scale.x
	c.resized.connect(recenter)
	recenter.call()
	return c


static func weapon_icon(data: WeaponData, s: float = 1.4) -> Node2D:
	var w := Weapon.new()
	w.setup(data, null)
	w.z_index = 0
	w.scale = Vector2(s, s)
	w.set_physics_process(false)
	return w


## Halkadaki gibi çizilen silah ikonunun yatay ortalama kaydırması
static func weapon_offset(data: WeaponData) -> Vector2:
	return Vector2(-18.0 if data.is_melee() or data.style == WeaponData.Style.SHOT else -10.0, 0)


static func item_icon(item: ItemData, s: float = 1.0) -> Node2D:
	var n := ItemIcon.new()
	n.item = item
	n.scale = Vector2(s, s)
	return n


static func character_icon(c: CharacterData, s: float = 1.6) -> Node2D:
	var v := AdventurerVisual.new()
	v.size_scale = s
	v.outline_width = 2.6
	v.show_ring = false
	v.apply_character(c)
	return v


## "Hasar 10 · 0.8 sn · Menzil 420" gibi çok satırlı silah açıklaması
static func weapon_desc(data: WeaponData) -> String:
	var scale_key := "STAT_MELEE_DAMAGE" if data.is_melee() else "STAT_RANGED_DAMAGE"
	var lines: PackedStringArray = []
	if WeaponDB.is_signature(String(data.family)):   # mesleğin imza silahı
		lines.append(_t("WEAPON_SIGNATURE").format({"n": int(WeaponDB.SIGNATURE_BONUS)}))
	var dmg := "%s: %s" % [_t("SHOP_DAMAGE"), _num(data.base_damage)]
	if data.projectile_count > 1:
		dmg += " x%d" % data.projectile_count
	lines.append(dmg)
	lines.append("(+%d%% %s)" % [int(round(data.stat_scaling * 100.0)), _t(scale_key)])
	lines.append("%s: %s %s" % [_t("SHOP_COOLDOWN"), _num(data.cooldown), _t("SHOP_SECONDS")])
	lines.append("%s: %d" % [_t("SHOP_RANGE"), int(data.attack_range)])
	if data.crit_chance >= 0.1:
		lines.append("%s: %d%%" % [_t("STAT_CRIT_CHANCE"), int(round(data.crit_chance * 100.0))])
	if data.pierce > 0 and data.pierce < 50:
		lines.append(_t("SHOP_PIERCE").format({"n": data.pierce}))
	if data.aoe_radius > 0.0:
		lines.append(_t("SHOP_AOE"))
	for fx in data.effects:
		var pct := "" if fx.chance >= 1.0 else " %d%%" % int(round(fx.chance * 100.0))
		if fx is BleedEffect:
			lines.append(_t("SHOP_BLEED") + pct)
		elif fx is BurnEffect:
			lines.append(_t("SHOP_BURN") + pct)
		elif fx is SlowEffect:
			lines.append(_t("SHOP_SLOW") + pct)
		elif fx is PoisonEffect:
			lines.append(_t("SHOP_POISON") + pct)
	if data.tier >= 4:
		lines.append(_t("T4_" + Weapon.tier4_kind(data).to_upper()).format({"n": Weapon.tier4_every(data)}))
	return "\n".join(lines)


static func _num(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else ("%.2f" % v).rstrip("0").rstrip(".")


static func _t(key: String) -> String:
	return TranslationServer.translate(key)


## 1234567 -> "1.234.567"
static func thousands(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "." + s.right(3) + out
		s = s.left(s.length() - 3)
	return ("-" if n < 0 else "") + s + out


## Elmas çizimi (count tane üst üste)
static func gem_art(min_size: Vector2, count: int = 1, scale: float = 1.6) -> Control:
	var ic := Control.new()
	ic.custom_minimum_size = min_size
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.draw.connect(func() -> void:
		for i in count:
			var c := ic.size * 0.5 + Vector2((i - (count - 1) * 0.5) * 14.0 * scale * 0.6, (i % 2) * 6.0)
			var s := scale
			ic.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -10) * s, c + Vector2(10, -2) * s, c + Vector2(0, 11) * s, c + Vector2(-10, -2) * s]), Color("6fe0ff"))
			ic.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -10) * s, c + Vector2(10, -2) * s, c + Vector2(0, -2) * s]), Color("c8f6ff"))
			ic.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -2) * s, c + Vector2(10, -2) * s, c + Vector2(0, 11) * s]), Color("2fa8d8")))
	return ic
