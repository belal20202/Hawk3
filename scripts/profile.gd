class_name Profile
extends RefCounted
## ملف اللاعب: الاسم والمستوى (1 إلى 25) والخبرة والأوسمة. يُحفظ على جهاز اللاعب فقط (user://profile.cfg) ولا يُرسل لأي جهة.
## كل خمسة مستويات تُفتح خريطة جديدة (انظر Data.MAPS). المستوى 25 هو «الأسطوري».
## الخبرة لا تزيد قوة اللاعب داخل المباراة: هي تقدّم وشكل وخرائط فقط.

const PATH := "user://profile.cfg"
const MAX_LEVEL := 25
const NAME_MAX := 14
const DEFAULT_NAME := "مقاتل"

const LEVEL_NAMES := [
	"مجنّد", "جندي", "جندي أول", "عريف", "رقيب",
	"رقيب أول", "مساعد", "ملازم", "ملازم أول", "نقيب",
	"رائد", "مقدّم", "عقيد", "عميد", "لواء",
	"فريق", "فريق أول", "مشير", "قائد كتيبة", "قائد لواء",
	"قائد فيلق", "قائد الجبهة", "سيّد الحرب", "حامي الرافدين", "الأسطوري",
]

# تدرج ألوان الملف الشخصي عبر المستويات: [المستوى، اللون]
const COLOR_STOPS := [
	[1, Color(0.7, 0.73, 0.8)], [4, Color(0.55, 0.82, 0.55)], [7, Color(0.35, 0.82, 0.82)],
	[10, Color(0.4, 0.66, 1.0)], [13, Color(0.62, 0.52, 1.0)], [16, Color(0.88, 0.46, 0.96)],
	[19, Color(1.0, 0.6, 0.3)], [22, Color(1.0, 0.82, 0.3)], [25, Color(1.0, 0.94, 0.62)],
]

# الأوسمة العشرة: [المعرّف، الاسم، الشرط]
const BADGES := [
	["first", "أول المعارك", "أكمل مباراتك الأولى"],
	["victor", "النصر الأول", "فز في مباراة"],
	["hard", "قاهر الصعاب", "فز على مستوى الصعب"],
	["blitz", "الخاطف", "فز في أقل من 20 دقيقة"],
	["iron", "الحصن المنيع", "فز دون خسارة أي مبنى"],
	["air", "سيّد الجو", "درّب 5 طائرات في مباراة واحدة"],
	["guard", "حارس المدينة", "اصدّ 5 هجمات معادية"],
	["destroyer", "المدمّر", "دمّر 100 وحدة معادية"],
	["veteran", "المخضرم", "العب 10 مباريات"],
	["marathon", "الصامد", "اصمد 30 دقيقة في مباراة واحدة"],
]

static var player_name := DEFAULT_NAME
static var xp := 0
static var games := 0
static var wins := 0
static var kills := 0
static var repelled := 0
static var best_time := 0.0
static var badges := {}
static var last_map := "desert"
static var last_rule := "classic"
static var loaded := false
const SALT := "rafidain-hawks-profile-v1"


# توقيع للملف الشخصي: أي تعديل يدوي على الخبرة أو الأوسمة يُبطل الملف فيبدأ نظيفاً
static func _sig() -> String:
	var ids: Array = badges.keys()
	ids.sort()
	var raw := "%s|%d|%d|%d|%d|%d|%d|%s|%s|%s" % [player_name, xp, games, wins, kills, repelled, int(best_time), last_map + last_rule, ",".join(PackedStringArray(ids)), SALT]
	return raw.sha256_text()


static func load_profile() -> void:
	if loaded:
		return
	loaded = true
	var cf := ConfigFile.new()
	if cf.load(PATH) != OK:
		return
	var saved_sig: String = str(cf.get_value("p", "sig", ""))
	player_name = clean_name(str(cf.get_value("p", "name", DEFAULT_NAME)))
	xp = maxi(0, int(cf.get_value("p", "xp", 0)))
	games = maxi(0, int(cf.get_value("p", "games", 0)))
	wins = maxi(0, int(cf.get_value("p", "wins", 0)))
	kills = maxi(0, int(cf.get_value("p", "kills", 0)))
	repelled = maxi(0, int(cf.get_value("p", "repelled", 0)))
	best_time = float(cf.get_value("p", "best_time", 0.0))
	last_map = str(cf.get_value("p", "last_map", "desert"))
	last_rule = str(cf.get_value("p", "last_rule", "classic"))
	if not Data.RULES.has(last_rule):
		last_rule = "classic"
	var bd: Variant = cf.get_value("p", "badges", {})
	badges = {}
	if bd is Dictionary:
		for k in (bd as Dictionary).keys():
			badges[str(k)] = true
	if saved_sig != _sig():
		# ملف معدَّل أو تالف: نتجاهله ونبدأ نظيفاً
		player_name = DEFAULT_NAME
		xp = 0
		games = 0
		wins = 0
		kills = 0
		repelled = 0
		best_time = 0.0
		badges = {}
		last_map = "desert"
		return
	if not Data.MAPS.has(last_map) or not map_unlocked(last_map):
		last_map = "desert"


static func save_profile() -> void:
	var cf := ConfigFile.new()
	cf.set_value("p", "name", player_name)
	cf.set_value("p", "xp", xp)
	cf.set_value("p", "games", games)
	cf.set_value("p", "wins", wins)
	cf.set_value("p", "kills", kills)
	cf.set_value("p", "repelled", repelled)
	cf.set_value("p", "best_time", best_time)
	cf.set_value("p", "last_map", last_map)
	cf.set_value("p", "last_rule", last_rule)
	cf.set_value("p", "badges", badges)
	cf.set_value("p", "sig", _sig())
	cf.save(PATH)


