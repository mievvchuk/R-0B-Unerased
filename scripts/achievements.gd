extends RefCounted
## Досягнення. Назви й описи — у scripts/texts.gd (ключ + "_NAME" / "_DESC").
##
##   "id"   — назва в збереженні
##   "key"  — ключ тексту
##   "stat" + "goal" — досягнення-лічильник (наприклад, розчавити 10 жуків);
##                    лічильники рахує Game.add_stat()
## Решту (пройти рівень, 3 зірки, час...) перевіряє Game._check_level_achievements().

const LIST := [
	{"id": "first_level", "key": "ACH_FIRST"},
	{"id": "double_jump", "key": "ACH_DJ"},
	{"id": "bugs", "key": "ACH_BUGS", "stat": "bugs", "goal": 10},
	{"id": "drones", "key": "ACH_DRONES", "stat": "drones", "goal": 10},
	{"id": "bolts", "key": "ACH_BOLTS", "stat": "bolts", "goal": 300},
	{"id": "perfect", "key": "ACH_PERFECT"},
	{"id": "speed", "key": "ACH_SPEED"},
	{"id": "halfway", "key": "ACH_HALF"},
	{"id": "deaths", "key": "ACH_IRON", "stat": "deaths", "goal": 10},
	{"id": "story", "key": "ACH_STORY"},
	{"id": "finale", "key": "ACH_FINALE"},
	{"id": "all_stars", "key": "ACH_STARS"},
	{"id": "boss_drone", "key": "ACH_BOSS1"},
	{"id": "boss_guard", "key": "ACH_BOSS2"},
	{"id": "boss_kron", "key": "ACH_BOSS3"},
	{"id": "shopper", "key": "ACH_SHOP"},
	{"id": "all_modules", "key": "ACH_MODULES"},
	{"id": "part2", "key": "ACH_PART2"},
	{"id": "secret", "key": "ACH_SECRET"},
	{"id": "parts", "key": "ACH_PARTS", "stat": "parts", "goal": 18},
	{"id": "hardcore", "key": "ACH_HARD"},
]

const SPEED_SECONDS := 40.0   # «Блискавка»: пройти рівень швидше за стільки секунд
