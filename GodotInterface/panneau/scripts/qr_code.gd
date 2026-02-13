# qr_code.gd — Générateur QR Code en GDScript pur
# Supporte le mode Byte, version 1-6, niveau de correction L
extends RefCounted
class_name QRCode

# Tables de capacité (mode Byte, niveau L)
const CAPACITIES := [0, 17, 32, 53, 78, 106, 134]
const SIZES := [0, 21, 25, 29, 33, 37, 41]

# Positions des patterns d'alignement par version
const ALIGNMENT_POSITIONS := [
	[], # v0 (non utilisé)
	[], # v1
	[6, 18], # v2
	[6, 22], # v3
	[6, 26], # v4
	[6, 30], # v5
	[6, 34], # v6
]

# Polynômes générateurs pour Reed-Solomon (nombre de mots de correction)
const EC_CODEWORDS := [0, 7, 10, 15, 20, 26, 36]

# Format info bits pour masque 0-7, niveau L
const FORMAT_BITS := [
	0x77C4, 0x72F3, 0x7DAA, 0x789D, 0x662F, 0x6318, 0x6C41, 0x6976
]

static func generate_texture(text: String, module_size: int = 8, quiet_zone: int = 4) -> ImageTexture:
	var modules: Array = generate(text)
	if modules.is_empty():
		return null
	var size: int = modules.size()
	var img_size: int = (size + quiet_zone * 2) * module_size
	var img: Image = Image.create(img_size, img_size, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)

	for y in range(size):
		for x in range(size):
			if modules[y][x] == 1:
				for py in range(module_size):
					for px in range(module_size):
						img.set_pixel(
							(x + quiet_zone) * module_size + px,
							(y + quiet_zone) * module_size + py,
							Color.BLACK
						)
	return ImageTexture.create_from_image(img)


static func generate(text: String) -> Array:
	var data_bytes: PackedByteArray = text.to_utf8_buffer()
	var data_len: int = data_bytes.size()

	# Déterminer la version
	var version: int = 0
	for v in range(1, 7):
		if data_len <= int(CAPACITIES[v]):
			version = v
			break
	if version == 0:
		push_error("QRCode: Texte trop long (max 134 octets)")
		return []

	var size: int = int(SIZES[version])
	var modules: Array = []
	var is_function: Array = []
	for y in range(size):
		var row: Array = []
		var func_row: Array = []
		for x in range(size):
			row.append(0)
			func_row.append(false)
		modules.append(row)
		is_function.append(func_row)

	# 1. Placer les patterns de fonction
	_place_finder_patterns(modules, is_function, size)
	_place_alignment_patterns(modules, is_function, version, size)
	_place_timing_patterns(modules, is_function, size)
	_place_dark_module(modules, is_function, version)

	# Réserver les zones de format
	_reserve_format_area(is_function, size)
	if version >= 7:
		_reserve_version_area(is_function, size)

	# 2. Encoder les données
	var codewords: Array = _encode_data(data_bytes, version)

	# 3. Ajouter correction d'erreurs
	var ec_count: int = int(EC_CODEWORDS[version])
	var ec_codewords: Array = _reed_solomon(codewords, ec_count)
	var all_codewords: Array = codewords + ec_codewords

	# 4. Convertir en bits
	var bits: Array = []
	for byte in all_codewords:
		for i in range(7, -1, -1):
			bits.append((byte >> i) & 1)

	# 5. Placer les données
	_place_data_bits(modules, is_function, size, bits)

	# 6. Appliquer le meilleur masque
	var best_mask: int = _apply_best_mask(modules, is_function, size)

	# 7. Écrire les bits de format
	_write_format_bits(modules, size, best_mask)

	return modules


static func _place_finder_patterns(modules: Array, is_func: Array, size: int) -> void:
	var positions: Array[Vector2i] = [
		Vector2i(0, 0),
		Vector2i(size - 7, 0),
		Vector2i(0, size - 7)
	]
	for p_idx in range(positions.size()):
		var px: int = positions[p_idx].x
		var py: int = positions[p_idx].y
		for dy in range(-1, 8):
			for dx in range(-1, 8):
				var x: int = px + dx
				var y: int = py + dy
				if x < 0 or x >= size or y < 0 or y >= size:
					continue
				var is_border: bool = dx == 0 or dx == 6 or dy == 0 or dy == 6
				var is_inner: bool = dx >= 2 and dx <= 4 and dy >= 2 and dy <= 4
				modules[y][x] = 1 if (is_border or is_inner) and dx >= 0 and dx <= 6 and dy >= 0 and dy <= 6 else 0
				is_func[y][x] = true


static func _place_alignment_patterns(modules: Array, is_func: Array, version: int, size: int) -> void:
	if version < 2:
		return
	var pos_list: Array = ALIGNMENT_POSITIONS[version]
	for i in range(pos_list.size()):
		var cy: int = int(pos_list[i])
		for j in range(pos_list.size()):
			var cx: int = int(pos_list[j])
			# Vérifier collision avec finder patterns
			if (cx <= 8 and cy <= 8) or (cx <= 8 and cy >= size - 8) or (cx >= size - 8 and cy <= 8):
				continue
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					var val: int = 1 if (abs(dx) == 2 or abs(dy) == 2 or (dx == 0 and dy == 0)) else 0
					modules[cy + dy][cx + dx] = val
					is_func[cy + dy][cx + dx] = true


