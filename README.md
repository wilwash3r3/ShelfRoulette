# Shelf Roulette

A slot-machine picker for movie night, show night or game night, built from my own shelf. It also tracks loans, scans barcodes, and stays in sync between devices.

**Live app:** https://wilwash3r3.github.io/ShelfRoulette/

## How it fits together

| Piece | What it does |
| --- | --- |
| `index.html` | The whole app: lobby, reel, mood quiz, library, scanner, sign-in |
| Supabase (Postgres database) | The master copy of the collection, once it has been imported |
| `01_setup.sql`, `02_stage1.sql`, `03_v070.sql` | Build the database and its privacy rules. Run in that order |
| `upc-lookup.ts` | Server function that looks up barcodes |
| `title-info.ts` | Server function that gets genres from TMDB |
| `CHANGELOG.md` | What changed in each version |

The app works from a copy saved on the device, so it opens fast and works with no signal. Changes are sent when there's a connection.

## Setting up the database

1. In Supabase, open **SQL Editor → New query**. Run `01_setup.sql`, then `02_stage1.sql`, then `03_v070.sql`. All are safe to run again; if you re-run one, re-run the ones after it.
2. Open **Edge Functions**, create a function named `upc-lookup`, paste in `upc-lookup.ts` and deploy it. Turn **Verify JWT** off for it: the function checks the sign-in itself. There are no keys to paste.
   Do the same with `title-info` and `title-info.ts`. For genres, get a free API key from themoviedb.org and add it under **Edge Functions → Secrets** as `TMDB_KEY`. Without it, genres are left blank.
3. Near the top of the script in `index.html`, set `SUPABASE` to your own project's URL and publishable key.
4. Open the app, then **Sign in → Start a collection**. It starts empty; add titles in the Library by scanning or typing. To bring in a spreadsheet, load its CSV under **Settings → Update the title list** before signing in.
5. On every other device, sign in with the same email.

**Never put the secret key (`sb_secret_…` or `service_role`) in `index.html` or this repository.** The publishable key is made to be public; the database's privacy rules are what protect the data.

### Optional test page

Create a second Supabase project, run both scripts there, fill in `SUPABASE_TEST` in `index.html`, and upload the same file a second time as `test.html`. The test page keeps separate saved data and never uses the real project.

## Home-screen shortcuts

Open an address, then **Share → Add to Home Screen**.

| Address ends with | Opens |
| --- | --- |
| `#quiz` | The mood quiz |
| `#movie`, `#show`, `#game` | The reel, set to that kind |
| `#surprise` | A random spin of anything |
| `#library`, `#scan` | The library, or its Add tab |
| `#own` | "Do I own this?" |
| `#signin` | Your collection and account |
| `#join=CODE` | An invitation to a collection |

## Privacy

- Signed-out visitors can read nothing in the database. Signed-in people see only collections they belong to, and only their own marks.
- Nobody can see a collection without being invited. Invite links work until the owner cancels them, and anyone who joins can see and change the whole collection. The owner can remove people.
- Barcode lookups send only the barcode number to upcitemdb.com. Genre lookups send only the title and year to TMDB.
- No titles, loans or names are stored in this repository or in the page.

## Backups

**Settings → Manage → Download as a spreadsheet** saves everything except past loans. The app reminds you after a week. The file contains borrower names, so don't upload it here.
