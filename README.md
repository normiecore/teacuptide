# Teacup Tide

A relaxed mobile game about making a home on the back of a giant hermit crab. Built with Godot.

The game was first called Shellbound, and this repository had that name until 24 December 2026. The bundle ID
`com.normiecore.shellbound`, the iCloud container and some names in the code keep it on purpose. Apple doesn't let the
first two change, and players see none of them.

- `game/` is the Godot 4.8 project. The rules are in `core/`,
  what the player does by touch in `play/`, the picture in `look/` and `world/`, and words and the satchel in `ui/`.
  Each can change without the others.
- Tests: `scripts/test.py` plays them all side by side (about 20 minutes on four cores), `scripts/test.py play tide` only those with
  these words in their names, `scripts/test.py --failed` what failed last time. Frames, clock and chance are the same each
  time, so a failure comes from the change and can be seen again. Any new `game/tests/*_test.gd` is found by itself, here
  and on GitHub, where eight machines share them by the times in `game/tests/times.json`. Before believing that something works for everyone, `scripts/test.py --soak 4` plays the touch tests with
  other luck at other times of day.
- `play_test.gd` plays seven evenings by touch. `stories_test.gd` goes through every find, choice and person at the
  headland, the caves and the cove. `crabs_test.gd` checks the odds of meeting small crabs, and `crab_play_test.gd` plays
  with them in an older home. `together_test.gd` plays a visit between three pretend phones on a slow line (friends are
  switched on for players in `project.godot`, `shellbound/friends`). `fit.gd` finds anything that goes through something
  else: run it after changing a model, a pose or a beach. `tests/shot.gd` takes pictures of any place at any time of day,
  and `tests/film.gd` films one moment as a strip of frames.
- `explain_test.gd` checks what the world shows before anybody says it: where the person looks, how the big crab asks to be
  touched, and the word about shells and weed that stay on the beach (`steps.bits` in `words.json`; `Nature.lies` remembers
  where each lies).
- Talking to somebody is `game.close.talk(node, name, lines, done)` in `play/close_up.gd`, which measures whoever it
  is and says at its top what else it can do. The bubble is `ui/bubble.gd`. A line that begins with `~ ` is about them and
  has no tail; any other is what they say. The view melts to a closer one and holds still, or flies there slowly for
  whoever chose that in Settings, never with less movement. That is for those who speak. For plain animals, small crabs and things
  `view = false` leaves the view where it is. An animal that speaks has `says` in `wildlife.json` or `crabs.json`. Who has
  something new to say gets a small bubble with dots from `play/beckon.gd`. `close_test.gd` plays all of it, and
  `tests/close_shot.gd` takes pictures or a film.
- `play/gauge.gd` counts frames, stutters and the phone's heat by place. Testers read and send it from Settings > More > For
  testing. `tests/perf.gd` counts what a place costs to draw, with `who` to list what the cost is made of.
- Words are sized with `Paper.pt(size)`, so they grow with the text setting. Move the camera with `view.swing` or
  `view.ease_to`, which fade instead when the player wants less movement. Anything told by sound alone needs a line in
  `captions` in `words.json`. `ease_test.gd` checks all three, and that every page still fits.
- The tide brings one small thing a day: `data/tides.json` lists them, `core/tides.gd` draws one when the player comes
  back (so no day can be missed), and `play/tides.gd` shows it. `tide_test.gd` meets each of them by touch.
  `month_test.gd` plays two months of five-minute visits by the real rules and fails if new things run short, with
  `DAYS=1` to list what each visit met. Run it after changing what there is to find or how often.
- The names of plants, things and animals stand out in the guide and in what Nipper says. An idea says which it has in
  `names` (in `core/guide.gd`, or beside its words in `words.json`). The "?" at its end opens a card, `play/name_card.gd`.
  What the card says, and what counts as found, is in `core/names.gd`. A new plant needs a hint that doesn't give it away,
  and a new animal a line, both in `words.json` under `cards`. `names_test.gd` opens every card at every size of letter.
- What can be picked up ashore, how much and how soon it is there again is one line, `gathering` in `content.json`. Loose
  things come back together; `core/patches.gd` has the set places that always give the same: driftwood, long grass and a
  wild flower, and at four places something to build with that is found nowhere else (`core/materials.gd`). Their tiles are in `Shore.SPOTS`, and `look/models/patch_models.gd` draws them. `builder_test.gd` plays three
  hours of building without a break and prints what was gathered, and `patches_test.gd` touches every one. Everything that
  can be taken has a faint light edge (`look/shaders/edge.gdshader`, `strength` says how faint).
