extends RefCounted
## Мінісценки. Кожна сценка — список «кадрів» (shots).
## Яка сценка до/після якого рівня — вказано в scripts/level.gd ("before" / "after").
##
## Кадр:
##   "bg":     фон — "lab" (лабораторія), "tower" (вежа), "junk" (звалище), "city" (місто), "black"
##   "title":  великий напис посеред екрана (ключ тексту) — для фіналу
##   "actors": персонажі:
##       "id"      — ім'я, щоб змінювати персонажа в "on_line"
##       "tex"     — картинка з assets/ ("robot", "lira", "kron", "hatch", "blip", "drone", "terminal", "checkpoint")
##       "hframes" — скільки кадрів у картинці;  "frame" — номер кадру;  "flip" — дзеркально
##       "pos"     — [x, y] центр на екрані 320x180
##                   (робот на землі звалища/міста: y=151; у кімнаті: y=131; люди в кімнаті: y=128)
##       "moves"   — рух по черзі: [[x, y, секунди], ...]
##       "walk"    — анімація ходьби (робот), рух рівномірний
##       "front"   — малювати поверх землі (люк);  "blink" — блимає;  "bob" — гойдається (дрон)
##       "modulate"— колір/прозорість, напр. "9a9aaa" (сірий) або "2ce8f5a0" (голограма)
##       "visible" — false, щоб з'явився пізніше
##   "lines":    ключі текстів із texts.gd (по одному на натискання Enter)
##   "speakers": хто говорить у кожному рядку (у того рухається рот), "" — ніхто
##   "on_line":  {номер_рядка: {"id_персонажа": {властивість: значення, "moves": [...]},
##                              "sfx": "звук", "shake": true, "dark": true}}

