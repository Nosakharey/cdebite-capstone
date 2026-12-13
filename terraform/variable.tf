variable "raw_bucket" {
  type        = string
  description = "my bucket"
  default     = "cdebite-raw"
}


variable "project_id" {
  type        = string
  description = "project id"
  default     = "cdebite-capstone-517407"
}

variable "region" {
  type        = string
  description = "region for bucket"
  default     = "europe-west3"
}

variable "datasets" {
  type        = set(string)
  description = "datasets to create"
  default     = ["raw", "dev_staging", "dev_marts", "ci_staging", "ci_marts", "staging", "marts"]

}