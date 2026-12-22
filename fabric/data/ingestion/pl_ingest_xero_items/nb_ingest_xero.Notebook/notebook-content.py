# Fabric notebook source

# METADATA ********************

# META {
# META   "kernel_info": {
# META     "name": "jupyter",
# META     "jupyter_kernel_name": "python3.11"
# META   },
# META   "dependencies": {
# META     "lakehouse": {
# META       "default_lakehouse": "9141ecb9-f28f-4372-a491-4acdbfaa185b",
# META       "default_lakehouse_name": "lh_bronze",
# META       "default_lakehouse_workspace_id": "39001399-bb09-4657-ba28-694c1c55a72e"
# META     }
# META   }
# META }

# MARKDOWN ********************

# # nb_ingest_xero
# Xero API into `lh_bronze.raw_xero` (Invoices, BankTransactions, Accounts). Replaces an earlier Azure Function
# with the same Xero calls, the same columns and the same refresh-token rotation.
# Plain Python (no Spark). Run by `pl_ingest_xero`, which logs the refresh in `wh_css` afterwards.
# Incremental: Invoices and BankTransactions fetch records updated since the latest `UpdatedDateUTC` already in bronze
# (minus 1 hour); a missing table means a full load. Accounts are always fetched in full (small, no paging).

# CELL ********************

import json

import time
from datetime import datetime, timedelta, timezone
from decimal import Decimal

import deltalake
import pyarrow as pa
import pyarrow.compute as pc
import requests
from deltalake import DeltaTable, write_deltalake

print(f"deltalake {deltalake.__version__}, pyarrow {pa.__version__}")  # runtime versions differ from pip; logged for debugging

KEY_VAULT_URL = "https://<key-vault-name>.vault.azure.net"
CLIENT_ID = "<xero-client-id>"  # Xero app client id (not a secret)
TENANT_ID = "<xero-tenant-id>"  # Xero organisation (tenant) id

# Write through OneLake's abfss endpoint, not the /lakehouse/default mount: the mount cannot rename files, and Delta
# commits by renaming into _delta_log ("Unable to rename file"). Workspace and lakehouse ids are looked up at run time
# so the same notebook works in Dev, Test and Prod.
WORKSPACE_ID = notebookutils.runtime.context["currentWorkspaceId"]
LAKEHOUSE_ID = notebookutils.lakehouse.get("lh_bronze")["id"]
TABLES_ROOT = f"abfss://{WORKSPACE_ID}@onelake.dfs.fabric.microsoft.com/{LAKEHOUSE_ID}/Tables/raw_xero"


def storage_options():
    # Fresh OneLake token per call (tokens last about an hour; a run takes minutes)
    return {"bearer_token": notebookutils.credentials.getToken("storage"), "use_fabric_endpoint": "true"}


def table_has_data(path):
    # True if any commit in the table's log adds a data file. Reads the log files directly, because deltalake
    # refuses to open a table that uses features it doesn't support. A checkpoint means a long history: count as data.
    for entry in notebookutils.fs.ls(f"{path}/_delta_log"):
        if entry.name.endswith(".checkpoint.parquet"):
            return True
        if entry.name.endswith(".json"):
            commit = notebookutils.fs.head(entry.path, 100_000_000)
            if any(line.strip() and "add" in json.loads(line) for line in commit.splitlines()):
                return True
    return False


def open_table(path):
    # None when no Delta table exists yet. Checked via the _delta_log folder: in the Fabric runtime's deltalake,
    # DeltaTable() on a missing table raises a generic OSError after 10 retries, not TableNotFoundError
    if not notebookutils.fs.exists(f"{path}/_delta_log"):
        return None
    delta_table = DeltaTable(path, storage_options=storage_options())
    # Deletion vectors: a Delta feature deltalake cannot read or write. A table only has them if something other than
    # this notebook created it (e.g. a one-off setup cell). Empty: remove it and return None, so upsert() creates it
    # again without them. Holding data: stop, never delete data automatically.
    reader_features = getattr(delta_table.protocol(), "reader_features", None) or []
    if "deletionVectors" in reader_features:
        if table_has_data(path):
            raise RuntimeError(f"{path} uses deletion vectors, which this notebook cannot read, and it holds data, "
                               "so it was left untouched. Copy the data out, delete the table, then re-run.")
        print(f"Recreating empty table {path}: it was created with deletion vectors, which this notebook cannot use.")
        notebookutils.fs.rm(path, True)
        return None
    return delta_table

# METADATA ********************

# META {
# META   "language": "python",
# META   "language_group": "jupyter_python"
# META }

# CELL ********************

# Xero OAuth: exchange the stored refresh token for an access token. Xero issues a new refresh token every time and
# the old one stops working, so the new one is written straight back to Key Vault (as the Azure Function did).
def set_key_vault_secret(name, value):
    token = notebookutils.credentials.getToken("keyvault")
    resp = requests.put(f"{KEY_VAULT_URL}/secrets/{name}?api-version=7.4",
                        headers={"Authorization": f"Bearer {token}"}, json={"value": value}, timeout=30)
    resp.raise_for_status()


