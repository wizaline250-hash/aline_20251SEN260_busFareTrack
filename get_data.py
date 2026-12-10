import os
from suntdataset.loader import SUNTLoader

os.makedirs("raw", exist_ok=True)
loader = SUNTLoader()

files = {
    "afc": "raw/afc_2024-03-01.csv",
    "gtfs-routes": "raw/gtfs_routes.csv",
    "gtfs-agency": "raw/gtfs_agency.csv",
    "lti": "raw/lti_2024-03-01.csv",
}

for dataset_type, path in files.items():
    df = loader.load_batch(dataset_type=dataset_type, periods=1)
    total = len(df)
    df.head(50000).to_csv(path, index=False)
    size_mb = os.path.getsize(path) / 1_000_000
    print(f"{dataset_type}: {total} records in the day, saved {min(total, 50000)} rows, {size_mb:.1f} MB -> {path}")