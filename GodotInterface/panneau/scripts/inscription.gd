extends Control

const COUNTRIES := {
	"FR":
	{
		"name": "France",
		"cc": "+33",
		"mask": "# ## ## ## ##",
		"drop_national_zero": true,
		"example": "+33 6 12 34 56 78"
	},
	"BE":
	{
		"name": "Belgique",
		"cc": "+32",
		"mask": "### ## ## ##",
		"drop_national_zero": true,
		"example": "+32 471 12 34 56"
	},
	"CH":
	{
		"name": "Suisse",
		"cc": "+41",
		"mask": "## ### ## ##",
		"drop_national_zero": true,
		"example": "+41 79 123 45 67"
	},
	"DE":
	{
		"name": "Allemagne",
		"cc": "+49",
		"mask": "#### ########",
		"drop_national_zero": true,
		"example": "+49 1512 3456789"
	},
	"ES":
	{
		"name": "Espagne",
		"cc": "+34",
		"mask": "### ### ###",
		"drop_national_zero": false,
		"example": "+34 612 345 678"
	},
	"IT":
	{
		"name": "Italie",
		"cc": "+39",
		"mask": "### #### ###",
		"drop_national_zero": false,
		"example": "+39 347 1234 567"
	},
	"PT":
	{
		"name": "Portugal",
		"cc": "+351",
		"mask": "### ### ###",
		"drop_national_zero": false,
		"example": "+351 912 345 678"
	},
	"GB":
	{
		"name": "Royaume-Uni",
		"cc": "+44",
		"mask": "#### ######",
		"drop_national_zero": true,
		"example": "+44 7123 456789"
	},
	"US":
	{
		"name": "États-Unis",
		"cc": "+1",
		"mask": "(###) ###-####",
		"drop_national_zero": false,
		"example": "+1 (415) 555-0199"
	},
	"CA":
	{
		"name": "Canada",
		"cc": "+1",
		"mask": "(###) ###-####",
		"drop_national_zero": false,
		"example": "+1 (438) 555-0199"
	},
	"MA":
	{
		"name": "Maroc",
		"cc": "+212",
		"mask": "##-##-##-##-##",
		"drop_national_zero": true,
		"example": "+212 6-12-34-56-78"
	},
}


func _country_data(iso: String) -> Dictionary:
	return COUNTRIES.get(iso, {}) as Dictionary


func _country_name(iso: String) -> String:
	return _country_data(iso).get("name", "") as String


func _country_cc(iso: String) -> String:
	return _country_data(iso).get("cc", "") as String


func _country_mask(iso: String) -> String:
	return _country_data(iso).get("mask", "") as String


func _country_drop0(iso: String) -> bool:
	return _country_data(iso).get("drop_national_zero", false) as bool


func _country_example(iso: String) -> String:
	return _country_data(iso).get("example", "") as String


const CONNEXION_SCENE := "res://scenes/connexion.tscn"
const INSCRIPTION_PAGE2_SCENE := "res://scenes/inscription-page2.tscn"

var _updating_date := false
var _updating_phone := false  # AJOUT
var _current_iso := "FR"  # AJOUT

@onready var btn_suivant: Button = $connexionFrame/ButtonSuivant
@onready var btn_retour: Button = $connexionFrame/ButtonRetour
@onready var nom: LineEdit = $connexionFrame/LineEditNom
@onready var prenom: LineEdit = $connexionFrame/LineEditPrenom
@onready var date_na: LineEdit = $connexionFrame/LineEditDate
@onready var tel: LineEdit = $connexionFrame/LineEditNumero
@onready var lbl_err: Label = $connexionFrame/LabelErreur
@onready var country_ob: OptionButton = $connexionFrame/OptionButtonCountry  # AJOUT

const ERR_COLOR := Color(1, 0.25, 0.25)
const ERR_WIDTH := 2
const RADIUS := 6
const STATES: PackedStringArray = ["normal", "hover", "focus"]

var _orig: Dictionary = {}


func _ready() -> void:
	btn_retour.pressed.connect(_on_retour)
	btn_suivant.pressed.connect(_on_suivant)
	btn_retour.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_suivant.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	date_na.placeholder_text = "JJ/MM/AAAA"
	date_na.max_length = 10

	for f in _fields():
		_orig[f] = {
			"normal": f.get_theme_stylebox("normal"),
			"hover": f.get_theme_stylebox("hover"),
			"focus": f.get_theme_stylebox("focus")
		}
		f.text_changed.connect(_on_text_changed.bind(f))

	date_na.text_changed.connect(_on_date_text_changed)

	_populate_countries()
	country_ob.item_selected.connect(_on_country_selected)
	tel.text_changed.connect(_on_phone_text_changed)

	var idx := country_ob.get_item_index(_iso_to_meta("FR"))
	country_ob.select(max(idx, 0))
	_apply_country("FR")

	if lbl_err:
		lbl_err.visible = false

	_restore_from_global()


