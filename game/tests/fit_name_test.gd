extends SceneTree
## What players call themselves, as others get to see it: fit to be read, on both phones, and nothing else they typed.

## Names people have, from many places, that must stay fit to be shown. Add to it whenever somebody's own name is refused.
const OWN := {
	"with initials": "Anna L|Ana L|Rowan K|Rowan Kay|Ewan K|Swan K|Wan K|Chin K|Diana L|Joanna L|Hanna L|Susanna L|Nana L|Dana L|Ivana L|Juana L|Lucas S|Tomas S|Pippa S S|Sue X|Rose X|Denise X|J.R.|T.J.|J.K. Smith|A.J.Smith|St. John|St.John|Mr.Tom|Anna.L|Dr. Who|C. Unwin|S. Lutz|Shi T|Tran Ny|Cass U|Boo B|Cris P|Kate M|Jo B|DJ Tim|Mc Coy",
	"with others beside them": "Tess Luton|Miss Lutz|Bess Lutz|Tess Lucas|Boss Luther|Miss Lucy|Obi-Wan Kenobi|Wan Kenobi|Nick Unt|Nic Unwin|Phil Ip|Jess Exton|Hans Exner|Dan A L|An Al|Ho Mo|Coco On|Bob Oobleck|Kil Ly|Big Tess|Wanda K|Gem Shi|Rab O|Cat Itzel",
	"English": "Olivia|Noah|Amelia|Isla|Oliver|Charlotte|Jack|Ava|Harper|William|Matilda|Lachlan|Angus|Fiona|Siobhan|Niamh|Aoife|Cooney|Mick Cooney|Coonan|Dickson|Dickens|Hancock|Babcock|Cockburn|Hitchcock|Titus|Titmus|Bassett|Essex|Sussex|Sexton|Middlesex|Penistone|Scunthorpe|Lightwater|Cassandra|Cassidy|Analise|Annalise|Nigel|Cumming|Cummings|Swank|Kilian|Killian|Killick|Assisi|Rapinoe|Shitake Sue|Fagan|Fagin|Spicer|Slagle|Crapper|Pisces|Isis|Dot|Dot Lee|Aunty Dot Lee|Mum & Dad",
	"Europe": "Zoë|José|Jürgen|Jörg|Björn|Søren|Øyvind|Åsa|Łukasz|Małgorzata|Ždenka|Šárka|Jiří|Đorđe|Dragan|Anuška|Ondřej|Gyöngyi|Ágnes|İpek|Işık|Şule|Çağla|Ümit|Fuchs|Fuchsia|Slutsky|Wankel|Coonen|Kikki|Kiki|Titti|Tiziana|Assunta|Pasqua|Pénélope|Penelope|Anaïs|Analía|Cumhur|Dik Jan|Dirk|Wouter|Abbo|Annal|Rappe|Semyon|Fagerholm|Horea|Hore",
	"Africa": "Nwankwo|Kanu Nwankwo|Nwankpa|Kikelomo|Kikelola|Chukwuemeka|Nkechi|Ngozi|Oluwaseun|Babatunde|Titilayo|Titi|Kwame|Akosua|Fikile|Thandiwe|Sipho|Nomvula|Assefa|Abebe|Tigist|Makena|Wanjiku|Wanjiru|Analo|Nigatu|Cocou|Fatou|Rapelang|Dikeledi|Dikembe",
	"Asia": "Wankhede|Dikshit|Harshit|Harshit H|Rakshit|Shital|Shitij|Ashita|Aniket|Sukhdeep|Hardik|Hardik P|Poornima|Pornima|Pornthip|Pornchai|Somporn|Siriporn|Supaporn|Nanda|Assad|Yasser|Dildora|Dilshod|Cuc|Phúc|Phuc|Bích|Bich|Dũng|Dung|Đặng|Nguyễn|Ngọc|Mỹ Dung|Xuân|Shih|Shiting|Shi Ting|Fukuda|Fuka|Fukushima|Mishita|Kinoshita|Takeshita|Yamashita|Asshur|Hung|Wang|Dong|Wan|Chin|Chinh|Tran|Trần|Tranh|Kumiko|Kumar|Kunal|Kuntal|Anil|Anal​i|Anshul|Rapheal|Titik|Slamet|Bambang|Putri|Ng|Boo Ng",
	"the Pacific": "Penisimani|Penisoni|Sione|Mele|Tevita|Aroha|Ngaire|Whetu|Hone|Hōne|Māia|Moana|Leilani|Keoni|Kahu",
	"the Americas": "Rapunzel|Xochitl|Itzel|Cuauhtémoc|Titania|Araceli|Concha|Panchito|Coco|Cuca|Saskia|Winona|Dakota|Assiniboine|Cocona",
	"in their own letters": "李雷|김민준|田中さん|さくら|サクラ|Ольга|Анна|Анна Л|Мария|Соня|Кирилл|Семён|Тит|Ксения|Мухаммад|Νίκη|Τίτος|Ελένη|ΝΙΚΟΣ|ليلى|محمد|مُحَمَّد|שָׂרָה|נועה|हिन्दी|प्रिया|கார்த்திக்|সুমাইয়া|สมชาย|พรทิพย์|ညို|ქეთევან|Արամ|ሰላም|ខេមរា",
	"made up": "Raccoon|Rocket Raccoon|Cocoon|Tycoon|Therapist|The Therapist|Cat at Sea|Matt at home|#1 Dad|#1 Mum|Sam 2|Zoe 2010|Class of 99|Sam 2.0|Buttons|Peacock|Cockle|Cocktail|Grape|Grapefruit|Skipper|Assassin|Butterfly|Sam 🌊|🦀|👨‍👩‍👧 Lee|Zoe 🇦🇺|Pip!|Awww|Fern❤️",
}

