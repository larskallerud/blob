extends Node
## All UI text is written in Norwegian in the code and translated here.
## English and Arabic are below; the other languages are in res://locale/<code>.json
## (same keys). Controls translate their text automatically and update live when
## the language changes. The game is called HINDERBLOB in every language.
## Arabic, Urdu and Hebrew switch the UI to right-to-left. Scripts Poppins lacks
## (Arabic, Hebrew, Devanagari, Bengali, Chinese, Japanese, Korean) come from Noto fonts that are
## fallbacks of Poppins, see UITheme.font().

signal language_changed

const LANGUAGES := {
	"nb": "Norsk", "en": "English", "da": "Dansk", "sv": "Svenska", "de": "Deutsch",
	"es": "Español", "fr": "Français", "pt": "Português", "id": "Bahasa Indonesia",
	"zh": "中文", "ja": "日本語", "ko": "한국어", "hi": "हिन्दी", "bn": "বাংলা", "ar": "العربية", "ur": "اردو", "he": "עברית",
}
## Languages written right to left.
const RTL := ["ar", "ur", "he"]
## Languages whose texts are in res://locale/<code>.json.
const FILE_LANGUAGES := ["da", "sv", "de", "es", "fr", "pt", "id", "zh", "ja", "ko", "hi", "bn", "ur", "he"]
## Flag shown beside each language in the dropdown (assets/flags, from tools/gen_flags.py):
## ar = UAE, pt = Brazil, ur = Pakistan, hi = India, bn = Bangladesh, zh = China.
const FLAGS := {
	"nb": preload("res://assets/flags/nb.png"),
	"en": preload("res://assets/flags/en.png"),
	"da": preload("res://assets/flags/da.png"),
	"sv": preload("res://assets/flags/sv.png"),
	"de": preload("res://assets/flags/de.png"),
	"es": preload("res://assets/flags/es.png"),
	"fr": preload("res://assets/flags/fr.png"),
	"pt": preload("res://assets/flags/pt.png"),
	"id": preload("res://assets/flags/id.png"),
	"zh": preload("res://assets/flags/zh.png"),
	"ja": preload("res://assets/flags/ja.png"),
	"ko": preload("res://assets/flags/ko.png"),
	"hi": preload("res://assets/flags/hi.png"),
	"bn": preload("res://assets/flags/bn.png"),
	"ar": preload("res://assets/flags/ar.png"),
	"ur": preload("res://assets/flags/ur.png"),
	"he": preload("res://assets/flags/he.png"),
}

