# StreamingETL - Real-Time Wikimedia Lakehouse Dashboard

I built StreamingETL to demonstrate how a real production-style data engineering
platform is designed from ingestion to analytics. Instead of using static sample
files, this project consumes live Wikimedia recent-change events, processes them
through a streaming pipeline, stores them in a medallion lakehouse, applies data
quality checks, and serves curated analytics through a dashboard.

The goal was not just to build a working pipeline. The goal was to show that I
can think like a data engineer: design reliable data flow, preserve raw data,
separate Bronze/Silver/Gold layers, automate transformations, validate data,
containerize services, and provision cloud infrastructure with Terraform.

## Why I Built This

Modern data platforms need more than a script that moves data from one place to
another. They need streaming ingestion, fault tolerance, clean storage layers,
quality controls, orchestration, reproducible infrastructure, and a useful
serving layer for analytics.

I built this project to practice and demonstrate those skills in one complete
system:

- Ingest real live events from Wikimedia instead of using static demo data.
- Use Kafka to decouple producers and consumers.
- Use Spark Structured Streaming to write raw events into a Bronze lake layer.
- Build Silver data with cleaning, validation, deduplication, and quarantine.
- Build Gold dimensional tables and dashboard-ready aggregates.
- Orchestrate refreshes with Airflow.
- Visualize curated data with Streamlit and Redis caching.
- Provision Azure infrastructure using Terraform.
- Package the platform with Docker and Docker Compose for local development.

## What I Achieved

By building this project, I achieved the following:

| Achievement | What It Shows |
| --- | --- |
| Built an end-to-end streaming pipeline | I can connect source ingestion, messaging, processing, storage, orchestration, and dashboard layers. |
| Used real Wikimedia event data | I can work with live, semi-structured data instead of only controlled sample files. |
| Implemented a medallion lakehouse design | I understand Bronze, Silver, Gold, and quarantine data layers. |
| Added data quality controls | I handled schema checks, null checks, deduplication, late-arriving data, and bad-record isolation. |
| Built Spark transformations | I can process streaming and batch lakehouse data with PySpark. |
| Added Airflow orchestration | I can schedule and coordinate transformation and validation steps. |
| Created a Streamlit analytics dashboard | I can serve curated data to users in an understandable way. |
| Added Redis caching | I considered dashboard performance and repeated read patterns. |
| Containerized the project | I can run a multi-service data stack locally with Docker Compose. |
| Added Terraform infrastructure | I can provision Azure resources with infrastructure as code. |
| Added CI/CD workflow structure | I can support automated testing, image builds, and cloud deployment steps. |

## Interview Explanation

A concise way to explain this project:

> I built a real-time Wikimedia analytics platform that consumes live recent
> change events, publishes them into Kafka, processes them with Spark, stores
> them in Azure Data Lake Storage using Bronze/Silver/Gold lakehouse layers,
> orchestrates transformations with Airflow, and serves Gold metrics through a
> Streamlit dashboard. I also added Terraform to provision Azure storage, AKS,
> ACR, and access wiring, so the project demonstrates both data engineering and
> cloud infrastructure skills.

The main engineering decisions were:

- Kafka separates event ingestion from downstream processing.
- Bronze keeps raw Kafka payloads so data can be replayed.
- Silver stores cleaned and validated events.
- Quarantine preserves bad records for debugging instead of dropping them.
- Gold contains analytics-ready tables so the dashboard does not scan raw data.
- Airflow coordinates recurring Silver and Gold refreshes.
- Terraform makes the Azure infrastructure reproducible.

## Architecture

```text
Wikimedia Recent Changes SSE
        |
        v
Kafka producer -> Kafka topic -> Spark Structured Streaming
        |                         |
        |                         v
        |                 ADLS Gen2 Bronze
        |                         |
        v                         v
Airflow DAG --------------> Spark Bronze to Silver
                                  |
                                  v
                         ADLS Gen2 Silver
                                  |
                         quality checks
                                  |
                  +---------------+---------------+
                  |                               |
                  v                               v
          ADLS Gen2 Quarantine            Spark Silver to Gold
                                                  |
                                                  v
                                         ADLS Gen2 Gold
                                                  |
                                                  v
                                      Streamlit + Redis
```