var fails := 0
var content := Content.new()


func check(ok: bool, name: String) -> void:
	if not ok:
		printerr("FAILED: " + name)
	fails += int(not ok)


func _init() -> void:
	content.give_words(JSON.parse_string(FileAccess.get_file_as_string("res://data/words.json")))
	names()
	from_afar()
	lines()
	what_is_sent()
	reported()
	print("Fit name test %s" % ("passed" if fails == 0 else "failed"))
	quit(int(fails > 0))


func names() -> void:
	for name: String in ["Zoë", "José", "Anne-Marie", "O'Brien", "Sam 2", "Class of 99", "Mr. T", "李雷", "Ольга", "Анна", "Мария", "ليلى", "Cassie", "Dickson", "Hancock",
			"Essex", "Titania", "Nanette", "Assam", "Hello", "Peacock", "Grape", "Bassett", "Matt", "Emma", "Aaron", "Scott", "Buttons", "Cockle", "Skipper"]:
		check(FitName.is_fit(name), "%s is a good name" % name)
	for from: String in OWN:
		for name: String in OWN[from].split("|"):
			check(FitName.is_fit(name), "%s is a good name (%s)" % [name, from])
	for offered: Array in Friends.names():
		check(FitName.is_fit(offered[1]), "%s is on our own list" % offered[1])
		for i in 26:
			var with_initial := "%s %s" % [offered[1], String.chr(65 + i)]
			check(FitName.is_fit(with_initial), "so is " + with_initial)
	for name: String in ["", " ", "...", "12", "0412 345 678", "sam@home", "sam.com", "www sam", "sam dot com", "a/b", "Sam\n", "{crab}", "a".repeat(17), " Sam", "sam at gmail", "#sam", "Sam #1234", "٠٤١٢٣ ٤٥٦ ليلى", "Sam ０４１２３", "sam＠home",
			"sam。com", "\u200b", "\u200d", "\u200e\u200f", "\u2003", "\u3000", "\u3164", "\u2800", "\ufeff", "\u0301\u0301", "…", "a" + "\u0310".repeat(5)]:
		check(not FitName.is_fit(name), "\"%s\" isn't for others to see" % name.c_escape())
	for i in FitName._rude.inside.size():
		var word: String = FitName._rude.inside[i]
		for way: String in [word, word.to_upper(), " ".join(word.split("")), "x" + word, word.replace("i", "1").replace("o", "0"), word + word[-1]]:
			check(not FitName.is_fit(way.left(16)) or way.length() > 16, "rude word %d, written another way" % i)
		for way: String in [wide(word), bold(word), word.insert(1, "\u200b"), word.insert(1, "\u0323"), word.insert(2, " "), word.insert(word.length() - 1, "-"), word.replace("u", "υ").replace("s", "ѕ")]:
			check(not FitName.is_fit(way) or way.replace("-", " ") in FitName._rude.pairs, "rude word %d in other letters: %s" % [i, way.c_escape()])
	for i in FitName._rude.whole.size():
		var word: String = FitName._rude.whole[i]
		for way: String in [word, word.capitalize(), "Big " + word, "-".join(word.split(""))]:
			check(not FitName.is_fit(way), "rude word %d by itself" % i)


