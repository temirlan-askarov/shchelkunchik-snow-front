extends Node
## Global state (autoload "G"): language, texts, settings, save game, shop catalogue.

signal lang_changed
signal coins_changed
signal ach_unlocked(id: String)

const SAVE_PATH := "user://save.cfg"
## achievements: id, goal (progress steps), artwork rendered from the game's models (scripts/ach_icons.py)
const ACH := [
	{"id": "freeze5", "goal": 5, "icon": "res://textures/ach_freeze5.png"},
	{"id": "victory", "goal": 1, "icon": "res://textures/ach_victory.png"},
	{"id": "freeze50", "goal": 50, "icon": "res://textures/ach_freeze5.png", "reward": "ice"},
	{"id": "story", "goal": 1, "icon": "res://textures/ach_victory.png", "reward": "clock_hat"},
]
const SLOTS := ["hat", "neck", "face", "back", "hands"]
const MOUSE_VARIANTS := ["private", "drummer", "grenadier", "scout", "officer"]
## mouse skins: a palette for the fur/uniform materials + a matching set of extra details modelled into every mouse (Skin_<id>)
const MOUSE_SKINS := {
	"base": {},
	"frost": {"Fur": Color(0.86, 0.9, 0.96), "FurDark": Color(0.66, 0.74, 0.88), "Muzzle": Color(0.96, 0.97, 1.0), "Tunic": Color(0.42, 0.64, 0.88), "Trim": Color(0.95, 0.97, 1.0)},
	"pirate": {"Fur": Color(0.52, 0.37, 0.24), "FurDark": Color(0.34, 0.23, 0.14), "Muzzle": Color(0.78, 0.67, 0.56), "Tunic": Color(0.13, 0.13, 0.16), "Trim": Color(0.75, 0.1, 0.12)},
	"cheese": {"Fur": Color(0.86, 0.56, 0.26), "FurDark": Color(0.64, 0.37, 0.15), "Muzzle": Color(0.98, 0.87, 0.7), "Tunic": Color(1.0, 0.8, 0.26), "Trim": Color(0.78, 0.44, 0.08)},
	"king": {"Fur": Color(0.4, 0.37, 0.41), "FurDark": Color(0.22, 0.2, 0.24), "Muzzle": Color(0.72, 0.66, 0.68), "Tunic": Color(0.62, 0.06, 0.16), "Trim": Color(1.0, 0.78, 0.28), "Papakha": Color(1.0, 0.76, 0.22)},
	"elf": {"Fur": Color(0.62, 0.5, 0.42), "FurDark": Color(0.42, 0.3, 0.24), "Muzzle": Color(0.93, 0.84, 0.78), "Tunic": Color(0.12, 0.48, 0.22), "Trim": Color(0.78, 0.08, 0.1)},
	"night": {"Fur": Color(0.17, 0.17, 0.2), "FurDark": Color(0.08, 0.08, 0.1), "Muzzle": Color(0.42, 0.42, 0.47), "Tunic": Color(0.18, 0.13, 0.32), "Trim": Color(0.76, 0.79, 0.86)},
	# v41: the soldiers have no costume pieces any more — they differ by fur and uniform colours only
	"brick": {"Fur": Color(0.48, 0.46, 0.47), "FurDark": Color(0.3, 0.29, 0.3), "Muzzle": Color(0.82, 0.76, 0.74), "Tunic": Color(0.6, 0.12, 0.1), "Trim": Color(0.95, 0.85, 0.55)},
	"teal": {"Fur": Color(0.66, 0.58, 0.5), "FurDark": Color(0.45, 0.38, 0.32), "Muzzle": Color(0.95, 0.88, 0.82), "Tunic": Color(0.08, 0.42, 0.45), "Trim": Color(0.95, 0.92, 0.85)},
	"plum": {"Fur": Color(0.3, 0.28, 0.3), "FurDark": Color(0.16, 0.15, 0.17), "Muzzle": Color(0.7, 0.64, 0.66), "Tunic": Color(0.42, 0.14, 0.4), "Trim": Color(1.0, 0.72, 0.25)},
	"olive": {"Fur": Color(0.55, 0.42, 0.3), "FurDark": Color(0.36, 0.26, 0.17), "Muzzle": Color(0.88, 0.78, 0.66), "Tunic": Color(0.36, 0.4, 0.16), "Trim": Color(0.62, 0.12, 0.1)},
	"sky": {"Fur": Color(0.78, 0.76, 0.74), "FurDark": Color(0.58, 0.56, 0.56), "Muzzle": Color(0.98, 0.94, 0.92), "Tunic": Color(0.25, 0.45, 0.78), "Trim": Color(1.0, 0.86, 0.3)},
	"rust": {"Fur": Color(0.62, 0.36, 0.18), "FurDark": Color(0.42, 0.22, 0.1), "Muzzle": Color(0.95, 0.82, 0.68), "Tunic": Color(0.18, 0.18, 0.22), "Trim": Color(0.86, 0.42, 0.1)},
}
const MOUSE_COLOURS := ["base", "frost", "pirate", "cheese", "elf", "night", "brick", "teal", "plum", "olive", "sky", "rust"]

