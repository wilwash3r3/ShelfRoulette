# Shelf Roulette

A slot-machine picker for movie night, show night or game night, built from my own shelf.
The spreadsheet is the master copy. Three small CSV files on GitHub feed the roulette.

## What goes in the repository

| File | What it is |
| --- | --- |
| `index.html` | The whole app: lobby, reel, mood quiz, tagger, icon |
| `collection.csv` | Movies, shows and box sets (from the spreadsheet's **Web Collection** tab) |
| `games.csv` | Games (from the **Web Games** tab) |
| `digital.csv` | Digital movies and shows (from the **Web Digital** tab) |
| `apple-touch-icon.png`, `icon-192.png`, `icon-512.png`, `icon.svg` | Optional copies of the icon (it's already built into `index.html`) |

When the page opens it reads the three CSV files sitting next to it. If they're missing, it falls back to the list built into the page.

## First-time setup

1. Create a repository on GitHub, for example `shelf-roulette`.
2. Upload `index.html` and the three CSV files (the icon files are optional).
3. **Settings → Pages**: Source "Deploy from a branch", branch `main`, folder `/ (root)`, Save.
4. After a minute or two it's live at `https://<your-user-name>.github.io/ShelfRoulette/`.
5. On each phone or iPad, open that address, then **Share → Add to Home Screen**. It opens full screen with the clapperboard icon.

### Extra home-screen shortcuts (optional)

Add any of these the same way (open it, then **Share → Add to Home Screen**) to jump straight past the lobby:

| Address ends with | Opens |
| --- | --- |
| `/ShelfRoulette/#quiz` | The mood quiz window |
| `/ShelfRoulette/#movie` | The reel, set to movies |
| `/ShelfRoulette/#show` | The reel, set to shows |
| `/ShelfRoulette/#game` | The reel, set to games |
| `/ShelfRoulette/#surprise` | A random spin of anything |
| `/ShelfRoulette/#library` | The library: search, lend and check titles back in |
| `/ShelfRoulette/#scan` | The library's Add tab, ready to scan new titles |

## Updating after you change the spreadsheet

The spreadsheet has three tabs made just for this, at the end: **Web Collection**, **Web Games** and **Web Digital**. They fill themselves from the main tabs and keep only what the roulette needs.

1. In the spreadsheet, open **Web Collection** and download it as CSV. Rename the file to `collection.csv`.
2. Do the same for **Web Games** → `games.csv` and **Web Digital** → `digital.csv`.
3. On GitHub (the website or the GitHub app), open the repository, choose **Add file → Upload files**, drop in the three files, and **Commit**. They replace the old ones.
4. About a minute later every device has the new list the next time it opens Shelf Roulette.

Only upload the **Web** tabs, never a download of the main Collection tab: the main tab has your notes, the adult titles and the home video, which the Web tabs leave out on purpose.

## What the roulette reads from the sheet

- **Location** "Loaned out" (or Condition "Loaned out") keeps a title out of the reel until you change it back.
- **Genre / Genre 2** drive the genre chips and the mood quiz.
- **Seen** (or **Played** for games), **Nostalgic** and **My Tags** drive the "Haven't seen", "Nostalgic only" and tag filters.
- **Description** shows on the result card and in the tagger.

## The library (lending and barcode scanning)

- **📚 Library** (header button, or the lobby link) searches every title, including ones that are loaned out.
- **Lend it** records who has a title and since when; loaned titles drop out of the reel until you tap **It's back on the shelf**. The **Out** tab lists everything that's out, grouped by person.
- **📷 Scan** uses the phone or iPad camera. Link a case's barcode to its title once, and from then on scanning it opens that title straight to Lend / It's back.
- **➕ Add** scans (or takes typed numbers from) a barcode you don't have yet, looks it up at upcitemdb.com (only the barcode number is sent; the free lookup allows about 100 a day), and adds the title to the reel. **Download new titles (CSV)** gives you a list to add to the spreadsheet.
- Loans, barcodes and added titles are saved in the browser on each device. They are **not** in the CSV files, so borrower names never go public. Use **Backup** to save or restore them.
- The camera needs the page to be served over https (GitHub Pages is) and needs permission the first time.

## Privacy

A GitHub Pages site is public on the web, even if the repository is private. Anyone with the address can read `index.html` and the three CSV files: titles, formats, editions, genres, descriptions, shelf locations, loaned-out status and your Seen/Nostalgic/tags. Purchase prices and value estimates, notes, the adult titles and the home video are not in any of these files.

## Where taps are saved

Seen it / Nostalgic / tags that you tap inside the roulette are saved on that device only. To make them stick everywhere, tick them in the spreadsheet and upload fresh CSVs. Filters, recent picks, the cooldown and your mood are also per device.
