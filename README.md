# Data Vault 2.0 dbt Template - Public Reference Implementation

This is a comprehensive, production-ready template for implementing **Data Vault 2.0** using **AutomateDV** framework with **dbt** and **Snowflake**.

## 📁 Folder Structure

```
public_data_vault_template/
├── models/
│   ├── RAW_VAULT/              # Core Data Vault tables
│   │   ├── HUB_*.sql           # Hub (Core entities with business keys)
│   │   ├── SAT_*.sql           # Satellites (Attributes & changes over time)
│   │   └── REF_*.sql           # Reference (Static lookup data)
│   │
│   ├── STAGE/                  # Staging layer views
│   │   ├── V_STG_*.sql         # Staging views for data preparation
│   │   └── V_STG_LKP_*.sql     # Lookup views for enrichment
│   │
│   ├── TEST/                   # Analytics/Reporting layer (optional)
│   │   └── TEST_*.sql          # Mart tables for consumption
│   │
│   └── sources.yml             # Source table definitions
│
├── tests/
│   ├── generic/                # Custom test macros
│   │   ├── raw_vault_count_match.sql
│   │   ├── src_tgt_counts_check.sql
│   │   └── satellite_hub_relationship.sql
│   │
│   └── [specific test files]
│
├── seeds/                      # Reference data (static CSVs)
│   ├── REF_*.csv
│   └── [lookup tables]
│
├── macros/                     # Custom dbt macros
│   ├── snowflake_surrogate_key.sql
│   ├── snowflake_get_sequence.sql
│   ├── custom_schemas.sql
│   ├── dbt_time_of_day.sql
│   └── copy_logs_to_snowflake.sql
│
├── analyses/                   # Ad-hoc SQL analysis scripts
├── dbt_project.yml             # dbt configuration
├── packages.yml                # dbt dependencies
├── profiles.yml                # Snowflake connection config
├── env.sh / env.bat            # Environment variable setup
└── README.md                   # This file
```

## 🚀 Quick Start Guide

### Prerequisites
- **dbt CLI** >= 1.5.0
- **Python** 3.9+
- **Snowflake** account with appropriate permissions
- **SSH Key** for Snowflake private key authentication

### Step 1: Clone & Setup
```bash
# Clone this template to your new project
git clone <this-repo> my_data_vault_project
cd my_data_vault_project

# Create conda environment (optional but recommended)
conda env create -f dbt-conda-env.yml
conda activate data_vault_conda_env
```

### Step 2: Configure Environment Variables
```bash
# Linux/Mac
source env.sh
# OR Windows
env.bat
```

Edit the environment file with your Snowflake credentials:
- `DBT_ENV_SECRET_PRIVATE_KEY_ACCOUNT`: Your Snowflake account identifier
- `DBT_ENV_SECRET_USER`: Your Snowflake user email
- `DBT_ENV_SECRET_ROLE`: Your Snowflake role (e.g., DEV_ROLE)
- `DBT_ENV_WAREHOUSE`: Your warehouse name
- `DBT_ENV_DATABASE`: Your database name

### Step 3: Install Dependencies
```bash
dbt deps
```

### Step 4: Debug Connection
```bash
dbt debug
# Expected output: Connection successful
```

### Step 5: Load Reference Data
```bash
dbt seed
# Loads REF_*.csv files into Snowflake
```

### Step 6: Run Models
```bash
# Run all models
dbt run

# Run specific model
dbt run --select HUB_EXAMPLE

# Run by tag (e.g., 'hub_load' tag)
dbt run --select tag:hub_load

# Run and test
dbt run --select HUB_EXAMPLE
dbt test --select HUB_EXAMPLE
```

## 📚 Data Vault 2.0 Concepts

### Hub Tables (HUB_*)
**Purpose**: Store unique business entities and their surrogate keys
- Contains **business keys** (natural keys from source)
- Contains **hash key** (surrogate key MD5 hash)
- Contains **load date-time** (when record was first loaded)
- Contains **record source** (which system provided it)

**Example**: `HUB_EXAMPLE.sql`
```sql
{{ automate_dv.hub(
    src_pk='HUB_EXAMPLE_HK',
    src_nk=['BUSINESS_KEY_1', 'BUSINESS_KEY_2'],
    src_ldts=['LOAD_DTML'],
    src_source=['RECORD_SOURCE'],
    source_model=['V_STG_EXAMPLE']
) }}
```

