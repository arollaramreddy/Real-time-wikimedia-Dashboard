# StreamingETL - Real-Time Wikimedia Lakehouse Dashboard

StreamingETL is an end-to-end streaming data platform for Wikimedia recent
change events. It ingests live events, buffers them in Kafka, processes them
with Spark, stores them in Azure Data Lake Storage using a medallion lakehouse
layout, orchestrates transformations with Airflow, and serves curated Gold data
through a Streamlit dashboard.

The repository includes local Docker Compose runtime, Spark transformation jobs,
data quality checks, Airflow orchestration, dashboard code, Kubernetes manifests,
and Terraform infrastructure for Azure.

## Overview

The pipeline follows a production-style lakehouse flow:

- Wikimedia recent-change events are read from the public SSE stream.
- Kafka decouples event producers from downstream Spark consumers.
- Spark Structured Streaming writes raw Kafka records to the Bronze layer.
- Batch Spark jobs clean, validate, deduplicate, and model the data.
- Bad records are preserved in a quarantine layer.
- Gold tables are optimized for dashboard and analytics use cases.
- Airflow coordinates recurring transformation and validation steps.
- Streamlit displays operational and analytical metrics.
- Terraform provisions the Azure infrastructure foundation.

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
   events and publishes them to Kafka.
2. `src/data_transformation/kafka_to_bronze.py` consumes Kafka messages with
   Spark Structured Streaming and writes raw records to Bronze.
3. `src/data_transformation/Spark_transformations.py` parses Bronze records,
   validates required fields, cleans data, deduplicates events, and writes valid
   rows to Silver.
4. Invalid records are written to the quarantine layer with quality context.
5. `src/data_transformation/silver_to_gold.py` builds Gold dimensional tables,
   fact tables, and dashboard aggregates.
6. `src/data_visualization/gold_dashboard.py` reads Gold tables and serves the
   dashboard with optional Redis caching.

## Lakehouse Layers

| Layer | Purpose | Format |
| --- | --- | --- |
| Bronze | Raw Kafka messages and metadata | Parquet, partitioned by ingestion date and topic |
| Silver | Cleaned, validated, deduplicated Wikimedia events | Parquet, partitioned by event date |
| Quarantine | Rejected or malformed records with quality context | Parquet |
| Gold | Star schema tables and dashboard aggregates | Parquet |

## Features

- Live ingestion from Wikimedia Recent Changes SSE.
- Kafka producer and Kafka UI for local development.
- Spark Structured Streaming ingestion into ADLS Gen2 paths.
- Bronze, Silver, Gold, and quarantine lakehouse layers.
- Schema validation, required-field checks, deduplication, and bad-record
  isolation.
- Airflow DAG for transformation and validation orchestration.
- Streamlit dashboard backed by Gold tables.
- Optional Redis cache for dashboard reads.
- Docker Compose profiles for local streaming, Airflow, and dashboard services.
- Terraform implementation for Azure resource provisioning.
- GitHub Actions workflow for validation, image build, and optional cloud deploy.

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

## Repository Structure

```text
src/data_extraction        Wikimedia source reader and Kafka producer
src/data_transformation    Spark jobs, lakehouse utilities, quality checks
src/data_visualization     Streamlit dashboard, dashboard validation, Redis cache
src/airflow/dags           Airflow DAG orchestration
k8s                        Kubernetes manifests
terraform                  Azure infrastructure as code
docs                       Architecture notes, demo guide, operations runbook
tests                      Unit and smoke checks
```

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

Validate Terraform:

```bash
terraform fmt -check -recursive terraform
cd terraform
terraform init
terraform validate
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

Default container names:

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

Run Terraform-specific tests:

```bash
uv run pytest tests/test_pipeline.py::TestTerraformFiles -v
```

Run all tests:

```bash
uv run pytest tests/ -v
```

## CI/CD

The GitHub Actions workflow is at:

```text
.github/workflows/ci-cd.yml
```

The workflow installs dependencies, compiles Python files, runs tests, validates
Docker Compose config, builds the app image, and includes optional ACR push and
AKS deploy steps when Azure secrets are configured.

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
