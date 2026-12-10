# BusFareTrack: Public Bus Trip and Fare/Revenue Monitor

**Student:** Uwimana Aline  
**ID:** 20251SEN260  
**Course:** INSY 8311 Database Development with PL/SQL (AUCA)  
**Instructor:** Eric Maniraguha  
**Repository:** `aline_20251SEN260_busFareTrack`

---

## Problem Statement
Public bus operators collect fares from many buses, routes, and trips every day. When fare records are scattered or checked by hand, money goes missing without anyone noticing and managers cannot see how much was actually collected. Reports on Kigali's bus reform describe this: old fare collection caused revenue leakage and limited visibility of collected money. **BusFareTrack** is an Oracle database that records every trip and fare transaction, calculates revenue per route and bus, and flags unusual revenue automatically.

---

## Objectives
**Main objective:** Build an Oracle PL/SQL database that monitors public bus trips and fare revenue and helps detect revenue leakage.

**Specific objectives:**
1. Design a 3NF schema for operators, routes, vehicles, trips, and fare transactions.
2. Load and validate a real public dataset of bus fare validations.
3. Use PL/SQL procedures, functions, cursors, and packages to record fares and calculate daily revenue.
4. Use triggers and an audit log to block invalid or altered fare records and keep a trace of every change.
5. Provide an Oracle APEX dashboard connected to the database for route revenue and alerts.

---

## Data Source & Limitations
* **Dataset:** Salvador Unified Network for Transport (`suntdataset` v0.1.3): smart-card fare validations and GTFS routes, stops, and trips (`https://pypi.org/project/suntdataset/0.1.3/`).
* **Licence:** To be confirmed before loading (must allow educational use).
* **Privacy:** Card IDs are anonymized (`card_hash`); no personal data is loaded.
* **Limitation:** The source dataset is not from Rwanda because Kigali fare data is not public. The schema and business rules model the Kigali smartcard (Tap&Go) and RURA fare-monitoring context.

---

## Innovation
**Option:** Analytics dashboard. **Tool:** Oracle APEX, connected live to the Oracle database. It shows revenue by route and day, trips per bus, and open revenue alerts. Business rules stay in PL/SQL.

---

## Environment & Database Architecture

| Parameter | Value |
| :--- | :--- |
| **Database Engine** | Oracle Database 19c Enterprise Edition (Multitenant PDB) |
| **Pluggable Database (PDB)** | `b_20251sen260_aline_bft_db` |
| **Schema Owner / Admin** | `ALINE_ADMIN` |
| **Data Tablespace** | `BFT_DATA` |
| **Index Tablespace** | `BFT_IDX` |
| **Temporary Tablespace** | `BFT_TEMP` |
| **EM Express URL** | `https://localhost:5560/em` |

---

## Core Tables (`BFT_DATA`)

| Table | Purpose |
| :--- | :--- |
| `OPERATORS` | Bus companies and transit operators |
| `ROUTES` | Bus lines with direction, corridor details, and base fare |
| `VEHICLES` | Buses and their assigned operator and operational status |
| `TRIPS` | Each scheduled or completed trip on a route and vehicle |
| `FARE_TRANSACTIONS` | Each fare validation (`card_hash`, timestamp, trip, amount) |
| `DAILY_REVENUE` | Aggregated revenue totals per route, vehicle, and day |
| `REVENUE_ALERTS` | Flags raised when actual revenue falls below expected revenue |
| `AUDIT_LOG` | Immutable record of who tried what, when, and whether it was allowed |

---

## Planned PL/SQL Features (`bus_revenue_pkg` & Triggers)
* **Procedures:** `record_fare` (validates and inserts a fare transaction), `close_day` (aggregates and closes daily revenue).
* **Functions:** `get_route_revenue`, `get_expected_revenue`.
* **Cursors:** Iterate over the day's trips to compare actual vs. expected revenue and raise entries in `REVENUE_ALERTS`.
* **Package:** `bus_revenue_pkg` groups the procedures and functions above.
* **Triggers:** Block fares on buses not in active service; block changes to fares of a closed day; log every attempt (allowed or blocked) to `AUDIT_LOG`.
* **Exceptions:** Custom PL/SQL exceptions (`PRAGMA EXCEPTION_INIT`) for unknown vehicle, closed day, and invalid fare amount.

---

## Repository Structure

```text
aline_20251SEN260_busFareTrack/
├── README.md
├── docs/
│   ├── data_dictionary.md
│   ├── research/              # Research log
│   ├── proposal/              # 2-page proposal
│   └── presentation/          # Presentation slides
├── data/                      # SUNT / GTFS sample dataset files
├── database/
│   ├── ddl/                   # Tables (BFT_DATA), constraints, indexes (BFT_IDX), views
│   ├── dml/                   # Staging, cleaning, and load scripts
│   ├── plsql/                 # bus_revenue_pkg specification, body, and audit/guard triggers
│   ├── backup/                # ARCHIVELOG check, RMAN backup, and recovery scripts
│   └── tests/                 # Constraint, trigger, and package unit tests
├── queries/                   # Revenue, leakage alert, and route analytics SQL
└── screenshots/               # Verification and execution screenshots