import os
import json
import time
import logging
import requests
import pyodbc
from datetime import datetime
import azure.functions as func
from azure.identity import DefaultAzureCredential
from azure.keyvault.secrets import SecretClient

app = func.FunctionApp(http_auth_level=func.AuthLevel.FUNCTION)

KEY_VAULT_URL = "https://css-key-vault-weu.vault.azure.net"
CLIENT_ID = "CED8D5BF878C44369F613AD78407C065" #xero client
TENANT_ID = "d4710e18-0731-4f44-a828-e76f11d1b6ea"
SQL_SERVER = "css-sql-prd-neu.database.windows.net"


def get_key_vault_client():
    return SecretClient(vault_url=KEY_VAULT_URL, credential=DefaultAzureCredential())


def refresh_xero_token(kv_client):
    client_secret = kv_client.get_secret("xero-client-secret").value
    refresh_token = kv_client.get_secret("xero-refresh-token").value

    res = requests.post(
        "https://identity.xero.com/connect/token",
        headers={"Content-Type": "application/x-www-form-urlencoded"},
        data={
            "grant_type": "refresh_token",
            "client_id": CLIENT_ID,
            "client_secret": client_secret,
            "refresh_token": refresh_token
        },
        timeout=30
    )
    res.raise_for_status()
    payload = res.json()
    kv_client.set_secret("xero-refresh-token", payload["refresh_token"])
    return payload["access_token"]


def get_sql_connection(db_name, retries=3, delay=60): #azure only
    conn_str = (
        f"Driver={{ODBC Driver 18 for SQL Server}};"
        f"Server=tcp:{SQL_SERVER},1433;"
        f"Database={db_name};"
        f"Authentication=ActiveDirectoryMsi;"
        f"Encrypt=yes;TrustServerCertificate=no;Connection Timeout=30;"
    )
    for attempt in range(retries):
        try:
            return pyodbc.connect(conn_str, autocommit=True)
        except pyodbc.OperationalError:
            if attempt < retries - 1:
                logging.info(f"Database sleeping. Retrying in {delay}s...")
                time.sleep(delay)
            else:
                raise


def get_watermark(cursor, table_name):
    query = """
    SELECT COALESCE(DATEADD(hour, -1, MAX(last_refresh_utc)), DATEADD(day, -30, SYSUTCDATETIME()))
    FROM [meta].[refresh_metadata]
    WHERE table_name = ?
    """
    cursor.execute(query, table_name)
    row = cursor.fetchone()
    return row[0].strftime("%Y, %m, %d, %H, %M, %S") if row and row[0] else None


def fetch_xero_pages(endpoint, access_token, watermark_str=None, paginate=True):
    headers = {
        "Authorization": f"Bearer {access_token}",
        "Xero-Tenant-Id": TENANT_ID,
        "Accept": "application/json"
    }
    records, page = [], 1

    while True:
        params = {}
        if paginate:
            params["page"] = page
        if watermark_str:
            params["where"] = f"UpdatedDateUTC>=DateTime({watermark_str})"

        resp = requests.get(
            f"https://api.xero.com/api.xro/2.0/{endpoint}",
            headers=headers,
            params=params,
            timeout=30
        )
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
        # Xero returns 100 items per full page; if fewer than 100, we are on the last page
        if not paginate or len(data) < 100:
            break
        page += 1

    return records


