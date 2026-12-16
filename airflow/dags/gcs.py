from airflow.sdk import DAG
from pendulum import datetime
from datetime import timedelta
from airflow.providers.google.cloud.transfers.gcs_to_bigquery import GCSToBigQueryOperator

from include.config import (
 GCS_BUCKET_NAME,
  PROJECT_ID, DATASET_NAME
)

default_args = {
    "owner" : "cde-bite-de",
    "depends_on_past": False,
    "retries": 2,
    "retry_delay": timedelta(minutes=5)
}
SOURCES = {
    "s3": {
        "tables": ["app_events", "driver_gps_pings"],
        "format": "PARQUET",
    },
    "supabase": {
        "tables": [
            "couriers",
            "order_items",
            "orders",
            "payments",
            "restaurants",
            "users",
        ],
        "format": "PARQUET",
    },
    "gsheets": {
        "tables": ["courier_shifts_incentives","marketing_campaigns_promos","restuarant_commission_contracts", "support_refunds_disputes"],  
        "format": "PARQUET",  
    },
}

with DAG (
    dag_id="gcs_to_bigquery",
    start_date=datetime(2026, 12,16 ),
    schedule="@daily",
    default_args=default_args,
    catchup=False,
    tags = ["cdebite", "ingestion"]
) as dags:

# Task 1 : Load GCS file to Bigquery
    for source, values in SOURCES.items():
        for table in values['tables']:
            load_gcs_to_bigquery = GCSToBigQueryOperator(
                    task_id=f"load_{source}_{table}",
                    bucket=GCS_BUCKET_NAME,
                     source_objects=[f"landing/raw/{source}/{table}/*.parquet"],
                    source_format= "PARQUET",
                    destination_project_dataset_table=f"{PROJECT_ID}.{DATASET_NAME}.{source}_{table}",
                    write_disposition="WRITE_TRUNCATE",
            )