static func _place_timing_patterns(modules: Array, is_func: Array, size: int) -> void:
	for i in range(8, size - 8):
		modules[6][i] = 1 if i % 2 == 0 else 0
		is_func[6][i] = true
		modules[i][6] = 1 if i % 2 == 0 else 0
		is_func[i][6] = true


static func _place_dark_module(modules: Array, is_func: Array, version: int) -> void:
	modules[4 * version + 9][8] = 1
	is_func[4 * version + 9][8] = true


static func _reserve_format_area(is_func: Array, size: int) -> void:
	# Autour du finder pattern en haut à gauche
	for i in range(9):
		is_func[8][i] = true
		is_func[i][8] = true
	# Autour du finder en bas à gauche et en haut à droite
	for i in range(8):
		is_func[size - 1 - i][8] = true
		is_func[8][size - 1 - i] = true


static func _reserve_version_area(_is_func: Array, _size: int) -> void:
	pass # Versions < 7 n'ont pas besoin de cette zone


static func _encode_data(data: PackedByteArray, version: int) -> Array:
	var total_codewords: int = _get_total_data_codewords(version)
	var bits: Array = []

	# Mode indicator: Byte = 0100
	bits.append_array([0, 1, 0, 0])

	# Character count (8 bits pour version 1-9, mode Byte)
	var count: int = data.size()
	for i in range(7, -1, -1):
		bits.append((count >> i) & 1)

	# Data
	for byte in data:
		for i in range(7, -1, -1):
			bits.append((byte >> i) & 1)

	# Terminator (max 4 bits de 0)
	var remaining: int = total_codewords * 8 - bits.size()
	var term_len: int = mini(4, remaining)
	for i in range(term_len):
		bits.append(0)

	# Pad to byte boundary
	while bits.size() % 8 != 0:
		bits.append(0)

	# Pad bytes (0xEC, 0x11 en alternance)
	var pad_bytes: Array = [0xEC, 0x11]
	var pad_idx: int = 0
	while bits.size() < total_codewords * 8:
		for i in range(7, -1, -1):
			bits.append((pad_bytes[pad_idx] >> i) & 1)
		pad_idx = 1 - pad_idx

	# Convertir en octets
	var codewords: Array = []
	for i in range(0, bits.size(), 8):
		var byte: int = 0
		for j in range(8):
			if i + j < bits.size():
				byte = (byte << 1) | bits[i + j]
		codewords.append(byte)

	return codewords


static func _get_total_data_codewords(version: int) -> int:
	var total_modules: int = int(SIZES[version]) * int(SIZES[version])
	# Soustraire les modules de fonction (approximation)
	var func_modules: int = 3 * 64 + 2 * (int(SIZES[version]) - 16) + 1 + 31 + 1
	if version >= 2:
		var align_count: int = Array(ALIGNMENT_POSITIONS[version]).size()
		var total_align: int = align_count * align_count - 3 # Moins ceux qui chevauchent les finder
		func_modules += total_align * 25

	var data_modules: int = total_modules - func_modules
	var total_codewords: int = data_modules / 8

	# Nombre de mots de données = total - mots EC
	return total_codewords - int(EC_CODEWORDS[version])


static func _reed_solomon(data: Array, ec_count: int) -> Array:
	var gen: Array = _rs_generator(ec_count)

	# Division polynomiale dans GF(256)
	var result: Array = []
	result.resize(ec_count)
	result.fill(0)

	for i in range(data.size()):
		var factor: int = int(data[i]) ^ int(result[0])
		result.remove_at(0)
		result.append(0)
		if factor == 0:
			continue
		var log_factor: int = _gf_log(factor)
		for j in range(ec_count):
			result[j] = int(result[j]) ^ _gf_exp((_gf_log(int(gen[j])) + log_factor) % 255)

	return result


static func _rs_generator(degree: int) -> Array:
	var gen: Array = [1]
	for i in range(degree):
		var new_gen: Array = []
		new_gen.resize(gen.size() + 1)
		new_gen.fill(0)
		var alpha: int = _gf_exp(i)
		for j in range(gen.size()):
			new_gen[j] = int(new_gen[j]) ^ int(gen[j])
			new_gen[j + 1] = int(new_gen[j + 1]) ^ _gf_mul(int(gen[j]), alpha)
		gen = new_gen
	return gen.slice(1)


static func _gf_exp(power: int) -> int:
	var table: Array = _get_exp_table()
	return int(table[power % 255])

static func _gf_log(value: int) -> int:
	var table: Array = _get_log_table()
	return int(table[value])