## Data Flow

1. `src/data_extraction/kafka_extraction.py` reads live Wikimedia recent-change
   events and publishes them into Kafka.
2. `src/data_transformation/kafka_to_bronze.py` consumes Kafka messages with
   Spark Structured Streaming and writes raw records to the Bronze layer.
3. `src/data_transformation/Spark_transformations.py` parses Bronze records,
   validates required fields, cleans data, deduplicates events, and writes valid
   rows to Silver.
4. Bad or malformed records are written to the quarantine layer with quality
   context so they can be investigated later.
5. `src/data_transformation/silver_to_gold.py` builds Gold dimensional tables,
   fact tables, and dashboard aggregates.
6. `src/data_visualization/gold_dashboard.py` reads Gold tables and serves the
   analytics dashboard with optional Redis caching.

## Lakehouse Layers

| Layer | Purpose | Format |
| --- | --- | --- |
| Bronze | Raw Kafka messages and metadata | Parquet, partitioned by ingestion date and topic |
| Silver | Cleaned, validated, deduplicated Wikimedia events | Parquet, partitioned by event date |
| Quarantine | Rejected or malformed records with quality context | Parquet |
| Gold | Star schema tables and dashboard aggregates | Parquet |

## Tech Stack

| Area | Tools |
| --- | --- |
| Source | Wikimedia Recent Changes SSE |
| Messaging | Apache Kafka, Kafka UI |
| Processing | PySpark, Spark Structured Streaming |
| Storage | Azure Data Lake Storage Gen2 compatible `abfss://` paths |
| Orchestration | Apache Airflow |
| Data Quality | Schema validation, null checks, deduplication, quarantine |
| Visualization | Streamlit, Redis |
| Local Runtime | Docker, Docker Compose, uv |
| Infrastructure | Terraform, AzureRM, AKS, ACR, ADLS Gen2 |
| CI/CD | GitHub Actions |

## Terraform Infrastructure

The `terraform/` directory provisions the Azure foundation for the platform.

| File | Responsibility |
| --- | --- |
| `terraform/main.tf` | Provider configuration, random suffix, shared tags, resource group |
| `terraform/variables.tf` | Azure, storage, ACR, AKS, autoscaling, and tag variables |
| `terraform/storage.tf` | ADLS Gen2 account and required lakehouse containers |
| `terraform/aks.tf` | Azure Container Registry, AKS cluster, and ACR pull role assignment |
| `terraform/outputs.tf` | Storage, ACR, AKS, kubeconfig, and sensitive key outputs |

Terraform creates:

- Azure resource group.
- ADLS Gen2 storage account with hierarchical namespace enabled.
- Private `bronze`, `silver`, `gold`, and `quarantine` containers.
- Azure Container Registry.
- AKS cluster with managed identity.
- Autoscaling AKS node pool from 2 to 6 nodes.
- `AcrPull` access from AKS to ACR.

Validation completed:

```bash
terraform fmt -check -recursive terraform
terraform init -backend=false
terraform validate
uv run pytest tests/test_pipeline.py::TestTerraformFiles -v
```

Result: Terraform formatting, provider initialization, Terraform validation,
and Terraform-specific tests passed.

## Repository Structure

```text
src/data_extraction        Wikimedia source reader and Kafka producer
src/data_transformation    Spark jobs, lakehouse utilities, quality checks
src/data_visualization     Streamlit dashboard, dashboard validation, Redis cache
src/airflow/dags           Airflow DAG orchestration
k8s                        Kubernetes manifests currently present in the repo
terraform                  Azure infrastructure as code
docs                       Architecture notes, demo guide, operations runbook
tests                      Unit and smoke checks
```

## Infrastructure Setup

