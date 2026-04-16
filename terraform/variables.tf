variable "project_id" {
  description = "Google Cloud project ID."
  type        = string
}

variable "region" {
  description = "Primary region for Cloud Run, Artifact Registry, and Cloud SQL."
  type        = string
  default     = "europe-west1"
}

variable "service_name" {
  description = "Cloud Run service name."
  type        = string
  default     = "django-realworld"
}

variable "artifact_registry_repository_id" {
  description = "Artifact Registry repository ID for Docker images."
  type        = string
  default     = "realworld"
}

variable "db_instance_name" {
  description = "Cloud SQL instance name."
  type        = string
  default     = "django-realworld-db"
}

variable "db_name" {
  description = "Application database name."
  type        = string
  default     = "conduit"
}

variable "db_user" {
  description = "Application database user name."
  type        = string
  default     = "conduit"
}

variable "db_tier" {
  description = "Cloud SQL machine tier."
  type        = string
  default     = "db-f1-micro"
}

variable "deployer_principal" {
  description = "IAM member that will run Cloud Build/deploys, for example serviceAccount:1234567890@cloudbuild.gserviceaccount.com."
  type        = string
}