### Satellite Tables (SAT_*)
**Purpose**: Store attributes and their changes over time
- Contains **hash key** (links to Hub)
- Contains **hash diff** (detects changes)
- Contains **payload** (attributes being tracked)
- Contains **load date-time** (version timestamp)
- Supports **Type 2 Slowly Changing Dimensions**

**Example**: `SAT_EXAMPLE_ATTRIBUTES.sql`
```sql
{{ automate_dv.sat(
    src_pk='HUB_EXAMPLE_HK',
    src_hashdiff={'source_column': 'SAT_PAYLOAD_HASH'},
    src_payload=['ATTRIBUTE_1', 'ATTRIBUTE_2'],
    src_ldts=['LOAD_DTML'],
    src_source=['RECORD_SOURCE'],
    source_model=['V_STG_EXAMPLE_SATELLITE']
) }}
```

### Reference Tables (REF_*)
**Purpose**: Store static lookup/reference data
- Contains **code values** and descriptions
- Contains **effective dates** (when valid)
- Tracks **slow-changing dimensions**

**Example**: `REF_EXAMPLE_CODES.sql`
```sql
{{ automate_dv.ref(
    src_pk='REF_EXAMPLE_HK',
    src_code=['CODE_COLUMN'],
    src_ldts=['LOAD_DTML'],
    src_source=['RECORD_SOURCE'],
    source_model=['V_STG_REFERENCE_EXAMPLE']
) }}
```

### Staging Views (V_STG_*)
**Purpose**: Prepare and clean raw data for vault loads
- Join multiple source systems
- Apply business logic and transformations
- Add hash columns (HK, HASHDIFF)
- Filter data quality issues
- Prepare data for incremental loads

**Key Features**:
- Materialize as **VIEW** (lightweight)
- Apply data quality filters
- Include date filtering for incremental processing
- Support variable filters for selective loads

### Test/Mart Layer (TEST_*)
**Purpose**: Provide analytics-ready tables for reporting
- Denormalize vault data for performance
- Include latest versions of satellites
- Join relevant dimensions
- Support business intelligence tools

## 🔧 Customization Guide

### Adding a New Hub Table

1. **Create staging view** `models/STAGE/V_STG_MY_ENTITY.sql`
2. **Create hub table** `models/RAW_VAULT/HUB_MY_ENTITY.sql`
3. **Define sources** in `models/sources.yml`
4. **Add tests** in `models/TEST/HUB_MY_ENTITY.yml`

### Example:
```sql
-- models/RAW_VAULT/HUB_CUSTOMER.sql
{{ config(materialized='incremental', tags='customer_hub', schema='data_vault') }}

{%- set yaml_metadata -%}
source_model: V_STG_CUSTOMER
src_pk: HUB_CUSTOMER_HK
src_nk: 
    - "CUSTOMER_ID"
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

### Adding a New Satellite Table

1. **Create satellite staging view** `models/STAGE/V_STG_CUSTOMER_ATTRIBUTES.sql`
2. **Create satellite table** `models/RAW_VAULT/SAT_CUSTOMER_PROFILE.sql`
3. **Add tests** in `models/TEST/SAT_CUSTOMER_PROFILE.yml`

## ✅ Testing Strategy

### Included Test Types

1. **Unit Tests** (dbt built-in):
   - `not_null`: Column has no NULL values
   - `unique`: Column values are unique
   - `relationships`: Foreign key relationship
   - `accepted_values`: Values in allowed list

2. **Custom Tests** (generic):
   - `raw_vault_count_match`: Compare source vs target record counts
   - `src_tgt_counts_check`: Validate distinct keys match
   - `satellite_hub_relationship`: Ensure no orphaned records

3. **Running Tests**:
```bash
# Run all tests
dbt test

# Run specific test
dbt test --select HUB_EXAMPLE

# Run by test type
dbt test --select tag:hub_test

# Show test results
dbt test --select HUB_EXAMPLE --verbose
```

## 📊 AutomateDV Package Details

**AutomateDV** is a dbt package that implements Data Vault 2.0 patterns:
- ✅ Automatic hash key calculation
- ✅ Incremental loads with change detection
- ✅ Satellite versioning (Type 2 SCD)
- ✅ Link table support
- ✅ PIT (Point-in-Time) tables
- ✅ Bridge tables

**Documentation**: https://github.com/Datavault-UK/automate_dv

## 🔐 Security Best Practices

1. **Credentials Management**:
   - Never commit `env.sh`, `env.bat`, or `profiles.yml` with real credentials
   - Use environment variables or Airflow secrets
   - Use SSH key authentication (more secure than passwords)

2. **Version Control**:
   - Add sensitive files to `.gitignore`
   - Store credentials in secure vault
   - Use branch protection rules

3. **Access Control**:
   - Use Snowflake roles for least privilege
   - Separate dev/test/prod credentials
   - Audit model executions

## 📋 Common Commands

```bash
# Install dependencies
dbt deps