## The same in the wide letters of a Japanese keyboard, and in the bold ones people copy from a page.
func wide(word: String) -> String:
	return "".join(Array(word.split("")).map(func(l: String) -> String: return String.chr(l.unicode_at(0) + 0xFEE0)))


func bold(word: String) -> String:
	return "".join(Array(word.split("")).map(func(l: String) -> String: return String.chr(l.unicode_at(0) - 97 + 0x1D41A)))


func home() -> Sim:
	var sim := Sim.new(content, 7)
	sim.start_new(1782000000.0)
	return sim


## The other phone may say anything.
func from_afar() -> void:
	var rude: String = Friends.TYPED + FitName._rude.inside[0]
	check(Friends.name_of("=Zoë") == "Zoë" and Friends.known_name("=Zoë") == "=Zoë", "a typed name comes through")
	for bad: String in [rude, "=sam.com", "=" + "a".repeat(9000), "=", "=\n", "=0412345678"]:
		var seen := Friends.name_of(bad)
		check(Friends.offered().any(func(n: Array) -> bool: return n[1] == seen) and Friends.name_of(bad) == seen, "one off the list instead, always the same: " + seen)
		check(not Friends.is_said_name(bad.trim_prefix("=")), "nor in a sentence")
	check(Friends.tidy_names(["=Zoë", "n_fern", 3, "who"]) == ["=Zoë", "n_fern"], "on what was built")
	check(Friends.tidy_sewers(["=Zoë", "who", "n_fern"]) == ["=Zoë", "", "n_fern"], "and sewn")


func what_is_sent() -> void:
	var sim := home()
	sim.state.crab.name = "Giantname"
	sim.state.crabs = {"mine": [{"uid": 1, "kind": "moss", "name": "Smallname", "age": "little", "glaze": 0, "out": true, "shell": "", "shared": 0, "met_utc": 0.0, "met_at": "long_sand",
		"last_day": "", "extra_day": "", "ready_utc": null, "for_uid": -1, "keeps": []}]}
	Kin._new(sim, "tree_frog", "settled", 1782000000.0, {"creature": "tree_frog", "name": "Animalname"})
	Friends.call_me(sim, "Zoë")
	check(Friends.shown(sim) == "", "nobody gets it before the player has been told who sees it")
	Visits.of(sim)
	check(not _sent(sim).contains("Zoë"), "not in anything")
	sim.state.friends.shown = true
	check(Friends.shown(sim) == "=Zoë", "then friends do")
	check(JSON.parse_string(Visits.copy_of(sim)).name == "=Zoë", "with the home they may visit")
	check(Friends.outside(sim).begins_with("n_") and JSON.parse_string(Visits.gate_of(sim)).name == Friends.outside(sim), "and whoever only has the code gets one off the list")
	for own: String in ["Giantname", "Smallname", "Animalname"]:
		check(not _sent(sim).contains(own), "%s stays here" % own)
	Friends.call_me(sim, FitName._rude.inside[0])
	check(Friends.shown(sim) == Friends.outside(sim), "one that isn't fit never leaves")