## shop: ready-made outfits sold as one bundle (parts you already own are free, the rest 20 % off)
const SETS := [
	{"id": "frost", "n": {"ru": "Дед Мороз", "kk": "Аяз ата", "en": "Father Frost"},
		"of": {"skin": "frost", "hat": "santa", "neck": "scarf_red", "hands": "mittens_red", "back": "giftsack"}},
	{"id": "snowman", "n": {"ru": "Снеговик", "kk": "Аққала", "en": "Snowman"},
		"of": {"skin": "snow", "hat": "bucket", "neck": "scarf_red", "hands": "mittens_green", "back": "firtree"}},
	{"id": "elf", "n": {"ru": "Эльф Деда Мороза", "kk": "Аяз ата эльфі", "en": "Father Frost's elf"},
		"of": {"skin": "ranger", "hat": "elf", "neck": "scarf_green", "hands": "mittens_red", "back": "backpack"}},
	{"id": "reindeer", "n": {"ru": "Новогодний олень", "kk": "Жаңажылдық бұғы", "en": "New Year reindeer"},
		"of": {"skin": "gingerbread", "hat": "antlers", "neck": "scarf_gold", "hands": "mittens_green", "back": "cape_red"}},
	{"id": "bauble", "n": {"ru": "Ёлочная игрушка", "kk": "Шырша ойыншығы", "en": "Christmas bauble"},
		"of": {"skin": "ornament", "hat": "icecrown", "neck": "scarf_green", "back": "wings"}},
	{"id": "ranger", "n": {"ru": "Зимний егерь", "kk": "Қысқы аңшы", "en": "Winter Ranger"},
		"of": {"skin": "ranger", "hat": "ushanka", "neck": "scarf_blue", "hands": "mittens_green", "back": "backpack"}},
	{"id": "miner", "n": {"ru": "Шахтёр Караганды", "kk": "Қарағанды кеншісі", "en": "Karaganda Miner"},
		"of": {"skin": "miner", "hat": "miner_helmet", "face": "goggles", "neck": "scarf_red", "hands": "mittens_red"}},
	{"id": "carnival", "n": {"ru": "Карнавал", "kk": "Карнавал", "en": "Carnival"},
		"of": {"skin": "candy", "hat": "tophat", "face": "muffs_white", "neck": "scarf_gold", "back": "wings"}},
	{"id": "knight", "n": {"ru": "Рыцарь", "kk": "Рыцарь", "en": "Knight"},
		"of": {"skin": "tin", "hat": "knight", "neck": "scarf_kz", "hands": "mittens_green", "back": "shield"}},
	{"id": "royal", "n": {"ru": "Ледяной король", "kk": "Мұз патшасы", "en": "Ice King"},
		"of": {"skin": "snow", "hat": "icecrown", "neck": "scarf_kz", "hands": "mittens_kz", "back": "cape_blue"}},
	{"id": "prince", "n": {"ru": "Принц-Щелкунчик", "kk": "Шелкунчик ханзада", "en": "Nutcracker Prince"},
		"of": {"skin": "prince", "hat": "crown", "neck": "scarf_kz", "hands": "mittens_green", "back": "cape_blue"}},
]
## v34: snowball skins — how the player's own snowballs look and the trail they leave (ids live in `owned`, worn: outfit["ball"])
const BALLS := [
	{"id": "ball_snow", "price": 0, "c": Color(0.97, 0.98, 1.0), "e": Color(0.25, 0.3, 0.4), "ee": 1.0, "rough": 0.7,
		"n": {"ru": "Обычный снежок", "kk": "Қарапайым қар кесегі", "en": "Plain snowball"}},
	{"id": "ball_ice", "price": 120, "c": Color(0.6, 0.85, 1.0), "e": Color(0.25, 0.6, 1.0), "ee": 1.3, "rough": 0.12, "trail": Color(0.55, 0.85, 1.0),
		"n": {"ru": "Ледышка", "kk": "Мұз түйіршігі", "en": "Icicle ball"}},
	{"id": "ball_candy", "price": 150, "c": Color(1, 1, 1), "c2": Color(0.86, 0.1, 0.16), "pat": "stripes", "rough": 0.35, "trail": Color(1.0, 0.45, 0.6),
		"n": {"ru": "Леденец", "kk": "Кәмпит", "en": "Candy cane ball"}},
	{"id": "ball_gold", "price": 260, "c": Color(1.0, 0.78, 0.32), "e": Color(0.9, 0.6, 0.15), "ee": 0.6, "rough": 0.22, "metal": 0.85, "trail": Color(1.0, 0.82, 0.4),
		"n": {"ru": "Золотой снежок", "kk": "Алтын қар кесегі", "en": "Golden snowball"}},
	{"id": "ball_star", "price": 420, "c": Color(0.2, 0.12, 0.42), "c2": Color(1.0, 0.85, 0.45), "pat": "stars", "e": Color(0.35, 0.2, 0.8), "ee": 0.9, "rough": 0.3, "trail": Color(0.75, 0.55, 1.0),
		"n": {"ru": "Звёздная ночь", "kk": "Жұлдызды түн", "en": "Starry night"}},
]
const SET_OFF := 0.8
const DEAL_OFF := 0.7
## chests: a random thing you don't own yet, rarity drawn with these weights
const CHESTS := [
	{"id": "wood", "price": 150, "icon": "res://textures/chest_wood.png", "w": {"r_common": 60, "r_rare": 32, "r_epic": 7, "r_legend": 1}},
	{"id": "royal", "price": 400, "icon": "res://textures/chest_royal.png", "w": {"r_common": 0, "r_rare": 40, "r_epic": 42, "r_legend": 18}},
]

