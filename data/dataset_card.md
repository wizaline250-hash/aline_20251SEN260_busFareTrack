# Dataset Card - Kigali GTFS transit feed (busFareTrack)

## 1. Source
| Item | Value |
|---|---|
| Source link | https://gitlab.com/digitaltransport/data/africa/kigali/-/raw/main/GTFS%20Datasets/Kigali_GTFS.zip (catalog entry: https://mobilitydatabase.org/feeds/gtfs/mdb-1961) |
| Licence | Open transit data for educational/research use. **Confirm the exact licence text on the catalog page and paste it here before you submit.** |
| Format | GTFS text files (comma-separated, CR+LF line ends, UTF-8) stored untouched in `data/raw/Kigali_GTFS/` |
| Size | 11 files; 5,826 records in the 9 files that are loaded, plus 135,640 shape points (not loaded) |
| Date collected | December 2026 |
| Personal data | None. The feed holds routes, stops, timetables and fare tiers only. |
| What one record represents | `routes`: one bus route; `stops`: one physical stop with coordinates; `trips`: one scheduled journey of a route in one direction; `stop_times`: one scheduled stop event of a trip; `fare_attributes`: one fare tier in RWF; `fare_rules`: one "this fare applies to this route" link; `frequencies`: one headway window of a trip; `agency`: one operator; `calendar`: one weekday/weekend service pattern. |

> `git status` shows the raw files as "modified" only because Windows changed the line endings (CRLF). With whitespace ignored there are **no content changes**.

## 2. Raw record counts
| File | Records | File | Records |
|---|---|---|---|
| agency.txt | 3 | stops.txt | 2,607 |
| calendar.txt | 2 | stop_times.txt | 2,608 |
| calendar_dates.txt | 0 (header only) | trips.txt | 220 |
| fare_attributes.txt | 49 | frequencies.txt | 220 |
| fare_rules.txt | 62 | shapes.txt | 135,640 (220 shapes) |
| routes.txt | 55 | | |

## 3. Data quality audit (counts measured on the untouched raw files - nothing fixed yet)
| # | Check | Count |
|---|---|---|
| 1 | Stops whose name is the placeholder "Unknown" (`stops.txt`) | **1,749 of 2,607 (67.1 %)** |
| 2 | Named stops (858) that need case clean-up (lower-case or mixed-case names; about 723 rows change to Initcap) | ~723 |
| 3 | Stop names written in more than one spelling (case variants of the same name) | 65 names (539 distinct raw spellings -> 457 after case-insensitive merge) |
| 4 | Stops that share exactly the same coordinates with another stop | 231 |
| 5 | `route_desc` values containing a line break | 14 (10 more contain non-ASCII characters) |
| 6 | `route_desc` blank | 2 of 55 |
| 7 | `fare_rules` rows pointing to a route that is not in `routes.txt` (110, 120, 121, 122, 210, 307, 323, 405, 407) | **9 of 62** |
| 8 | Routes that have no fare rule at all | 2 of 55 |
| 9 | `agency_url` and `agency_timezone` blank | 3 of 3 each |
| 10 | `fare_attributes.payment_method` = 0 and `transfers` = 0 for every row (no variation) | 49 of 49 |
| 11 | Prices stored as text in the flat file (to convert to NUMBER) | 49 of 49 |
| 12 | `calendar` service periods already expired (25-Feb-2019 to 25-Feb-2021) | 2 of 2 |
| 13 | `calendar_dates.txt` has no exception rows | 0 rows |
| 14 | `stop_times` where departure differs from arrival | 85 of 2,608 |
| 15 | Duplicate rows / duplicate primary keys in any loaded file | 0 |
| 16 | Dates stored as text `YYYYMMDD` (calendar) and times as text `HH:MI:SS` (stop_times, frequencies) | 2 + 2,608 + 220 values |
| 17 | `shapes.txt` points not used by the model (documented as dropped) | 135,640 |

## 4. Simulated operational data (not part of the downloaded feed)
Kigali smart-card validations are not public, so `data/synthetic/generate_operational_data.py` (seed 260) builds **24 vehicles, 360 trip runs and 5,480 fare validations** on top of the real timetable. It is labelled *simulated* everywhere (README, data dictionary). Dirty values were injected on purpose so Phase IV cleaning has real work: 20 duplicate taps, 15 channel spelling variants (`Tap&Go`, `TAP AND GO`, trailing space) and 10 padded card hashes. Card ids are SHA-256 fragments, never real card numbers.

## 5. Cleaning plan (Phase IV, `database/dml/06_clean.sql`)
Every step writes the number of rows it changed to `CLEANING_LOG`; compare your actual log with the counts above. Rows that cannot be loaded (the 9 orphan fare rules) go to `STG_REJECTS` instead of being deleted silently.