static func clean_name(s: String) -> String:
	# نحذف الأحرف التحكمية وأحرف قلب الاتجاه المخفية
	var f := ""
	for ch in s:
		var code: int = ch.unicode_at(0)
		if code < 32 or code == 127 or (code >= 0x200B and code <= 0x200F) or (code >= 0x202A and code <= 0x202E) or (code >= 0x2066 and code <= 0x2069):
			continue
		f += ch
	var t: String = f.strip_edges()
	if t.length() > NAME_MAX:
		t = t.substr(0, NAME_MAX)
	if t == "":
		return DEFAULT_NAME
	return t


static func rename_to(s: String) -> void:
	player_name = clean_name(s)
	save_profile()


# الوصول إلى المستوى 25 رحلة طويلة جداً (عشرات الساعات): خبرة كبيرة، وانتصارات كثيرة مطلوبة أيضاً.
# الخبرة اللازمة للوصول إلى المستوى l: 400 للمستوى الثاني ثم تزداد 120 لكل مستوى (نحو 42 ألف للمستوى 25)
static func xp_for_level(l: int) -> int:
	if l <= 1:
		return 0
	return 400 * (l - 1) + 60 * (l - 1) * (l - 2)


# الانتصارات اللازمة للمستوى l (لا يكفي الخبرة وحدها): 6 انتصارات لكل مستوى بعد الرابع، أي 126 انتصاراً للمستوى 25
static func wins_for_level(l: int) -> int:
	return maxi(0, (l - 4) * 6)


static func level() -> int:
	var l := 1
	for i in range(2, MAX_LEVEL + 1):
		if xp >= xp_for_level(i) and wins >= wins_for_level(i):
			l = i
		else:
			break
	return l


# كم انتصاراً ما زال ينقصك للمستوى التالي (0 إن كفتك انتصاراتك وبقيت الخبرة فقط)
static func wins_missing() -> int:
	var l: int = level()
	if l >= MAX_LEVEL:
		return 0
	return maxi(0, wins_for_level(l + 1) - wins)


# التقدم داخل المستوى الحالي: [الخبرة الحالية، الخبرة اللازمة للمستوى التالي]
static func progress() -> Array:
	var l: int = level()
	if l >= MAX_LEVEL:
		return [1, 1]
	var base: int = xp_for_level(l)
	var need: int = xp_for_level(l + 1) - base
	return [mini(xp - base, need), need]


static func level_name(l: int) -> String:
	return str(LEVEL_NAMES[clampi(l, 1, MAX_LEVEL) - 1])


static func level_color(l: int) -> Color:
	l = clampi(l, 1, MAX_LEVEL)
	for i in range(COLOR_STOPS.size() - 1):
		var a: Array = COLOR_STOPS[i]
		var b: Array = COLOR_STOPS[i + 1]
		if l >= int(a[0]) and l <= int(b[0]):
			var f: float = float(l - int(a[0])) / float(maxi(1, int(b[0]) - int(a[0])))
			return (a[1] as Color).lerp(b[1] as Color, f)
	return COLOR_STOPS[COLOR_STOPS.size() - 1][1]


static func map_unlocked(key: String) -> bool:
	if not Data.MAPS.has(key):
		return false
	return level() >= int(Data.MAPS[key]["level"])


static func has_badge(id: String) -> bool:
	return badges.has(id)


static func badge_count() -> int:
	return badges.size()


# نهاية مباراة: يحسب الخبرة والمستوى والأوسمة والخرائط الجديدة ويحفظها.
# st: kills, lost_b, repelled, air_made. يرجع ملخصاً للعرض على شاشة النهاية.
static func finish_match(win: bool, secs: float, diff: String, st: Dictionary) -> Dictionary:
	load_profile()
	var old_level: int = level()
	var mult := 1.0
	if diff == "easy":
		mult = 0.7
	elif diff == "hard":
		mult = 1.4
	# الفوز هو الأساس: خسارة المباراة تعطي خبرة قليلة جداً
	var gain: int = int((120.0 if win else 25.0) * mult)
	gain += mini(int(st.get("kills", 0)), 80 if win else 30)
	gain += mini(int(secs / 60.0) * 2, 60 if win else 20)
	games += 1
	if win:
		wins += 1
		if best_time <= 0.0 or secs < best_time:
			best_time = secs
	kills += int(st.get("kills", 0))
	repelled += int(st.get("repelled", 0))
	var earned: Array = []
	var checks := {
		"first": games >= 1,
		"victor": wins >= 1,
		"hard": win and diff == "hard",
		"blitz": win and secs <= 1200.0,
		"iron": win and int(st.get("lost_b", 0)) == 0,
		"air": int(st.get("air_made", 0)) >= 5,
		"guard": repelled >= 5,
		"destroyer": kills >= 100,
		"veteran": games >= 10,
		"marathon": secs >= 1800.0,
	}
	for b in BADGES:
		var id: String = str(b[0])
		if bool(checks.get(id, false)) and not badges.has(id):
			badges[id] = true
			earned.append(str(b[1]))
	xp = mini(xp + gain, xp_for_level(MAX_LEVEL))
	var new_level: int = level()
	var new_maps: Array = []
	for k in Data.MAP_ORDER:
		var need: int = int(Data.MAPS[k]["level"])
		if need > old_level and need <= new_level:
			new_maps.append(str(Data.MAPS[k]["name"]))
	save_profile()
	return {"gain": gain, "old_level": old_level, "new_level": new_level, "badges": earned, "maps": new_maps}