func _save_to_global() -> void:
	Global.inscription_nom = nom.text.strip_edges()
	Global.inscription_prenom = prenom.text.strip_edges()
	Global.inscription_date_naissance = _format_date_for_api(date_na.text.strip_edges())
	Global.inscription_telephone = tel.text.strip_edges()
	Global.inscription_localisation = _country_to_region(_current_iso)
	Global.inscription_country_iso = _current_iso


func _date_for_display(date_str: String) -> String:
	# Convertit YYYY-MM-DD -> JJ/MM/AAAA si possible
	var parts := date_str.split("-")
	if parts.size() == 3 and parts[0].length() == 4 and parts[1].length() == 2 and parts[2].length() == 2:
		return parts[2] + "/" + parts[1] + "/" + parts[0]
	return date_str


func _restore_phone_from_global(saved_text: String) -> void:
	var s := saved_text.strip_edges()
	if s.is_empty():
		return

	var prefix := _phone_prefix()
	var digits := _digits_only(s)
	var cc_digits := _digits_only(_country_cc(_current_iso))
	if digits.begins_with(cc_digits):
		digits = digits.substr(cc_digits.length(), digits.length() - cc_digits.length())

	var mask: String = _country_mask(_current_iso)
	var masked := _apply_mask(mask, digits)

	_updating_phone = true
	tel.text = prefix + masked if digits.length() > 0 else prefix
	tel.caret_column = tel.text.length()
	_last_text = tel.text
	_updating_phone = false


func _restore_from_global() -> void:
	# Pays/phone d'abord (car _apply_country() réinitialise le téléphone)
	var iso := Global.inscription_country_iso
	if iso == "":
		iso = "FR"
	var idx := country_ob.get_item_index(_iso_to_meta(iso))
	if idx >= 0:
		country_ob.select(idx)
		_apply_country(iso)

	if nom:
		nom.text = Global.inscription_nom
		nom.caret_column = nom.text.length()
	if prenom:
		prenom.text = Global.inscription_prenom
		prenom.caret_column = prenom.text.length()
	if date_na:
		date_na.text = _date_for_display(Global.inscription_date_naissance)
		date_na.caret_column = date_na.text.length()
	if tel:
		_restore_phone_from_global(Global.inscription_telephone)


func _is_digit_cp(cp: int) -> bool:
	return cp >= 48 && cp <= 57  # '0'..'9'


func _count_digits_in(s: String) -> int:
	var n := 0
	for i in s.length():
		if _is_digit_cp(s.unicode_at(i)):
			n += 1
	return n


# ------------------ Date: format live JJ/MM/AAAA ------------------


func _caret_from_digits(n: int) -> int:
	if n <= 2:
		return n
	elif n <= 4:
		return n + 1
	else:
		return n + 2


func _on_date_text_changed(_new_text: String) -> void:
	if _updating_date:
		return
	_updating_date = true

	var le := date_na
	var raw := le.text
	var caret := le.caret_column

	var digits_before := 0
	for i in raw.length():
		if i >= caret:
			break
		if _is_digit_cp(raw.unicode_at(i)):
			digits_before += 1

	var digits := ""
	for i in raw.length():
		var cp := raw.unicode_at(i)
		if _is_digit_cp(cp):
			digits += char(cp)
	if digits.length() > 8:
		digits = digits.substr(0, 8)

	var s := ""
	for i in digits.length():
		if i == 2 or i == 4:
			s += "/"
		s += digits.substr(i, 1)

	digits_before = min(digits_before, digits.length())
	var new_caret := _caret_from_digits(digits_before)
	new_caret = clamp(new_caret, 0, s.length())

	le.text = s
	le.caret_column = new_caret

	_updating_date = false


# ------------------ Navigation ------------------


func _on_retour() -> void:
	_save_to_global()
	var err := get_tree().change_scene_to_file(CONNEXION_SCENE)
	if err != OK:
		push_error("change_scene error: %s" % err)


