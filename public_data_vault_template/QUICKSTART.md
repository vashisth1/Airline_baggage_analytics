# Quick Start Guide - 5-Minute Setup

## TL;DR - Just Give Me Commands

```bash
# 1. Clone template
git clone <repo> my_vault
cd my_vault

# 2. Setup Python environment
conda env create -f dbt-conda-env.yml
conda activate data_vault_conda_env

# 3. Configure credentials
# Edit env.bat or env.sh with your Snowflake details
# Windows:
env.bat
# Mac/Linux:
source env.sh

# 4. Install dependencies
dbt deps

# 5. Test connection
dbt debug

# 6. Load reference data
dbt seed

# 7. Run all models
dbt run

# 8. Run tests
dbt test

# 9. View documentation
dbt docs generate
dbt docs serve
```

---

## Step-by-Step Detailed Setup

### Prerequisites Check
```bash
# Verify dbt is installed
dbt --version
# Expected: dbt 1.5.0 or higher

# Verify Python
python --version
# Expected: Python 3.9+

# Verify Snowflake credentials available
# You should have:
# - Snowflake Account ID (e.g., xy12345.us-east-1)
# - Username/Email
# - SSH Private Key Path
# - Private Key Passphrase
```

### Phase 1: Environment Setup (2 minutes)

#### Windows Users:
```cmd
# 1. Open Command Prompt or PowerShell
# 2. Navigate to template directory
cd path\to\public_data_vault_template

# 3. Edit environment file
notepad env.bat

# 4. Update these values:
REM Change these values:
set DBT_ENV_SECRET_PRIVATE_KEY_ACCOUNT=xy12345.us-east-1
set DBT_ENV_SECRET_USER=your.email@company.com
set DBT_ENV_SECRET_ROLE=DEV_ROLE
set DBT_ENV_WAREHOUSE=DEV_WH
set DBT_ENV_DATABASE=DEV_DB

# 5. Save and run it
env.bat

# 6. Verify variables set
echo %DBT_ENV_SECRET_PRIVATE_KEY_ACCOUNT%
```

#### Mac/Linux Users:
```bash
# 1. Navigate to template directory
cd path/to/public_data_vault_template

# 2. Edit environment file
nano env.sh
# or
vim env.sh

# 3. Update Snowflake details and save

# 4. Apply environment variables
source env.sh

# 5. Verify variables set
echo $DBT_ENV_SECRET_PRIVATE_KEY_ACCOUNT
```

### Phase 2: Create Python Environment (1.5 minutes)

```bash
# Option A: Using conda (Recommended)
conda env create -f dbt-conda-env.yml
conda activate data_vault_conda_env

# Option B: Using pip and venv (If conda not available)
python -m venv dbt_env
# On Windows:
dbt_env\Scripts\activate
# On Mac/Linux:
source dbt_env/bin/activate
pip install dbt-snowflake>=1.5.0
```

### Phase 3: Install dbt Packages (1.5 minutes)

```bash
# Download dbt packages (AutomateDV, Elementary, etc.)
dbt deps

# Verify packages installed
ls dbt_packages/
# Should see: dbt_artifacts, automate_dv, elementary, dbt_utils
```

### Phase 4: Verify Connection (30 seconds)

```bash
# Test Snowflake connection
dbt debug

# Expected output:
# ✓ Connection test: [1 found]
# ✓ All checks passed!
```

If connection fails:
```bash
# Check your credentials
echo %DBT_ENV_SECRET_PRIVATE_KEY_ACCOUNT%    # Windows
echo $DBT_ENV_SECRET_PRIVATE_KEY_ACCOUNT     # Mac/Linux

# Common issues:
# - Account format should be: account.region.snowflakecomputing.com or account.region
# - SSH key path should exist and be readable
# - Key passphrase should be correct
# - User should have appropriate Snowflake role
```

### Phase 5: Load Reference Data (30 seconds)

```bash
# Load CSV files (seeds) into Snowflake
dbt seed

# Verify seeds loaded
dbt test --select tag:reference_seed
```

### Phase 6: Build Data Vault (depends on data volume, typically < 5 minutes)

```bash
# Build all models (staging views, hubs, satellites, references)
dbt run

# Watch the output for:
# ✓ HUB_EXAMPLE................ created
# ✓ SAT_EXAMPLE_ATTRIBUTES..... created
# ✓ REF_EXAMPLE_CODES.......... created
# ✓ V_STG_EXAMPLE_SOURCE....... created
# etc.

# Expected: ~7 models created
```

### Phase 7: Run Tests (< 1 minute)

```bash
# Execute all configured tests
dbt test

# Should see:
# ✓ not_null_HUB_EXAMPLE_HUB_EXAMPLE_HK...... PASS
# ✓ unique_HUB_EXAMPLE_HUB_EXAMPLE_HK........ PASS
# ✓ raw_vault_count_match_SAT_EXAMPLE....... PASS
# etc.
```

### Phase 8: View Documentation (optional, 1 minute)

```bash
# Generate dbt documentation
dbt docs generate

# Start local documentation server
dbt docs serve

# Open browser to: http://localhost:8000
# View model lineage, descriptions, tests, etc.
```

---

## Common Tasks After Setup

### Add a New Hub Table

**1. Understand the example:**
```
models/RAW_VAULT/HUB_EXAMPLE.sql
├── Uses AutomateDV `hub()` macro
├── Takes business keys as input
└── Generates surrogate hash key automatically
```

**2. Create your staging view:**
```sql
-- models/STAGE/V_STG_YOUR_ENTITY.sql
{{ config(materialized='view', schema='data_vault') }}

SELECT 
    your_business_key_1,
    your_business_key_2,
    attribute_1,
    attribute_2,
    CURRENT_TIMESTAMP() AS LOAD_DTML,
    'SOURCE_SYSTEM' AS RECORD_SOURCE
FROM {{ source('raw_operational_system', 'YOUR_TABLE') }}
WHERE 1=1
```

