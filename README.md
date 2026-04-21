# Smartsheet Account Loader

Ruby standalone script for the Solutions Architect exercise. It reads account data from a CSV and loads it into Smartsheet using a geographic hierarchy:

- `State`
- `City`
- `Account`

The loader builds hierarchy from `config.yml` using the configured geographic levels. With the provided sample data, the recommended hierarchy is `State -> City -> Account`. Totals for the `ARR` column are added at every parent level with a Smartsheet formula so totals remain dynamic inside the sheet.

## Architecture

The code is split by responsibility, so the integration is easier to maintain:

- `main.rb`: Minimal entrypoint
- `lib/account_sheet_loader.rb`: Top level orchestration
- `lib/app_config.rb`: Typed access to `config.yml`
- `lib/account_csv_reader.rb`: CSV parsing and normalization
- `lib/smartsheet_client.rb`: HTTP client for the Smartsheet API
- `lib/sheet_service.rb`: Sheet creation, column validation, row creation, and sheet cleanup
- `lib/row_factory.rb`: Payload generation for group rows, account rows, and formula cells
- `lib/legacy_row_loader.rb`: Original row-by-row loading strategy
- `lib/optimized_row_loader.rb`: Lower request batch loading strategy
- `lib/env_loader.rb`: Lightweight `.env` loader
- `lib/smartsheet_error.rb`: Custom error type for API failures

## Requirements

- Ruby 3.2+ available locally
- A Smartsheet account with API access enabled
- A Smartsheet API token

## Setup

1. Copy `.env.example` to `.env`
2. Set `SMARTSHEET_ACCESS_TOKEN`
3. Optionally set `SMARTSHEET_SHEET_ID` if you want to load into an existing sheet
4. Review `config.yml`

## Run

```bash
ruby main.rb
```

## Behavior

- If `SMARTSHEET_SHEET_ID` is not provided and `create_sheet_if_missing: true`, the script creates a new sheet.
- If `clean_sheet_before_load: true`, the script deletes existing rows before loading fresh data.
- Parent rows use `=SUM(CHILDREN())` in the `ARR` column.
- If `optimized_row_batches: true`, the script uses a lower-request loading path that batches parent and child row creation as much as Smartsheet row-location rules allow.

## Loading Modes

### Legacy Mode

When `optimized_row_batches: false`, the script uses the simpler loading path:

- Creates parent rows one at a time
- Creates child rows under each parent
- Updates parent rows afterward to add the `ARR` total formula

This path is easier to debug.

### Optimized Mode

When `optimized_row_batches: true`, the script reduces API requests:

- Creates parent rows in batches where Smartsheet allows it
- Includes `=SUM(CHILDREN())` in the initial parent row payload
- Batches account rows under the same parent
- Avoids separate formula update calls for parent rows

This path is more efficient and better aligned with production style integrations.

## Configuration

`config.yml` controls:

- API base URL and integration source header
- Whether to create a sheet automatically
- Whether to clear existing rows first
- Whether to use the optimized low-request batch loader
- CSV file path
- Column titles
- Grouping levels such as `country`, `state`, and `city`

## Execution Flow

1. Load environment variables from `.env`
2. Load application settings from `config.yml`
3. Read and normalize the CSV
4. Resolve the target sheet or create a new one
5. Validate that the target sheet has the required columns
6. Clear existing rows if configured
7. Load rows using either the legacy or optimized strategy
8. Print counters for grouping rows and account rows

## Assumptions

- `arr` in the CSV is the numeric ARR value to load.
- Because the provided CSV only contains `United States`, the hierarchy uses `state -> city -> account` instead of `country -> state -> city`.
- A full reload is acceptable for the exercise and is simpler to explain than an upsert strategy.

## Technical Decisions

- Ruby standalone was chosen over Rails to keep the exercise focused on integration logic instead of web application setup.
- Configuration is externalized to `config.yml` and `.env` to avoid hard coded values.
- Parent totals are implemented as Smartsheet formulas so the aggregation remains dynamic inside the sheet.
- Two loading strategies were kept intentionally: one optimized for clarity, the other optimized for fewer API requests.

## Questions For The Customer

- Should the integration replace the full sheet each time or update existing rows in place?
- Do they want grouping by `state -> city`, or do they require an additional `country` level for future multi country data?
- Should ARR totals remain formula driven in Smartsheet, or can they be computed externally and uploaded as static values?