def refresh_xero_token():
    client_secret = notebookutils.credentials.getSecret(KEY_VAULT_URL, "xero-client-secret")
    refresh_token = notebookutils.credentials.getSecret(KEY_VAULT_URL, "xero-refresh-token")
    res = requests.post(
        "https://identity.xero.com/connect/token",
        headers={"Content-Type": "application/x-www-form-urlencoded"},
        data={"grant_type": "refresh_token", "client_id": CLIENT_ID,
              "client_secret": client_secret, "refresh_token": refresh_token},
        timeout=30)
    res.raise_for_status()
    payload = res.json()
    set_key_vault_secret("xero-refresh-token", payload["refresh_token"])  # rotate before anything else can fail
    return payload["access_token"]

# METADATA ********************

# META {
# META   "language": "python",
# META   "language_group": "jupyter_python"
# META }

# CELL ********************

# Xero paging: up to PAGE_SIZE records per page until an empty page. 429 = rate limited: wait and retry.
# 1000 (Xero's maximum) instead of the default 100 cuts a full load's API calls tenfold: Xero allows 5,000 calls a
# day per organisation, shared with anything else calling it (e.g. the Azure Function until cutover).
PAGE_SIZE = 1000


def fetch_xero_pages(endpoint, access_token, watermark_str=None, paginate=True):
    headers = {"Authorization": f"Bearer {access_token}", "Xero-Tenant-Id": TENANT_ID, "Accept": "application/json"}
    records, page = [], 1
    while True:
        params = {}
        if paginate:
            params["page"] = page
            params["pageSize"] = PAGE_SIZE
        if watermark_str:
            params["where"] = f"UpdatedDateUTC>=DateTime({watermark_str})"
        resp = requests.get(f"https://api.xero.com/api.xro/2.0/{endpoint}", headers=headers, params=params, timeout=30)
        if resp.status_code == 429:
            retry_after = int(resp.headers.get("Retry-After", 60))
            if retry_after > 60:
                raise RuntimeError(f"Xero rate limit active on {endpoint}. Retry-After: {retry_after} seconds.")
            time.sleep(retry_after + 1)
            continue
        resp.raise_for_status()
        data = resp.json().get(endpoint, [])
        if not data:
            break
        records.extend(data)
        # Stop on an empty page, not a short one: if Xero ever ignored pageSize (100 per page), a "short page" check
        # would silently stop after page 1. Costs one extra call per endpoint.
        if not paginate:
            break
        page += 1
    return records


# Xero dates look like "/Date(1716312345000+0000)/" (epoch milliseconds)
def parse_xero_date(value):
    if not value or "Date(" not in value:
        return None
    millis = int(value.split("Date(")[1].split("+")[0].split("-")[0].split(")")[0])
    return datetime.fromtimestamp(millis / 1000, tz=timezone.utc)


# Watermark = newest UpdatedDateUTC already in bronze, minus 1 hour overlap; None (full load) when the table is new
def get_watermark(table):
    delta_table = open_table(f"{TABLES_ROOT}/{table}")
    if delta_table is None:
        return None
    values = delta_table.to_pyarrow_table(columns=["UpdatedDateUTC"]).column("UpdatedDateUTC").to_pylist()
    dates = [d for d in (parse_xero_date(v) for v in values) if d]
    if not dates:
        return None
    return (max(dates) - timedelta(hours=1)).strftime("%Y, %m, %d, %H, %M, %S")

# METADATA ********************

# META {
# META   "language": "python",
# META   "language_group": "jupyter_python"
# META }

# CELL ********************

# Column types match the Azure raw_xero tables: text as string, money as decimal(18,4), rates as decimal(18,6)
def to_decimal(value, scale):
    return None if value is None else Decimal(str(value)).quantize(Decimal(1).scaleb(-scale))


def upsert(table, key, rows, schema):
    """Merge rows into lh_bronze.raw_xero.<table> on key (creates the table on first load)."""
    if not rows:
        print(f"{table}: no changes")
        return
    columns = {name: [] for name in schema.names}
    for row in rows:
        for field in schema:
            value = row.get(field.name)
            if pa.types.is_decimal(field.type):
                value = to_decimal(value, field.type.scale)
            columns[field.name].append(value)
    source = pa.table(columns, schema=schema)
    path = f"{TABLES_ROOT}/{table}"
    delta_table = open_table(path)
    if delta_table is not None and hasattr(delta_table, "merge"):
        (delta_table.merge(source=source, predicate=f"t.{key} = s.{key}", source_alias="s", target_alias="t")
            .when_matched_update_all().when_not_matched_insert_all().execute())
    elif delta_table is not None:
        # Older deltalake without merge: keep existing rows whose key is not in this batch, add the batch, rewrite.
        # Same end result as the merge; affordable because the Xero tables are small
        existing = delta_table.to_pyarrow_table().cast(schema)
        unchanged = existing.filter(pc.invert(pc.is_in(existing.column(key), value_set=source.column(key))))
        write_deltalake(path, pa.concat_tables([unchanged, source]), mode="overwrite", storage_options=storage_options())
    else:
        write_deltalake(path, source, mode="overwrite", storage_options=storage_options())
    print(f"{table}: {len(rows)} rows upserted")