static func _gf_mul(a: int, b: int) -> int:
	if a == 0 or b == 0:
		return 0
	return _gf_exp((_gf_log(a) + _gf_log(b)) % 255)


static func _get_exp_table() -> Array:
	var table: Array = []
	table.resize(256)
	var val: int = 1
	for i in range(256):
		table[i] = val
		val = val * 2
		if val >= 256:
			val ^= 0x11D
	return table

static func _get_log_table() -> Array:
	var exp_table: Array = _get_exp_table()
	var table: Array = []
	table.resize(256)
	table[0] = -1
	for i in range(255):
		table[int(exp_table[i])] = i
	return table


static func _place_data_bits(modules: Array, is_func: Array, size: int, bits: Array) -> void:
	var bit_idx: int = 0
	var x: int = size - 1
	while x >= 1:
		if x == 6:
			x -= 1
		var upward: bool = ((size - 1 - x) / 2) % 2 == 0
		for row_offset in range(size):
			var y: int = (size - 1 - row_offset) if upward else row_offset
			var col0: int = x
			var col1: int = x - 1
			for col in [col0, col1]:
				if col < 0 or col >= size:
					continue
				if is_func[y][col]:
					continue
				if bit_idx < bits.size():
					modules[y][col] = bits[bit_idx]
					bit_idx += 1
				else:
					modules[y][col] = 0
		x -= 2


static func _apply_best_mask(modules: Array, is_func: Array, size: int) -> int:
	var best_mask: int = 0
	var best_penalty: int = 999999999

	for mask_id in range(8):
		# Copier la matrice
		var masked: Array = []
		for y in range(size):
			var row: Array = modules[y].duplicate()
			masked.append(row)

		# Appliquer le masque
		for y in range(size):
			for x in range(size):
				if is_func[y][x]:
					continue
				var invert: bool = false
				match mask_id:
					0: invert = (y + x) % 2 == 0
					1: invert = y % 2 == 0
					2: invert = x % 3 == 0
					3: invert = (y + x) % 3 == 0
					4: invert = (y / 2 + x / 3) % 2 == 0
					5: invert = (y * x) % 2 + (y * x) % 3 == 0
					6: invert = ((y * x) % 2 + (y * x) % 3) % 2 == 0
					7: invert = ((y + x) % 2 + (y * x) % 3) % 2 == 0
				if invert:
					masked[y][x] ^= 1

		var penalty: int = _calculate_penalty(masked, size)
		if penalty < best_penalty:
			best_penalty = penalty
			best_mask = mask_id

	# Appliquer le meilleur masque sur la matrice originale
	for y in range(size):
		for x in range(size):
			if is_func[y][x]:
				continue
			var invert: bool = false
			match best_mask:
				0: invert = (y + x) % 2 == 0
				1: invert = y % 2 == 0
				2: invert = x % 3 == 0
				3: invert = (y + x) % 3 == 0
				4: invert = (y / 2 + x / 3) % 2 == 0
				5: invert = (y * x) % 2 + (y * x) % 3 == 0
				6: invert = ((y * x) % 2 + (y * x) % 3) % 2 == 0
				7: invert = ((y + x) % 2 + (y * x) % 3) % 2 == 0
			if invert:
				modules[y][x] ^= 1

	return best_mask


static func _calculate_penalty(modules: Array, size: int) -> int:
	var penalty: int = 0

	# Règle 1 : lignes de 5+ modules consécutifs de même couleur
	for y in range(size):
		var count: int = 1
		for x in range(1, size):
			if modules[y][x] == modules[y][x - 1]:
				count += 1
			else:
				if count >= 5:
					penalty += count - 2
				count = 1
		if count >= 5:
			penalty += count - 2

	for x in range(size):
		var count: int = 1
		for y in range(1, size):
			if modules[y][x] == modules[y - 1][x]:
				count += 1
			else:
				if count >= 5:
					penalty += count - 2
				count = 1
		if count >= 5:
			penalty += count - 2

	# Règle 2 : blocs 2x2
	for y in range(size - 1):
		for x in range(size - 1):
			var val: int = int(modules[y][x])
			if val == modules[y][x + 1] and val == modules[y + 1][x] and val == modules[y + 1][x + 1]:
				penalty += 3

	return penalty


static func _write_format_bits(modules: Array, size: int, mask_id: int) -> void:
	var bits: int = int(FORMAT_BITS[mask_id])

	# Écrire les 15 bits de format
	# Autour du finder pattern en haut à gauche
	for i in range(6):
		modules[8][i] = (bits >> (14 - i)) & 1
	modules[8][7] = (bits >> 8) & 1
	modules[8][8] = (bits >> 7) & 1
	modules[7][8] = (bits >> 6) & 1
	for i in range(6):
		modules[5 - i][8] = (bits >> (5 - i)) & 1

	# Autour du finder en bas à gauche
	for i in range(7):
		modules[size - 1 - i][8] = (bits >> i) & 1

	# Autour du finder en haut à droite
	for i in range(8):
		modules[8][size - 8 + i] = (bits >> (7 - i)) & 1