const SCENES := {
	# ------------------------------------------------ пролог (кожен запуск гри)
	"prologue": [
		{
			"bg": "city",
			"actors": [
				{"id": "h1", "tex": "robot", "hframes": 5, "pos": [-20, 151], "walk": true, "modulate": "c8b4e6",
					"moves": [[340, 151, 7.0]]},
				{"id": "h2", "tex": "robot", "hframes": 5, "pos": [360, 151], "walk": true, "flip": true, "modulate": "e6c8a0",
					"moves": [[-20, 151, 8.0]]},
				{"id": "d1", "tex": "drone", "hframes": 2, "pos": [80, 50], "bob": true},
			],
			"lines": ["PRO_1", "PRO_2", "PRO_3"],
		},
		{
			"bg": "lab",
			"actors": [
				{"id": "robot", "tex": "robot", "hframes": 5, "frame": 4, "pos": [200, 123]},
				{"id": "lira", "tex": "lira", "hframes": 2, "pos": [150, 128]},
				{"id": "kron", "tex": "kron", "hframes": 2, "pos": [360, 128], "flip": true},
			],
			"lines": ["CS_INTRO_1", "PRO_4", "PRO_5", "PRO_6", "CS_INTRO_2", "CS_INTRO_3"],
			"speakers": ["", "lira", "kron", "lira", "lira", "lira"],
			"on_line": {
				2: {"kron": {"moves": [[255, 128, 1.0]]}},
				4: {"kron": {"moves": [[360, 128, 1.0]]}},
			},
		},
	],

	# ------------------------------------------------ рівень 1
	"before_1": [
		{
			"bg": "junk",
			"actors": [
				{"id": "robot", "tex": "robot", "hframes": 5, "frame": 4, "pos": [170, -20],
					"moves": [[170, 151, 0.7]], "land_sfx": "explode", "land_shake": true},
			],
			"lines": ["CS_INTRO_4", "CS_INTRO_5"],
			"on_line": {1: {"robot": {"frame": 0}, "sfx": "checkpoint"}},
		},
	],
	"after_1": [
		{
			"bg": "junk",
			"actors": [
				{"id": "term", "tex": "terminal", "hframes": 2, "frame": 1, "pos": [200, 148]},
				{"id": "robot", "tex": "robot", "hframes": 5, "pos": [176, 151]},
			],
			"lines": ["A1_1", "A1_2"],
		},
	],

	# ------------------------------------------------ рівень 2
	"before_2": [
		{
			"bg": "junk",
			"actors": [
				{"id": "hatch", "tex": "hatch", "pos": [230, 163], "front": true},
				{"id": "robot", "tex": "robot", "hframes": 5, "pos": [60, 151], "walk": true,
					"moves": [[230, 151, 2.2], [230, 151, 0.4], [230, 200, 0.5]]},
			],
			"lines": ["CS_L2_1", "CS_L2_2"],
		},
	],
	"after_2": [
		{
			"bg": "tower",
			"actors": [
				{"id": "blip", "tex": "blip", "pos": [72, 104], "blink": true},
				{"id": "lira", "tex": "lira", "hframes": 2, "pos": [128, 128], "flip": true},
				{"id": "kron", "tex": "kron", "hframes": 2, "pos": [360, 128], "flip": true},
			],
			"lines": ["CS_OUTRO_1", "CS_OUTRO_2", "A2_3", "A2_4", "A2_5"],
			"speakers": ["", "lira", "kron", "lira", "kron"],
			"on_line": {2: {"kron": {"moves": [[220, 128, 1.0]]}}},
		},
	],

	# ------------------------------------------------ рівень 3
	"before_3": [
		{
			"bg": "junk",
			"actors": [
				{"id": "robot", "tex": "robot", "hframes": 5, "pos": [160, 151], "walk": true},
				{"id": "d1", "tex": "drone", "hframes": 2, "pos": [-20, 40], "moves": [[340, 60, 3.0]], "walk": true},
				{"id": "d2", "tex": "drone", "hframes": 2, "pos": [340, 30], "moves": [[-20, 50, 3.5]], "walk": true},
			],
			"lines": ["B3_1", "B3_2"],
			"on_line": {1: {"robot": {"moves": [[340, 151, 1.6]]}}},
		},
	],
	"after_3": [
		{
			"bg": "junk",
			"actors": [
				{"id": "hatch", "tex": "hatch", "pos": [150, 163], "front": true},
				{"id": "robot", "tex": "robot", "hframes": 5, "pos": [150, 178], "moves": [[150, 151, 0.6]]},
			],
			"lines": ["A3_1", "A3_2"],
		},
	],

	# ------------------------------------------------ рівень 4
	"before_4": [
		{
			"bg": "junk",
			"actors": [
				{"id": "robot", "tex": "robot", "hframes": 5, "pos": [-20, 151], "walk": true, "moves": [[140, 151, 2.0]]},
			],
			"lines": ["B4_1", "B4_2"],
		},
	],
	"after_4": [
		{
			"bg": "junk",
			"actors": [
				{"id": "wreck", "tex": "robot", "hframes": 5, "frame": 4, "pos": [190, 153], "modulate": "6b5a5a"},
				{"id": "robot", "tex": "robot", "hframes": 5, "pos": [160, 151]},
			],
			"lines": ["A4_1", "A4_2", "A4_3"],
		},
	],

	# ------------------------------------------------ рівень 5
	"before_5": [
		{
			"bg": "junk",
			"actors": [
				{"id": "d1", "tex": "drone", "hframes": 2, "pos": [100, 90], "bob": true},
				{"id": "d2", "tex": "drone", "hframes": 2, "pos": [230, 75], "bob": true},
				{"id": "robot", "tex": "robot", "hframes": 5, "pos": [-20, 151], "walk": true, "moves": [[150, 151, 2.4]]},
			],
			"lines": ["B5_1", "B5_2"],
		},
	],
	"after_5": [
		{
			"bg": "tower",
			"actors": [
				{"id": "blip", "tex": "blip", "pos": [80, 104], "blink": true},
				{"id": "lira", "tex": "lira", "hframes": 2, "pos": [128, 128], "flip": true},
			],
			"lines": ["A5_1", "A5_2", "A5_3"],
			"speakers": ["", "lira", "lira"],
		},
	],

	# ------------------------------------------------ рівень 6
	"before_6": [
		{
			"bg": "junk",
			"actors": [
				{"id": "pole", "tex": "checkpoint", "hframes": 2, "pos": [120, 148]},
				{"id": "robot", "tex": "robot", "hframes": 5, "pos": [175, 151]},
			],
			"lines": ["B6_1", "B6_2", "B6_3", "B6_4"],
			"on_line": {0: {"pole": {"frame": 1}, "sfx": "checkpoint"}, 3: {"sfx": "chip"}},
		},
	],
	"after_6": [
		{
			"bg": "city",
			"actors": [
				{"id": "robot", "tex": "robot", "hframes": 5, "pos": [-20, 151], "walk": true, "moves": [[160, 151, 2.4]]},
			],
			"lines": ["A6_1", "A6_2"],
		},
	],

	# ------------------------------------------------ рівень 7
	"before_7": [
		{
			"bg": "city",
			"actors": [
				{"id": "pole", "tex": "checkpoint", "hframes": 2, "frame": 1, "pos": [205, 148]},
				{"id": "robot", "tex": "robot", "hframes": 5, "pos": [160, 151]},
			],
			"lines": ["B7_1", "B7_2"],
		},
	],
	"after_7": [
		{
			"bg": "tower",
			"actors": [
				{"id": "lira", "tex": "lira", "hframes": 2, "pos": [128, 128], "flip": true},
				{"id": "kron", "tex": "kron", "hframes": 2, "pos": [360, 128], "flip": true},
			],
			"lines": ["A7_1", "A7_2", "A7_3", "A7_4"],
			"speakers": ["", "kron", "kron", "lira"],
			"on_line": {1: {"kron": {"moves": [[200, 128, 1.0]]}}},
		},
	],

	# ------------------------------------------------ рівень 8
	"before_8": [
		{
			"bg": "city",
			"actors": [
				{"id": "pole", "tex": "checkpoint", "hframes": 2, "frame": 1, "pos": [90, 148]},
				{"id": "hatch", "tex": "hatch", "pos": [230, 163], "front": true},
				{"id": "robot", "tex": "robot", "hframes": 5, "pos": [120, 151], "walk": true},
			],
			"lines": ["B8_1", "B8_2", "B8_3"],
			"on_line": {
				1: {"pole": {"frame": 0}, "sfx": "hurt", "shake": true},
				2: {"robot": {"moves": [[230, 151, 1.0], [230, 151, 0.3], [230, 200, 0.5]]}},
			},
		},
	],
	"after_8": [
		{
			"bg": "city",
			"actors": [
				{"id": "hatch", "tex": "hatch", "pos": [150, 163], "front": true},
				{"id": "robot", "tex": "robot", "hframes": 5, "pos": [150, 178], "moves": [[150, 151, 0.6]]},
			],
			"lines": ["A8_1", "A8_2"],
		},
	],

	# ------------------------------------------------ рівень 9
	"before_9": [
		{
			"bg": "city",
			"actors": [
				{"id": "robot", "tex": "robot", "hframes": 5, "pos": [40, 151], "walk": true, "moves": [[180, 151, 2.0]]},
				{"id": "d1", "tex": "drone", "hframes": 2, "pos": [250, 60], "bob": true},
			],
			"lines": ["B9_1", "B9_2"],
		},
	],
	"after_9": [
		{
			"bg": "tower",
			"actors": [
				{"id": "kron", "tex": "kron", "hframes": 2, "pos": [150, 128], "flip": true},
			],
			"lines": ["A9_1", "A9_2", "A9_3"],
			"speakers": ["", "kron", "kron"],
		},
	],

	# ------------------------------------------------ рівень 10
	"before_10": [
		{
			"bg": "city",
			"actors": [
				{"id": "robot", "tex": "robot", "hframes": 5, "pos": [-20, 151], "walk": true, "moves": [[110, 151, 1.8]]},
			],
			"lines": ["B10_1", "B10_2"],
		},
	],
	"after_10": [
		{
			"bg": "lab",
			"actors": [
				{"id": "r0a", "tex": "robot", "hframes": 5, "pos": [280, 131], "flip": true, "modulate": "9a9aaa"},
				{"id": "robot", "tex": "robot", "hframes": 5, "pos": [-20, 131], "walk": true, "moves": [[250, 131, 3.0]]},
			],
			"lines": ["A10_1", "A10_2", "A10_3", "A10_4", "A10_5"],
			"on_line": {4: {"r0a": {"frame": 4}}},
		},
	],

	# ------------------------------------------------ рівень 11
	"before_11": [
		{
			"bg": "lab",
			"actors": [
				{"id": "robot", "tex": "robot", "hframes": 5, "pos": [-20, 131], "walk": true, "moves": [[130, 131, 2.0]]},
			],
			"lines": ["B11_1", "B11_2"],
		},
	],
	"after_11": [
		{
			"bg": "lab",
			"actors": [
				{"id": "robot", "tex": "robot", "hframes": 5, "pos": [120, 131]},
				{"id": "lira", "tex": "lira", "hframes": 2, "pos": [200, 108], "flip": true, "modulate": "2ce8f5a0",
					"visible": false, "bob": true},
			],
			"lines": ["A11_1", "A11_2", "A11_3", "A11_4"],
			"speakers": ["", "lira", "lira", ""],
			"on_line": {1: {"lira": {"visible": true}, "sfx": "chip"}, 3: {"lira": {"visible": false}}},
		},
	],

	# ------------------------------------------------ рівень 12
	"before_12": [
		{
			"bg": "city",
			"actors": [
				{"id": "robot", "tex": "robot", "hframes": 5, "pos": [160, 151]},
			],
			"lines": ["B12_1", "B12_2"],
		},
	],
	"after_12": [
		{
			"bg": "tower",
			"actors": [
				{"id": "lira", "tex": "lira", "hframes": 2, "pos": [110, 128]},
				{"id": "robot", "tex": "robot", "hframes": 5, "pos": [360, 131], "flip": true, "walk": true,
					"moves": [[165, 131, 2.0]]},
				{"id": "kron", "tex": "kron", "hframes": 2, "pos": [380, 128], "flip": true},
			],
			"lines": ["A12_1", "A12_2", "A12_3", "A12_4", "A12_5", "A12_6"],
			"speakers": ["", "lira", "", "kron", "kron", ""],
			"on_line": {
				3: {"kron": {"moves": [[245, 128, 1.0]]}, "robot": {"flip": false}},
				5: {"dark": true, "sfx": "explode"},
			},
		},
	],

	# ================================================ ЧАСТИНА 2
	"before_13": [
		{"bg": "black", "title": "CS_PART2"},
		{
			"bg": "tower",
			"actors": [
				{"id": "robot", "tex": "robot", "hframes": 5, "pos": [165, 131]},
			],
			"lines": ["B13_1", "B13_2", "B13_3", "B13_4"],
			"speakers": ["", "", "kron", "kron"],
			"on_line": {0: {"dark": true}, 1: {"robot": {"flip": true}}, 2: {"robot": {"flip": false}, "shake": true}},
		},
	],
	"after_13": [
		{
			"bg": "tech",
			"actors": [
				{"id": "glasses", "tex": "chip", "pos": [205, 155], "modulate": "c0cbdc"},
				{"id": "robot", "tex": "robot", "hframes": 5, "pos": [-20, 151], "walk": true, "moves": [[180, 151, 2.0]]},
			],
			"lines": ["A13_1", "A13_2"],
		},
	],
	"before_14": [
		{
			"bg": "tech",
			"actors": [
				{"id": "robot", "tex": "robot", "hframes": 5, "pos": [150, 151]},
			],
			"lines": ["B14_1", "B14_2"],
		},
	],
	"after_14": [
		{
			"bg": "lab",
			"actors": [
				{"id": "robot", "tex": "robot", "hframes": 5, "pos": [110, 131]},
			],
			"lines": ["A14_1", "A14_2", "A14_3"],
			"on_line": {1: {"sfx": "chip"}},
		},
	],
	"before_15": [
		{
			"bg": "tech",
			"actors": [
				{"id": "r1", "tex": "robot", "hframes": 5, "frame": 4, "pos": [200, 151], "modulate": "8b9bb4"},
				{"id": "r2", "tex": "robot", "hframes": 5, "frame": 4, "pos": [235, 151], "modulate": "8b9bb4"},
				{"id": "r3", "tex": "robot", "hframes": 5, "frame": 4, "pos": [270, 151], "modulate": "8b9bb4"},
				{"id": "robot", "tex": "robot", "hframes": 5, "pos": [-20, 151], "walk": true, "moves": [[140, 151, 2.0]]},
			],
			"lines": ["B15_1", "B15_2"],
		},
	],
	"after_15": [
		{
			"bg": "tech",
			"actors": [
				{"id": "r1", "tex": "robot", "hframes": 5, "frame": 4, "pos": [200, 151], "modulate": "8b9bb4", "flip": true},
				{"id": "robot", "tex": "robot", "hframes": 5, "pos": [150, 151]},
			],
			"lines": ["A15_1", "A15_2", "A15_3"],
			"on_line": {0: {"r1": {"frame": 0}, "sfx": "switch"}, 2: {"robot": {"frame": 3}}},
		},
	],
	"before_16": [
		{
			"bg": "tech",
			"actors": [
				{"id": "robot", "tex": "robot", "hframes": 5, "pos": [150, 151]},
				{"id": "lira", "tex": "lira", "hframes": 2, "pos": [205, 126], "modulate": "2ce8f5a0",
					"visible": false, "bob": true},
			],
			"lines": ["B16_1", "B16_2", "B16_3"],
			"speakers": ["", "lira", ""],
			"on_line": {1: {"lira": {"visible": true}, "sfx": "chip"}, 2: {"lira": {"visible": false}, "sfx": "crumble"}},
		},
	],
	"after_16": [
		{
			"bg": "tech",
			"actors": [
				{"id": "robot", "tex": "robot", "hframes": 5, "pos": [150, 151]},
				{"id": "lira", "tex": "lira", "hframes": 2, "pos": [205, 126], "modulate": "2ce8f5a0", "bob": true},
			],
			"lines": ["A16_1", "A16_2"],
			"speakers": ["lira", "lira"],
		},
	],
	"before_17": [
		{
			"bg": "tech",
			"actors": [
				{"id": "robot", "tex": "robot", "hframes": 5, "pos": [160, 151]},
			],
			"lines": ["B17_1", "B17_2"],
		},
	],
	"after_17": [
		{
			"bg": "tech",
			"actors": [
				{"id": "door", "tex": "gate", "pos": [260, 152]},
				{"id": "door2", "tex": "gate", "pos": [260, 136]},
				{"id": "robot", "tex": "robot", "hframes": 5, "pos": [-20, 151], "walk": true, "moves": [[220, 151, 2.4]]},
			],
			"lines": ["A17_1", "A17_2"],
		},
	],
	"before_18": [
		{
			"bg": "tech",
			"actors": [
				{"id": "lira", "tex": "lira", "hframes": 2, "pos": [265, 148], "flip": true},
				{"id": "kron", "tex": "kron", "hframes": 2, "pos": [215, 148], "flip": true},
				{"id": "mech", "tex": "boss_mech", "hframes": 3, "pos": [420, 144], "flip": true},
				{"id": "robot", "tex": "robot", "hframes": 5, "pos": [-20, 151], "walk": true, "moves": [[90, 151, 1.6]]},
			],
			"lines": ["B18_1", "B18_2", "B18_3"],
			"speakers": ["", "kron", "kron"],
			"on_line": {2: {"kron": {"visible": false}, "mech": {"moves": [[215, 144, 1.2]]}, "shake": true, "sfx": "bomb"}},
		},
	],
	"after_18": [
		{
			"bg": "tech",
			"actors": [
				{"id": "mech", "tex": "boss_mech", "hframes": 3, "frame": 2, "pos": [215, 144], "modulate": "8b9bb4"},
				{"id": "kron", "tex": "kron", "hframes": 2, "pos": [245, 148], "flip": true, "visible": false},
				{"id": "lira", "tex": "lira", "hframes": 2, "pos": [285, 148], "flip": true},
				{"id": "robot", "tex": "robot", "hframes": 5, "pos": [120, 151]},
			],
			"lines": ["A18_1", "A18_2", "A18_3", "A18_4", "A18_5", "A18_6"],
			"speakers": ["", "kron", "lira", "", "lira", ""],
			"on_line": {0: {"sfx": "boss_down", "shake": true}, 1: {"kron": {"visible": true}},
				2: {"lira": {"moves": [[165, 148, 1.2]]}, "kron": {"moves": [[420, 148, 1.6]]}}, 5: {"sfx": "win"}},
		},
		{
			"bg": "city",
			"actors": [
				{"id": "h1", "tex": "robot", "hframes": 5, "frame": 3, "pos": [90, 151]},
				{"id": "h2", "tex": "robot", "hframes": 5, "frame": 3, "pos": [160, 151], "flip": true},
				{"id": "h3", "tex": "robot", "hframes": 5, "frame": 3, "pos": [230, 151]},
			],
			"lines": ["A18_7", "A18_8"],
		},
	],

	# ------------------------------------------------ секрет: зібрано всі деталі R-0A
	"r0a": [
		{
			"bg": "lab",
			"actors": [
				{"id": "lira", "tex": "lira", "hframes": 2, "pos": [230, 128], "flip": true},
				{"id": "r0a", "tex": "robot", "hframes": 5, "frame": 4, "pos": [175, 131], "modulate": "8b9bb4"},
				{"id": "robot", "tex": "robot", "hframes": 5, "pos": [110, 131]},
			],
			"lines": ["S_R0A_1", "S_R0A_2", "S_R0A_3", "S_R0A_4", "S_R0A_5", "S_R0A_6"],
			"speakers": ["", "lira", "", "", "", "lira"],
			"on_line": {1: {"sfx": "chip"}, 2: {"r0a": {"frame": 0, "modulate": "c0cbdc"}, "sfx": "secret"},
				3: {"r0a": {"flip": true}}},
		},
	],

	# ------------------------------------------------ фінал: затемнення і «Далі буде...»
	"finale": [
		{"bg": "black", "title": "CS_OUTRO_4"},
	],
}