var L := {}            # lang -> key -> text
var SKINS := {}
var ITEMS := {}
var ALLY_OUTFITS := []
var story_done := false
var lang := "ru"
var settings := {"vol": 80, "music": 35, "sens": 100, "q": "high", "mute": false}
var coins := 150
var owned: Array = ["classic"]
var outfit := {"skin": "classic"}
var best := 0
var tut_done := false
var ach := {}            # id -> unix time it was unlocked
var ach_prog := {}       # id -> progress
var daily_day := -1      # the day the daily gift was last taken
var looks: Array = [null, null, null]   # v34: saved outfits ("My outfits" in the shop)

# texts for the new mechanics of the Godot version (override / extend the shared table)
const EXTRA := {
	"ru": {
		"m_story_d": "Глава 1 «Разрушенный город»: найди старого друга, вступи в снежную битву, победи Мышиного короля и подари городу праздник.", "ch1": "Глава 1", "ch1_name": "Разрушенный город", "objective": "Задание", "m_dist": "{d} м", "obj_reach": "Найди выжившего Щелкунчика — его дом дальше по улице", "obj_warm": "Согрей замёрзшего Щелкунчика: удерживай E рядом с ним", "warming": "Согреваешь…", "hold_e": "Удерживай E", "saved": "Спасён!", "survivor": "Выживший", "obj_tree": "Идите к ёлке в центре города", "obj_light": "Зажги ёлку: удерживай E у её подножия", "lighting": "Зажигаешь ёлку…", "tree_lit": "Ёлка зажглась!", "wave": "Волна {i} из {n}", "obj_wave": "Удержи площадь · мышей осталось: {n}", "wave_clear": "Волна отбита!", "obj_boss": "Победи Мышиного короля", "boss": "Мышиный король", "boss_come": "Мышиный король!", "bossHit": "Король ранен! +30", "boss_call": "Король зовёт подмогу!", "boss_rage": "Король в ярости!", "boss_jump": "Прыгай через ледяную волну!", "victory_boss": "Король повержен!", "warm_up": "Согреваешься…", "story_win": "С Новым годом!", "story_win_t": "Ёлка снова сияет, а Щелкунчики и мыши празднуют вместе. Продолжение следует…", "st_time": "Время", "st_freezes": "Заморожено", "again_story": "Пройти снова", "d_next": "Пробел или ЛКМ — далее", "d_choose": "Выбери ответ: 1, 2, 3 или мышью", "st_kind": "Доброта", "modes": "Выбор режима", "m_story": "Сюжет", "m_free": "Свободный бой", "m_free_d": "Команда на команду: замораживай мышей снежками, строй стенки, побеждай по очкам.", "m_rec": "Рекомендуем", "m_start": "Начать", "m_skip": "Пропустить", "m_soon": "Комикс доступен в браузерной версии", "s_deals": "Сегодня", "s_sets": "Образы", "s_chests": "Сундуки", "deals_t": "Скидки дня −30% · новые через {t}", "set_hint": "Весь образ одной покупкой: недостающие вещи со скидкой 20%", "set_parts": "Вещей в образе: {n} · уже есть: {k}", "confirm": "Подтвердите покупку", "cancel": "Отмена", "bought": "Куплено!", "chest_wood": "Деревянный сундук", "chest_royal": "Королевский сундук", "chest_wood_d": "Чаще обычные и редкие вещи, иногда эпические", "chest_royal_d": "Только редкие, эпические и легендарные вещи", "open": "Открыть", "chest_got": "Из сундука выпало", "chest_empty": "Всё уже собрано!", "take": "Забрать", "wear": "Надеть", "sec_move": "Движение", "sec_fight": "Бой", "sec_other": "Прочее", "sec_sound": "Звук", "sec_ctrl": "Управление", "sec_gfx": "Графика", "sec_lang": "Язык", "ach_total": "Собрано достижений", "chance": "Шансы", "set_all": "Образ собран", "deal_tag": "−30%", "set_tag": "−20%",
		"k_move": "Бег", "k_sprint": "Спринт — пока хватает дыхания", "k_crouch": "Присесть — укрыться за стенкой", "k_jump": "Прыжок", "k_throw": "Бросок. Держи — дальше и сильнее", "k_scoop": "Лепить снежки (у сугроба быстрее)", "k_wall": "Слепить стенку — 3 снежка", "k_pause": "Пауза · M — звук",
		"achievements": "Достижения", "ach_got": "Достижение получено", "ach_freeze5": "Ледяная пятёрка", "ach_freeze5_d": "Заморозь 5 мышек", "ach_victory": "Щелкунчик торжествует", "ach_victory_d": "Выиграй бой за армию Щелкунчика", "ach_locked": "Ещё не получено", "ach_done": "Получено", "wardrobe": "Гардероб щелкунчика", "rotate": "Повернуть", "rot_hint": "Тяни — повернуть · колесо — ближе", "r_common": "Обычное", "r_rare": "Редкое", "r_epic": "Эпическое", "r_legend": "Легендарное", "owned": "Куплено", "none": "Без вещи", "s_hat": "Голова", "s_neck": "Шея", "s_face": "Лицо", "s_back": "Спина", "s_hands": "Руки", "s_skin": "Мундир",
		"c1": "WASD — бег · Shift — спринт · Ctrl или C — присесть · Пробел — прыжок",
		"c2": "ЛКМ — бросок. Держи кнопку — снежок полетит дальше",
		"c3": "E (держать) — лепить снежки. У сугроба — гораздо быстрее",
		"c4": "Q — слепить стенку из снега (3 снежка). Пока лепишь — стой на месте",
		"c5": "Esc — пауза · M — звук",
		"stamina": "Дыхание", "building": "Лепим стенку", "crouchHint": "Присядь за стенкой — снежки пролетят над головой",
		"continue": "Продолжить", "quit": "Выйти", "loading": "Загрузка", "version": "версия Godot",
		"hint_crouch": "Ctrl / C — присесть за стенкой", "hint_sprint": "Shift — спринт, пока хватает дыхания",
	},
	"kk": {
		"m_story_d": "1-тарау «Қираған қала»: ескі досыңды тап, қарлы шайқасқа қатыс, Тышқан патшасын жең және қалаға мереке сыйла.", "ch1": "1-тарау", "ch1_name": "Қираған қала", "objective": "Тапсырма", "m_dist": "{d} м", "obj_reach": "Аман қалған Щелкунчикті тап — үйі көшенің әрі жағында", "obj_warm": "Тоңған Щелкунчикті жылыт: қасында E басып тұр", "warming": "Жылытып жатырсың…", "hold_e": "E басып тұр", "saved": "Құтқарылды!", "survivor": "Аман қалған", "obj_tree": "Қала орталығындағы шыршаға барыңдар", "obj_light": "Шыршаны жақ: түбінде E басып тұр", "lighting": "Шыршаны жағып жатырсың…", "tree_lit": "Шырша жанды!", "wave": "{n} толқынның {i}-і", "obj_wave": "Алаңды ұста · қалған тышқандар: {n}", "wave_clear": "Толқын тойтарылды!", "obj_boss": "Тышқан патшасын жең", "boss": "Тышқан патшасы", "boss_come": "Тышқан патшасы!", "bossHit": "Патша жараланды! +30", "boss_call": "Патша көмек шақырды!", "boss_rage": "Патша ашуланды!", "boss_jump": "Мұз толқынының үстінен секір!", "victory_boss": "Патша жеңілді!", "warm_up": "Жылынып жатырсың…", "story_win": "Жаңа жылың құтты болсын!", "story_win_t": "Шырша қайта жарқырап тұр, ал Щелкунчиктер мен тышқандар бірге тойлап жатыр. Жалғасы бар…", "st_time": "Уақыт", "st_freezes": "Мұздатылды", "again_story": "Қайта өту", "d_next": "Бос орын не ТБТ — әрі қарай", "d_choose": "Жауапты таңда: 1, 2, 3 не тышқанмен", "st_kind": "Мейірім", "modes": "Режимді таңдау", "m_story": "Сюжет", "m_free": "Еркін шайқас", "m_free_d": "Командаға қарсы команда: тышқандарды қарлы кесекпен мұздат, қабырға тұрғыз, ұпаймен жең.", "m_rec": "Ұсынамыз", "m_start": "Бастау", "m_skip": "Өткізу", "m_soon": "Комикс браузер нұсқасында қолжетімді", "s_deals": "Бүгін", "s_sets": "Бейнелер", "s_chests": "Сандықтар", "deals_t": "Күн жеңілдіктері −30% · жаңалары {t} кейін", "set_hint": "Бүкіл бейне бір сатып алумен: жетпейтін заттар 20% жеңілдікпен", "set_parts": "Бейнедегі заттар: {n} · бар: {k}", "confirm": "Сатып алуды растаңыз", "cancel": "Болдырмау", "bought": "Сатып алынды!", "chest_wood": "Ағаш сандық", "chest_royal": "Патша сандығы", "chest_wood_d": "Көбіне қарапайым және сирек заттар, кейде эпикалық", "chest_royal_d": "Тек сирек, эпикалық және аңыздық заттар", "open": "Ашу", "chest_got": "Сандықтан шықты", "chest_empty": "Бәрі жиналған!", "take": "Алу", "wear": "Кию", "sec_move": "Қозғалыс", "sec_fight": "Шайқас", "sec_other": "Басқа", "sec_sound": "Дыбыс", "sec_ctrl": "Басқару", "sec_gfx": "Графика", "sec_lang": "Тіл", "ach_total": "Жиналған жетістіктер", "chance": "Мүмкіндік", "set_all": "Бейне жиналды", "deal_tag": "−30%", "set_tag": "−20%",
		"k_move": "Жүгіру", "k_sprint": "Спринт — тыныс жеткенше", "k_crouch": "Отыру — қабырға артына тығылу", "k_jump": "Секіру", "k_throw": "Лақтыру. Ұстасаң — алысқа", "k_scoop": "Қар кесегін жасау (үйінді жанында жылдам)", "k_wall": "Қабырға соғу — 3 кесек", "k_pause": "Үзіліс · M — дыбыс",
		"achievements": "Жетістіктер", "ach_got": "Жетістік алынды", "ach_freeze5": "Мұзды бестік", "ach_freeze5_d": "5 тышқанды мұздат", "ach_victory": "Шелкунчик салтанаты", "ach_victory_d": "Шелкунчик әскерімен шайқаста жең", "ach_locked": "Әлі алынбаған", "ach_done": "Алынды", "wardrobe": "Шелкунчик киім шкафы", "rotate": "Бұру", "rot_hint": "Тартып бұр · дөңгелек — жақындату", "r_common": "Қарапайым", "r_rare": "Сирек", "r_epic": "Эпикалық", "r_legend": "Аңыздық", "owned": "Сатып алынған", "none": "Затсыз", "s_hat": "Бас", "s_neck": "Мойын", "s_face": "Бет", "s_back": "Арқа", "s_hands": "Қол", "s_skin": "Мундир",
		"c1": "WASD — жүгіру · Shift — спринт · Ctrl немесе C — отыру · Бос орын — секіру",
		"c2": "Тінтуірдің сол жағы — лақтыру. Ұстап тұрсаң — алысқа ұшады",
		"c3": "E (ұстап тұру) — қар кесегін жасау. Үйінді жанында — әлдеқайда жылдам",
		"c4": "Q — қардан қабырға соғу (3 кесек). Соғып жатқанда — орныңнан қозғалма",
		"c5": "Esc — үзіліс · M — дыбыс",
		"stamina": "Тыныс", "building": "Қабырға соғып жатырмыз", "crouchHint": "Қабырға артына отыр — қар кесектері үстіңнен ұшып өтеді",
		"continue": "Жалғастыру", "quit": "Шығу", "loading": "Жүктелуде", "version": "Godot нұсқасы",
		"hint_crouch": "Ctrl / C — қабырға артына отыру", "hint_sprint": "Shift — тыныс жеткенше спринт",
	},
	"en": {
		"m_story_d": "Chapter 1 “The Ruined Town”: find an old friend, join the snow battle, defeat the Mouse King and give the town its celebration.", "ch1": "Chapter 1", "ch1_name": "The Ruined Town", "objective": "Objective", "m_dist": "{d} m", "obj_reach": "Find the surviving Nutcracker — his house is further up the street", "obj_warm": "Warm up the frozen Nutcracker: hold E next to him", "warming": "Warming up…", "hold_e": "Hold E", "saved": "Rescued!", "survivor": "Survivor", "obj_tree": "Head to the Christmas tree in the town centre", "obj_light": "Light the tree: hold E at its foot", "lighting": "Lighting the tree…", "tree_lit": "The tree is lit!", "wave": "Wave {i} of {n}", "obj_wave": "Hold the square · mice left: {n}", "wave_clear": "Wave repelled!", "obj_boss": "Defeat the Mouse King", "boss": "Mouse King", "boss_come": "The Mouse King!", "bossHit": "The King is hit! +30", "boss_call": "The King calls for help!", "boss_rage": "The King is furious!", "boss_jump": "Jump over the ice wave!", "victory_boss": "The King is defeated!", "warm_up": "Warming up…", "story_win": "Happy New Year!", "story_win_t": "The tree is shining again, and Nutcrackers and mice celebrate together. To be continued…", "st_time": "Time", "st_freezes": "Frozen", "again_story": "Play again", "d_next": "Space or LMB — next", "d_choose": "Choose an answer: 1, 2, 3 or click", "st_kind": "Kindness", "modes": "Choose a mode", "m_story": "Story", "m_free": "Free battle", "m_free_d": "Team vs team: freeze mice with snowballs, build walls, win on points.", "m_rec": "Recommended", "m_start": "Start", "m_skip": "Skip", "m_soon": "The comic is available in the browser version", "s_deals": "Today", "s_sets": "Outfits", "s_chests": "Chests", "deals_t": "Daily deals −30% · new ones in {t}", "set_hint": "The whole outfit in one purchase: missing pieces 20% off", "set_parts": "Pieces in the outfit: {n} · owned: {k}", "confirm": "Confirm purchase", "cancel": "Cancel", "bought": "Bought!", "chest_wood": "Wooden chest", "chest_royal": "Royal chest", "chest_wood_d": "Mostly common and rare things, sometimes epic", "chest_royal_d": "Only rare, epic and legendary things", "open": "Open", "chest_got": "Found in the chest", "chest_empty": "You have everything!", "take": "Collect", "wear": "Wear", "sec_move": "Movement", "sec_fight": "Fight", "sec_other": "Other", "sec_sound": "Sound", "sec_ctrl": "Controls", "sec_gfx": "Graphics", "sec_lang": "Language", "ach_total": "Achievements collected", "chance": "Odds", "set_all": "Outfit complete", "deal_tag": "−30%", "set_tag": "−20%",
		"k_move": "Run", "k_sprint": "Sprint — while your breath lasts", "k_crouch": "Crouch — take cover behind a wall", "k_jump": "Jump", "k_throw": "Throw. Hold for a longer, harder throw", "k_scoop": "Make snowballs (faster at a pile)", "k_wall": "Build a snow wall — 3 snowballs", "k_pause": "Pause · M — sound",
		"achievements": "Achievements", "ach_got": "Achievement unlocked", "ach_freeze5": "Icy Five", "ach_freeze5_d": "Freeze 5 mice", "ach_victory": "The Nutcracker Triumphs", "ach_victory_d": "Win a battle for the Nutcracker's army", "ach_locked": "Not unlocked yet", "ach_done": "Unlocked", "wardrobe": "Nutcracker's wardrobe", "rotate": "Rotate", "rot_hint": "Drag to rotate · wheel to zoom", "r_common": "Common", "r_rare": "Rare", "r_epic": "Epic", "r_legend": "Legendary", "owned": "Owned", "none": "None", "s_hat": "Head", "s_neck": "Neck", "s_face": "Face", "s_back": "Back", "s_hands": "Hands", "s_skin": "Uniform",
		"c1": "WASD — run · Shift — sprint · Ctrl or C — crouch · Space — jump",
		"c2": "LMB — throw. Hold the button to throw further",
		"c3": "E (hold) — make snowballs. Much faster at a snow pile",
		"c4": "Q — build a snow wall (3 snowballs). Stay still while you build",
		"c5": "Esc — pause · M — sound",
		"stamina": "Breath", "building": "Building a wall", "crouchHint": "Crouch behind a wall — snowballs fly over your head",
		"continue": "Continue", "quit": "Quit", "loading": "Loading", "version": "Godot version",
		"hint_crouch": "Ctrl / C — crouch behind a wall", "hint_sprint": "Shift — sprint while you have breath",
	},
}