**3. Create your hub table:**
```sql
-- models/RAW_VAULT/HUB_YOUR_ENTITY.sql
{{ config(materialized='incremental', tags='hub_load', schema='data_vault') }}

{%- set yaml_metadata -%}
source_model: V_STG_YOUR_ENTITY
src_pk: HUB_YOUR_ENTITY_HK
src_nk: 
    - "YOUR_BUSINESS_KEY_1"
    - "YOUR_BUSINESS_KEY_2"
src_ldts:
    - source_column: "LOAD_DTML"
src_source:
    - source_column: "RECORD_SOURCE"
{%- endset -%}

{% set metadata_dict = fromyaml(yaml_metadata) %}
{{ automate_dv.hub(src_pk=metadata_dict["src_pk"],
                   src_nk=metadata_dict["src_nk"], 
                   src_ldts=metadata_dict["src_ldts"],
                   src_source=metadata_dict["src_source"],
                   source_model=metadata_dict["source_model"]) }}
```

**4. Run it:**
```bash
dbt run --select HUB_YOUR_ENTITY
dbt test --select HUB_YOUR_ENTITY
```

### Add a New Satellite Table

**1. Create satellite staging view:**
```sql
-- models/STAGE/V_STG_YOUR_ENTITY_ATTRIBUTES.sql
{{ config(materialized='view', schema='data_vault') }}

SELECT 
    your_business_key_1,
    your_business_key_2,
    attribute_1,
    attribute_2,
    attribute_3,
    CURRENT_TIMESTAMP() AS LOAD_DTML,
    'SOURCE_SYSTEM' AS RECORD_SOURCE
FROM {{ source('raw_operational_system', 'YOUR_TABLE') }}
```

**2. Create satellite table:**
```sql
-- models/RAW_VAULT/SAT_YOUR_ENTITY_ATTRIBUTES.sql
{{ config(materialized='incremental', tags='sat_load', schema='data_vault') }}

{%- set yaml_metadata -%}
source_model: V_STG_YOUR_ENTITY_ATTRIBUTES
src_pk: HUB_YOUR_ENTITY_HK
src_hashdiff: 
  source_column: "SAT_YOUR_ENTITY_HASHDIFF"
  alias: "SAT_HASHDIFF"
src_payload:
    - source_column: "ATTRIBUTE_1"
    - source_column: "ATTRIBUTE_2"
    - source_column: "ATTRIBUTE_3"
src_ldts:
    - source_column: "LOAD_DTML"
src_source:
    - source_column: "RECORD_SOURCE"
{%- endset -%}

{% set metadata_dict = fromyaml(yaml_metadata) %}
{{ automate_dv.sat(src_pk=metadata_dict["src_pk"],
                   src_ldts=metadata_dict["src_ldts"],
                   src_hashdiff=metadata_dict["src_hashdiff"],
                   src_payload=metadata_dict["src_payload"],
                   src_source=metadata_dict["src_source"],
                   source_model=metadata_dict["source_model"]) }}
```

**3. Run it:**
```bash
dbt run
dbt test
```

### Run Specific Models

```bash
# Run single model
dbt run --select HUB_EXAMPLE

# Run by tag
dbt run --select tag:hub_load

# Run multiple models
dbt run --select HUB_EXAMPLE SAT_EXAMPLE_ATTRIBUTES

# Run with dependencies
dbt run --select HUB_EXAMPLE+  # HUB_EXAMPLE and downstream

# Run without dependencies
dbt run --select HUB_EXAMPLE --exclude-children
```

### Full Refresh (Rebuild Everything)

```bash
# Useful when you need to rebuild from scratch
dbt run --full-refresh

# Or for specific model
dbt run --select HUB_EXAMPLE --full-refresh

# WARNING: Deletes all target tables and rebuilds
```

### Run Tests Only

```bash
# All tests
dbt test

# Specific model tests
dbt test --select HUB_EXAMPLE

# Specific test
dbt test --select not_null_HUB_EXAMPLE_HUB_EXAMPLE_HK

# Verbose output
dbt test --select HUB_EXAMPLE --verbose
```

### View Project Structure

```bash
# List all models
dbt ls

# List by tag
dbt ls --select tag:hub_load

# Show DAG (directed acyclic graph)
dbt docs generate && dbt docs serve
```

---

## Troubleshooting Quick Reference

| Issue | Solution |
|-------|----------|
| `dbt debug` fails | Check env variables: `echo %DBT_ENV_*%` (Windows) or `echo $DBT_ENV_*` (Mac/Linux) |
| `ImportError: No module named 'dbt'` | Run `pip install dbt-snowflake` or activate conda env |
| Models fail with "No such table" | Check source definitions in `models/sources.yml` |
| Incremental load not working | Check `materialized='incremental'` in config |
| Permission denied on SSH key | Check key permissions: `chmod 600 ~/.ssh/snowflake_key.p8` (Mac/Linux) |
| `The user does not have a default role` | Ensure DBT_ENV_SECRET_ROLE is set correctly |

---

## Next Resources

- **Full Documentation**: See `README.md`
- **Architecture Details**: See `ARCHITECTURE.md`
- **AutomateDV Docs**: https://github.com/Datavault-UK/automate_dv
- **dbt Docs**: https://docs.getdbt.com
- **Snowflake dbt Docs**: https://docs.getdbt.com/reference/warehouse-setups/snowflake-setup

---

**You're ready to go!** 🚀

Your Data Vault 2.0 implementation is now running. Start customizing the template for your specific business domain.
