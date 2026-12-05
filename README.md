# comm_rbac_private_lab

Personal learning project, built on Snowflake sample data only. Not affiliated with any employer.

## What this is

A lab for building a governed data platform on Snowflake entirely as code: role-based access control, data models, a semantic layer, an AI agent and data policies, with every change going through a pull request.

The data is the TPC-H sample set (`SNOWFLAKE_SAMPLE_DATA.TPCH_SF1`). The goal is the platform around it, not ingestion.

## Status

| Part | Tool | State |
|------|------|-------|
| Roles, grants, schemas, ownership, service users | Terraform | Built |
| Remote state with locking | Amazon S3 | Built |
| Terraform plan and apply in CI | GitHub Actions | Next (only a placeholder workflow so far) |
| Staging models, marts, tests, semantic view | dbt | Planned |
| Orchestration | Airflow with Cosmos | Planned (local starter project only) |
| Search and agent | Snowflake Cortex | Planned |
| Row access, masking and aggregation policies | YAML deployer | Planned |

## Tools and how they fit

Solid lines exist today. Dashed lines are planned.

```mermaid
flowchart LR
    dev["Developer"] -->|pull request| gh["GitHub<br/>dev → uat → prod"]

    subgraph local["Run from a laptop"]
        tf["Terraform"]
        boot["Bootstrap SQL<br/>run by hand"]
    end

    dev --> tf
    dev --> boot
    tf <-->|state and lock file| s3[("Amazon S3")]
    tf -->|key pair, TF_ADMIN| sf[("Snowflake")]
    boot --> sf

    gh -.->|plan and apply| tf
    gh -.-> dbt["dbt"]
    airflow["Airflow + Cosmos"] -.->|schedules| dbt
    dbt -.->|builds models| sf
    airflow -.->|re-applies| rap["Policy deployer<br/>from YAML"]
    rap -.-> sf
    agent["Cortex agent<br/>Analyst + Search"] -.->|queries| sf
```

## Snowflake resources

```mermaid
flowchart LR
    subgraph users["Service users (key pair)"]
        u_tf["SVC_TERRAFORM"]
        u_dbt["SVC_DBT"]
        u_rap["SVC_RAP_DEPLOYER"]
        u_agent["SVC_AGENT_CALLER"]
    end

    subgraph db["Database ANALYTICS"]
        staging["Schema STAGING"]
        marts["Schema MARTS"]
        gov["Schema GOVERNANCE"]
    end

    sample[("SNOWFLAKE_SAMPLE_DATA")]
    wh["Warehouse LAB_WH<br/>XSMALL, 60 s auto-suspend"]
    monitor["Resource monitor<br/>LAB_MONITOR"]

    u_tf --> r_tf["TF_ADMIN"]
    u_dbt --> r_t["TRANSFORMER"]
    u_rap --> r_rap["RAP_ADMIN"]
    u_agent --> r_an["ANALYST_EU<br/>ANALYST_US"]

    r_t -->|owns| staging
    r_t -->|owns| marts
    r_t -->|reads| sample
    r_an -->|reads| marts
    r_rap -->|reads| marts
    r_rap -->|creates policies in| gov
    r_tf -->|inherits| r_t
    monitor --> wh
```

The arrows from functional roles show what each one reaches. In Snowflake the privileges sit on access roles, which the functional roles inherit. All roles that run queries also get `USAGE` on `LAB_WH`.

## Role hierarchy

Access roles (`AR_*`) hold privileges on objects. Functional roles map to jobs and inherit access roles. Functional roles are granted to `SYSADMIN`. An arrow means "is granted to".

```mermaid
flowchart BT
    sample["AR_SAMPLE_DATA_READ"]
    read["AR_MARTS_READ"]
    agg["AR_MARTS_AGG_READ"]
    govr["AR_GOVERNANCE_APPLY"]
    use["AR_WH_USE<br/>granted to every functional role below"]

    t["TRANSFORMER"]
    readers["ANALYST_EU, ANALYST_US, ANALYST_GLOBAL<br/>BRAND_TEAM_EU, BRAND_TEAM_US, BRAND_TEAM_GLOBAL<br/>PII_READER"]
    leader["GLOBAL_LEADER"]
    rap["RAP_ADMIN"]

    sample --> t
    read --> readers
    read --> rap
    agg --> leader
    govr --> rap
    use --> t & readers & leader & rap

    t --> sys["SYSADMIN"]
    readers --> sys
    leader --> sys
    rap --> sys
    t --> tfa["TF_ADMIN"]
    tfa --> sys
```

Row-level access by region is handled by policies, not by extra privileges (planned). The full design is in [docs/rbac.md](docs/rbac.md), and the target data model in [docs/data_schema.md](docs/data_schema.md).

## Repository layout

| Folder | Contents |
|--------|----------|
| `terraform/` | Warehouse, database, schemas, roles, grants, ownership, service users |
| `bootstrap/` | SQL run by hand in Snowsight, and ownership checks |
| `docs/` | Role design and data model |
| `airflow/` | Local Astro project |
| `dbt/`, `governance/rap/` | Placeholders for later phases |
| `scripts/` | `doctor.sh` prints the version of each tool |
| `.github/workflows/` | CI |

## Setup

You need a Snowflake account (Enterprise Edition for the policy work), an S3 bucket for state, Terraform 1.10 or later, and a key pair for each service user. Keep private keys outside the repository.

1. As `ACCOUNTADMIN`, run `bootstrap/00_terraform_user.sql` (add the public key) and `bootstrap/01_cost_guardrails.sql`.
2. In `terraform/`, create two files that Git ignores:
   - `backend.hcl`: the state bucket and AWS CLI profile
   - `terraform.tfvars`: `organization_name`, `account_name`, `private_key_path` and `service_public_keys`
3. Run:
   ```bash
   terraform init -backend-config=backend.hcl
   terraform plan -out tfplan
   terraform apply tfplan
   ```
4. As `ACCOUNTADMIN`, run `bootstrap/02_after_apply.sql` and `bootstrap/04_agent_caller.sql` (add the public key).

A saved plan file can contain sensitive values. Don't commit it.

## Branches

| Branch | Purpose |
|--------|---------|
| `dev` | Day-to-day work. Changes are deployed here first. |
| `uat` | Testing before release. Updated only by a pull request from `dev`. |
| `prod` | Production, the default branch (renamed from `main`). Updated only by a pull request from `uat`. |

Flow: `dev` → `uat` → `prod`. Nothing reaches `uat` or `prod` except through a pull request.
