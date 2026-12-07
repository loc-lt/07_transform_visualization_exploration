# Glamira Project 07 — Data Transformation & Visualization

Dimensional model on top of the Project 06 raw layer. The fact is one checkout line. Dimensions answer who, what, where, when and how. Amounts stay in the original currency.

| Result | Value |
|---|---:|
| `mart.fact_sales_order_detail` | 35,019 lines |
| Orders after dropping identical retries | 26,031 |
| `mart.dim_customer` | 24,050 (includes the unknown member) |
| `mart.dim_product` | 19,194 (includes the unknown member) |
| `mart.dim_currency` | 40 |
| Order dates | 2020-04-01 → 2020-06-04 UTC |
| dbt | `dbt build` — 79 steps, 0 errors |

## Architecture

```text
raw.glamira_raw          checkout_success only
raw.products             catalog
raw.ip_geo               country / region / city
        │  dbt staging + core
        ▼
mart.fact_sales_order_detail
mart.dim_date  dim_product  dim_customer  dim_location
mart.dim_store dim_device   dim_currency
        │
        ▼
Looker explore `sales`   (LookML in looker/)
```

Project 05 is the source. Project 06 is the lake and the raw tables. This project does not read MongoDB and does not reload GCS.

## Run

```bash
uv sync
uv run dbt debug --profiles-dir .
uv run dbt build --profiles-dir .
```

`dbt build` creates datasets `staging`, `core` and `mart` in `asia-southeast1`, then runs the tests. Running it again replaces the mart tables.

Process notes, in Vietnamese:

- `docs/qua_trinh.md` — why the model looks like this
- `docs/van_hanh.md` — commands, expected numbers, dashboard queries
- `docs/implements.md` — what each file does
