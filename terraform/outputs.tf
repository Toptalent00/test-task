output "artifact_registry_repository" {
  value = google_artifact_registry_repository.app.repository_id
}

output "artifact_registry_image_prefix" {
  value = "${var.region}-docker.pkg.dev/${var.project_id}/${google_artifact_registry_repository.app.repository_id}/${var.service_name}"
}

output "runtime_service_account_email" {
  value = google_service_account.run_runtime.email
}

output "instance_connection_name" {
  value = google_sql_database_instance.postgres.connection_name
}

output "db_name" {
  value = google_sql_database.app.name
}

output "db_user" {
  value = google_sql_user.app.name
}

output "db_password" {
  value     = random_password.db_password.result
  sensitive = true
}

output "cloudbuild_substitutions" {
  value = {
    _REGION                   = var.region
    _AR_REPOSITORY            = google_artifact_registry_repository.app.repository_id
    _SERVICE_NAME             = var.service_name
    _INSTANCE_CONNECTION_NAME = google_sql_database_instance.postgres.connection_name
    _DB_NAME                  = google_sql_database.app.name
    _DB_USER                  = google_sql_user.app.name
    _RUNTIME_SA               = google_service_account.run_runtime.email
  }
}
