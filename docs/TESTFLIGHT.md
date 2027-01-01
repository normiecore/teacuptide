# Getting Teacup Tide onto an iPhone

GitHub builds, signs and uploads the game. No Mac or certificate files are needed.

## One-time setup

Needs the paid Apple Developer Program membership.

1. **API key.** The `.p8` key file of another app on the same team works here too. If you no longer have it, make a
   new one: [App Store Connect](https://appstoreconnect.apple.com/access/integrations/api) > Users and
   Access > Integrations > Team Keys > +, access **Admin**. Apple lets you download the file once.
2. **Secrets.** In this repository's [environments](https://github.com/normiecore/teacuptide/settings/environments),
   make one called `apple`. Under Deployment branches and tags, choose Selected branches and tags and add `main`, so
   that no other branch can read what is in it. Under Environment secrets, add these four. They don't belong in the
   repository's own secrets, which every job can read. `scripts/check_workflows.py` holds that.
   GitHub never shows a saved secret, so they cannot be copied from elsewhere.

   | Name | Value |
   | --- | --- |
   | `ASC_KEY_ID` | Key ID, shown beside the key |
   | `ASC_ISSUER_ID` | Issuer ID, shown above the list of keys |
   | `ASC_KEY_P8` | All the text in the `.p8` file, including the BEGIN and END lines |
   | `APPLE_TEAM_ID` | 10-character Team ID from [Membership details](https://developer.apple.com/account#MembershipDetailsCard) |

3. **Bundle ID.** Run the TestFlight workflow once. It registers `com.normiecore.shellbound`, then
   stops and asks for the app record.
4. **App record.** In [App Store Connect](https://appstoreconnect.apple.com/apps) > Apps > + > New App:
   iOS, a name nobody else has taken, bundle ID `com.normiecore.shellbound`, SKU `SHELLBOUND001`,
   Full Access.
5. **Tester group.** In the new app > TestFlight > + beside Internal Testing: name the group, tick
   Enable automatic distribution, and add yourself.

## Copies of homes that friends can visit

Needed once, for visits while a friend is away. Game Center and iCloud backup work without it.

1. **Container.** [Identifiers](https://developer.apple.com/account/resources/identifiers/add/cloudContainer) > iCloud
   Containers > Continue. Description `Shellbound`, identifier `iCloud.com.normiecore.shellbound`. Register.
2. **Link it to the app.** [Identifiers](https://developer.apple.com/account/resources/identifiers/list) > Shellbound >
   Edit beside iCloud > tick the container > Continue > Save > Confirm.
3. **Record type.** [CloudKit Console](https://icloud.developer.apple.com/dashboard) > CloudKit Database > the container >
   Record Types > +. Name `HomeCopy`, one field `home` of type Bytes. Save. Then Deploy Schema Changes to Production.
   The same thing as text is in `native/apple_link/cloudkit.ckdb`.
   Check that the type's permissions there match that file: anyone may read, anyone signed in to iCloud may create, and
   only whoever made a record may change it. What a visitor leaves is kept as the same type, so there is no second one.
   Add no indexes. Records are found by name, and an index would let people list them.
4. `SHELLBOUND_CLOUDKIT: 1` is set in `.github/workflows/testflight.yml`.
5. `visits=true` is set under `[shellbound]` in `game/project.godot`. After the next build, try it on two phones with different
   Apple Accounts. One lets friends visit (satchel > Friends), touches Add a friend, sends an invitation and closes the
   game. The other touches the link in it, then Open Teacup Tide, says yes, goes over, waters something and leaves a present. While they
   are there the first opens the game: within a minute the two should see each other, and the parcel should stand there.
   The first closes the game again, and the other should still be in the garden. Then choose More > Stop visits, and check in the
   console that the records `home-`, `copy-`, `invite-` and `door-` are gone.
6. Before it reaches the App Store, change the privacy answers from Data Not Collected. A copy of the home is kept where
   the developer can read it too, so it counts as Gameplay Content and a User ID, used for how the app works and not for
   tracking. The game's own privacy page changes by itself when visits are on.

**Notifications about friends** (`game/friends/bells.gd`). Needed once, before a build that has them.

1. In CloudKit Console, Development: record type `Bell` with `to` (String) and `n` (Int(64)), and one index, `to`,
   Queryable. The text of it is in `native/apple_link/cloudkit.ckdb`.
2. **One subscription has to be made in Development before Deploy Schema Changes.** Otherwise Production refuses every one
   with "attempting to create a subscription in a production container". The console shows no change for it, so deploy all
   the same. A small page with CloudKit JS makes it: record type `Bell`, `to` equals something, on create and update.
3. `scripts/check_apple_setup.py` turns on Push Notifications for the app ID. The next build needs a new profile, so sign
   that one with the workflow's own signing.

**Friends are for 16 and over** (`game/friends/sixteen.gd`). Needed once, before a build that has it: on Apple's page
Certificates, Identifiers & Profiles > Identifiers > the game's ID, tick Declared Age Range and save. The next build needs a new
profile, as above. A build signed without it is not uploaded, since nobody could use friends in it.
4. A phone never hears of what it did itself, and shows nothing while the game is in front. Try it on two phones with
   different Apple Accounts, and put the game away on the one that should hear.

**When somebody writes in to have their copy deleted.** In CloudKit Console > the container > Production > Records, public
database: open the record `home-` followed by their code without spaces, note Created By, and delete it. Then delete every
`HomeCopy` and `Bell` record with the same Created By, which are the copy of their home and the notes they left for friends.

## Each build

Open [Actions > TestFlight](https://github.com/normiecore/teacuptide/actions/workflows/testflight.yml)
and choose Run workflow, on `main`. It stops within a minute, before using a Mac, unless the Play test checks passed on
that exact commit. If they are still running, wait for them and start it again.
To send an earlier commit on main whose tests passed, put its whole name in the box called commit. It can't be older than
the last build. Every merge to main is tested to the end, also when the next one follows soon.
The finished app is then opened in a simulator on the Mac, about 8 minutes, and is uploaded only if that works.
Apple usually takes 5 to 30 minutes to process an upload. The version and build number are shown in
the game, so a bug report can say which build it came from. A TestFlight build lasts 90 days.

**Hold.** While an issue with the label `hold` is open in this repository, nothing goes to testers: the workflow stops within a
minute, and so does the step **send** of Friends beta. To let one version through, edit the text at the top of that issue and add a line
`Go: ` with the whole commit, or for Friends beta the build number. Comments don't count, as anybody can write one. Closing the issue ends
the hold. A rehearsal is let through, because it uploads nothing.

**Release notes.** Testers read [store/beta/releases.md](../store/beta/releases.md) in TestFlight, under What to Test: the
release they are getting at the top, then the last three. A change that players
notice adds a line under "Next build" in the same pull request. After a build, those lines get its number, and
the next such change starts a new "Next build". The workflow stops before using a Mac when that was not done, and lists everything merged since the last build,
so that nothing is forgotten. To correct the notes of a build that is out, change the page, merge, and run
[Release notes](https://github.com/normiecore/teacuptide/actions/workflows/release-notes.yml) with its number. Apple takes 4,000 characters. A pull
request that goes over only gets a warning, and a build stops, so whoever makes the build groups and shortens them first.

Once a build is uploaded, its commit gets a label such as `build-20261224.346`, so `git checkout build-20261224.346` is
exactly the code a tester has. The run ends with how often the last builds crashed and where, from Tester crashes. A new
build has no numbers yet, so start [Tester crashes](https://github.com/normiecore/teacuptide/actions/workflows/tester-crashes.yml)
by hand a day later. Apple counts every crash, but the place in the code is known only when a tester chose to send a report.

To see whether Apple signs something new, such as an iCloud container, tick "Build and sign, and stop before the upload". Nobody gets that build.

If Apple refuses with "Authentication failed" and "No profiles found", Xcode's own sign-in could not make a new profile,
which happens after something was added to the app at Apple. Tick "Sign with a certificate and profile made for this build
alone" as well. `scripts/signing.py` makes both in the Apple account and takes them away again at the end.

Builds are limited to internal testers, and one uploaded that way can never go to friends outside the team or the App Store.

## Friends outside the team

Friends join with a public TestFlight link. Apple reviews the first build they get. The
[Friends beta](https://github.com/normiecore/teacuptide/actions/workflows/friends-beta.yml) workflow does one step each time:

1. **prepare** makes the group Friends, empty and with no link, and fills in the texts from `store/beta`.
2. By hand, in App Store Connect > the app > TestFlight > Test Information: the contact's name, phone number and email for
   Apple's reviewer. **report** says whether they are there, never what they are, and prints the page's address.
   Apple takes the notes for its reviewer only once these are there, so **send** writes them.
3. Run the TestFlight workflow with "Friends outside the team can have it" ticked.
4. **send** with that build's number gives it to the group and submits it to Apple's beta review.
5. Once **report** says BETA_APPROVED or IN_BETA_TESTING, **open** turns the link on for up to 50 people, or the number
   given. The link is in App Store Connect > TestFlight > Friends. This repository's logs are public, so it isn't printed.

**withdraw** with a build's number takes that build from the group again, and the team keeps it. **tell** with a build's number has Apple tell
the testers in the group once it is approved, or now if it has been. The report says whether that is on. **close** turns the link off. People who already joined keep the game. Later builds go to friends the same way, with steps 3
and 4, and Apple often lets those through without a full review.

The release notes go along with **send**. `what_to_test_friends.txt` and `review_notes_friends.txt` are added by themselves while `friends=true` in `game/project.godot`.

Playing together can't be switched off from outside the game, as there is no server of ours. To take it away, set
`friends=false` there and send a new build. Homes are not touched by that. What was built together stays.

## How the game knows of a newer version

On opening, the game reads `teacuptide.com/newest.json` and says once a day at most that a newer version is ready
(`game/play/newer.gd`). The site passes on the file of that name from the public pages. `scripts/newest.py` writes it from what Apple says can be installed now, in three parts: the
team's newest build, the builds friends outside the team have, and the version in the App Store. Whoever has a build that friends
have hears only of a newer one of theirs.

The TestFlight workflow puts it online after a build, once testers can install it. **Run
[Public pages](https://github.com/normiecore/teacuptide/actions/workflows/pages.yml) by hand** after Apple approves a build for friends,
after **withdraw**, after expiring a build, and once a version is out in the App Store.

## A build for the App Store

Choose Run workflow and type the version, such as 1.0.0, in the box. That build has the store's version number, no
frame count and no pages for testers, and is allowed beyond internal testers. It goes to TestFlight like any other.
Nothing is submitted to Apple for review: that is done by hand in App Store Connect.

## The workflows

| Workflow | Runs | Does |
| --- | --- | --- |
| Check game | Every pull request, and `main` | Play test, Xcode project export, and a look for anything private, on Linux |
| iPhone build check | When the build setup changes | Compiles the iPhone app unsigned, on a Mac |
| TestFlight | When started by hand, on tested code on `main`, unless there is a hold | Builds, opens the app in a simulator, signs and uploads |
| Tester crashes | After every build, or when started by hand | Says how often the newest builds crashed, and where |
| Release notes | When started by hand | Puts the notes on a build that is out already |
| Public pages | After every build, when the pages change on `main`, or when started by hand | Puts the privacy, support and invitation pages online, and which version is newest |
| Friends beta | When started by hand | Prepares, sends and opens TestFlight for friends outside the team |

## Changing things

- **Version:** `config/version` in `game/project.godot` and `application/short_version` in
  `game/export_presets.cfg`. Keep them the same.
- **Godot version:** `scripts/install-godot.sh` and the checksums in `scripts/godot.sha512`.
- **Permissions:** Godot includes camera, microphone and photo code, so Apple expects a reason for
  each. They currently say the game does not use them. Update the text if that changes.
