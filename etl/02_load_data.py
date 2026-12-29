"""02. Load the NHTSA complaint file into MySQL (ETL).

Extract   : read the tab separated source file
Transform : keep vehicles only, clean dates and blanks, split into four tables
Load      : insert into the car_quality database
"""
import csv
import getpass
from pathlib import Path

import mysql.connector
import pandas as pd

HERE = Path(__file__).resolve().parent
FILE_NAME = "COMPLAINTS_RECEIVED_2025-2026.txt"
# Look next to this script first, then one folder up
SOURCE = next((p for p in (HERE / FILE_NAME, HERE.parent / FILE_NAME) if p.exists()), None)

# The source file has no header, so columns are picked by position (from 0)
COLUMNS = {
    1: "complaint_id", 3: "make", 4: "model", 5: "model_year", 6: "crash",
    7: "incident_date", 8: "fire", 9: "injured", 10: "deaths", 11: "component_name",
    13: "state", 16: "received_date", 19: "description", 45: "product_type",
}


def extract():
    return pd.read_csv(
        SOURCE, sep="\t", header=None, usecols=list(COLUMNS), dtype=str,
        keep_default_na=False, quoting=csv.QUOTE_NONE, encoding="utf-8",
    ).rename(columns=COLUMNS)


def transform(raw):
    df = raw[raw["product_type"] == "V"].copy()  # drop tires, child seats and equipment
    for col in ("make", "model", "component_name", "state", "description"):
        df[col] = df[col].str.strip()
    df["complaint_id"] = df["complaint_id"].astype(int)
    df["model_year"] = pd.to_numeric(df["model_year"], errors="coerce").replace(9999, float("nan"))
    df["crash"] = (df["crash"] == "Y").astype(int)
    df["fire"] = (df["fire"] == "Y").astype(int)
    for col in ("injured", "deaths"):
        df[col] = pd.to_numeric(df[col], errors="coerce").fillna(0).astype(int)
    for col in ("received_date", "incident_date"):
        df[col] = pd.to_datetime(df[col], format="%Y%m%d", errors="coerce")
    df["main_component"] = df["component_name"].str.split(":").str[0].str.strip()

    vehicles = df[["make", "model", "model_year"]].drop_duplicates().reset_index(drop=True)
    vehicles.insert(0, "vehicle_id", vehicles.index + 1)
    df = df.merge(vehicles, on=["make", "model", "model_year"])

    components = df[["main_component", "component_name"]].drop_duplicates().reset_index(drop=True)
    components.insert(0, "component_id", components.index + 1)
    df = df.merge(components, on=["main_component", "component_name"])

    complaints = df.sort_values(["complaint_id", "vehicle_id"]).drop_duplicates("complaint_id")[[
        "complaint_id", "vehicle_id", "received_date", "incident_date", "state",
        "crash", "fire", "injured", "deaths", "description"]]
    links = df[["complaint_id", "component_id"]].drop_duplicates()
    return {"vehicles": vehicles, "components": components,
            "complaints": complaints, "complaint_components": links}


def to_rows(table):
    """Convert timestamps to dates and missing values to None (NULL)."""
    out = table.copy()
    for col in out.columns:
        if pd.api.types.is_datetime64_any_dtype(out[col]):
            out[col] = out[col].dt.date
    out = out.astype(object).where(out.notna(), None)
    return list(out.itertuples(index=False, name=None))


def load(tables):
    user = input("MySQL user [root]: ").strip() or "root"
    password = getpass.getpass("Password (hidden while typing): ")
    try:
        conn = mysql.connector.connect(host="127.0.0.1", port=3306, user=user,
                                       password=password, database="car_quality")
    except mysql.connector.Error as err:
        raise SystemExit(f"MySQL connection failed: {err}")
    cur = conn.cursor()
    cur.execute("SELECT COUNT(*) FROM vehicles")
    if cur.fetchone()[0]:
        raise SystemExit("The tables already contain data. Run sql/01_create_tables.sql first.")
    for name, table in tables.items():
        rows = to_rows(table)
        marks = ", ".join(["%s"] * len(table.columns))
        sql = f"INSERT INTO {name} ({', '.join(table.columns)}) VALUES ({marks})"
        for i in range(0, len(rows), 2000):
            cur.executemany(sql, rows[i:i + 2000])
        print(f"{name}: {len(rows):,} rows")
    conn.commit()  # commit only if every insert succeeded
    conn.close()


if __name__ == "__main__":
    if SOURCE is None:
        raise SystemExit(f"{FILE_NAME} not found. Put it in the project folder.")
    raw = extract()
    print(f"source file: {len(raw):,} rows")
    load(transform(raw))
    print("done")