# Compile models (no execution)
dbt compile

# Run all models
dbt run

# Run specific model/tag
dbt run --select HUB_EXAMPLE
dbt run --select tag:hub_load

# Full refresh (rebuild from scratch)
dbt run --full-refresh

# Run tests
dbt test

# Generate documentation
dbt docs generate
dbt docs serve  # View at http://localhost:8000

# Clean (remove compiled files)
dbt clean

# Freshnesscheck
dbt source freshness

# Show lineage/DAG
dbt ls

# Run with specific project
dbt run --project-dir /path/to/project

# Use different profile
dbt run --profile prod_enterprise

# Debug
dbt debug
dbt parse
```

## 📖 Documentation & Resources

- **dbt Documentation**: https://docs.getdbt.com
- **AutomateDV**: https://github.com/Datavault-UK/automate_dv
- **Data Vault 2.0**: https://www.datawarehouse.com/articles/dimensional-modeling/data-vault
- **Snowflake dbt**: https://docs.getdbt.com/reference/warehouse-setups/snowflake-setup

## 🎯 Best Practices

### Naming Conventions
- **Hub**: `HUB_<ENTITY_NAME>`
- **Satellite**: `SAT_<ENTITY>_<ATTRIBUTE_GROUP>`
- **Reference**: `REF_<CODE_TYPE>`
- **Staging**: `V_STG_<ENTITY/PURPOSE>`
- **Test Layer**: `TEST_<BUSINESS_OBJECT>`

### Development Workflow
1. Create staging view first
2. Create hub table
3. Create satellites (as needed)
4. Add tests
5. Run full suite
6. Generate documentation

### Git Workflow
```bash
# Feature branch for new tables
git checkout -b feature/add-customer-hub

# Make changes, test locally
dbt run
dbt test

# Commit and push
git add models/
git commit -m "Add HUB_CUSTOMER and related satellites"
git push origin feature/add-customer-hub

# Create pull request for review
```

## ❓ Troubleshooting

### Issue: Connection Failed
```bash
# Check credentials and variables
dbt debug

# Verify Snowflake account format: <account>.<region>.snowflakecomputing.com
# Check SSH key path and permissions
```

### Issue: Import Error for AutomateDV
```bash
# Reinstall packages
dbt deps --upgrade
dbt clean
dbt compile
```

### Issue: Incremental Load Not Working
```bash
# Check data vault models have `materialized='incremental'`
# Verify `config` section in SQL files
dbt run --select HUB_EXAMPLE --full-refresh  # Force full load
```

### Issue: Test Failures
```bash
# Run specific test in debug mode
dbt test --select HUB_EXAMPLE --verbose
dbt test --select tag:hub_test --debug
```

## 📝 Sample Implementation Checklist

- [ ] Clone template repository
- [ ] Update environment variables (env.sh/env.bat)
- [ ] Test Snowflake connection (`dbt debug`)
- [ ] Customize dbt_project.yml for your project
- [ ] Define sources in models/sources.yml
- [ ] Create staging views
- [ ] Create hub tables
- [ ] Create satellite tables
- [ ] Create reference tables (if needed)
- [ ] Add tests in models/TEST/
- [ ] Run full dbt pipeline (`dbt run && dbt test`)
- [ ] Generate documentation (`dbt docs generate`)
- [ ] Set up CI/CD pipeline
- [ ] Configure Airflow DAG for orchestration

## 🤝 Contributing

This is a reference template. Feel free to customize and enhance:
1. Add more macros for your specific needs
2. Implement additional tests
3. Add monitoring/alerting
4. Extend for Link tables (relationships between hubs)
5. Implement PIT (Point-in-Time) tables

## 📞 Support

For issues, questions, or improvements:
- Check [AutomateDV documentation](https://github.com/Datavault-UK/automate_dv)
- Review [dbt best practices](https://docs.getdbt.com/guides)
- Check [Snowflake dbt docs](https://docs.getdbt.com/reference/warehouse-setups/snowflake-setup)

---

**Version**: 1.0.0  
**Last Updated**: 2024  
**AutomateDV Version**: 0.11.0  
**dbt Version**: 1.5.0+
