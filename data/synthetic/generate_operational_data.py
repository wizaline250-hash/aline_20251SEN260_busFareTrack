"""
Name: Uwimana Aline | Student ID: 20251SEN260 | Group: B | Project: busFareTrack
Purpose: Build SIMULATED operational data (vehicles, trip_runs, fare_transactions)
         on top of the REAL Kigali GTFS feed. Kigali smart-card validations are not
         public, so these rows are generated (seed 260, fully repeatable) and must be
         described as simulated in the README / dataset card.
Output : data/synthetic/vehicles.csv, trip_runs.csv, fare_transactions.csv
Note   : a few dirty values (duplicates, spelling variants, padding) are injected on
         purpose so Phase IV cleaning (06_clean.sql) has something to clean.
"""
import csv, random, hashlib, datetime as dt, os
random.seed(260)
RAW = os.path.join(os.path.dirname(__file__), '..', 'raw', 'Kigali_GTFS')
OUT = os.path.dirname(__file__)

def rd(name):
    with open(os.path.join(RAW, name + '.txt'), newline='', encoding='utf-8') as f:
        return list(csv.DictReader(f))

routes, trips, fa, fr, freq = (rd(n) for n in ['routes', 'trips', 'fare_attributes', 'fare_rules', 'frequencies'])
route_ids = {r['route_id'] for r in routes}
route_agency = {r['route_id']: r['agency_id'] for r in routes}
fare_price = {f['fare_id']: float(f['price']) for f in fa}
# only clean rules (route exists) -> same filter that 06_clean.sql applies
route_fare = {}
for x in fr:
    if x['route_id'] in route_ids:
        route_fare.setdefault(x['route_id'], x['fare_id'])
freq_start = {f['trip_id']: f['start_time'] for f in freq}
trips_ok = [t for t in trips if t['route_id'] in route_fare]

# ---------- vehicles (24 buses, spread over the 3 agencies) ----------
agencies = ['1', '2', '3']
veh = []
for i in range(1, 25):
    ag = agencies[(i - 1) % 3]
    status = 'IN_SERVICE'
    if i in (7, 19): status = 'MAINTENANCE'
    if i == 23: status = 'OUT_OF_SERVICE'
    veh.append({'vehicle_id': i, 'agency_id': ag, 'plate_number': f'RAD {400 + i}{"ABCDEFGH"[i % 8]}',
                'capacity': random.choice([28, 30, 32, 65]), 'status': status})
with open(os.path.join(OUT, 'vehicles.csv'), 'w', newline='', encoding='utf-8') as f:
    w = csv.DictWriter(f, fieldnames=list(veh[0])); w.writeheader(); w.writerows(veh)
by_ag = {a: [v for v in veh if v['agency_id'] == a and v['status'] == 'IN_SERVICE'] for a in agencies}

# ---------- trip runs: 24 days x 15 runs ----------
start, days = dt.date(2026, 11, 16), 24
runs, txns = [], []
run_id = 0
for d in range(days):
    day = start + dt.timedelta(days=d)
    svc = '0' if day.weekday() < 5 else '1'          # GTFS calendar: 0 = Mon-Fri, 1 = Sat-Sun
    pool = [t for t in trips_ok if t['service_id'] == svc]
    for t in random.sample(pool, 15):
        run_id += 1
        ag = route_agency[t['route_id']]
        v = random.choice(by_ag[ag])
        price = fare_price[route_fare[t['route_id']]]
        exp_pax = random.randint(10, 24)
        runs.append({'run_id': run_id, 'trip_id': t['trip_id'], 'vehicle_id': v['vehicle_id'],
                     'run_date': day.isoformat(), 'run_status': 'COMPLETED',
                     'expected_revenue_rwf': f'{exp_pax * price:.2f}'})
        leak = random.random() < 0.12                  # ~12% of runs lose money (missing taps)
        n = int(exp_pax * (random.uniform(0.35, 0.65) if leak else random.uniform(0.92, 1.05)))
        h, m, s = (int(x) for x in freq_start[t['trip_id']].split(':'))
        base = dt.datetime.combine(day, dt.time(h % 24, m, s))
        for k in range(n):
            ts = base + dt.timedelta(seconds=random.randint(0, 3 * 3600))
            card = hashlib.sha256(f'card{random.randint(1, 900)}'.encode()).hexdigest()[:16]
            txns.append({'txn_id': 0, 'run_id': run_id, 'fare_id': route_fare[t['route_id']], 'card_hash': card,
                         'validation_time': ts.strftime('%Y-%m-%d %H:%M:%S'),
                         'amount_rwf': f'{price:.2f}', 'payment_channel': 'TAP_AND_GO', 'txn_status': 'VALID'})

# ---------- inject dirt ----------
dups = random.sample(txns, 20)                          # 20 double taps (exact duplicates)
txns.extend(dict(x) for x in dups)
for x in random.sample(txns, 15): x['payment_channel'] = random.choice(['Tap&Go', 'tap_and_go ', 'TAP AND GO'])
for x in random.sample(txns, 10): x['card_hash'] = '  ' + x['card_hash'] + ' '
random.shuffle(txns)
for i, x in enumerate(txns, 1): x['txn_id'] = i

for name, rows in (('trip_runs', runs), ('fare_transactions', txns)):
    with open(os.path.join(OUT, name + '.csv'), 'w', newline='', encoding='utf-8') as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0])); w.writeheader(); w.writerows(rows)
print(f'vehicles={len(veh)} trip_runs={len(runs)} fare_transactions={len(txns)} (incl. {len(dups)} injected duplicates)')
