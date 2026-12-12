# Normalization: UNF → 1NF → 2NF → 3NF (`busFareTrack`)

To demonstrate step-by-step normalization from a denormalized fare-and-stop record using real rows from our Kigali GTFS dataset, consider a combined operational view (`FARE_STOP_EXTRACT`) linking fare rules, routes, stops, and stop sequences.

## UNF (Unnormalized Form)
In UNF, a single route/fare record can carry repeating stop/sequence entries or unparsed route descriptions.

| fare_id | price | currency | route_id | route_short_name | route_desc | stop_events (repeating group) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 0 | 220 | RWF | 101 | 101 | Remera Taxi Park-Sonatubes-Rwandex-CBD | `(seq 1: 24626187 campkigali @ 19:59:46), (seq 2: 24626202 chuk @ 20:03:01)` |
| 1 | 517 | RWF | 102 | 102 | Kabuga-Mulindi-Remera-Sonatubes-Rwandex Nyabugogo Taxi Park | `(seq 1: 24626187 campkigali @ 19:59:46), (seq 3: 24626203 Unknown @ 20:05:51)` |
| 2 | 341 | RWF | 103 | 103 | Rubilizi-Kabeza-Remera-Sonatubes-Rwandex-CBD | `(seq 4: 24626204 city market @ 20:07:35)` |

* **Step to 1NF:** Split repeating stop events into individual atomic rows with single-valued attributes and a composite key (`fare_id`, `route_id`, `stop_id`, `stop_sequence`).

---

## 1NF (First Normal Form)
Every column holds atomic values and there are no repeating groups.

| fare_id | route_id | stop_id | stop_sequence | price | currency | route_short_name | stop_name | stop_lat | stop_lon | arrival_time |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 0 | 101 | 24626187 | 1 | 220 | RWF | 101 | campkigali | -1.943460 | 30.057250 | 19:59:46 |
| 0 | 101 | 24626202 | 2 | 220 | RWF | 101 | chuk | -1.941428 | 30.058161 | 20:03:01 |
| 1 | 102 | 24626203 | 3 | 517 | RWF | 102 | Unknown | -1.943847 | 30.061545 | 20:05:51 |
| 2 | 103 | 24626204 | 4 | 341 | RWF | 103 | city market | -1.944546 | 30.062020 | 20:07:35 |

* **Step to 2NF:** Remove partial dependencies where non-key columns depend on only part of the composite key rather than the whole combination.

---

## 2NF (Second Normal Form)
Attributes depending only on `fare_id`, only on `route_id`, or only on `stop_id` move into their own tables, while attributes tied to the relationship/sequence remain in junction/event tables.

* **`FARES` (`fare_id` PK):** `price`, `currency_type`, `payment_method`, `transfers`, `agency_id` — *removed partial dependency on `fare_id`.*
* **`ROUTES` (`route_id` PK):** `agency_id`, `route_short_name`, `route_long_name`, `route_type`, `route_desc` — *removed partial dependency on `route_id`.*
* **`STOPS` (`stop_id` PK):** `stop_name`, `stop_lat`, `stop_lon` — *removed partial dependency on `stop_id`.*
* **`ROUTE_FARES` (`fare_id` PK/FK, `route_id` PK/FK):** resolves the many-to-many relationship between fares and routes.
* **`STOP_TIMES` (`trip_id` PK/FK, `stop_sequence` PK):** `stop_id` (FK), `arrival_time`, `departure_time`.

| fare_id | price | currency_type | route_id | route_short_name | stop_id | stop_name | stop_lat | stop_lon |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 0 | 220 | RWF | 101 | 101 | 24626187 | campkigali | -1.943460 | 30.057250 |
| 1 | 517 | RWF | 102 | 102 | 24626202 | chuk | -1.941428 | 30.058161 |
| 2 | 341 | RWF | 103 | 103 | 24626203 | Unknown | -1.943847 | 30.061545 |
| 3 | 363 | RWF | 103 | 103 | 24626204 | city market | -1.944546 | 30.062020 |

* **Step to 3NF:** Remove transitive dependencies where a non-key attribute depends on another non-key attribute rather than directly on the primary key.

---

## 3NF (Third Normal Form)
Every non-key attribute depends solely on its table's primary key (`PK`), with no transitive dependencies.

* **`AGENCIES` (`agency_id` PK):** `agency_name`, `agency_url`, `agency_timezone` (if expanded from `agency.txt`) — *isolates agency attributes referenced by `agency_id`.*
* **`ROUTES` (`route_id` PK):** `agency_id` (FK), `route_short_name`, `route_long_name`, `route_type`, `route_desc`.
* **`STOPS` (`stop_id` PK):** `stop_name`, `stop_lat`, `stop_lon`.
* **`FARE_ATTRIBUTES` (`fare_id` PK):** `price`, `currency_type`, `payment_method`, `transfers`, `agency_id` (FK).
* **`FARE_RULES` (`fare_id` PK/FK, `route_id` PK/FK):** maps valid fares to routes.
* **`TRIPS` (`trip_id` PK):** `route_id` (FK), `service_id`, `direction_id` (from `trips.txt`).
* **`STOP_TIMES` (`trip_id` PK/FK, `stop_sequence` PK):** `stop_id` (FK), `arrival_time`, `departure_time`.

---