def text(*names):
    return [pa.field(n, pa.string()) for n in names]


money = lambda *names: [pa.field(n, pa.decimal128(18, 4)) for n in names]  # noqa: E731
rate = lambda *names: [pa.field(n, pa.decimal128(18, 6)) for n in names]  # noqa: E731

INVOICE_SCHEMA = pa.schema(
    text("InvoiceID", "InvoiceNumber", "Reference", "Type", "Status", "InvoiceDate", "DueDate")
    + money("SubTotal", "TotalTax", "Total", "AmountDue", "AmountPaid", "AmountCredited")
    + text("CurrencyCode") + rate("CurrencyRate") + text("UpdatedDateUTC", "ContactID", "ContactName", "LineItems"))
BANK_TRANSACTION_SCHEMA = pa.schema(
    text("BankTransactionID", "Type", "ContactID", "ContactName", "BankAccountCode", "BankAccountName", "Date",
         "Reference", "CurrencyCode") + rate("CurrencyRate") + money("SubTotal", "TotalTax", "Total")
    + text("Status", "UpdatedDateUTC", "LineItems"))
ACCOUNT_SCHEMA = pa.schema(text("AccountID", "Code", "Name", "Type", "Class", "Status", "UpdatedDateUTC"))

# METADATA ********************

# META {
# META   "language": "python",
# META   "language_group": "jupyter_python"
# META }

# CELL ********************

access_token = refresh_xero_token()

# 1. Invoices (deduplicated on InvoiceID, latest record wins)
invoices = fetch_xero_pages("Invoices", access_token, get_watermark("Invoices"), paginate=True)
upsert("Invoices", "InvoiceID", list({
    inv["InvoiceID"]: {
        "InvoiceID": inv.get("InvoiceID"), "InvoiceNumber": inv.get("InvoiceNumber"), "Reference": inv.get("Reference"),
        "Type": inv.get("Type"), "Status": inv.get("Status"), "InvoiceDate": inv.get("DateString"),
        "DueDate": inv.get("DueDateString"), "SubTotal": inv.get("SubTotal"), "TotalTax": inv.get("TotalTax"),
        "Total": inv.get("Total"), "AmountDue": inv.get("AmountDue"), "AmountPaid": inv.get("AmountPaid"),
        "AmountCredited": inv.get("AmountCredited"), "CurrencyCode": inv.get("CurrencyCode"),
        "CurrencyRate": inv.get("CurrencyRate"), "UpdatedDateUTC": inv.get("UpdatedDateUTC"),
        "ContactID": inv.get("Contact", {}).get("ContactID"), "ContactName": inv.get("Contact", {}).get("Name"),
        "LineItems": json.dumps(inv.get("LineItems", []))}
    for inv in invoices if inv.get("InvoiceID")}.values()), INVOICE_SCHEMA)

# 2. Bank transactions
transactions = fetch_xero_pages("BankTransactions", access_token, get_watermark("BankTransactions"), paginate=True)
upsert("BankTransactions", "BankTransactionID", list({
    tx["BankTransactionID"]: {
        "BankTransactionID": tx.get("BankTransactionID"), "Type": tx.get("Type"),
        "ContactID": tx.get("Contact", {}).get("ContactID"), "ContactName": tx.get("Contact", {}).get("Name"),
        "BankAccountCode": tx.get("BankAccount", {}).get("Code"), "BankAccountName": tx.get("BankAccount", {}).get("Name"),
        "Date": tx.get("DateString"), "Reference": tx.get("Reference"), "CurrencyCode": tx.get("CurrencyCode"),
        "CurrencyRate": tx.get("CurrencyRate"), "SubTotal": tx.get("SubTotal"), "TotalTax": tx.get("TotalTax"),
        "Total": tx.get("Total"), "Status": tx.get("Status"), "UpdatedDateUTC": tx.get("UpdatedDateUTC"),
        "LineItems": json.dumps(tx.get("LineItems", []))}
    for tx in transactions if tx.get("BankTransactionID")}.values()), BANK_TRANSACTION_SCHEMA)

# 3. Chart of accounts (no paging, always full)
accounts = fetch_xero_pages("Accounts", access_token, paginate=False)
upsert("Accounts", "AccountID", list({
    acc["AccountID"]: {"AccountID": acc.get("AccountID"), "Code": acc.get("Code"), "Name": acc.get("Name"),
                       "Type": acc.get("Type"), "Class": acc.get("Class"), "Status": acc.get("Status"),
                       "UpdatedDateUTC": acc.get("UpdatedDateUTC")}
    for acc in accounts if acc.get("AccountID")}.values()), ACCOUNT_SCHEMA)

print(json.dumps({"invoices": len(invoices), "bank_transactions": len(transactions), "accounts": len(accounts)}))

# METADATA ********************

# META {
# META   "language": "python",
# META   "language_group": "jupyter_python"
# META }