const EXTRA2 := {
	"ru": {"ach_freeze50": "Ледниковый период", "ach_freeze50_d": "Заморозь 50 мышек · награда: Ледяной мундир", "ach_story": "Новогоднее чудо",
		"ach_story_d": "Пройди сюжет до конца · награда: Цилиндр часовщика", "reward_for": "Награда за достижение «{a}»", "reward_tag": "Награда",
		"daily": "Подарок дня", "daily_take": "Забрать подарок", "daily_next": "Следующий подарок через {t}", "daily_d": "Каждый день — бесплатный подарок: монеты или вещь.",
		"gifts": "Подарки за победу", "gifts_d": "Нажми на подарок, чтобы открыть", "gift_open": "Открыть", "gift_coins": "{n} монет", "gift_new": "Новая вещь!",
		"take_all": "Забрать", "try_on": "Примерка: вещь видна на щелкунчике, можно повернуть", "s_rewards": "Награды"},
	"kk": {"ach_freeze50": "Мұз дәуірі", "ach_freeze50_d": "50 тышқанды мұздат · сыйлық: Мұзды мундир", "ach_story": "Жаңажылдық ғажайып",
		"ach_story_d": "Сюжетті соңына дейін өт · сыйлық: Сағатшы цилиндрі", "reward_for": "«{a}» жетістігі үшін сыйлық", "reward_tag": "Сыйлық",
		"daily": "Күн сыйлығы", "daily_take": "Сыйлықты алу", "daily_next": "Келесі сыйлық {t} кейін", "daily_d": "Күн сайын тегін сыйлық: тиын немесе зат.",
		"gifts": "Жеңіс сыйлықтары", "gifts_d": "Ашу үшін сыйлықты бас", "gift_open": "Ашу", "gift_coins": "{n} тиын", "gift_new": "Жаңа зат!",
		"take_all": "Алу", "try_on": "Киіп көру: зат Шелкунчикте көрінеді, бұруға болады", "s_rewards": "Сыйлықтар"},
	"en": {"ach_freeze50": "Ice Age", "ach_freeze50_d": "Freeze 50 mice · reward: Ice uniform", "ach_story": "New Year Miracle",
		"ach_story_d": "Finish the story · reward: Clockmaker's top hat", "reward_for": "Reward for the achievement \"{a}\"", "reward_tag": "Reward",
		"daily": "Gift of the day", "daily_take": "Take the gift", "daily_next": "Next gift in {t}", "daily_d": "A free gift every day: coins or a new thing.",
		"gifts": "Victory gifts", "gifts_d": "Click a gift to open it", "gift_open": "Open", "gift_coins": "{n} coins", "gift_new": "New thing!",
		"take_all": "Take", "try_on": "Fitting room: see it on the Nutcracker, drag to turn", "s_rewards": "Rewards"},
}


