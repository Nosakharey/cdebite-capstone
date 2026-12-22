from datetime import timedelta

from airflow.providers.airbyte.operators.airbyte import AirbyteTriggerSyncOperator
from airflow.providers.google.cloud.transfers.gcs_to_bigquery import (
    GCSToBigQueryOperator,
)
from airflow.providers.smtp.notifications.smtp import send_smtp_notification
from airflow.providers.standard.operators.bash import BashOperator
from airflow.sdk import DAG
from include.config import DATASET_NAME, GCS_BUCKET_NAME, PROJECT_ID
from pendulum import datetime

default_args = {
    "owner" : "cde-bite-de",
    "depends_on_past": False,
    "retries": 2,
    "retry_delay": timedelta(minutes=5),
    "on_failure_callback": send_smtp_notification(
        from_email="godwinnosa53@gmail.com",
        to="godwinnosa53@gmail.com",
        subject="[CDEBite pipeline FAILED] {{ dag.dag_id }} / {{ ti.task_id }}",
        html_content=(
            "Task <b>{{ ti.task_id }}</b> failed after all retries.<br>"
            "Run: {{ run_id }}<br>"
            "Check the task log in the Airflow UI."
        ),
    ),
    
}

DBT_BIN = "/usr/local/airflow/dbt_venv/bin/dbt"
DBT_DIR = "/usr/local/airflow/include/cdebite_dbt"
DBT_FLAGS = (
    f"--project-dir {DBT_DIR} --profiles-dir {DBT_DIR} --target prod "
    "--log-path /tmp/dbt_logs --target-path /tmp/dbt_target"
)


CONNECTIONS = [
    {
        "name": "supabase",
        "connection_id": "f89703c3-5534-4c44-8655-8a31875072b6",
        "source": "supabase",
        "tables": ["couriers", "order_items", "orders", "payments", "restaurants", "users"],
    },
    {
        "name": "s3",
        "connection_id": "05ca847e-3f7b-4b24-9394-d51257c8bd47",
        "source": "s3",
        "tables": ["app_events", "driver_gps_pings"],
    },

        {
        "name": "gsheets_courier_shifts_incentives",
        "connection_id": "ad94df1d-d76e-449e-9b26-f54bc0af3e98",
        "source": "gsheets",
        "tables": ["courier_shifts_incentives"],     # a list with ONE table
    },

    {
            "name": "gsheets_marketing_campaigns_promos",
            "connection_id": "c3c75f30-16fb-4cca-9978-8f2500d03899",
            "source": "gsheets",
            "tables": ["marketing_campaigns_promos"],     # a list with ONE table
        },

        {
                "name": "gsheets_restuarant_commission_contracts",
                "connection_id": "c108e5af-0dec-4ed0-9a68-cf29021e3209",
                "source": "gsheets",
                "tables": ["restuarant_commission_contracts"],     # a list with ONE table
            },

            {
                    "name": "gsheets_support_refunds_disputes",
                    "connection_id": "20bfb6f7-8e1d-4117-8fe9-e318b997a3df",
                    "source": "gsheets",
                    "tables": ["support_refunds_disputes"],     # a list with ONE table
                }
]
        

with DAG(
    dag_id="gcs_to_bigquery",
    start_date=datetime(2026, 12, 16),
    schedule="@daily",
    default_args=default_args,
    catchup=False,
    max_active_tasks=1,
    tags=["cdebite", "ingestion", "dbt"],
    on_success_callback=send_smtp_notification(
        from_email="godwinnosa53@gmail.com",
        to="godwinnosa53@gmail.com",
        subject="[CDEBite pipeline OK] {{ dag.dag_id }} run succeeded",
        html_content=(
            "All tasks succeeded: syncs, loads, dbt freshness and dbt build.<br>"
            "Run: {{ run_id }}<br>"
            "marts are refreshed and ready."
        ),
    ),
) as dags:

# Task 1 : sync source file to GCS
    load_tasks = []                                             

    for connection in CONNECTIONS:                               
        sync = AirbyteTriggerSyncOperator(                       
            task_id=f"sync_{connection['name']}",
            airbyte_conn_id="airbyte_airflow_connection",
            connection_id=connection["connection_id"],
        )

# Task 2 : load gcs into bigquery
        for table in connection["tables"]:                       
            load_gcs_to_bigquery = GCSToBigQueryOperator(        
                task_id=f"load_{connection['source']}_{table}",
                bucket=GCS_BUCKET_NAME,
                source_objects=[f"landing/raw/{connection['source']}/{table}/*.parquet"],
                source_format="PARQUET",
                destination_project_dataset_table=f"{PROJECT_ID}.{DATASET_NAME}.{connection['source']}_{table}",
                write_disposition="WRITE_TRUNCATE",
            )
            sync >> load_gcs_to_bigquery                        
            load_tasks.append(load_gcs_to_bigquery)           
    dbt_source_freshness = BashOperator(                        
        task_id="dbt_source_freshness",
        bash_command=f"{DBT_BIN} source freshness {DBT_FLAGS}",
    )

# Task 4 : build and test all dbt models into prod
    dbt_build = BashOperator(                                    # 4 spaces: ONCE
        task_id="dbt_build",
        bash_command=f"{DBT_BIN} build {DBT_FLAGS}",
    )

    load_tasks >> dbt_source_freshness >> dbt_build             