func _on_suivant() -> void:
	var empties: Array[LineEdit] = []
	for f in _fields():
		var empty := f.text.strip_edges().is_empty()
		_set_red_border(f, empty)
		if empty:
			empties.append(f)

	var date_digits := _count_digits_in(date_na.text)
	var date_complete := date_digits == 8
	if not date_complete:
		_set_red_border(date_na, true)

	var phone_complete := _phone_is_complete()
	if not phone_complete:
		_set_red_border(tel, true)

	if empties.size() > 0 or not date_complete or not phone_complete:
		if lbl_err:
			if empties.size() == _fields().size():
				lbl_err.text = "Merci de remplir tous les champs."
			elif not date_complete:
				lbl_err.text = "Complétez la date au format JJ/MM/AAAA (8 chiffres)."
			elif not phone_complete:
				lbl_err.text = "Complétez le numéro de téléphone."
			else:
				lbl_err.text = "Complétez les champs surlignés en rouge."
			lbl_err.visible = true

		if not date_complete:
			date_na.grab_focus()
		elif not phone_complete:
			tel.grab_focus()
		elif empties.size() > 0:
			empties[0].grab_focus()
		return

	if lbl_err:
		lbl_err.visible = false

	_save_to_global()

	var err := get_tree().change_scene_to_file(INSCRIPTION_PAGE2_SCENE)
	if err != OK:
		push_error("change_scene error: %s" % err)


# Convertit le code pays ISO en code région pour l'API
func _country_to_region(iso: String) -> String:
	match iso:
		"FR", "BE", "CH", "DE", "ES", "IT", "PT", "GB":
			return "EU"  # Europe
		"US", "CA":
			return "NA"  # North America
		"MA":
			return "AF"  # Africa
		_:
			return "EU"  # Défaut: Europe


# Convertit JJ/MM/AAAA en YYYY-MM-DD pour l'API
func _format_date_for_api(date_str: String) -> String:
	var parts = date_str.split("/")
	if parts.size() == 3:
		return parts[2] + "-" + parts[1] + "-" + parts[0]
	return date_str


# ------------------ Champs et styles ------------------


func _fields() -> Array[LineEdit]:
	return [nom, prenom, date_na, tel]


func _on_text_changed(_t: String, le: LineEdit) -> void:
	if le.text.strip_edges().is_empty():
		_set_red_border(le, true)
	else:
		_set_red_border(le, false)
		if lbl_err:
			lbl_err.visible = false


func _set_red_border(le: LineEdit, on: bool) -> void:
	if on:
		var dict_for_le: Dictionary = _orig.get(le, {}) as Dictionary
		var base_sb: StyleBox = (
			dict_for_le.get("normal", le.get_theme_stylebox("normal")) as StyleBox
		)
		var sb: StyleBoxFlat
		if base_sb is StyleBoxFlat:
			sb = (base_sb as StyleBoxFlat).duplicate()
		else:
			sb = StyleBoxFlat.new()
			sb.draw_center = false
		sb.border_color = ERR_COLOR
		sb.border_width_left = ERR_WIDTH
		sb.border_width_right = ERR_WIDTH
		sb.border_width_top = ERR_WIDTH
		sb.border_width_bottom = ERR_WIDTH
		sb.corner_radius_top_left = RADIUS
		sb.corner_radius_top_right = RADIUS
		sb.corner_radius_bottom_left = RADIUS
		sb.corner_radius_bottom_right = RADIUS
		sb.anti_aliasing = true
		le.add_theme_stylebox_override("normal", sb)
		le.add_theme_stylebox_override("hover", sb.duplicate())
		le.add_theme_stylebox_override("focus", sb.duplicate())
	else:
		var stored: Dictionary = _orig.get(le, {}) as Dictionary
		if stored.is_empty():
			for state in STATES:
				le.remove_theme_stylebox_override(state)
		else:
			for state in STATES:
				var s: StyleBox = stored.get(state, null) as StyleBox
				if s != null:
					le.add_theme_stylebox_override(state, s)
				else:
					le.remove_theme_stylebox_override(state)
	le.queue_redraw()


# ------------------ AJOUT: Téléphone / Pays ------------------


func _populate_countries() -> void:
	country_ob.clear()
	var keys := COUNTRIES.keys()
	keys.sort()
	keys.erase("FR")
	var order := ["FR"] + keys
	for iso in order:
		var name := "%s (%s)" % [_country_name(iso), _country_cc(iso)]
		country_ob.add_item(name, _iso_to_meta(iso))


func _iso_to_meta(iso: String) -> int:
	return iso.hash()


func _meta_to_iso(id: int) -> String:
	for iso in COUNTRIES.keys():
		if iso.hash() == id:
			return iso
	return "FR"