const EXTRA34 := {
	"ru": {"s_balls": "Снежки", "s_looks": "Мои образы", "ball_hint": "Вид твоих снежков и след, который они оставляют в полёте",
		"looks_hint": "Сохрани до трёх образов и переодевайся в один клик", "look_n": "Образ {n}", "look_empty": "Свободное место",
		"look_save": "Сохранить сюда", "look_saved": "Образ сохранён!", "look_over": "Перезаписать", "look_d": "Вещей: {n} · нажми «Надеть», чтобы переодеться",
		"look_empty_d": "Надень вещи и сохрани весь образ в это место",
		"f_all": "Все", "f_new": "Не куплено", "f_mine": "Моё", "sort_price": "Дешевле", "sort_rar": "Редкие",
		"daily_card": "Бесплатно", "daily_wait": "Новый через {t}", "ball_d": "Твои снежки в бою и в сюжете"},
	"kk": {"s_balls": "Қар кесектері", "s_looks": "Менің бейнелерім", "ball_hint": "Қар кесектерінің түрі және ұшқандағы ізі",
		"looks_hint": "Үш бейнеге дейін сақтап, бір басумен ауыстыр", "look_n": "{n}-бейне", "look_empty": "Бос орын",
		"look_save": "Осында сақтау", "look_saved": "Бейне сақталды!", "look_over": "Қайта жазу", "look_d": "Заттар: {n} · ауысу үшін «Кию» бас",
		"look_empty_d": "Заттарды киіп, бүкіл бейнені осы орынға сақта",
		"f_all": "Барлығы", "f_new": "Алынбаған", "f_mine": "Менікі", "sort_price": "Арзанырақ", "sort_rar": "Сирек",
		"daily_card": "Тегін", "daily_wait": "Жаңасы {t} кейін", "ball_d": "Шайқаста және сюжетте сенің қар кесектерің"},
	"en": {"s_balls": "Snowballs", "s_looks": "My outfits", "ball_hint": "How your snowballs look and the trail they leave in flight",
		"looks_hint": "Save up to three outfits and switch with one click", "look_n": "Outfit {n}", "look_empty": "Empty slot",
		"look_save": "Save here", "look_saved": "Outfit saved!", "look_over": "Overwrite", "look_d": "Pieces: {n} · press Wear to switch",
		"look_empty_d": "Put things on and save the whole outfit in this slot",
		"f_all": "All", "f_new": "Not owned", "f_mine": "Mine", "sort_price": "Cheapest", "sort_rar": "Rarest",
		"daily_card": "Free", "daily_wait": "New one in {t}", "ball_d": "Your snowballs in battles and in the story"},
}


