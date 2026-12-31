# Changelog

All notable changes to Shelf Roulette. Newest first.

Version numbers: **0.x** while it's a household app. The middle number goes up for each new feature set or roadmap stage, and the last number for fixes. **1.0** is the first public release.

| Version | Milestone |
|---|---|
| 0.6 | Stage 1: sign-in and the database |
| 0.7 | Stage 2: editing and browse |
| 0.8 | Stage 3: streaming services |
| 0.9 | Stages 4 and 5: shared tags, testing and the friends-and-family beta |
| 1.0 | Public release |

## 0.7.0 — 2026-12-31

Needs the database update in `03_v070.sql` first.

### Added
- Edit any title: name, kind, genre, format, shelf, edition, box set and description. Marks, tags, loans, barcodes and dates stay attached. You can also remove a copy or a whole title, with Undo.
- "Do I own this?" checks a scan or a typed name against your collection without adding or linking anything. Shortcut: `#own`.
- Leftovers: what still needs a barcode, shelf, genre or loan details, with barcode progress for each shelf. Titles with no shelf can be filed many at a time.
- Stats: totals, formats, genres, shelves and who borrows most.
- Watch history: log the dates you watched or played something, and skip recent ones on the wheel. Only you see your dates.
- Weekly backups inside the database. The last 8 are kept, and you can put one back from Settings → Manage.

### Fixed
- A change made while the previous one was still being sent could be lost.

## 0.6.9 — 2026-12-31

### Added
- Franchises: titles from the same world share tag ideas across movies, shows, games and anything added later. Tags about the world carry over; tags about how a game plays don't.
- Tag in bulk by franchise: pick several tags and add them to the whole franchise at once.
- "Part of" on each title's page, to set or fix its franchise. A new title joins by itself when its name starts with one you have.

## 0.6.8 — 2026-12-31

### Added
- Tag in bulk: pick a tag, see every movie, show and game it might fit, untick what doesn't belong, and tag the rest at once. Undo takes them all back off.
- Tag ideas from titles, descriptions, genres and keywords. Movie and show keywords come from TMDB once its key is set up, and each title is only looked up once.
- "Ideas for this one" when tagging a single title, with tags you already use first.

## 0.6.7 — 2026-12-31

### Changed
- Tag your shelf: Previous and Next sit right under the tag box and stay put. The tags on a title, and all your other tags, are below them.
- The tag box finds tags you already use as you type, or makes a new one.
- All your other tags are listed, most used first, instead of only 24.
- Titles go in the same order as the library, ignoring "The".

### Fixed
- Previous goes back to the title you were just on, even if you marked it.
- Marking a title no longer clears what you were typing.

## 0.6.6 — 2026-12-31

### Added
- Game collections on the wheel: it lands on a real game, then says which collection it's in and which shelf. Each collection keeps one spot, with a different game picked each time.
- What's inside: list the games in a collection, and mark each one played on its own. Suggested lists wait for you to check them before anything is saved.
- Search finds a game by the collection it's in.

### Fixed
- Lending one film from a box set now takes the whole set out, and bringing any of them back returns the set. A film you also own by itself stays on the shelf.

## 0.6.5 — 2026-12-30

### Added
- A new collection starts with one big button: Scan your first title.
- Scan my shelf adds new titles with one tap, and links the ones you already have. The camera stays open, and Undo fixes a mistake.
- Pick or name a shelf while scanning. New titles go on it, titles with no shelf get filed there, and a title listed on another shelf only moves if you say so.
- Genres and descriptions for new movies and shows, filled in from TMDB. Titles it isn't sure about stay blank, and you can pick a genre by hand.
- Games can have a shelf.

### Changed
- Scanning a new title from the Library adds it with one tap. "Fix it first" opens the full form.

## 0.6.4 — 2026-12-30

### Added
- Browse the whole library. Find now lists every title, with a strip of letters to jump to, filters for shelf and "No barcode yet", and sorting by title, shelf or format.
- Opening a title with no barcode offers to scan it. Working through the "No barcode yet" list, it then offers the next one.
- Scanning a barcode that belongs to another title asks before moving it.

### Changed
- One barcode covers every film in a box set, so linking one clears the rest.
- Going back from a title returns you to the same spot in the list.
- The name box for lending uses the full width.

## 0.6.3 — 2026-12-30

### Added
- 🏷️ Scan my shelf, in the Library: the camera stays open while you link one case after another. Pick a shelf to choose from its titles, undo a wrong link, and set new titles aside to add at the end.

### Changed
- A scan now leads to one question. If the lookup's name matches a title you own: "Is this yours?" If it isn't on your shelf: "This looks new." If the lookup doesn't know it: "Which title is this?" You answer once per case; after that, scanning opens the title.

### Fixed
- The Add form no longer shows when it should be closed.

## 0.6.2 — 2026-12-30

### Security
- The title list is no longer in the page. Collections load from the database, and only for people who belong to them. Signed out, the app shows no titles.
- A new person's own collection starts empty.

### Added
- Invite people by text message or a shared link. The link asks them to sign in, then to tap Join.
- See who can view your collection. The owner can remove someone, which also cancels old invites.
- Belong to more than one collection and switch between them.

### Changed
- Signed out, the lobby's buttons lead to sign-in.
- The link to the old spreadsheet is gone; use the download in Your collection.

### Fixed
- The account window no longer refreshes over something you're typing.