@app.route(route="sync_xero_finance", methods=["POST"])
def sync_xero_finance(req: func.HttpRequest) -> func.HttpResponse:
    logging.info("Starting Xero Finance ingestion.")

    # Read target DB dynamically from ADF payload (defaults to dev if missing)
    try:
        req_body = req.get_json()
        target_db = req_body.get("dwh_db_name", "css-dwh-dev")
    except ValueError:
        target_db = "css-dwh-dev"

    try:
        kv_client = get_key_vault_client()
        access_token = refresh_xero_token(kv_client)
        conn = get_sql_connection(target_db)
        cursor = conn.cursor()

        # 1. Ingest Invoices (Single Bulk OPENJSON Merge)
        inv_watermark = get_watermark(cursor, "raw_xero.Invoices")
        invoices = fetch_xero_pages("Invoices", access_token, inv_watermark, paginate=True)
        if invoices:
            inv_rows = list({
                inv.get("InvoiceID"): {
                    "InvoiceID": inv.get("InvoiceID"),
                    "InvoiceNumber": inv.get("InvoiceNumber"),
                    "Reference": inv.get("Reference"),
                    "Type": inv.get("Type"),
                    "Status": inv.get("Status"),
                    "InvoiceDate": inv.get("DateString"),
                    "DueDate": inv.get("DueDateString"),
                    "SubTotal": inv.get("SubTotal"),
                    "TotalTax": inv.get("TotalTax"),
                    "Total": inv.get("Total"),
                    "AmountDue": inv.get("AmountDue"),
                    "AmountPaid": inv.get("AmountPaid"),
                    "AmountCredited": inv.get("AmountCredited"),
                    "CurrencyCode": inv.get("CurrencyCode"),
                    "CurrencyRate": inv.get("CurrencyRate"),
                    "UpdatedDateUTC": inv.get("UpdatedDateUTC"),
                    "ContactID": inv.get("Contact", {}).get("ContactID"),
                    "ContactName": inv.get("Contact", {}).get("Name"),
                    "LineItems": json.dumps(inv.get("LineItems", []))
                }
                for inv in invoices if inv.get("InvoiceID")
            }.values())

            cursor.execute("""
                MERGE raw_xero.Invoices AS target
                USING (
                    SELECT * FROM OPENJSON(?)
                    WITH (
                        InvoiceID NVARCHAR(100),
                        InvoiceNumber NVARCHAR(100),
                        Reference NVARCHAR(500),
                        Type NVARCHAR(50),
                        Status NVARCHAR(50),
                        InvoiceDate NVARCHAR(50),
                        DueDate NVARCHAR(50),
                        SubTotal DECIMAL(18, 4),
                        TotalTax DECIMAL(18, 4),
                        Total DECIMAL(18, 4),
                        AmountDue DECIMAL(18, 4),
                        AmountPaid DECIMAL(18, 4),
                        AmountCredited DECIMAL(18, 4),
                        CurrencyCode NVARCHAR(20),
                        CurrencyRate DECIMAL(18, 6),
                        UpdatedDateUTC NVARCHAR(100),
                        ContactID NVARCHAR(100),
                        ContactName NVARCHAR(500),
                        LineItems NVARCHAR(MAX)
                    )
                ) AS source ON target.InvoiceID = source.InvoiceID
                WHEN MATCHED THEN
                    UPDATE SET InvoiceNumber = source.InvoiceNumber, Reference = source.Reference, Type = source.Type, Status = source.Status,
                               InvoiceDate = source.InvoiceDate, DueDate = source.DueDate, SubTotal = source.SubTotal, TotalTax = source.TotalTax,
                               Total = source.Total, AmountDue = source.AmountDue, AmountPaid = source.AmountPaid, AmountCredited = source.AmountCredited,
                               CurrencyCode = source.CurrencyCode, CurrencyRate = source.CurrencyRate, UpdatedDateUTC = source.UpdatedDateUTC,
                               ContactID = source.ContactID, ContactName = source.ContactName, LineItems = source.LineItems
                WHEN NOT MATCHED THEN
                    INSERT (InvoiceID, InvoiceNumber, Reference, Type, Status, InvoiceDate, DueDate,
                            SubTotal, TotalTax, Total, AmountDue, AmountPaid, AmountCredited,
                            CurrencyCode, CurrencyRate, UpdatedDateUTC, ContactID, ContactName, LineItems)
                    VALUES (source.InvoiceID, source.InvoiceNumber, source.Reference, source.Type, source.Status, source.InvoiceDate, source.DueDate,
                            source.SubTotal, source.TotalTax, source.Total, source.AmountDue, source.AmountPaid, source.AmountCredited,
                            source.CurrencyCode, source.CurrencyRate, source.UpdatedDateUTC, source.ContactID, source.ContactName, source.LineItems);
            """, json.dumps(inv_rows))
        cursor.execute("EXEC [meta].[usp_log_refresh] @table_name = 'raw_xero.Invoices'")

        # 2. Ingest Bank Transactions (Single Bulk OPENJSON Merge)
        bt_watermark = get_watermark(cursor, "raw_xero.BankTransactions")
        transactions = fetch_xero_pages("BankTransactions", access_token, bt_watermark, paginate=True)
        if transactions:
            tx_rows = list({
                tx.get("BankTransactionID"): {
                    "BankTransactionID": tx.get("BankTransactionID"),
                    "Type": tx.get("Type"),
                    "ContactID": tx.get("Contact", {}).get("ContactID"),
                    "ContactName": tx.get("Contact", {}).get("Name"),
                    "BankAccountCode": tx.get("BankAccount", {}).get("Code"),
                    "BankAccountName": tx.get("BankAccount", {}).get("Name"),
                    "Date": tx.get("DateString"),
                    "Reference": tx.get("Reference"),
                    "CurrencyCode": tx.get("CurrencyCode"),
                    "CurrencyRate": tx.get("CurrencyRate"),
                    "SubTotal": tx.get("SubTotal"),
                    "TotalTax": tx.get("TotalTax"),
                    "Total": tx.get("Total"),
                    "Status": tx.get("Status"),
                    "UpdatedDateUTC": tx.get("UpdatedDateUTC"),
                    "LineItems": json.dumps(tx.get("LineItems", []))
                }
                for tx in transactions if tx.get("BankTransactionID")
            }.values())

            cursor.execute("""
                MERGE raw_xero.BankTransactions AS target
                USING (
                    SELECT * FROM OPENJSON(?)
                    WITH (
                        BankTransactionID NVARCHAR(100),
                        Type NVARCHAR(50),
                        ContactID NVARCHAR(100),
                        ContactName NVARCHAR(500),
                        BankAccountCode NVARCHAR(100),
                        BankAccountName NVARCHAR(500),
                        Date NVARCHAR(50),
                        Reference NVARCHAR(500),
                        CurrencyCode NVARCHAR(20),
                        CurrencyRate DECIMAL(18, 6),
                        SubTotal DECIMAL(18, 4),
                        TotalTax DECIMAL(18, 4),
                        Total DECIMAL(18, 4),
                        Status NVARCHAR(50),
                        UpdatedDateUTC NVARCHAR(100),
                        LineItems NVARCHAR(MAX)
                    )
                ) AS source ON target.BankTransactionID = source.BankTransactionID
                WHEN MATCHED THEN
                    UPDATE SET Type = source.Type, ContactID = source.ContactID, ContactName = source.ContactName, BankAccountCode = source.BankAccountCode,
                               BankAccountName = source.BankAccountName, Date = source.Date, Reference = source.Reference, CurrencyCode = source.CurrencyCode,
                               CurrencyRate = source.CurrencyRate, SubTotal = source.SubTotal, TotalTax = source.TotalTax, Total = source.Total,
                               Status = source.Status, UpdatedDateUTC = source.UpdatedDateUTC, LineItems = source.LineItems
                WHEN NOT MATCHED THEN
                    INSERT (BankTransactionID, Type, ContactID, ContactName, BankAccountCode,
                            BankAccountName, Date, Reference, CurrencyCode, CurrencyRate,
                            SubTotal, TotalTax, Total, Status, UpdatedDateUTC, LineItems)
                    VALUES (source.BankTransactionID, source.Type, source.ContactID, source.ContactName, source.BankAccountCode,
                            source.BankAccountName, source.Date, source.Reference, source.CurrencyCode, source.CurrencyRate,
                            source.SubTotal, source.TotalTax, source.Total, source.Status, source.UpdatedDateUTC, source.LineItems);
            """, json.dumps(tx_rows))
        cursor.execute("EXEC [meta].[usp_log_refresh] @table_name = 'raw_xero.BankTransactions'")

        # 3. Ingest Accounts (Single Bulk OPENJSON Merge, No Pagination)
        accounts = fetch_xero_pages("Accounts", access_token, paginate=False)
        if accounts:
            acc_rows = list({
                acc.get("AccountID"): {
                    "AccountID": acc.get("AccountID"),
                    "Code": acc.get("Code"),
                    "Name": acc.get("Name"),
                    "Type": acc.get("Type"),
                    "Class": acc.get("Class"),
                    "Status": acc.get("Status"),
                    "UpdatedDateUTC": acc.get("UpdatedDateUTC")
                }
                for acc in accounts if acc.get("AccountID")
            }.values())

            cursor.execute("""
                MERGE raw_xero.Accounts AS target
                USING (
                    SELECT * FROM OPENJSON(?)
                    WITH (
                        AccountID NVARCHAR(100),
                        Code NVARCHAR(100),
                        Name NVARCHAR(500),
                        Type NVARCHAR(100),
                        Class NVARCHAR(100),
                        Status NVARCHAR(50),
                        UpdatedDateUTC NVARCHAR(100)
                    )
                ) AS source ON target.AccountID = source.AccountID
                WHEN MATCHED THEN
                    UPDATE SET Code = source.Code, Name = source.Name, Type = source.Type,
                               Class = source.Class, Status = source.Status, UpdatedDateUTC = source.UpdatedDateUTC
                WHEN NOT MATCHED THEN
                    INSERT (AccountID, Code, Name, Type, Class, Status, UpdatedDateUTC)
                    VALUES (source.AccountID, source.Code, source.Name, source.Type, source.Class, source.Status, source.UpdatedDateUTC);
            """, json.dumps(acc_rows))
        cursor.execute("EXEC [meta].[usp_log_refresh] @table_name = 'raw_xero.Accounts'")

        cursor.close()
        conn.close()

        return func.HttpResponse(
            body=json.dumps({
                "status": "success",
                "message": "Xero ingestion completed",
                "counts": {
                    "invoices": len(invoices),
                    "bank_transactions": len(transactions),
                    "accounts": len(accounts)
                }
            }),
            status_code=200,
            mimetype="application/json"
        )
    except Exception as ex:
        logging.error(f"Xero sync failed: {str(ex)}")
        return func.HttpResponse(
            body=json.dumps({"status": "error", "error": str(ex)}),
            status_code=500,
            mimetype="application/json"
        )