- What a home has done is asked for in one small language, listed at the top of `core/deeds.gd`: `{"been": "washing_cove"}`,
  `{"cooked": 10}`. It reads what is already saved, so older homes get credit too. Anything in `content.json` or
  `clothes.json` that should be learnt later says so with `"after": [...]` in that language, and `core/patterns.gd` does
  the rest. Never give an `after` to something that could already be made. `deeds_test.gd` checks every condition.
- To play as someone new would, `tests/by_hand.gd` plays one touch at a time from the command line and takes pictures
  (`NEW=1` for a new home; the commands are at the top of the file). `newcomer_test.gd` holds what a week of that found:
  one touch turns one page, what happened while the player was away is told, the line at the top does what it says.
- Friends reach each other through Apple (`friends/apple.gd`), or through a server of our own where
  `shellbound/friends_server` holds its address, as an Android phone needs. It is empty, so nothing of it runs.
  `friends/our_link.gd` answers in Apple's words, so whoever asks needn't know which it is. `our_link_test.gd` tries the
  link against a pretend server on real lines, and `our_visit_test.gd` and `our_radio_test.gd` play a visit and a call that way.
- Visits to a friend at any time, in or out, are switched on (`shellbound/visits`). The rules and what is kept are at the top of
  `core/visits.gd`; `friends/neighbours.gd` shows them and `friends/letters.gd` carries them. `visits_test.gd` checks the
  rules and `visits_play_test.gd` plays two phones with a pretend iCloud. `VISITS=1` runs `month_test.gd` and
  `tide_test.gd` as they are with it on.
- With both switches on, friends who were let in find each other by themselves whenever both are playing
  (`friends/meeting.gd`): the kept copy a guest stands in becomes the home itself, and a copy again when the host goes.
  `meet_anytime_test.gd` plays that with up to three phones, and `two_devices_test.gd` has one home on a phone and a tablet.
- Friends are for 16 and over, by the age group the phone has from the player's Apple or Google account: `friends/sixteen.gd`,
  `native/apple_link/age.swift` and `Age.java`. Only a yes is kept, on the phone. Whatever reaches a friend or our server asks
  `Sixteen.may()` first. `sixteen_test.gd` plays each answer.
- Friends belong to the player, so they come along from one home to another: `core/along.gd`. `along_test.gd` checks the rules, and
  `two_homes_test.gd` plays two homes of one player, on one phone and on two. `HOPS=1` does it in `friends_months.gd`.
- A deleted home stays on the phone for 30 days: `backup/home_bin.gd`, with its pages in `backup/delete_pages.gd`. Whatever lists homes
  leaves out those in there. `faults_deleted_test.gd` deletes the open one, the only one and one that another phone has too, with the
  phone full and the game closed at each step.
- `stress/` is the stress test, opened from "How it runs on this phone": a scene of its own that draws more and more land,
  plants and things until the phone can't hold 60 frames a second, then goes on for 15 minutes while it warms. `limits.gd`
  finds the limit, `plenty.gd` draws, `findings.gd` keeps and tells it. `tests/stress_shot.gd` takes pictures.
- Whoever lives at a friend's home is shown by `friends/locals_away.gd`, and what they say to a visitor is in
  `data/visiting.json` (`core/locals.gd`). A visit never moves a story. Somebody new who can live, ride or call at a home
  needs lines there. `visit_locals_test.gd` plays it, and `visit_full_test.gd` compares the fullest home there can be on
  both phones, so a new thing that friends can't see properly fails there by itself.
- The game's name in anything a player reads comes from `config/name` in `project.godot` by way of `core/game_name.gd`.
  Words in `data/` write it as `{game}`. The photo, camera and microphone lines in `export_presets.cfg` name it as well.
- The picture shown while the game starts moves (`ui/cover.gd`, `look/shaders/cover.gdshader`), which needs frames while
  the island is built. Anything slow that joins the start says `await Cover.breath()` between its steps. It does nothing at
  any other time. After the crab or the home changes its looks, take the picture again: `tests/cover.gd` (the command is at its top), then
  `tools/make_cover.py`. The first frame must match the phone's own still picture. `loading_test.gd` checks the rest.
- `tests/walk_light.gd` takes a picture on each of a line of tiles, to find light that jumps between two steps.
- The camera is `play/postcards.gd` (framing, taking, sending) with `ui/camera_page.gd` (its screen). Every picture is kept
  by `play/pictures.gd`, in files beside the home, and shown by `ui/pictures_page.gd`. The game never deletes one. A card
  is made of one of them, or of a small crab, and kept among them: `core/card_design.gd` (what is on it), `ui/postcard.gd`
  (draws it), `ui/card_page.gd` (where it is made) and `play/stickers.gd` (cut out of what the home has made and met).
  `postcard_test.gd` does it by touch, `pictures_test.gd` damages the files, and `tests/camera_shot.gd` and
  `tests/postcard_shot.gd` save pictures of it.