## 0.6.1 — 2026-12-30

### Fixed
- Leaving the app to read the sign-in email no longer loses your place. The app reopens on the code screen for as long as the code works.
- Asking for a second code too soon takes you to the code screen instead of leaving you stuck.

### Added
- "I already have a code" on the sign-in screen.

## 0.6.0 — 2026-12-30

Stage 1: the collection moves into the database. Until the two Supabase values are filled in, the app works exactly as 0.5.1 did.

### Added
- Sign in with a 6-digit email code, from Settings or the lobby. No password.
- Start a collection, or join one with an invite code. Each person keeps their own seen, nostalgic and tag marks.
- One-time import of titles, games, digital library, Arcade1Up games, shelves, marks, loans, barcodes, holiday tags and holiday episodes. It all goes in or none of it does, then the app reads it back and compares the counts.
- A second device can add its own marks, loans and barcodes to the shared collection.
- Sync between devices: on opening, after each change, and once a minute while the app is open. Changes made with no signal wait on the device and send later.
- Loan start dates: set one when you lend, or fix it later. A blank date means "not sure".
- Barcode lookup through our own server function, with the edition filled in. Each barcode is looked up once and remembered.
- Download the whole collection as a spreadsheet, with a reminder after a week.
- Support for a separate test page (`test.html`) with its own project and its own saved data.
- `02_stage1.sql`: longer editions, loans without a start date, the import function, and a barcode cache only the server can write to.

### Changed
- Signed in, the title list comes from the database, and the spreadsheet links and CSV loading are hidden.
- Removing a title you added archives it in the database instead of deleting it.

### Security
- The app refuses to run with a Supabase secret key pasted into it.
- Signed-in users can no longer write to the shared barcode cache.

### Fixed
- Stray `#` in looked-up titles ("Buddy#s") becomes an apostrophe.

## 0.5.1 — 2026-12-24

### Added
- A ⚙️ Settings button in the lobby's top corner.

### Fixed
- The lobby fits on one phone screen: a tighter sign, slimmer buttons, My mood and Surprise me side by side, and the bottom links on one row.
- The lobby no longer scrolls or bounces from the searchlight sweep.
- The reel page on phones: a slimmer header with icon buttons (Lobby, Tags, Library, Spreadsheet), shorter reel rows and a smaller TV and arcade cabinet, so the reel and the Spin button fit on one screen.
- The library's status filter reads "In or out" so it isn't cut off on phones.

## 0.5.0 — 2026-12-24

### Added
- Scenes for each mode: a movie theater with curtains and seats, a living-room TV with antennas and knobs, and a neon arcade cabinet with a marquee and control panel. Small animated touches replace the chasing bulbs around the reel.
- Holidays split out of "Holiday": Christmas, Halloween, Thanksgiving, New Year's, Valentine's Day, St. Patrick's Day, Easter, Fourth of July and Groundhog Day, with one-tap "Just Christmas" style buttons in Settings → Genres.
- Holiday-set movies tagged. A title can count for more than one holiday.
- Holiday episodes inside shows, which spin only in holiday-only mode.
- Quote questions in the mood quiz (16 lines from movies and games), one per quiz, with a small boost for the quoted title if you own it. The pool is now 40 questions.
- The mood's genres show in the results window.
- Surprise me can land a one-pick jackpot (1 in 20) or a dud (1 in 20).
- The red-carpet look on the reel page: night palette, camera flashes when the reel lands.
- Lobby searchlights rise from the bottom like a premiere, with camera flashes and a red carpet.
- Version number and a "What's new" link at the bottom of Settings.

### Changed
- Tapping 🔮 My mood while a mood is on turns it off; the next tap starts a fresh quiz.
- The "Mood on" line under Spin was removed.
- The tagline reads "Can't decide? Let the wheel pick."
- "Tonight's feature" was removed from the lobby sign.

### Fixed
- Searchlights freezing after returning to the lobby (Safari).
- Curtain tiebacks now sway with the curtains.

## 0.4.0 — 2026-12-23

### Added
- 📚 Library: search every title, lend and check titles back in, an "Out" list grouped by borrower, and loan history.
- Barcode scanning with the camera, barcode lookup for new titles, linking barcodes to titles you own, and adding titles by scan or by hand.
- Library backup and restore.
- The mood quiz pops up over the lobby.

## 0.3.0 — December 2026

### Added
- Layout cleanup: fold-up sections, a ⚙️ Settings window holding sound, epilepsy-safe mode and every filter, and Tag your shelf in its own window.
- 🔮 My mood button under Spin, and the mood quiz drawing from a pool of questions.
- The results window pops up as its own prize window after each spin.
- Epilepsy-safe mode (off by default) that stops lights and animations.
- Neon "Shelf Roulette" sign with one flickering letter, matched across pages.

## 0.2.0 — December 2026

### Added
- The lobby landing page with doors for movies, shows and games, a marquee sign and animated lights.
- Clapperboard icon for home screens.
- Hosting on GitHub Pages, reading the collection from CSV files.
- Seen, nostalgic and tag tracking, in the app and the spreadsheet.
- The mood quiz.
- The digital library (Movies Anywhere, Amazon, Fandango) and TV shows.

## 0.1.0 — December 2026

### Added
- The roulette reel with a strength meter, jackpots and duds, sounds and a cooldown so recent picks sit out.
- Format and genre filters, shelf locations and descriptions for each title.