## Everything that goes to iCloud for friends, and the home as it goes to those who are here.
func _sent(sim: Sim) -> String:
	var pal := Visits.add_pal(home(), Visits.new_code(), "n_fern", 1782000000.0)
	var copy := Visits.copy_of(sim)
	return Visits.gate_of(sim) + copy + JSON.stringify(Party.unpack(JSON.parse_string(copy).home)) + Visits.note(sim, pal, sim.crabs.mine()[0]) + SaveFile.encode(Friends.for_friends(sim.state))


func reported() -> void:
	var sim := home()
	Friends.hide(sim, "=Unkind")
	check(Friends.name_of("=Unkind") != "Unkind" and not Friends.is_typed("=Unkind"), "a reported name isn't seen again")
	Friends._hidden = []
	var again := Sim.new(content, 7)
	again.resume(SaveFile.decode(SaveFile.encode(sim.state)), 1782000060.0)
	check(Friends.name_of("=Unkind") != "Unkind", "nor after the game was closed")
	Friends._hidden = []


## What friends write to each other. More of it is harmless than in a name.
func lines() -> void:
	for text: String in ["Hi!", "?", "Is that lamp new?", "I made it yesterday. Take one home!", "wait... what", "It's 1000 shells and 20 crabs", "Back at 10:30, ok?", "2.5 m long", "I need a hoe to kill the weeds", "damn, that's lovely",
			"Did you see the great tit on the fence?", "See you on 26 December 2026", "Mr. Tom says hi", "yes/no", "Pass it on, as I said", "Can I sit up here with Ann?", "Was ist das für eine Lampe?", "きれいですね", "Привет, как дела?", "🦀🦀🌊", "a b c", "I am so happy for u", "Grape or peacock?",
			"one two three go", "I has it", "This is his hat", "Two to one, I won",
			"The red dot on the map", "I joined the dots", "Connect dot one to dot two", "I saw it on youtube", "Google me later", "Café com leite", "Sim. Com leite.", "Come over at 7/8", "Red/blue/green", "See you soon. I made tea", "He can slash the reeds"]:
		check(FitName.can_be_said(text), "may be said: " + text)
	for text: String in ["", " ", "\u200b", "come to example.com", "www example", "https://a.b/c", "me@home", "sam at gmail", "0412 345 678", "0412-345-678", "call oh four one two three four", "zero 4 one 2 three 4 five", "٠٤١٢٣٤٥٦",
			"see it.xyz", "example dot xyz", "example (dot) io", "example d0t com", "example punkt de", "discord gg slash abc", "discord gg/abc", "youtube com", "youtu be/abc", "tiktok slash sam", "t me/sam", "example. com", "example . com", "example•com", "example com/abc", "hxxps example", "w w w example", "example[.]com", "go and kys", "kill yourself", "a\nb", "x" + "\u0310".repeat(6), "a".repeat(121)]:
		check(not FitName.can_be_said(text), "may not be said: " + text.c_escape())
	for word: String in FitName._rude.inside + FitName._rude.whole.filter(func(w: String) -> bool: return w not in FitName._rude.said_fine):
		for text: String in ["you " + word, word.to_upper() + "!", "oh " + " ".join(word.split("")) + " you", "so " + word.insert(1, "\u200b")]:
			check(not FitName.can_be_said(text), "a rude word in a sentence: %d" % FitName._rude.whole.find(word))
	check(FitName.tidy_line(" a\n b\u202e ") == "a  b" and FitName.tidy_line(7) == "" and FitName.tidy_line("é".repeat(500)).length() == FitName.LINE, "one line, and not a long one")
