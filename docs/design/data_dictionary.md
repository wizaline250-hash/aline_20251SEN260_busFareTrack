# Logical Data Dictionary (`busFareTrack` — Phase II)
> Note: Oracle data types and sizes are intentionally omitted in Phase II and will be added in Phase IV.

## 1. `ROUTES`
* **Purpose:** Stores each bus route operated in the transit network.
* **3NF & Keys:** `route_id` is the primary key; all columns describe the route itself without repeating stop lists or fare amounts.

| Column | Required / Unique | Meaning & Why It Exists |
| :--- | :--- | :--- |
| `route_id` | Required, Unique (PK) | Unique identifier for each bus route from `routes.txt`. |
| `agency_id` | Required (FK) | Identifies the transit operator/agency managing the route. |
| `route_short_name` | Required | Short route code (e.g., `101`, `102`, `103`) displayed to passengers and drivers. |
| `route_long_name` | Required | Full descriptive route title (e.g., `KBS - Zone I - 101`). |
| `route_type` | Required | Identifies the mode of transit service (e.g., bus service type code). |
| `route_desc` | Optional | Corridor/stage summary (e.g., `Remera Taxi Park-Sonatubes-Rwandex-CBD`) to help identify stops along the path. |

## 2. `STOPS`
* **Purpose:** Stores physical bus stops/boarding points and their geographic coordinates.
* **3NF & Keys:** `stop_id` is the primary key; coordinates and stop labels are stored once per stop.

| Column | Required / Unique | Meaning & Why It Exists |
| :--- | :--- | :--- |
| `stop_id` | Required, Unique (PK) | Unique identifier for each bus stop from `stops.txt`. |
| `stop_name` | Required | Name of the bus stop (e.g., `campkigali`, `chuk`, `city market`) used for rider and operator lookup. |
| `stop_lat` | Required | Latitude coordinate of the stop for mapping and spatial validation. |
| `stop_lon` | Required | Longitude coordinate of the stop for mapping and spatial validation. |

## 3. `FARE_ATTRIBUTES`
* **Purpose:** Stores fare pricing structures, currency, and transfer/payment rules.
* **3NF & Keys:** `fare_id` is the primary key; fare rules are separated from routes so multiple routes can share a fare tier.

| Column | Required / Unique | Meaning & Why It Exists |
| :--- | :--- | :--- |
| `fare_id` | Required, Unique (PK) | Unique identifier for a fare structure from `fare_attributes.txt`. |
| `price` | Required | Fare amount charged for the ticket/ride (e.g., `220`, `517`, `341`, `363`). |
| `currency_type` | Required | Currency code for the fare (e.g., `RWF`). |
| `payment_method` | Required | Code indicating when/how payment is collected (e.g., onboard vs. pre-boarding). |
| `transfers` | Required | Code/rule specifying allowed transfers under this fare. |
| `agency_id` | Required (FK) | Links the fare rule to the issuing transit agency. |

## 4. `FARE_RULES`
* **Purpose:** Resolves the many-to-many relationship between `FARE_ATTRIBUTES` and `ROUTES`.
* **3NF & Keys:** Composite primary key (`fare_id`, `route_id`), with foreign keys to `FARE_ATTRIBUTES` and `ROUTES`.

| Column | Required / Unique | Meaning & Why It Exists |
| :--- | :--- | :--- |
| `fare_id` | Required (PK, FK) | References the fare rule in `FARE_ATTRIBUTES`. |
| `route_id` | Required (PK, FK) | References the bus route in `ROUTES`. |

## 5. `TRIPS`
* **Purpose:** Represents a scheduled journey/trip along a route.
* **3NF & Keys:** `trip_id` is the primary key; `route_id` links each trip to its route.

| Column | Required / Unique | Meaning & Why It Exists |
| :--- | :--- | :--- |
| `trip_id` | Required, Unique (PK) | Unique identifier for a scheduled bus trip from `stop_times.txt` / `trips.txt`. |
| `route_id` | Required (FK) | Identifies which route this trip serves. |

## 6. `STOP_TIMES`
* **Purpose:** Records the ordered sequence of stops and scheduled times for each trip.
* **3NF & Keys:** Composite primary key (`trip_id`, `stop_sequence`); `stop_id` references `STOPS`.

| Column | Required / Unique | Meaning & Why It Exists |
| :--- | :--- | :--- |
| `trip_id` | Required (PK, FK) | References the trip in `TRIPS`. |
| `stop_sequence` | Required (PK) | 1-based order of the stop along the trip (`1`, `2`, `3`, `4`...). |
| `stop_id` | Required (FK) | References the physical stop visited in `STOPS`. |
| `arrival_time` | Required | Scheduled arrival time at the stop (`HH:MI:SS`). |
| `departure_time` | Required | Scheduled departure time from the stop (`HH:MI:SS`). |