Prerequisites:

- Terraform 1.5 or newer.
- Azure CLI authenticated with `az login`.
- An active Azure subscription.

Run Terraform:

```bash
cd terraform

terraform init

terraform plan \
  -var="subscription_id=<YOUR_SUBSCRIPTION_ID>" \
  -var="resource_group_name=streamingetl-rg" \
  -var="location=eastus"

terraform apply \
  -var="subscription_id=<YOUR_SUBSCRIPTION_ID>"
```

Get AKS credentials:

```bash
az aks get-credentials \
  --resource-group streamingetl-rg \
  --name streamingetl-aks
```

Useful outputs:

```bash
terraform output storage_account_name
terraform output -raw storage_account_primary_key
terraform output acr_login_server
terraform output aks_cluster_name
```

Use `storage_account_name` for `AZURE_STORAGE_ACCOUNT_NAME` and
`storage_account_primary_key` for `AZURE_STORAGE_ACCOUNT_KEY` in `.env`.

## Environment Setup

Copy the example environment file:

```bash
cp .env.example .env
```

Install Python dependencies:

```bash
uv sync
```

Fill these values before writing to Azure Storage:

```text
AZURE_STORAGE_ACCOUNT_NAME
AZURE_STORAGE_ACCOUNT_KEY
AZURE_BRONZE_CONTAINER_NAME
AZURE_SILVER_CONTAINER_NAME
AZURE_GOLD_CONTAINER_NAME
AZURE_QUARANTINE_CONTAINER_NAME
```

Default container names match the Terraform implementation:

```text
bronze
silver
gold
quarantine
```

## Run With Docker Compose

Start Kafka and Kafka UI:

```bash
docker compose up -d
```

Run the full local stack:

```bash
docker compose --profile streaming --profile airflow --profile dashboard up -d --build
```

Open local services:

```text
Kafka UI:   http://localhost:9091
Airflow:    http://localhost:8080
Dashboard:  http://localhost:8501
```

Follow logs:

```bash
docker compose logs -f wikimedia-producer-stream kafka-to-bronze-stream airflow dashboard
```

## Run Pipeline Steps Manually

Produce events to Kafka:

```bash
uv run python src/data_extraction/kafka_extraction.py --limit 10
```

Write Kafka messages to Bronze:

```bash
uv run python src/data_transformation/kafka_to_bronze.py --limit 10
```

Transform Bronze to Silver:

```bash
uv run python src/data_transformation/Spark_transformations.py --write-silver
```

Build Gold tables:

```bash
uv run python src/data_transformation/silver_to_gold.py
```

Validate dashboard data:

```bash
uv run python src/data_visualization/dashboard_data_check.py
```

Run the dashboard:

```bash
uv run streamlit run src/data_visualization/gold_dashboard.py
```

## Tests

Run the Terraform checks:

```bash
uv run pytest tests/test_pipeline.py::TestTerraformFiles -v
```

Run all tests:

```bash
uv run pytest tests/ -v
```

Current note: Terraform-specific tests pass. Some full-suite checks may fail if
local Kafka dependencies are not installed or if Kubernetes manifests referenced
by the test file are still being completed.

## CI/CD

The GitHub Actions workflow is at:

```text
.github/workflows/ci-cd.yml
```

It installs dependencies, compiles Python files, runs tests, validates Docker
Compose config, builds the app image, and includes optional ACR push and AKS
deploy steps when Azure secrets are configured.

Required GitHub secrets for the Azure deploy path:

- `AZURE_CREDENTIALS`
- `ACR_NAME`
- `AKS_CLUSTER_NAME`
- `AKS_RESOURCE_GROUP`

## Useful Commands

Restart Airflow after DAG changes:

```bash
docker compose restart airflow
```

Rebuild the dashboard:

```bash
docker compose --profile dashboard up -d --build dashboard
```

Stop the stack:

```bash
docker compose down
```

Stop the stack and remove named volumes:

```bash
docker compose down -v
```
