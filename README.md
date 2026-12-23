# 🍔 CDEBite Data Platform: From Scattered Data to Trusted Decisions

**An end-to-end batch ELT pipeline on Google Cloud that turns CDEBite's app database, mobile telemetry and team spreadsheets into one tested fact table answering four business problems: profitability, delivery delays, marketing and data reliability.**

🔗 **Live animated architecture:** [View it here](https://nosakharey.github.io/REPO-NAME/architecture.html)

![CDEBite architecture](docs/images/architecture.gif)

---

## 📌 Problem Description

CDEBite is a food-delivery company operating across Portugal (**Lisbon, Porto, Braga and Coimbra**). It's a **bridge**: customers order on the app, restaurants prepare the food, and CDEBite couriers deliver it. CDEBite earns a **commission** from restaurants and a **delivery fee** from customers, and it spends money on **promotions, refunds and couriers**.

As the business grew, its data grew in three different places, owned by different teams:

- the **app database** (Supabase PostgreSQL): users, restaurants, couriers, orders, order items and payments;
- **mobile telemetry** (AWS S3, Parquet files): app events and courier GPS pings;
- **team spreadsheets** (Google Sheets): marketing promos, restaurant commission contracts, courier shifts and support refunds.

Because nothing connected these sources, leadership couldn't answer basic questions with confidence. Every report meant exporting, copying and reconciling by hand, and the numbers rarely agreed.

As the **data engineer**, my job was to give CDEBite **one strong, unified, tested data set** it can run its analytics on: clean **facts** that show what the business earns, what it spends, and where it loses money.

**Business problems this project answers:**

| | Problem | Question |
|---|---|---|
| 💰 | **P1 Unclear profitability** | How much do we actually keep from each order after discounts and refunds? |
| 🛵 | **P2 Unexplained delivery delays** | When an order is slow, is it the restaurant or the courier? |
| 📣 | **P3 Unverified marketing** | Are promo codes used where and when they're meant to be? |
| 🧹 | **P4 Unreliable data** | Duplicate GPS pings, payment retries, messy spreadsheet formats, changing contracts: can we trust the numbers? |

---

## 🏗️ Architecture

![CDEBite architecture](docs/images/architecture_light.png)

Airflow orchestrates everything, dbt transforms and tests, Terraform provisions the cloud, and GitHub Actions guards every change. **No manual exports, no manual uploads, no hand-reconciled spreadsheets.**

```
Supabase (PostgreSQL) + AWS S3 (Parquet) + Google Sheets x4     ← Sources
                         ↓
                     Airbyte                                    ← Extract & Load (incremental syncs)
                         ↓
          Google Cloud Storage (Parquet)                        ← Data Lake: raw files + load metadata
                         ↓
                  BigQuery  raw                                 ← Raw layer (12 tables, WRITE_TRUNCATE)
                         ↓
              dbt  staging  (12 views)                          ← Clean, cast, deduplicate, test
                         ↓
         dbt  intermediate  (4 ephemeral)                       ← Aggregate to order grain, enrich
                         ↓
              dbt  marts  (fct_orders)                          ← Business rules: commission, net margin
                         ↓
               Power BI / stakeholders                          ← Decisions

Apache Airflow (Astro) orchestrates the whole flow daily          ← Orchestration
Terraform provisions all GCP infrastructure (remote state)        ← IaC
GitHub Actions: CI (lint) on pull request, CD (image) on merge    ← CI/CD
```

**Batch by design:** CDEBite's questions are daily (margin per order, delay patterns, promo misuse), so scheduled runs give fresh-enough data at a fraction of the cost and complexity of streaming.

---

## 🧰 Tech Stack

| Tool | Role |
|---|---|
| **Airbyte** (abctl) | Extract & load: incremental syncs from Supabase, S3 and Google Sheets into GCS as Parquet |
| **Google Cloud Storage** | Data lake / landing zone: raw Parquet files with load metadata, replayable at any time |
| **Google BigQuery** | Cloud data warehouse: `raw`, `staging` and `marts` datasets |
| **dbt Core 1.12** + dbt-bigquery | Transformations, tests, freshness checks and environments (dev / ci / prod) |
| **Apache Airflow 3** (via Astronomer) | Orchestration: daily DAG, dependencies, retries and email alerts |
| **Docker** | One image with Airflow plus a separate dbt virtual environment |
| **GitHub Actions** | CI: `sqlfluff` + `ruff` on every pull request · CD: build and push the image on merge to `main` |
| **Terraform** | Infrastructure as Code: bucket, datasets, service accounts and IAM, with **remote state in GCS** |
| **Linux / Bash (WSL)** | Running containers, inspecting permissions, debugging inside the Airflow container |

---

## ✅ Capstone Requirements Checklist

| Requirement | How it's met | Where |
|---|---|---|
| Raw data in object storage with load metadata | Airbyte writes Parquet to GCS; every row carries `_airbyte_extracted_at` / `_airbyte_raw_id` | GCS bucket, `raw` dataset |
| Data modelling with dbt | staging → intermediate → marts, 17 models, 53 tests, source freshness | `airflow/include/cdebite_dbt/` |
| Orchestration with Airflow | one daily DAG: syncs → loads → freshness → build | `airflow/dags/gcs.py` |
| Idempotency | loads use `WRITE_TRUNCATE`; dbt rebuilds views and tables, so rerunning a day gives the same result | DAG + dbt |
| Incremental loads | Airbyte Incremental / Append on `updated_at` (Supabase) and file last-modified (S3) | Airbyte connections |
| Retries & failure alerts | 2 retries × 5 min; email on final task failure and on run success | `default_args`, SMTP notifier |
| Docker image pushed to a registry | Airflow + `dbt_venv` image built and pushed by CD | `airflow/Dockerfile`, `.github/workflows/` |
| CI (lint) and CD (build/push) | GitHub Actions workflows | `.github/workflows/` |
| Terraform for all infra + remote state | `backend "gcs"` in `provider.tf` | `terraform/` |
| README with architecture diagram | this file | `README.md`, `docs/images/` |
| Slides | presentation deck | [FILL: link to slides] |
| Insights (bonus) | P1–P4 findings and recommendations | [Key Findings](#-key-findings) · [Recommendations](#-recommendations-what-cdebite-should-consider-next) |

---

## 📁 Project Structure

```
cdebite-capstone/
├── .github/
│   └── workflows/
│       ├── ci.yml                      ← CI: sqlfluff + ruff on every pull request
│       └── cd.yml                      ← CD: build + push the Airflow image on merge
│
├── airflow/                            ← Astro (Airflow 3) project
│   ├── dags/
│   │   └── gcs.py                      ← The DAG: syncs → loads → dbt freshness → dbt build
│   ├── include/
│   │   ├── config.py                   ← Bucket, project and dataset names
│   │   └── cdebite_dbt/                ← dbt project
│   │       ├── models/
│   │       │   ├── staging/            ← 12 views: supabase/, s3/, gsheets/
│   │       │   ├── intermediate/       ← 4 ephemeral models (order grain)
│   │       │   └── marts/              ← fct_orders
│   │       ├── macros/                 ← generate_schema_name (dev/ci/prod datasets)
│   │       ├── dbt_project.yml
│   │       ├── profiles.yml            ← reads all secrets from env vars
│   │       └── .sqlfluff               ← SQL lint rules (BigQuery, lowercase)
│   ├── Dockerfile                      ← Astro runtime + dbt in its own venv
│   ├── docker-compose.override.yml     ← mounts service-account keys read-only at runtime
│   ├── requirements.txt                ← Airflow providers (Google, Airbyte)
│   └── .dockerignore
│
├── terraform/                          ← Infrastructure as Code (remote state in GCS)
│   └── provider.tf ...
│
├── docs/
│   ├── images/                         ← architecture diagram, DAG and dashboard screenshots
│   └── architecture.html               ← live animated architecture (GitHub Pages)
│
├── .gitignore
└── README.md
```
[FILL: replace this with your real tree: `tree -L 4 -a -I '.git|.venv|__pycache__|target|logs|credentials|.env'`]

> `.env`, `credentials/` and every service-account key are intentionally **excluded** via `.gitignore` and `.dockerignore`. They contain live GCP credentials and must never be committed or baked into an image. See [Authentication](#-authenticating-the-pipeline-with-gcp).

---

## 🔄 The Pipeline, Layer by Layer

### 1. Extract & Load: Airbyte → GCS
| Source | Sync mode | Why |
|---|---|---|
| Supabase (5 tables) | Incremental, Append, cursor `updated_at` | only new or changed rows each run |
| Supabase `couriers` | Full Refresh, Overwrite | small table, no reliable cursor |
| S3 events & GPS pings | Incremental, Append, cursor = file last-modified | only new files each run |
| Google Sheets ×4 | Full Refresh, Overwrite | sheets are edited by hand; the latest full copy is the truth |

### 2. Load: GCS → BigQuery `raw`
Airflow's `GCSToBigQueryOperator` loads every Parquet file for each of the 12 tables with `WRITE_TRUNCATE`, so the `raw` table always mirrors the lake exactly and reruns are idempotent.

### 3. Transform: dbt
```
raw ──► staging (views)          clean, cast, rename, deduplicate, test
     ──► intermediate (ephemeral) aggregate children to order grain, enrich
     ──► marts (tables)           fct_orders: commission, discount gap, net margin
```
- **Deduplication** with `qualify row_number() over (partition by <key> order by ...) = 1` for append streams, GPS retries and file re-reads.
- **No fan-out:** payments, order items and refunds are aggregated to one row per order **before** joining. A `unique` test on `int_orders__enriched.order_id` proves it.
- **As-of join:** each order is matched to the commission contract that was valid **on the order date**.
- **Money as `NUMERIC`:** `FLOAT64` sums broke exact reconciliation, so all money is cast to exact decimals.

### 4. Environments
| Target | Run by | Writes to |
|---|---|---|
| `dev` | me, on my laptop | `dev_staging`, `dev_marts` |
| `ci` | GitHub Actions | `ci_staging`, `ci_marts` |
| `prod` | Airflow | `staging`, `marts` |

All three read the same `raw`; **only Airflow writes prod.**

---

## 🌀 The DAG

`airflow/dags/gcs.py` builds one daily DAG:

```python
    for connection in CONNECTIONS:
        sync = AirbyteTriggerSyncOperator(                 # Task 1: Airbyte sync per connection
            task_id=f"sync_{connection['name']}",
            airbyte_conn_id="airbyte_airflow_connection",
            connection_id=connection["connection_id"],
        )
        for table in connection["tables"]:
            load = GCSToBigQueryOperator(                    # Task 2: one load per table
                task_id=f"load_{connection['source']}_{table}",
                source_objects=[f"landing/raw/{connection['source']}/{table}/*.parquet"],
                source_format="PARQUET",
                write_disposition="WRITE_TRUNCATE",
                ...
            )
            sync >> load
            load_tasks.append(load)

    dbt_source_freshness = BashOperator(                     # Task 3: is raw data fresh?
        task_id="dbt_source_freshness",
        bash_command=f"{DBT_BIN} source freshness {DBT_FLAGS}",
    )
    dbt_build = BashOperator(                                # Task 4: build + test into prod
        task_id="dbt_build",
        bash_command=f"{DBT_BIN} build {DBT_FLAGS}",
    )

    load_tasks >> dbt_source_freshness >> dbt_build
```

**6 syncs → 12 loads → freshness → build.** dbt starts only after **all 12 loads** succeed, and stops if Supabase or Sheets data is stale. Retries: 2 × 5 min. An email goes out on any task's final failure and when a full run succeeds.

![Airflow DAG](docs/images/dag_graph.png)

### Why dbt runs in its own virtual environment
Airflow and dbt both depend on overlapping Python packages, often at different versions. The Dockerfile creates a **separate `dbt_venv`** inside the same image, so neither breaks the other:
```dockerfile
FROM astrocrpublic.azurecr.io/runtime:3.4-2
RUN python -m venv dbt_venv && \
    dbt_venv/bin/pip install --no-cache-dir dbt-core==1.12.8 dbt-bigquery==1.12.5
```

---

## 🔐 Authenticating the Pipeline with GCP

The pipeline uses **one service account per tool**, each with only the roles it needs (least privilege). **Authentication** answers "who are you?" (a key); **authorization** answers "what are you allowed to do?" (IAM roles).

| Who | Authenticates with | Authorized to |
|---|---|---|
| **Airbyte → Google Sheets** (source) | `airbyte-sa` **JSON key**; each sheet is shared with the service-account email | read the 4 sheets |
| **Airbyte → GCS** (destination) | **HMAC key** (access ID + secret) created for `airbyte-sa` | write Parquet files to the bucket (Storage Object User) |
| **Airflow → Airbyte** | Airbyte **client ID + client secret**, reaching Airbyte's API from inside its container via `host.docker.internal:8000` | trigger syncs |
| **Airflow → GCS + BigQuery** | `airflow-sa` **JSON key** (Airflow connection `google_cloud_default`) | read files (Storage Object Viewer), run load jobs (BigQuery Job User), write `raw` (BigQuery Data Editor) |
| **dbt → BigQuery** | `dbt-sa` **JSON key** (`DBT_KEYFILE`) | read `raw`, build `dev_*`, `ci_*` and prod `staging` / `marts` |
| **GitHub Actions CD → Artifact Registry** | CD service account (created by Terraform), stored as a **GitHub Actions secret** | push the Airflow image |
| **Terraform → GCP** | my identity via **Application Default Credentials** (ADC) | create the bucket, datasets, service accounts and IAM |

**How keys are kept safe:**
- Keys live in `credentials/` on the host, **never in Git and never in the image**.
- `docker-compose.override.yml` mounts them into the container **read-only at runtime**.
- File permissions `640` with group `0`: the container's `astro` user can read the key, while other users on the machine can't.
- Every secret reaches the code through **environment variables** (`.env`, Airflow connections, dbt `env_var()`), so nothing secret is written in the code.

---

## 🚀 How to Run

### Prerequisites
- Google Cloud project with billing enabled (BigQuery, Cloud Storage and IAM APIs on)
- Docker Desktop · [Astro CLI](https://www.astronomer.io/docs/astro/cli/overview) · [abctl](https://docs.airbyte.com/platform/using-airbyte/getting-started/oss-quickstart) (Airbyte) · Terraform · gcloud CLI

### 1. Clone the repository
```bash
git clone https://github.com/Nosakharey/REPO-NAME.git
cd REPO-NAME
```

### 2. Provision infrastructure
```bash
cd terraform
terraform init      # connects to the GCS remote-state backend
terraform plan
terraform apply
```

### 3. Add credentials (not committed)
Place the service-account keys in `credentials/`, then:
```bash
sudo chgrp 0 credentials/*.json && chmod 640 credentials/*.json
```

### 4. Configure environment variables
Create `airflow/.env` (never committed) with these variables:
```
AIRFLOW_CONN_GOOGLE_CLOUD_DEFAULT=...
AIRFLOW_CONN_AIRBYTE_AIRFLOW_CONNECTION=...
AIRFLOW_CONN_SMTP_DEFAULT=...
DBT_KEYFILE=/usr/local/airflow/credentials/dbt-sa.json
GCP_PROJECT_ID=your-project-id
GCP_LOCATION=europe-west3
DBT_TARGET=prod
```

### 5. Start Airbyte and Airflow
```bash
abctl local install        # Airbyte UI at http://localhost:8000; create the 6 connections
cd airflow
astro dev start            # Airflow UI at the address printed in the terminal
```

### 6. Run the pipeline
Trigger `gcs_to_bigquery` in the Airflow UI. All tasks should go green, and `marts.fct_orders` will hold one row per order.

---

## 📊 Key Findings

| Problem | Finding | Recommendation |
|---|---|---|
| 💰 **P1 Profitability** | Net margin **€198,156** on 12,402 delivered orders, which is **€15.98 per order**. Commission is 81% of gross revenue; discounts cost **9.1%** of revenue, more than twice the cost of refunds | Tighten promo control; it's the biggest controllable leak |
| 💰 **P1 Cities** | **Lisbon** has the most orders but the lowest margin per order (**€15.43**), because its commission rate is **19.40%** vs ~20.27% elsewhere. That's about **€2,400** of margin lost | Renegotiate Lisbon commission contracts |
| 💰 **P1 Refunds** | **All 184 loss-making orders** were caused by refunds; **47%** of that refund value was the restaurant's fault (wrong order, missing item) | Charge restaurant-fault refunds back to restaurants |
| 🛵 **P2 Delays** | Courier time is **52%** of delivery and prep is **37%**. The slowest 10% take **64+ min**, with the restaurant **and** the courier each adding ~11 min | Dispatch the courier when the food is nearly ready |
| 📣 **P3 Marketing** | **1,901 of 4,283 promo orders (44%)** used a promo outside its target city; no promo was used outside its dates | Enforce the city rule in the app |
| 🧹 **P4 Reliability** | **832 duplicate GPS pings**: 689 phone retries (same reading, `received_at` +6 s) and 143 pipeline file re-reads. All copies are identical, so deduplication is safe | Deduplicate pings at ingestion on `ping_id` |
| 🧹 **P4 Reliability** | **€13.5k (50%)** of refund value is still *pending*, an open cost exposure | Track pending refunds as a liability |

[FILL: Power BI dashboard screenshots and link, if built]

### Limitations
- Courier cost isn't in the margin: couriers are paid per shift, not per order.
- Discounts are assumed to be funded by CDEBite, not restaurants; pending refunds aren't subtracted.
- The "accept" stage is a constant 5 minutes and orders are flat across hours, so time-of-day analysis isn't meaningful (likely synthetic data).
- Refund timestamps have no time zone and are assumed to be UTC.

---

## 💸 FinOps: What It Costs

- **BigQuery** bills by bytes scanned. Staging views and ephemeral intermediates keep storage minimal; only marts are stored as tables.
- **GCS and BigQuery share one region** (`europe-west3`), so there are no cross-region transfer charges.
- **Airbyte and Airflow run locally** in Docker, with no cloud compute bill during development.
- **Spend for the project period:** [FILL: total from GCP Billing → Reports]
- **BigQuery GiB billed:** [FILL: result from `region-europe-west3.INFORMATION_SCHEMA.JOBS`]

---

## 🧠 What I Learned

- **Grain thinking prevents silent errors:** aggregating child tables to order grain *before* joining is what keeps sums correct. A single `unique` test proves the whole chain.
- **Duplicates have causes, and the cause decides the fix:** pipeline copies and app retries are deduplicated; hand-edited sheets are tested, not deduplicated.
- **Exact types matter for money:** `FLOAT64` made equal amounts compare as unequal, and gave a different count on every run.
- **Containers have their own users and paths:** a key my laptop could read was "NOT READABLE" inside the container until its group and permissions were fixed.
- **Freshness depends on sync mode:** S3 incremental syncs write no new rows on quiet days, so S3 freshness warns rather than blocks the build.
- **dev → ci → prod:** CI approves **code**, and only the orchestrator produces **prod data**.

---

## 🔭 Recommendations: What CDEBite Should Consider Next

### For the business
1. **Renegotiate Lisbon commission contracts.** Lisbon is the biggest market but earns ~€0.65 less per order; matching the other cities' rate recovers ~€2,400 on this period's volume.
2. **Charge restaurant-fault refunds back to restaurants.** Wrong orders and missing items made up 47% of the refund value behind every loss-making order.
3. **Enforce promo rules in the app.** 44% of promo orders broke the city rule. Validate city, dates and minimum subtotal at checkout.
4. **Dispatch couriers closer to food-ready time.** In the slowest orders, both kitchen and courier add ~11 minutes; better timing cuts waiting and the cold-food / late-delivery refunds that follow.
5. **Resolve pending refunds faster.** €13.5k of refunds are still pending and could still reduce margin.
6. **Fix data at the source.** Deduplicate GPS pings on `ping_id` at ingestion, use one date format in the support sheet, and store promo codes in one consistent case.

### For the data platform
1. **Astronomer Cosmos:** one Airflow task per dbt model, for finer retries and lineage in the UI.
2. **Incremental dbt models** for the largest tables, so daily runs scan less data (lower BigQuery cost).
3. **GCP Secret Manager** instead of `.env` files for credentials.
4. **A courier cost model** from shift data, so `net_margin` includes delivery cost.
5. **Funnel analysis** from `app_events`, to see where users drop off (the rest of P3).
6. **Dashboards and data contracts:** a Power BI dashboard on `fct_orders`, and agreed schemas with the teams that own each source.

---

## 👤 Author

**Godwin Nosa (Nosa Agbonze)**. Built as the capstone project for the **Core Data Engineers (CDE) Bootcamp, Cohort 3**.

🔗 GitHub: [github.com/Nosakharey](https://github.com/Nosakharey)
