resource "google_project_service" "bigquery" {
  project            = var.project_id
  service            = "bigquery.googleapis.com"
  disable_on_destroy = false
  deletion_policy    = "PREVENT"
}

resource "google_project_service" "cloud_storage" {
  project            = var.project_id
  service            = "storage.googleapis.com"
  disable_on_destroy = false
  deletion_policy    = "PREVENT"
}

resource "google_project_service" "iam" {
  project            = var.project_id
  service            = "iam.googleapis.com"
  disable_on_destroy = false
  deletion_policy    = "PREVENT"
}

resource "google_project_service" "google_sheet" {
  project            = var.project_id
  service            = "sheets.googleapis.com"
  disable_on_destroy = false
  deletion_policy    = "PREVENT"
}

resource "google_project_service" "google_drive" {
  project            = var.project_id
  service            = "drive.googleapis.com"
  disable_on_destroy = false
  deletion_policy    = "PREVENT"
}

resource "google_storage_bucket" "raw_bucket" {
  name                        = var.raw_bucket
  location                    = var.region
  force_destroy               = false
  storage_class               = "STANDARD"
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
  lifecycle_rule {
    action {
      type          = "SetStorageClass"
      storage_class = "NEARLINE"
    }
    condition {
      age = 30
    }
  }
}


resource "google_bigquery_dataset" "dataset" {
  for_each    = var.datasets
  dataset_id  = each.key
  description = "datasets"
  location    = var.region


  labels = {
    env = "default"
  }

}


resource "google_service_account" "service_account" {
  account_id   = "airbyte-sa"
  display_name = "airbyte_service_account"
}

resource "google_storage_bucket_iam_member" "member" {
  bucket = google_storage_bucket.raw_bucket.name
  role   = "roles/storage.objectUser"
  member = "serviceAccount:${google_service_account.service_account.email}"

}

resource "google_storage_hmac_key" "hmac_key_airbyte" {
  service_account_email = google_service_account.service_account.email
}


resource "google_service_account_key" "json_key" {
  service_account_id = google_service_account.service_account.name
}

resource "google_service_account" "airflow_service_account" {
  account_id   = "airflow-sa"
  display_name = "airflow_Service Account"
}


resource "google_storage_bucket_iam_member" "airflow_member_iam" {
  bucket = google_storage_bucket.raw_bucket.name
  role   = "roles/storage.objectViewer"
  member = "serviceAccount:${google_service_account.airflow_service_account.email}"

}

resource "google_bigquery_dataset_iam_member" "airflow_data_editor" {
  dataset_id = google_bigquery_dataset.dataset["raw"].dataset_id
  role       = "roles/bigquery.dataEditor"
  member     = "serviceAccount:${google_service_account.airflow_service_account.email}"
}


resource "google_project_iam_member" "airflow_job_user_project" {
  project = var.project_id
  role    = "roles/bigquery.jobUser"
  member  = "serviceAccount:${google_service_account.airflow_service_account.email}"

}

resource "google_service_account_key" "airflow_json_key" {
  service_account_id = google_service_account.airflow_service_account.name
}


resource "google_service_account" "dbt_service_account" {
  account_id   = "dbt-sa"
  display_name = "dbt_service_account"
}


resource "google_bigquery_dataset_iam_member" "dbt_data_viewer" {
  dataset_id = google_bigquery_dataset.dataset["raw"].dataset_id
  role       = "roles/bigquery.dataViewer"
  member     = "serviceAccount:${google_service_account.dbt_service_account.email}"
}

resource "google_bigquery_dataset_iam_member" "dbt_data_editor" {
  for_each   = setsubtract(var.datasets, ["raw"])
  dataset_id = google_bigquery_dataset.dataset[each.key].dataset_id
  role       = "roles/bigquery.dataEditor"
  member     = "serviceAccount:${google_service_account.dbt_service_account.email}"
}

resource "google_project_iam_member" "dbt_job_user_project" {
  project = var.project_id
  role    = "roles/bigquery.jobUser"
  member  = "serviceAccount:${google_service_account.dbt_service_account.email}"

}

resource "google_service_account_key" "dbt_json_key" {
  service_account_id = google_service_account.dbt_service_account.name
}

moved {
  from = google_project_iam_member.Airflow_job_user_project
  to   = google_project_iam_member.airflow_job_user_project
}