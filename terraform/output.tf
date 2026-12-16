output "secret_key" {
  value       = google_storage_hmac_key.hmac_key_airbyte.secret
  sensitive   = true
  description = "airbyte secret key for service account"
}

output "access_id" {
  value       = google_storage_hmac_key.hmac_key_airbyte.access_id
  description = "airbyte access key for service account"
}

output "email_airbyte" {
  value       = google_service_account.service_account.email
  description = "airbyte email addresss"
}

output "json_key_decode" {
  value       = base64decode(google_service_account_key.json_key.private_key)
  sensitive   = true
  description = "value"

}

output "airflow_sa_json_key_decode" {
  value       = base64decode(google_service_account_key.airflow_json_key.private_key)
  sensitive   = true
  description = "value"

}

output "dbt_sa_json_key_decode" {
  value       = base64decode(google_service_account_key.dbt_json_key.private_key)
  sensitive   = true
  description = "value"

}
