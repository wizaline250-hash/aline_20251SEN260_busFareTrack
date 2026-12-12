# busFareTrack Web App (React + Tailwind CSS + Node.js + Express + Oracle)

Sign up / sign in, then create, read, update and delete **vehicles**, **revenue alerts** and (admin only) **fare tiers**, plus a revenue **dashboard** and the **audit log**. It uses the Oracle schema built in Phases III-VI, so the Phase VI weekday/holiday rule and the audit log are visible in the browser.

```
Browser (React, Vite :5173)  --/api-->  Express (:3001)  --node-oracledb-->  Oracle PDB b_20251sen260_aline_bft_db
```

## 1. Prerequisites
* **Node.js 18 or newer** (`node -v`). Oracle Client is **not** needed (node-oracledb thin mode).
* Phases III-VI finished: tables loaded, PL/SQL compiled, and `plsql/security/01_roles_users.sql` run (creates `BFT_EMPLOYEE`).
* The PDB is open and reachable at `localhost:1521/b_20251sen260_aline_bft_db`.

## 2. Database (one new table)
As `ALINE_ADMIN`, from the project folder:
```sql
@database\ddl\05_app_users.sql
```
Expected: `Table created.` and one row `APP_USERS  BFT_DATA`.

## 3. Start the API
```text
cd app\server
copy .env.example .env
```
Open `.env` and set at least `JWT_SECRET` (32+ random characters, command is in the file) and check the two Oracle passwords. Then:
```text
npm install
npm run seed:admin -- "Uwimana Aline" admin@busfaretrack.rw "ChooseAStrongPass1"
npm run dev
```
Expected: `busFareTrack API on http://localhost:3001`. Test: open http://localhost:3001/api/health -> `{"status":"ok"}`.

## 4. Start the web app (second terminal)
```text
cd app\client
npm install
npm run dev
```
Open **http://localhost:5173**. Sign in with the admin account, or use **Sign up** to create an Employee account.

## 5. Roles and the Phase VI rule
| App role | Oracle account used | Can do | Weekday/holiday rule |
|---|---|---|---|
| **EMPLOYEE** (every sign-up) | `BFT_EMPLOYEE` (least privilege) | dashboard; vehicles CRUD; alerts CRUD | **Applies**: on Monday-Friday and public holidays, saving is refused with the message from the database |
| **ADMIN** (created with `seed:admin`) | `ALINE_ADMIN` (owner) | everything above + fare tiers CRUD + audit log | Exempt (still logged) |

To demo the rule on any day: set `TEST_MODE` to `Y` (`UPDATE settings SET setting_value='Y' WHERE setting_key='TEST_MODE'; COMMIT;`), put `TEST_DATE=2026-12-12` (a Saturday) or `2026-12-10` (a Thursday) in `server/.env`, restart the API. Set `TEST_MODE` back to `N` afterwards. Every attempt then appears in the **Audit log** page (admin).

## 6. What each page does (CRUD map)
| Page | Create | Read | Update | Delete | Database object |
|---|---|---|---|---|---|
| Vehicles | Add vehicle | table, search, status filter, paging | Edit | Delete | `VEHICLES` |
| Revenue alerts | New alert | table + filter | Update (status, severity, notes; "Resolved" calls `prc_resolve_alert`) | Delete | `REVENUE_ALERTS` |
| Fare tiers (admin) | Add fare tier | table | Edit (price through `prc_update_tariff`) | Delete (refused if fares used it) | `FARE_ATTRIBUTES` |
| Dashboard | - | totals, 14-day chart, fleet, top routes | - | - | `vw_daily_route_revenue` |
| Audit log (admin) | - | filter ALLOWED/DENIED | - | - | `AUDIT_LOG` |
| Login / Sign up | Sign up -> `APP_USERS` | Login | - | - | `APP_USERS` |

## 7. API summary
| Method and path | Who | Purpose |
|---|---|---|
| `POST /api/auth/signup`, `/login`, `/logout`; `GET /api/auth/me` | public / signed in | accounts and session |
| `GET/POST /api/vehicles`, `GET/PUT/DELETE /api/vehicles/:id` | signed in | vehicles CRUD (`?search=&status=&page=&pageSize=`) |
| `GET/POST /api/alerts`, `PUT/DELETE /api/alerts/:id` | signed in | alerts CRUD (`?status=`) |
| `GET/POST /api/fares`, `PUT/DELETE /api/fares/:id` | ADMIN | fare tiers CRUD |
| `GET /api/lookups`, `GET /api/dashboard` | signed in | dropdown data, dashboard numbers |
| `GET /api/audit?result=&limit=` | ADMIN | audit log |
| `GET /api/health` | public | database connectivity |

## 8. Security built in
* Passwords: bcrypt (cost 12), never stored or logged in clear text; the API never returns the hash.
* Session: JWT in an **httpOnly** cookie (not readable by JavaScript), 2-hour life, `SameSite=Lax`, `Secure` in production.
* The role comes from the database, never from the request body (a sign-up that sends `role: ADMIN` still gets EMPLOYEE).
* **SQL injection:** every value is an Oracle bind variable; no SQL text is built from user input.
* Input validated with Zod on every endpoint; unknown email and wrong password give the same message and similar timing.
* Helmet security headers, rate limit on `/api/auth` (30 attempts per 15 minutes), 50 KB body limit.
* Database errors are translated to clear messages (for example ORA-20100 shows "DENIED: INSERT on VEHICLES is not allowed on weekdays...") and technical details are never sent to the browser.

## 9. Checks you can run without Oracle
```text
cd app\server
npm run check         (error mapping, 11 checks)
npm run check:http    (real routes with a fake database, 14 tests: login, roles, validation, weekday message, 409/403 mapping, injection)
cd ..\client
npm run build         (compiles the React app)
```

## 10. Troubleshooting
| Symptom | Fix |
|---|---|
| `Could not start the API: ORA-01017` | wrong `DB_*_PASSWORD`; passwords containing `#` are fine in `.env` without quotes |
| `ORA-12514` or `NJS-515` | use the PDB **service name** in `DB_CONNECT_STRING` (`localhost:1521/b_20251sen260_aline_bft_db`); open the PDB |
| Login says "database not reachable" | `GET /api/health`; check the API terminal |
| Employee gets "no permission" | `plsql/security/01_roles_users.sql` not run, or objects recompiled: re-run it |
| Employee saves are refused on weekdays | that is the Phase VI rule working; use the admin account or `TEST_DATE` (section 5) |
| `ORA-20110` at API start | `TEST_DATE` is set while `TEST_MODE` is `N` |
| Browser shows "Cannot reach the server" | API not running or not on port 3001 |

## 11. Production notes
Serve the built client (`npm run build` -> `client/dist`) behind HTTPS, set `NODE_ENV=production` and a real `CLIENT_ORIGIN`, replace the lab passwords, and keep `.env` out of git.