## Norwegian source text -> English.
const EN := {
	"Spill": "Play",
	"Rekorder": "Records",
	"Innstillinger": "Settings",
	"Avslutt": "Quit",
	"Tilbake": "Back",
	"Rekord": "Record",
	"Dra og slipp for å starte": "Drag and release to start",
	"Pause": "Paused",
	"Fortsett": "Continue",
	"Start på nytt": "Restart",
	"Til menyen": "Main menu",
	"Lydeffekter": "Sound effects",
	"Bakgrunnslyd": "Background sound",
	"Språk": "Language",
	"BANE FULLFØRT!": "COURSE COMPLETE!",
	"Ny rekord!": "New record!",
	"Forrige rekord": "Previous record",
	"bak rekorden": "behind your record",
	"medalje": "medal",
	"under": "under",
	"Gull": "Gold",
	"Sølv": "Silver",
	"Bronse": "Bronze",
	"Spill igjen": "Play again",
	"Meny": "Menu",
	"Forsøk": "Attempts",
	"Fullført": "Finished",
	"Fall": "Falls",
	"Siste forsøk": "Recent runs",
	"Ny tilfeldig bane hver gang": "A new random course every time",
	"Bane %s": "Course %s",
	"Ny bane": "New course",
	"Rekord på banen  %s": "Course record  %s",
	"Medaljer": "Medals",
	"Baner: %d    Fullført: %d    Fall: %d": "Courses: %d    Finished: %d    Falls: %d",
	"Fullfør en bane for å sette en rekord!": "Finish a course to set a record!",
	"Spill denne banen igjen": "Play this course again",
	"Dagens bane": "Today's course",
	"Dagens bane %s": "Today's course %s",
	"Samme bane for alle i dag": "The same course for everyone today",
	"MÅL": "FINISH",
	"Rekord %s": "Record %s",
	"Forrige rekord: %s  (%s)": "Previous record: %s  (%s)",
	"%s bak rekorden": "%s behind your record",
	"%s-medalje": "%s medal",
	"%s: under %s": "%s: under %s",
	"Dra og slipp for å skyte blobben avgårde.\nRetningen du drar = retningen. Lengre drag = mer kraft.":
		"Drag and release to launch the blob.\nThe direction you drag = the direction. Longer drag = more power.",
	"Bra! Sveip oppover for å hoppe, sidelengs for å rulle.\nI lufta kan du styre én gang til – litt svakere.":
		"Nice! Swipe up to jump, sideways to roll.\nIn the air you can steer once more – a bit weaker.",
	"Faller du ned, starter du på nytt fra start.\nKom deg i mål så fort du kan!":
		"If you fall, you start over from the beginning.\nReach the finish as fast as you can!",
	"Butikk": "Shop",
	"Baller": "Balls",
	"Verdener": "Worlds",
	"Spor": "Trails",
	"Klassisk": "Classic",
	"Stjernestøv": "Stardust",
	"Regnbuespor": "Rainbow trail",
	"Bruk": "Use",
	"I bruk": "In use",
	"Kjøp": "Buy",
	"Korall": "Coral",
	"Oransje": "Orange",
	"Gul": "Yellow",
	"Lysegrønn": "Light green",
	"Mørkegrønn": "Dark green",
	"Lyseblå": "Light blue",
	"Mørkeblå": "Dark blue",
	"Lilla": "Purple",
	"Rosa": "Pink",
	"Spøkelse": "Ghost",
	"Lava": "Lava",
	"Diamant": "Diamond",
	"Galakse": "Galaxy",
	"Regnbue": "Rainbow",
	"Eng": "Meadow",
	"Høst": "Autumn",
	"Ørken": "Desert",
	"Jungel": "Jungle",
	"Jul": "Christmas",
	"Storby": "Big city",
	"UTE!": "OUT!",
	"Du brukte over ett minutt": "You took more than a minute",
	"Dagens bane må fullføres på under 1 minutt.": "Today's course must be finished in under 1 minute.",
	"Plukket": "Picked up",
	"I mål": "Finish",
	"Medalje": "Medal",
	"Henter verdensrekord …": "Fetching world record …",
	"Ingen kontakt med topplisten": "Can't reach the leaderboard",
	"Verdensrekord: %s (%s)": "World record: %s (%s)",
	"Din plass: %d av %d": "Your place: %d of %d",
	"Prøv igjen": "Try again",
	"Toppliste": "Leaderboard",
	"Du trenger %d mynter til": "You need %d more coins",
	"Maks 1 minutt – bruker du lenger, er du ute!": "Max 1 minute – take longer and you're out!",
	"Din beste i dag": "Your best today",
	"Henter toppliste …": "Fetching leaderboard …",
	"Ditt navn": "Your name",
	"Ny bane om %s": "New course in %s",
	"Toppliste krever nett. Sett opp Supabase i online_config.cfg (se README).": "The leaderboard needs the internet. Set up Supabase in online_config.cfg (see README).",
	"Verdensrekord": "World record",
	"Tregeste": "Slowest",
	"Spillere": "Players",
	"Din plass": "Your place",
	"Ingen har fullført i dag. Bli den første!": "Nobody has finished today. Be the first!",
	"Maks %s": "Max %s",
	"Mynter": "Coins",
	"Raskeste": "Fastest",
	"Bane-ID": "Map ID",
}