## Raw Field Mapping & Phase IV Cleaning Checklist
| Raw File & Column | Target Table.Column | Required / Unique | Phase IV Conversion & Cleaning Note |
| :--- | :--- | :--- | :--- |
| `routes.txt`: `route_id` | `ROUTES.route_id` | Required, Unique (PK) | Convert text to integer/number; trim whitespace |
| `routes.txt`: `agency_id` | `ROUTES.agency_id` | Required (FK) | Convert to number; verify parent agency exists |
| `routes.txt`: `route_short_name` | `ROUTES.route_short_name` | Required | Trim spaces; standardize text casing |
| `routes.txt`: `route_long_name` | `ROUTES.route_long_name` | Required | Trim spaces |
| `routes.txt`: `route_type` | `ROUTES.route_type` | Required | Convert to number; validate allowed bus/transit codes |
| `routes.txt`: `route_desc` | `ROUTES.route_desc` | Optional | Replace newlines with `" - "`; trim spaces |
| `stops.txt`: `stop_id` | `STOPS.stop_id` | Required, Unique (PK) | Convert to number; check for duplicates |
| `stops.txt`: `stop_name` | `STOPS.stop_name` | Required | Trim spaces; normalize casing; flag/handle `"Unknown"` |
| `stops.txt`: `stop_lat`, `stop_lon` | `STOPS.stop_lat`, `STOPS.stop_lon` | Required | Convert text to decimal/number; validate latitude/longitude ranges |
| `fare_attributes.txt`: `fare_id` | `FARE_ATTRIBUTES.fare_id` | Required, Unique (PK) | Convert to number |
| `fare_attributes.txt`: `price` | `FARE_ATTRIBUTES.price` | Required | Convert text to numeric currency amount; enforce `> 0` |
| `fare_attributes.txt`: `currency_type` | `FARE_ATTRIBUTES.currency_type` | Required | Trim & uppercase (e.g., `RWF`); enforce allowed currency |
| `fare_attributes.txt`: `payment_method`, `transfers` | `FARE_ATTRIBUTES.payment_method`, `transfers` | Required | Convert text to integer codes; enforce valid domain values |
| `fare_rules.txt`: `fare_id`, `route_id` | `FARE_RULES.fare_id`, `FARE_RULES.route_id` | Required (Composite PK/FK) | Convert to numbers; ensure both parent `fare_id` and `route_id` exist |
| `stop_times.txt`: `trip_id`, `stop_sequence` | `STOP_TIMES.trip_id`, `STOP_TIMES.stop_sequence` | Required (Composite PK) | Convert to numbers; enforce `stop_sequence > 0` |
| `stop_times.txt`: `stop_id` | `STOP_TIMES.stop_id` | Required (FK) | Convert to number; link to `STOPS.stop_id` |
| `stop_times.txt`: `arrival_time`, `departure_time` | `STOP_TIMES.arrival_time`, `STOP_TIMES.departure_time` | Required | Parse and validate time format (`HH:MI:SS`) |

---

## Additions made in Phase IV (completing the field mapping)
The mapping above covered five of the nine loaded files. The rest, plus the files that are not loaded:

| Raw File & Column | Target Table.Column | Required / Unique | Conversion / Cleaning note |
| :--- | :--- | :--- | :--- |
| `agency.txt`: `agency_id`, `agency_name` | `AGENCY.agency_id`, `agency_name` | PK / Unique | text -> NUMBER; trim |
| `agency.txt`: `agency_url`, `agency_timezone` | `AGENCY.agency_url`, `agency_timezone` | Optional / Required (DEFAULT) | blank url stays NULL; blank timezone -> `Africa/Kigali` (3 rows) |
| `calendar.txt`: `service_id`, `monday`..`sunday` | `CALENDAR.service_id`, day flags | PK / Required | text -> NUMBER (0/1) |
| `calendar.txt`: `start_date`, `end_date` | `CALENDAR.start_date`, `end_date` | Required | text `YYYYMMDD` -> DATE |
| `calendar_dates.txt` (all columns) | not loaded | - | file has no rows |
| `trips.txt`: `trip_id`, `route_id`, `service_id`, `direction_id` | `TRIPS.*` | PK / FK / FK / Required | text -> NUMBER; check parents exist |
| `trips.txt`: `shape_id` | `TRIPS.shape_id` | Optional | text -> NUMBER; no FK because shapes are not loaded |
| `frequencies.txt`: `trip_id`, `start_time`, `end_time`, `headway_secs` | `FREQUENCIES.*` | PK(trip_id,start_time) | times stay `HH:MI:SS` text; headway text -> NUMBER |
| `shapes.txt` (all columns) | **dropped** | - | 135,640 map points only draw the route line; no business question needs them |
| `stops.txt`: `stop_name` | `STOPS.stop_name`, `STOPS.is_named` | Required | "Unknown" -> "Unnamed stop <id>" with `is_named = 'N'`; others Initcap |

**Correction to the 3NF section:** the real feed has `trips.service_id` -> `CALENDAR` (needed because trips follow weekday/weekend patterns) and `frequencies.txt`, so the final model has 9 GTFS tables, not 7. The simulated operational tables (`VEHICLES`, `TRIP_RUNS`, `FARE_TRANSACTIONS`) were added in Phase IV: `TRIP_RUNS` exists because one scheduled trip runs on many dates with different buses (removing a partial dependency that would appear if run date and bus were stored in `TRIPS`).