- Its lenses, aperture and shutter are `play/glass.gd`, and who is in the frame and what is said of them `play/spotting.gd`.
  `tests/lens_shot.gd` takes pictures of all of it, and says what the blur costs.
- The privacy page in Settings is `data/privacy.json`. A paragraph with `when` shows only while that feature is on. Change
  it, and the policy on the store page, together with anything that alters what leaves the phone.
- The public privacy policy, the support page and the page behind an invitation's link are made by `scripts/public_pages.py`, the policy from that same file. They are
  at teacuptide.com, and are put there before a change to them is merged. `.github/workflows/pages.yml` keeps the old addresses, which only send people on.
- App Store pictures: `store/pictures.sh OUT_FOLDER` takes them from the real game with `tests/store_pictures.gd` and
  `tests/store_visit.gd`, then `store/captions.py` puts the words on, in both of Apple's sizes. The list of pictures and
  words is in `captions.py`. Look at each before it is used.
- Whether a page fits every iPhone: `look_over_test` opens each one on both shapes at the usual and the largest words, and names
  what is cut off, covered, too small or out of reach. A new page needs a line in `PAGES` in `tests/look_over.gd`.
  `scripts/look_over.py build/pages --only satchel mind --phones se` takes the pictures too, and `--places` adds the places.
- What a change does to the look: `scripts/places.py build/places` takes 28 places in the iPhone's renderer in under a
  minute and counts draws and triangles; `--before OLD` compares with an earlier set. It fails when a place costs more
  than 180 draws or 260k triangles.
- Whether every place still looks like part of one island: `scripts/one_look.py build/one-look`, about four minutes. A new place needs
  a view in it, a side in `Ground.hill`, and signs of its neighbours in `world/leads.gd`.
- What a thing is, what it's for and how to undo it must be plain by touching it. `explains_itself_test.gd` holds the quick
  rules: a name and a word for everything, and a refusal that says where a thing goes instead (`takes` in `play/home_set.gd`).
  Before a build run `scripts/test.py --stranger`, which touches everything, takes back what it put down and runs errands
  at every place (`tests/stranger.gd`). Its `hearing` part fails where a touch makes no sound; with `SAY=1`
  it prints what each one sounds like.
- What a thing at home sounds like when touched is in `play/touch_sounds.gd`, what an animal answers with in `Sound.answer`, and
  what the place, the ground and everything living nearby add in `play/surroundings.gd`. All three volumes are in `Sound.loudness`.
- The album is `core/album.gd` (what is kept, by the rules), `play/album.gd` (the Picture button, catching a moment, the
  files on the phone) and `data/album.json` (moments, words and hints). A home keeps a short recipe for each picture, and
  `ui/album_view.gd` draws it again on a phone that never had it. `play/silly.gd` has the scenes with a ball, a pot, a hat
  and so on. `tests/album_shot.gd` saves a taken picture beside its redrawn one. Run it after changing light or paint.
- The tune of a home is picked out on the marimba: `core/home_tune.gd` keeps it and says who has a voice to hum with,
  `ui/tune_page.gd` is the tray and `play/tune_play.gd` says when it is heard. A new animal needs a line in `THROATS`. The
  humming voices are made by `game/tools/sound/hums.py`.
- Before a major release `scripts/speed.py` measures the whole game against its limits: every place, the fullest gardens, script
  time, what piles up in a long sitting and the size. `--before OLD.json` sets it beside the last one.
- The look is glazed pottery. Models are made in code, then `scripts/improve-meshes.sh` rounds them and stores soft
  light in them with Blender. Run it after changing a model, or that model shows its plain shape. Each model has its own
  file in `game/look/better/`, so commit what it changed there, and run it once more after merging two branches that did.
  Each also gets simpler copies, no more than 3 mm to 13 cm off, and Godot draws the one that is less than a dot off at
  its size on the screen. `look/better.gd` finds and reads the files. A file in `look/models/` with a static
  `make_all()` or `make_all(look)` is found by itself.
- To put finished meshes together as one, use `look/join.gd`, which keeps those copies, and draw it with `look.joined`.
  `world/batch.gd` does this for things standing still at home. Don't use `surface_get_arrays()` in play: it waits for
  the graphics chip. `Better.parts_of(mesh)` reads the file instead. Many small parts that move on their own, such as an
  animal's, go through `Gather.under(root, look)` in `look/gather.gd`, which draws them as one.
- Animals with a name are in `data/neighbours.json` and `core/named.gd`. The first are the four ghost crablets, who climb up
  when the pigface flowers: `core/residents.gd` has what is only theirs, `world/crablets.gd` how they stand, march and find
  room, and `play/residents.gd` how the player meets them. `tests/residents_test.gd` meets them in a new and an older home.