## Norwegian source text -> Arabic.
const AR := {
	"Spill": "العب",
	"Rekorder": "الأرقام القياسية",
	"Innstillinger": "الإعدادات",
	"Avslutt": "خروج",
	"Tilbake": "رجوع",
	"Rekord": "رقم قياسي",
	"Dra og slipp for å starte": "اسحب وأفلت للبدء",
	"Pause": "إيقاف مؤقت",
	"Fortsett": "متابعة",
	"Start på nytt": "إعادة البدء",
	"Til menyen": "القائمة الرئيسية",
	"Lydeffekter": "المؤثرات الصوتية",
	"Bakgrunnslyd": "صوت الخلفية",
	"Språk": "اللغة",
	"BANE FULLFØRT!": "اكتمل المسار!",
	"Ny rekord!": "رقم قياسي جديد!",
	"Forrige rekord": "الرقم القياسي السابق",
	"bak rekorden": "خلف رقمك القياسي",
	"medalje": "ميدالية",
	"under": "أقل من",
	"Gull": "ذهبية",
	"Sølv": "فضية",
	"Bronse": "برونزية",
	"Spill igjen": "العب مجددًا",
	"Meny": "القائمة",
	"Forsøk": "المحاولات",
	"Fullført": "المكتملة",
	"Fall": "السقطات",
	"Siste forsøk": "آخر المحاولات",
	"Ny tilfeldig bane hver gang": "مسار عشوائي جديد في كل مرة",
	"Bane %s": "المسار %s",
	"Ny bane": "مسار جديد",
	"Rekord på banen  %s": "الرقم القياسي للمسار  %s",
	"Medaljer": "الميداليات",
	"Baner: %d    Fullført: %d    Fall: %d": "المسارات: %d    المكتملة: %d    السقطات: %d",
	"Fullfør en bane for å sette en rekord!": "أكمل مسارًا لتسجّل رقمًا قياسيًا!",
	"Spill denne banen igjen": "العب هذا المسار مجددًا",
	"Dagens bane": "مسار اليوم",
	"Dagens bane %s": "مسار اليوم %s",
	"Samme bane for alle i dag": "المسار نفسه للجميع اليوم",
	"MÅL": "النهاية",
	"Rekord %s": "الرقم القياسي %s",
	"Forrige rekord: %s  (%s)": "الرقم القياسي السابق: %s  (%s)",
	"%s bak rekorden": "%s خلف رقمك القياسي",
	"%s-medalje": "ميدالية %s",
	"%s: under %s": "%s: أقل من %s",
	"Dra og slipp for å skyte blobben avgårde.\nRetningen du drar = retningen. Lengre drag = mer kraft.":
		"اسحب وأفلت لإطلاق الكرة.\nاتجاه السحب = اتجاه الحركة. سحب أطول = قوة أكبر.",
	"Bra! Sveip oppover for å hoppe, sidelengs for å rulle.\nI lufta kan du styre én gang til – litt svakere.":
		"رائع! اسحب للأعلى للقفز، وللجانب للتدحرج.\nفي الهواء يمكنك التوجيه مرة أخرى – بقوة أقل قليلًا.",
	"Faller du ned, starter du på nytt fra start.\nKom deg i mål så fort du kan!":
		"إذا سقطت، تبدأ من جديد من البداية.\nاوصل إلى خط النهاية بأسرع ما يمكن!",
	"Butikk": "المتجر",
	"Baller": "الكرات",
	"Verdener": "العوالم",
	"Spor": "المسارات",
	"Klassisk": "كلاسيكي",
	"Stjernestøv": "غبار النجوم",
	"Regnbuespor": "مسار قوس قزح",
	"Bruk": "استخدم",
	"I bruk": "قيد الاستخدام",
	"Kjøp": "اشترِ",
	"Korall": "مرجاني",
	"Oransje": "برتقالي",
	"Gul": "أصفر",
	"Lysegrønn": "أخضر فاتح",
	"Mørkegrønn": "أخضر داكن",
	"Lyseblå": "أزرق فاتح",
	"Mørkeblå": "أزرق داكن",
	"Lilla": "بنفسجي",
	"Rosa": "وردي",
	"Spøkelse": "شبح",
	"Lava": "حمم",
	"Diamant": "ألماس",
	"Galakse": "مجرة",
	"Regnbue": "قوس قزح",
	"Eng": "المرج",
	"Høst": "الخريف",
	"Ørken": "الصحراء",
	"Jungel": "الغابة",
	"Jul": "عيد الميلاد",
	"Storby": "المدينة الكبيرة",
	"UTE!": "خرجت!",
	"Du brukte over ett minutt": "استغرقت أكثر من دقيقة",
	"Dagens bane må fullføres på under 1 minutt.": "يجب إنهاء مسار اليوم في أقل من دقيقة.",
	"Plukket": "جُمعت",
	"I mål": "الوصول",
	"Medalje": "ميدالية",
	"Henter verdensrekord …": "جارٍ جلب الرقم القياسي العالمي …",
	"Ingen kontakt med topplisten": "تعذّر الوصول إلى لوحة الصدارة",
	"Verdensrekord: %s (%s)": "الرقم القياسي العالمي: %s (%s)",
	"Din plass: %d av %d": "مركزك: %d من %d",
	"Prøv igjen": "حاول مجددًا",
	"Toppliste": "لوحة الصدارة",
	"Du trenger %d mynter til": "تحتاج إلى %d عملة إضافية",
	"Maks 1 minutt – bruker du lenger, er du ute!": "دقيقة واحدة كحد أقصى – إن تأخرت أكثر فأنت خارج!",
	"Din beste i dag": "أفضل وقت لك اليوم",
	"Henter toppliste …": "جارٍ جلب لوحة الصدارة …",
	"Ditt navn": "اسمك",
	"Ny bane om %s": "مسار جديد بعد %s",
	"Toppliste krever nett. Sett opp Supabase i online_config.cfg (se README).": "تحتاج لوحة الصدارة إلى الإنترنت. أعدّ Supabase في online_config.cfg (راجع README).",
	"Verdensrekord": "الرقم القياسي العالمي",
	"Tregeste": "الأبطأ",
	"Spillere": "اللاعبون",
	"Din plass": "مركزك",
	"Ingen har fullført i dag. Bli den første!": "لم ينهِ أحد المسار اليوم. كن الأول!",
	"Maks %s": "الحد %s",
	"Mynter": "العملات",
	"Raskeste": "الأسرع",
	"Bane-ID": "رقم المسار",
}

