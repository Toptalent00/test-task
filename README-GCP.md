# Django RealWorld -> Google Cloud (minimal deployment overlay)

This is a **drop-in deployment layer** for `gothinkster/django-realworld-example-app`.
Copy these files into the repository root and use them as a minimal starting point for:

- building a container image
- deploying to Cloud Run via Cloud Build
- connecting the app to Cloud SQL for PostgreSQL
- provisioning the core GCP prerequisites with Terraform

## What I implemented

### 1) Dockerization

Files:

- `Dockerfile`
- `.dockerignore`
- `entrypoint.sh`
- `requirements-prod.txt`
- `conduit/settings_gcp.py`

Approach:

- Keep the app close to the upstream repo instead of refactoring it.
- Add a small `settings_gcp.py` overlay rather than rewriting `conduit/settings.py`.
- Use `gunicorn` as the web server.
- Use `whitenoise` so static files can be served directly from the container.
- Run `collectstatic` and `migrate` during container startup for a minimal working setup.

### 2) Cloud Build -> Cloud Run

File:

- `cloudbuild.yaml`

Approach:

- Build the image.
- Push it to Artifact Registry.
- Deploy it to Cloud Run.
- Attach the Cloud SQL instance with `--add-cloudsql-instances`.
- Pass the database settings to Django through environment variables.

This is intentionally a **pipeline skeleton** rather than a full CI/CD system.

### 3) Database connectivity (Cloud SQL)

Files:

- `conduit/settings_gcp.py`
- `terraform/*.tf`

Approach:

- Provision a PostgreSQL Cloud SQL instance.
- Provision a database and application user.
- Connect from Cloud Run over the Cloud SQL socket mounted at `/cloudsql/<INSTANCE_CONNECTION_NAME>`.
- Keep authentication simple with a database username/password for now.

### 4) Terraform for core infrastructure

Files:

- `terraform/versions.tf`
- `terraform/variables.tf`
- `terraform/main.tf`
- `terraform/outputs.tf`
- `terraform/terraform.tfvars.example`

Provisioned:

- required APIs
- Artifact Registry repository
- runtime service account for Cloud Run
- minimal IAM for the deployer and runtime service account
- Cloud SQL instance + database + user

## Why I simplified it this way

The repository is old and the task explicitly favors pragmatism over completeness. Under time constraints I prioritized:

1. a clear deployment path
2. minimal app changes
3. understandable infrastructure structure
4. explicit trade-offs in the README

## What I intentionally simplified or skipped

### Secrets management

`cloudbuild.yaml` passes `DB_PASSWORD` as a substitution for simplicity.

For a real deployment, I would move this to **Secret Manager** and inject it into Cloud Run as a secret env var.

### Migration strategy

Running `python manage.py migrate` in container startup is the fastest way to get a demo deployment working.

For production I would move migrations into a separate step:

- a Cloud Run Job, or
- a dedicated Cloud Build migration step before shifting traffic

That avoids multiple instances racing migrations during scale-out.

### Runtime upgrade / dependency modernization

I kept the Docker setup compatibility-first because the upstream project is a legacy Django codebase.

If this were a real service, my first engineering task would be:

- upgrade Python
- upgrade Django / DRF
- remove legacy pins
- then switch to a current slim base image

### Private networking

Not implemented in Terraform in this minimal version.

The current version uses the simplest Cloud Run + Cloud SQL integration path so the app can deploy with fewer moving parts.

## IAM-based database authentication

I did **not** implement IAM DB auth in this minimal version because it adds complexity relative to the value of this time-boxed exercise.

### How I would implement it next

1. Enable IAM database authentication on the Cloud SQL instance.
2. Create a Cloud SQL IAM database user mapped to the Cloud Run runtime service account.
3. Grant the runtime service account:
   - `roles/cloudsql.instanceUser`
   - `roles/cloudsql.client`
4. Replace the static database password flow with a Cloud SQL connector / auth-proxy based connection that uses short-lived IAM credentials.

### Why I skipped it for now

- The current Django stack is legacy, so I preferred the lowest-friction path first.
- Password auth is easier to explain and gets the app running quickly.
- IAM DB auth is the right next step once the basic deployment works.

## Private connectivity design

If I were continuing this work, I would move to **private IP connectivity** between Cloud Run and Cloud SQL.

### Recommended design

- Put Cloud SQL on **private IP**.
- Configure Cloud Run with **Direct VPC egress** to a subnet in the same region.
- Route **private ranges only** unless the service has a reason to send all egress through the VPC.
- Lock ingress and firewall rules down around only the traffic the service needs.

### Alternatives

- If Direct VPC egress is not available because of org constraints, use **Serverless VPC Access**.
- If I also needed private inbound access to Cloud Run from internal systems, I would front Cloud Run with an internal/external HTTPS load balancer and design around that requirement explicitly.

I did not use PSC here because the main requirement in this exercise was a pragmatic, minimal app deployment rather than a full private service mesh design.

## What I would do next for production

### Security

- move secrets to Secret Manager
- implement IAM DB auth
- set restricted ingress on Cloud Run
- add least-privilege IAM review
- upgrade the application/runtime off the legacy Python/Django stack

### Reliability

- move migrations out of request-serving startup
- enable backups + PITR on Cloud SQL
- add startup/readiness probes where appropriate
- add staging and production environments

### Scalability / performance

- tune Cloud Run concurrency, CPU, memory, min instances
- add connection pooling strategy and validate DB limits
- move static/media to dedicated storage/CDN if needed

### CI/CD

- run tests before deploy
- use separate deploy service account(s)
- add branch-based environments and approvals
- optionally introduce Cloud Deploy for promotion between environments

## Suggested usage

### 1) Copy overlay into the repo root

Copy the files from this directory into the checked-out application repository.

### 2) Provision base infrastructure

```bash
cd terraform
terraform init
terraform apply \
  -var project_id=my-gcp-project \
  -var deployer_principal=serviceAccount:1234567890@cloudbuild.gserviceaccount.com
```

Use the Terraform outputs to fill the Cloud Build substitutions.

### 3) Build and deploy

From the repo root:

```bash
gcloud builds submit \
  --config cloudbuild.yaml \
  --substitutions=_REGION=europe-west1,_AR_REPOSITORY=realworld,_SERVICE_NAME=django-realworld,_IMAGE_TAG=manual,_INSTANCE_CONNECTION_NAME=project:region:instance,_DB_NAME=conduit,_DB_USER=conduit,_DB_PASSWORD=change-me,_ALLOWED_HOSTS='*',_RUNTIME_SA=django-realworld-run@my-gcp-project.iam.gserviceaccount.com
```

## Summary

This submission aims for the smallest coherent deployment story:

- **containerize the app**
- **provision the key GCP dependencies**
- **deploy to Cloud Run**
- **connect to Cloud SQL**
- **document the important trade-offs clearly**

That felt like the best balance between correctness, simplicity, and time-boxed execution.