func _on_country_selected(index: int) -> void:
	var id := country_ob.get_item_id(index)
	var iso := _meta_to_iso(id)
	_apply_country(iso)


func _apply_country(iso: String) -> void:
	_current_iso = iso
	tel.placeholder_text = _country_example(iso)
	var prefix := _country_cc(iso) + " "
	_updating_phone = true
	tel.text = prefix
	tel.caret_column = tel.text.length()
	_updating_phone = false


func _digits_only(s: String) -> String:
	var out := ""
	for i in s.length():
		var cp := s.unicode_at(i)
		if _is_digit_cp(cp):
			out += char(cp)
	return out


func _mask_digit_capacity(mask: String) -> int:
	var n := 0
	for i in mask.length():
		if mask[i] == "#":
			n += 1
	return n


func _apply_mask(mask: String, digits: String) -> String:
	var res := ""
	var di := 0
	for i in mask.length():
		var m := mask[i]
		if m == "#":
			if di < digits.length():
				res += digits[di]
				di += 1
			else:
				break
		else:
			if di < digits.length():
				res += m
			else:
				break
	return res


func _caret_in_mask_from_n_digits(mask: String, n: int) -> int:
	var pos := 0
	var placed := 0
	for i in mask.length():
		if mask[i] == "#":
			if placed >= n:
				break
			placed += 1
			pos += 1
		else:
			if placed > 0 and placed <= n:
				pos += 1
			elif placed == 0:
				continue
			else:
				break
	return pos


func _phone_prefix() -> String:
	return _country_cc(_current_iso) + " "


var _last_text: String = ""


func _on_phone_text_changed(new_text: String) -> void:
	if _updating_phone:
		return
	_updating_phone = true

	var prefix := _phone_prefix()
	var mask: String = _country_mask(_current_iso)
	var drop0: bool = _country_drop0(_current_iso)
	var is_deleting := new_text.length() < _last_text.length()

	if is_deleting and _digits_only(new_text).length() == 0:
		tel.text = ""
		tel.caret_column = 0
		_last_text = tel.text
		_updating_phone = false
		return

	var raw := new_text
	var caret := tel.caret_column

	if raw.length() > 0 and not raw.begins_with(prefix):
		raw = prefix + raw
		caret += prefix.length()

	if raw.length() == 0:
		tel.text = ""
		tel.caret_column = 0
		_last_text = tel.text
		_updating_phone = false
		return

	var digits_before := 0
	for i in range(prefix.length(), min(caret, raw.length())):
		var cp := raw.unicode_at(i)
		if _is_digit_cp(cp):
			digits_before += 1

	var digits := _digits_only(raw.substr(prefix.length(), raw.length() - prefix.length()))

	if drop0 and digits.length() > 0 and digits[0] == "0":
		digits = digits.substr(1, digits.length() - 1)
		if digits_before > 0:
			digits_before -= 1
			digits_before = max(digits_before, 0)

	var cap := _mask_digit_capacity(mask)
	if digits.length() > cap:
		digits = digits.substr(0, cap)

	var masked := _apply_mask(mask, digits)

	var final_text: String
	var new_caret: int
	if digits.length() == 0:
		if is_deleting:
			final_text = ""
			new_caret = 0
		else:
			final_text = prefix
			new_caret = prefix.length()
	else:
		final_text = prefix + masked
		digits_before = clamp(digits_before, 0, digits.length())
		var caret_in_mask := _caret_in_mask_from_n_digits(mask, digits_before)
		new_caret = prefix.length() + caret_in_mask

	tel.text = final_text
	tel.caret_column = new_caret

	_last_text = tel.text
	_updating_phone = false


func _set_phone_text_with_prefix(
	prefix: String, keep_digits_from_current := true, apply_mask_now := true
) -> void:
	_updating_phone = true
	var digits := ""
	if keep_digits_from_current:
		digits = _digits_only(tel.text)

	if apply_mask_now:
		var mask: String = _country_mask(_current_iso)
		var masked := _apply_mask(mask, digits)
		tel.text = prefix + masked
	else:
		tel.text = prefix + digits

	tel.caret_column = tel.text.length()
	_updating_phone = false


func _phone_is_complete() -> bool:
	var mask: String = _country_mask(_current_iso)
	var cap := _mask_digit_capacity(mask)

	var all_digits := _digits_only(tel.text)
	var cc_digits := _digits_only(_country_cc(_current_iso))
	if all_digits.begins_with(cc_digits):
		all_digits = all_digits.substr(cc_digits.length(), all_digits.length() - cc_digits.length())

	return all_digits.length() == cap