var current := "nb"


func _ready() -> void:
	var en := Translation.new()
	en.locale = "en"
	# Norwegian is the source language; an explicit identity table stops
	# Godot from falling back to English for "nb".
	var nb := Translation.new()
	nb.locale = "nb"
	for key in EN:
		en.add_message(key, EN[key])
		nb.add_message(key, key)
	var ar := Translation.new()
	ar.locale = "ar"
	for key in AR:
		ar.add_message(key, AR[key])
	TranslationServer.add_translation(en)
	TranslationServer.add_translation(nb)
	TranslationServer.add_translation(ar)
	for code in FILE_LANGUAGES:
		var t := Translation.new()
		t.locale = code
		var texts := load_texts(code)
		for key in texts:
			t.add_message(key, texts[key])
		TranslationServer.add_translation(t)
	var saved: String = SaveManager.get_setting("language")
	if saved == "" or not LANGUAGES.has(saved):
		var lang := OS.get_locale_language()
		if lang in ["nn", "no"]:
			lang = "nb"
		saved = lang if LANGUAGES.has(lang) else "en"
	_apply(saved)


## The texts of a language kept in res://locale/<code>.json (Norwegian -> text).
func load_texts(code: String) -> Dictionary:
	var res := load("res://locale/%s.json" % code) as JSON
	if res == null or not res.data is Dictionary:
		push_error("missing translations for " + code)
		return {}
	return res.data


func flag(code: String) -> Texture2D:
	return FLAGS.get(code)


func is_rtl() -> bool:
	return current in RTL


func set_language(code: String) -> void:
	if not LANGUAGES.has(code):
		return
	SaveManager.set_setting("language", code)
	if code != current:
		_apply(code)


func _apply(code: String) -> void:
	current = code
	TranslationServer.set_locale(code)
	UITheme.prefer_language(code)
	language_changed.emit()