- Animals: `data/wildlife.json` says who there is, where, when, how rarely and what is said. Each is drawn and moved in
  `look/models/animals/ID.gd` on `look/animal.gd`, and drawn beforehand into `look/skins/ID.res`. After changing one, run
  `godot --headless --path game -s res://tools/animal_skins.gd`. `core/wildlife.gd` picks who comes and remembers who was
  met (`after` in the data is what a home has done before a kind first comes), `world/critters.gd` moves them, `world/haunts.gd` knows where they can be (a place's dress file may list `SEATS`),
  `world/regulars.gd` makes those with a fixed home, and `play/wildlife.gd` ties it to the game. `tests/meet.gd` takes
  pictures of them where they live, and `tests/wildlife_test.gd` checks the rules.
- Animals who know you: `core/kin.gd` keeps who lives at home (name, age, favourite, what was made for them, what happened),
  `play/kin.gd` shows it, `ui/kin_book.gd` is their page and `data/kin.json` has the words. `play/potting.gd` shapes a bowl
  or a nest on the potter's wheel once there is somebody to make it for. `tests/kin_test.gd` and `tests/kin_play_test.gd`.
- `look.rest(step)` draws the world only 30 or 20 times a second, for moments when little moves.
- `tests/long_test.gd` goes round every place again and again and fails when anything piles up. In Godot 4.8 a file that is
  read with `load()` on another thread leaves an object behind each time, so load on the main thread and keep hold of it.
- Every player has a hidden ID, `core/player_id.gd`. It is worked out from a key that is kept in the home, is shown nowhere and
  is sent to nobody. `player_id_test.gd` checks that, and that it stays the same.
- A home is never saved over by something worse. `core/save_file.gd` checks each save before it takes the last one's place,
  keeps the last seven days and the home from before each new build in `<save>_kept/`, and puts aside what it can't read.
  `core/mend.gd` repairs a home with a missing or wrong piece before it opens. `play/keeper.gd` tells the player when the
  phone is full. A new part of the save needs an `ensure` that makes it when it is missing. `faults_save_test.gd` damages
  homes in every way we could think of; `ALL=1 scripts/test.py faults_save` tries every piece.
- `tests/faults.gd` is a base for tests of single faults: one start of the game, a fresh home for each `case_`, any script
  error fails the case, and the home must be sound afterwards. `tests/homes.gd` makes a new, an early and a full home.
- What things are made of: every point of a model carries a surface such as wood, stone, cloth or leaf, and the paint reads
  its grain and where glaze gathers from one picture. Say it before drawing a part: `m.stuff = "wood"` (`""` lets the kit
  guess, `m.usual = "cloth"` changes its fallback, `m.ground = top` for ground so neighbours join, `m.stuff_at` for a sheet
  of two surfaces). The list is `game/look/stuffs.json`. Surfaces are sculpted in `game/tools/kiln/stuffs/*.py`; make them
  again with `python3 game/tools/kiln/stuffs.py NAME`, then look with `tests/stuff_sheet.gd`. All 48 places in the picture
  are used; `stuffs.py` says how to add a row.
- `backup/` keeps copies of the home in the player's own iCloud. It is off until the player turns on Save to iCloud on the first page
  of Settings; other homes are under Your homes there. `shellbound/home_backup` in `project.godot` turns it on for everyone who hasn't chosen. `backup_test.gd` plays
  it on pretend phones that share a pretend iCloud.
- The game stands upright on an iPhone and turns any way with an iPad, where it runs as an iPhone app in a window of any
  shape. Godot has one setting for both (`handheld/orientation`, any way up), so `scripts/archive-ios.sh` keeps the iPhone
  upright and `scripts/check_bundle.py` checks it. To see a wide window, give `tests/shot.gd` `--resolution 1180x820`.
- `scripts/export-web.sh` builds the phone browser version.
- `scripts/export-android.sh` makes the Android app. Its top says how to make the trial for one phone, the kind Google Play
  wants, and one for an emulator. `scripts/check_apk.py` looks at the finished file, and `scripts/try-in-emulator.sh` opens
  the game in a pretend phone; GitHub does both when the build changes. The phone's own Back is `play/going_back.gd`, and
  `going_back_test.gd` opens every page in `look_over.gd` and goes back out of it.
- `scripts/` and `.github/workflows/` build it and send it to TestFlight. See
  [docs/TESTFLIGHT.md](docs/TESTFLIGHT.md).

## Copyright

Copyright © 2026 normiecore. All rights reserved. What that covers, and whose other work is in here: [COPYRIGHT.md](COPYRIGHT.md).
