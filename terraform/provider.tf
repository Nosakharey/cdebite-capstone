terraform {
  required_providers {
    google = {
      source = "hashicorp/google"
    version = "~> 8.12" }
  }

  backend "gcs" {
    bucket = "cdebite-tfstate-517407"
    prefix = "terraform/state"
  }
}


provider "google" {
  project = var.project_id
  region  = var.region
}