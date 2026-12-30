"""Independent oracle for the six bundled CSVs. No SQL Server needed."""

import csv
from pathlib import Path

DATA = Path(__file__).resolve().parents[1] / "Datasets"


def read(group, name):
    with (DATA / f"source_{group}" / f"{name}.csv").open(newline="") as handle:
        return list(csv.DictReader(handle))


customers = {r["cst_id"]: r["cst_key"] for r in read("crm", "cust_info") if r["cst_id"]}
products = {
    r["prd_key"][6:]: r["prd_key"][:5].replace("-", "_")
    for r in read("crm", "prd_info")
}
assert len(customers) == 10 and len(products) == 8
for name, prefix in [("loc_a101", "NAS-"), ("cust_az12", "NAS")]:
    keys = [r["cid"].removeprefix(prefix) for r in read("erp", name)]
    assert len(keys) == len(set(keys)) and set(keys) == set(customers.values())
assert set(products.values()) <= {r["id"] for r in read("erp", "px_cat_g1v2")}
sales = read("crm", "sales_details")
assert len(sales) == 11 and sum(int(r["sls_sales"] or 0) for r in sales) == 16565
by_order = {}
undated = 0
for line in sales:
    assert line["sls_cust_id"] in customers and line["sls_prd_key"] in products
    amount = abs(int(line["sls_price"])) * int(line["sls_quantity"])
    by_order[line["sls_ord_num"]] = amount
    if line["sls_order_dt"] == "0":
        undated += amount
assert by_order["SO43701"] == 36 and sum(by_order.values()) == 16601 and undated == 1200
print("11 lines | 16,601 total | 15,401 dated | 1,200 undated")