func _ready() -> void:
	var f := FileAccess.open("res://data/game_data.json", FileAccess.READ)
	var d: Dictionary = JSON.parse_string(f.get_as_text())
	L = d["L"]; SKINS = d["SKINS"]; ITEMS = d["ITEMS"]; ALLY_OUTFITS = d["ALLY"]
	for ex in [EXTRA, EXTRA2, EXTRA34]:
		for lg in ex:
			for k in ex[lg]:
				L[lg][k] = ex[lg][k]
	load_game()


func t(k: String, vars := {}) -> String:
	var s: String = L.get(lang, {}).get(k, L["ru"].get(k, k))
	for v in vars:
		s = s.replace("{" + str(v) + "}", str(vars[v]))
	return _strip(s)


func _strip(s: String) -> String:
	## the UI font has no emoji: drop pictographs left over from the web version's texts
	var o := ""
	for i in s.length():
		var c := s.unicode_at(i)
		if c >= 0x1F000 or (c >= 0x2300 and c <= 0x2BFF) or c == 0xFE0F or c == 0x200D or (c >= 0xD800 and c <= 0xDFFF): continue
		o += String.chr(c)
	return o.strip_edges()


func nm(o: Dictionary) -> String:
	return _strip(o["n"].get(lang, o["n"]["ru"]))


