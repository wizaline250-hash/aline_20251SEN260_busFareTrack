# Dataset Card — Kigali GTFS Transit & Fare Feed (`busFareTrack`)

## Overview
* **Source Link:** https://gitlab.com/digitaltransport/data/africa/kigali/-/raw/main/GTFS%20Datasets/Kigali_GTFS.zip?ref_type=heads&inline=false (Catalog entry: https://mobilitydatabase.org/feeds/gtfs/mdb-1961)
* **Licence:** Open transit data / educational and research use (verify exact feed license metadata in the GTFS package/catalog)
* **Format & Size:** Comma-separated GTFS text files (`.txt` / CSV format) stored untouched in `data/raw/` (`stops.txt` ~116 KB, `stop_times.txt` ~102 KB, `routes.txt` ~5 KB, `fare_attributes.txt` ~1 KB, `fare_rules.txt` ~1 KB, `trips.txt` ~6 KB)
* **Date Collected:** December 2026
* **Privacy & Anonymisation:** Transit schedule, stop location, route, and fare records contain no personal passenger names, phone numbers, or national IDs.

## What One Record Represents
* **`routes.txt`:** One bus service route in Kigali (e.g., `101` — `KBS - Zone I - 101`, `Remera Taxi Park-Sonatubes-Rwandex-CBD`).
* **`stops.txt`:** One physical bus stop/station with latitude and longitude coordinates (e.g., `campkigali`, `chuk`, `city market`).
* **`fare_attributes.txt`:** One fare tier/pricing rule in `RWF` (`price`, `currency_type`, `payment_method`, `transfers`, `agency_id`).
* **`fare_rules.txt`:** A mapping linking a `fare_id` to a `route_id` (showing which fare applies to which route).
* **`stop_times.txt`:** One scheduled stop event along a specific `trip_id` at a given `stop_sequence` with arrival and departure times.

## Data Quality Audit (Before Cleaning — Raw Files Untouched)
> Note: Replace placeholder counts below with exact counts from your script/query over `data/raw/`. Do not modify raw files in `data/raw/`.

* **Placeholder / Unknown Stop Names (`stops.txt`):** Rows where `stop_name` is `"Unknown"` (e.g., `stop_id` `24626203`) — *count to verify from `stops.txt`*.
* **Inconsistent Casing & Formatting (`stops.txt` / `routes.txt`):** Lowercase stop names (`campkigali`, `chuk`, `city market`) vs. title/mixed case, and multi-line/missing-hyphen strings in `route_desc` (e.g., `"Kabuga-Mulindi-Remera-Sonatubes-Rwandex\nNyabugogo Taxi Park"`).
* **Missing / Null Values:** Any blank fields in optional attributes (`route_desc`, `agency_id`, etc.) — *count to verify per file*.
* **Duplicate Rows / Unreferenced IDs:** Check for duplicate records or `route_id` values in `fare_rules.txt` (such as `112`) vs. `routes.txt` — *count to verify*.
* **Data Type Formatting:** Numeric IDs, coordinates (`stop_lat`, `stop_lon`), prices (`price`), sequences (`stop_sequence`), and times (`arrival_time`, `departure_time`) read as text strings in flat files and require type casting/validation in Phase IV.