func set_lang(l: String) -> void:
	lang = l; save_game(); lang_changed.emit()


func add_coins(n: int) -> void:
	coins += n; save_game(); coins_changed.emit()


func col(v) -> Color:
	return Color.hex((int(v) << 8) | 0xff)


func load_game() -> void:
	var c := ConfigFile.new()
	if c.load(SAVE_PATH) != OK:
		return
	lang = c.get_value("game", "lang", lang)
	coins = c.get_value("game", "coins", coins)
	owned = c.get_value("game", "owned", owned)
	outfit = c.get_value("game", "outfit", outfit)
	best = c.get_value("game", "best", best)
	tut_done = c.get_value("game", "tut", tut_done)
	ach = c.get_value("game", "ach", ach); ach_prog = c.get_value("game", "ach_prog", ach_prog)
	story_done = c.get_value("game", "story_done", false)
	daily_day = c.get_value("game", "daily_day", -1)
	looks = c.get_value("game", "looks", looks)
	while looks.size() < 3: looks.append(null)
	var s: Dictionary = c.get_value("game", "settings", {})
	for k in s:
		settings[k] = s[k]
	if not owned.has("classic"):
		owned.append("classic")
	if outfit.get("hat") == "miner":     # v13: the miner helmet got its own id (it clashed with the miner uniform)
		outfit["hat"] = "miner_helmet"
		if not owned.has("miner_helmet"): owned.append("miner_helmet")


func save_game() -> void:
	var c := ConfigFile.new()
	c.set_value("game", "lang", lang); c.set_value("game", "coins", coins); c.set_value("game", "owned", owned)
	c.set_value("game", "outfit", outfit); c.set_value("game", "best", best); c.set_value("game", "tut", tut_done)
	c.set_value("game", "settings", settings)
	c.set_value("game", "ach", ach); c.set_value("game", "ach_prog", ach_prog); c.set_value("game", "story_done", story_done); c.set_value("game", "daily_day", daily_day); c.set_value("game", "looks", looks)
	c.save(SAVE_PATH)


# ---------------------------------------------------------------- shop catalogue helpers (skins and items share one id space)
func ally_name(of: Dictionary) -> String:
	var n = of.get("name", {})
	return String(n.get(lang, n.get("ru", ""))) if n is Dictionary else ""


func is_skin(id) -> bool:
	return id != null and SKINS.has(id)


func entry(id) -> Dictionary:
	return SKINS[id] if SKINS.has(id) else ITEMS[id]


func slot_of(id) -> String:
	return "skin" if SKINS.has(id) else String(ITEMS[id]["slot"])


func base_price(id) -> int:
	return 0 if id == null else int(entry(id).get("price", 0))


func ball_def(id) -> Dictionary:
	for b in BALLS:
		if b["id"] == id: return b
	return {}


func ball_owned(id) -> bool:
	return id == null or id == "ball_snow" or owned.has(id)


func rarity_key(id) -> String:
	return rarity_of_price(base_price(id))


func rarity_of_price(p: int) -> String:
	if p <= 90: return "r_common"
	if p <= 180: return "r_rare"
	if p <= 320: return "r_epic"
	return "r_legend"


func is_owned(id) -> bool:
	return id == null or owned.has(id) or (is_skin(id) and base_price(id) == 0)


func is_reward(id) -> bool:
	return id != null and entry(id).has("reward")


func reward_text(id) -> String:
	## "a reward for <achievement>" for things you cannot buy
	var r: String = entry(id).get("reward", "")
	for a in ACH:
		if a.get("reward", "") == id: return t("reward_for", {"a": t("ach_" + a["id"])})
	return t("reward_for", {"a": t("ach_" + r)}) if r != "" else ""


func catalogue() -> Array:
	## everything that can be bought (rewards are not for sale)
	var ids: Array = []
	for id in SKINS: if base_price(id) > 0 and not is_reward(id): ids.append(id)
	for id in ITEMS: if base_price(id) > 0 and not is_reward(id): ids.append(id)
	return ids


func today() -> int:
	var d := Time.get_date_dict_from_system()
	return d["year"] * 400 + d["month"] * 32 + d["day"]


func daily_ready() -> bool:
	return daily_day != today()


func gift_roll(rare_boost := false):
	## what a gift box holds: coins, or (sometimes) a thing you don't own yet. Returns {"coins": n} or {"id": id}
	var chance := 0.35 if rare_boost else 0.28
	if randf() < chance:
		var id = chest_roll({"w": {"r_common": 55, "r_rare": 33, "r_epic": 10, "r_legend": 2}})
		if id != null: return {"id": id}
	return {"coins": (randi_range(4, 9) * 5) * (2 if rare_boost else 1)}


func take_gift(g: Dictionary) -> void:
	if g.has("id"):
		if not owned.has(g["id"]): owned.append(g["id"])
		save_game()
	else: add_coins(int(g["coins"]))


func ally_outfit(of: Dictionary, i: int) -> Dictionary:
	## story allies borrow one thing the player owns (a hat, a scarf or something for the back), each a different one
	var o := of.duplicate()
	var mine: Array = []
	for id in owned:
		if ITEMS.has(id) and String(ITEMS[id]["slot"]) in ["hat", "neck", "back"] and not o.has(ITEMS[id]["slot"]): mine.append(id)
	if mine.is_empty(): return o
	mine.sort()
	var id = mine[i % mine.size()]
	o[ITEMS[id]["slot"]] = id
	return o


var _deal_day := -1
var _deals: Array = []
func deals() -> Array:
	## three things at 30 % off, the same for everybody on a given day
	var d := Time.get_date_dict_from_system()
	var day: int = d["year"] * 400 + d["month"] * 32 + d["day"]
	if day != _deal_day:
		_deal_day = day
		var rng := RandomNumberGenerator.new(); rng.seed = day * 7919
		var ids := catalogue(); _deals = []
		while _deals.size() < 3 and not ids.is_empty():
			_deals.append(ids.pop_at(rng.randi() % ids.size()))
	return _deals


func price(id) -> int:
	var p := base_price(id)
	return int(round(p * DEAL_OFF / 5.0) * 5) if deals().has(id) else p


func secs_to_midnight() -> int:
	var t := Time.get_time_dict_from_system()
	return 86400 - (t["hour"] * 3600 + t["minute"] * 60 + t["second"])


func set_def(id: String) -> Dictionary:
	for st in SETS:
		if st["id"] == id: return st
	return {}


func set_price(st: Dictionary) -> int:
	var sum := 0
	for k in st["of"]:
		if not is_owned(st["of"][k]): sum += base_price(st["of"][k])
	return int(round(sum * SET_OFF / 5.0) * 5)


func set_owned(st: Dictionary) -> bool:
	for k in st["of"]:
		if not is_owned(st["of"][k]): return false
	return true


func chest_def(id: String) -> Dictionary:
	for c in CHESTS:
		if c["id"] == id: return c
	return {}


func chest_roll(c: Dictionary):
	## a random unowned thing: first the rarity by weight (only rarities that still have something), then the thing
	var pools := {}
	for id in catalogue():
		if is_owned(id): continue
		var r := rarity_key(id)
		if int(c["w"].get(r, 0)) <= 0: continue
		if not pools.has(r): pools[r] = []
		pools[r].append(id)
	if pools.is_empty(): return null
	var total := 0
	for r in pools: total += int(c["w"][r])
	var x := randi() % total
	for r in pools:
		x -= int(c["w"][r])
		if x < 0: return pools[r][randi() % pools[r].size()]
	return pools.values()[0][0]


func ach_def(id: String) -> Dictionary:
	for a in ACH:
		if a["id"] == id: return a
	return {}


func ach_add(id: String, n := 1) -> void:
	if ach.has(id): return
	var d := ach_def(id)
	if d.is_empty(): return
	ach_prog[id] = mini(int(ach_prog.get(id, 0)) + n, d["goal"])
	if ach_prog[id] >= d["goal"]:
		ach[id] = int(Time.get_unix_time_from_system())
		if d.has("reward") and not owned.has(d["reward"]): owned.append(d["reward"])
		ach_unlocked.emit(id)
	save_game()
