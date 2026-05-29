# Project Structure Guide

## Complete Directory Tree

```
public_data_vault_template/
│
├── 📄 dbt_project.yml                 # dbt project configuration
├── 📄 packages.yml                    # dbt package dependencies
├── 📄 profiles.yml                    # Snowflake connection profiles
├── 📄 .gitignore                      # Git ignore rules
│
├── 📄 env.sh                          # Linux/Mac environment setup
├── 📄 env.bat                         # Windows environment setup
├── 📄 dbt-conda-env.yml               # Conda environment definition
│
├── 📖 README.md                       # Complete documentation
├── 📖 QUICKSTART.md                   # 5-minute quick start guide
├── 📖 ARCHITECTURE.md                 # Architecture & concepts
├── 📖 FOLDER_STRUCTURE.md             # This file
│
├── 📁 models/                         # dbt models (SQL files)
│   ├── 📄 sources.yml                 # Source table definitions
│   │
│   ├── 📁 RAW_VAULT/                  # Core Data Vault tables
│   │   ├── 📄 HUB_EXAMPLE.sql         # Sample HUB table (entity)
│   │   ├── 📄 SAT_EXAMPLE_ATTRIBUTES.sql   # Sample SATELLITE (attributes)
│   │   └── 📄 REF_EXAMPLE_CODES.sql   # Sample REFERENCE table
│   │
│   ├── 📁 STAGE/                      # Staging layer (views)
│   │   ├── 📄 V_STG_EXAMPLE_SOURCE.sql      # Sample source staging
│   │   ├── 📄 V_STG_EXAMPLE_SATELLITE.sql   # Sample satellite staging
│   │   └── 📄 V_STG_REFERENCE_EXAMPLE.sql   # Sample reference staging
│   │
│   └── 📁 TEST/                       # Analytics/Test layer
│       ├── 📄 models_test.yml         # Test definitions for models
│       └── 📄 TEST_EXAMPLE_MART.sql   # Sample analytics table
│
├── 📁 tests/                          # dbt test definitions
│   ├── 📄 .gitkeep
│   └── 📁 generic/                    # Custom generic test macros
│       ├── 📄 raw_vault_count_match.sql      # Count validation test
│       ├── 📄 src_tgt_counts_check.sql       # Source vs target validation
│       └── 📄 satellite_hub_relationship.sql # Referential integrity test
│
├── 📁 seeds/                          # Reference data (CSV files)
│   ├── 📄 REF_EXAMPLE_CODES.csv       # Sample lookup codes
│   └── 📄 REF_STATUS_CODES.csv        # Sample status codes
│
├── 📁 macros/                         # Custom dbt macros
│   ├── 📄 snowflake_surrogate_key.sql    # Hash key generation
│   ├── 📄 snowflake_get_sequence.sql     # Sequence utilities
│   ├── 📄 custom_schemas.sql            # Schema naming conventions
│   ├── 📄 dbt_time_of_day.sql           # Time utilities
│   └── 📄 copy_logs_to_snowflake.sql    # Logging utilities
│
├── 📁 analyses/                       # Ad-hoc analysis SQL
│   └── 📄 .gitkeep
│
├── 📁 logs/                           # dbt execution logs (generated)
├── 📁 target/                         # compiled SQL files (generated)
└── 📁 dbt_packages/                   # downloaded packages (generated)
    ├── dbt_artifacts/
    ├── automate_dv/
    ├── elementary/
    └── dbt_utils/
```

## File Descriptions

### Root Configuration Files

#### `dbt_project.yml`
- **Purpose**: Main dbt project configuration
- **Key Settings**: 
  - Project name: `data_vault_template`
  - Required dbt version: `>=1.5.0`
  - Model materializations
  - Seed configurations
- **Edit When**: 
  - Changing project name
  - Updating dbt version requirement
  - Adding/removing model defaults

#### `packages.yml`
- **Purpose**: Declares dbt package dependencies
- **Packages Included**:
  - `automate_dv` (v0.11.0) - Data Vault framework
  - `dbt_artifacts` (v2.6.2) - Logging/monitoring
  - `elementary` (v0.8.0) - Data quality
- **Edit When**: Upgrading packages or adding new ones

#### `profiles.yml`
- **Purpose**: Snowflake connection definitions
- **Profiles Defined**:
  - `dev_enterprise` - Private key auth (Airflow)
  - `dev_enterprise_sso` - SSO auth (local dev)
  - `elementary` - Separate profile for monitoring
- **Edit When**: Adding new warehouse/database connections
- **⚠️ SECURITY**: Don't commit with real credentials!

#### `.gitignore`
- **Purpose**: Prevent committing sensitive files
- **Ignored Items**:
  - logs/ and target/ directories
  - `.user.yml` (local overrides)
  - Environment files (*.env, *.pem)
  - Python cache files
- **Edit When**: Adding project-specific ignored patterns

### Environment Files

#### `env.sh` (Mac/Linux)
- **Purpose**: Set Snowflake connection environment variables
- **Variables Set**:
  - Snowflake account, user, role
  - Warehouse, database, authentication method
  - dbt configuration (threads, profiles dir)
- **Usage**: `source env.sh`
- **Edit Before Using**: Fill in your Snowflake credentials

#### `env.bat` (Windows)
- **Purpose**: Set Snowflake connection environment variables (Windows)
- **Same Variables**: As env.sh
- **Usage**: `env.bat`
- **Edit Before Using**: Fill in your Snowflake credentials

#### `dbt-conda-env.yml`
- **Purpose**: Conda environment definition for reproducibility
- **Includes**: Python 3.11, dbt-snowflake, dbt-utils, cryptography
- **Usage**: `conda env create -f dbt-conda-env.yml`
- **Edit When**: Adding Python dependencies

### Documentation Files

#### `README.md` (Main)
- **Content**:
  - Complete setup guide
  - Data Vault 2.0 concepts explained
  - AutomateDV framework details
  - Common dbt commands
  - Testing strategy
  - Best practices
  - Troubleshooting
- **Read This First** for comprehensive understanding

#### `QUICKSTART.md`
- **Content**:
  - 5-minute setup instructions
  - Step-by-step configuration
  - Common tasks (add hub, satellite, etc.)
  - Quick reference tables
- **Read This** to get started immediately

#### `ARCHITECTURE.md`
- **Content**:
  - System architecture diagrams
  - Data Vault 2.0 components explained
  - Data flow examples
  - Benefits of Data Vault
  - Implementation best practices
- **Read This** to understand design patterns

#### `FOLDER_STRUCTURE.md`
- **Purpose**: Describes all files and folders
- **Current File**: You are reading this!

### Models Directory (`models/`)

#### `sources.yml`
- **Purpose**: Define raw data and staging data sources
- **Contains**:
  - Raw operational system tables
  - Staging transformation tables
  - Data Vault layer views
  - Column descriptions
- **Edit**: Add your source systems and tables
- **Important**: Referenced in SQL files via `source()` function

#### `RAW_VAULT/` - Core Data Vault Tables
Contains HUB, SAT, and REF tables using AutomateDV framework

**HUB Tables** (Entities):
- `HUB_EXAMPLE.sql` - Sample implementation
- **Purpose**: Store unique business entities
- **Key Columns**: Hash key, business keys, load date-time, record source
- **Materialization**: Incremental (only new records)

**SAT Tables** (Attributes):
- `SAT_EXAMPLE_ATTRIBUTES.sql` - Sample implementation
- **Purpose**: Store attributes and their changes
- **Key Features**: Versioning, change detection (hashdiff)
- **Materialization**: Incremental

**REF Tables** (References):
- `REF_EXAMPLE_CODES.sql` - Sample implementation
- **Purpose**: Store static lookup data
- **Materialization**: Incremental

#### `STAGE/` - Staging Layer Views
Contain lightweight views for data preparation

**V_STG_* Views**:
- `V_STG_EXAMPLE_SOURCE.sql` - Source data staging
- `V_STG_EXAMPLE_SATELLITE.sql` - Satellite attribute staging
- `V_STG_REFERENCE_EXAMPLE.sql` - Reference data staging
- **Purpose**: Join sources, apply logic, prepare for vault
- **Materialization**: View (no storage, calculated on demand)
- **Key Features**: Filtering, joining, hashing for vault load

#### `TEST/` - Analytics/Test Layer
Optional denormalized tables for reporting

**TEST_* Tables**:
- `TEST_EXAMPLE_MART.sql` - Sample analytics table
- `models_test.yml` - Test definitions for all models
- **Purpose**: Denormalized tables for BI/analytics
- **Materialization**: Table (pre-computed for performance)

### Tests Directory (`tests/`)

#### `generic/` - Custom Test Macros
Reusable test logic

**raw_vault_count_match.sql**:
- **Purpose**: Compare record counts between source and vault
- **Usage**: Detects data loss during transformation
- **Example**:
  ```yaml
  tests:
    - raw_vault_count_match:
        rw_table: source('raw_data', 'TABLE')
        rw_criteria: 'count(*)'
        rt_table: ref('HUB_EXAMPLE')
  ```

**src_tgt_counts_check.sql**:
- **Purpose**: Validate distinct key counts match
- **Usage**: Ensures no duplicate keys created

**satellite_hub_relationship.sql**:
- **Purpose**: Ensure satellite records have valid hub references
- **Usage**: Detects orphaned records

### Seeds Directory (`seeds/`)
CSV files containing reference data

**REF_EXAMPLE_CODES.csv**:
- Sample reference code table
- Loads into `REF_EXAMPLE_CODES` table
- Columns: CODE, DESCRIPTION, CATEGORY, EFFECTIVE_FROM_DATE, etc.

**REF_STATUS_CODES.csv**:
- Sample status code table
- Columns: STATUS_CODE, STATUS_DESCRIPTION, LOAD_DTML

**Usage**: `dbt seed` loads all CSV files into Snowflake

### Macros Directory (`macros/`)
Custom dbt macros/functions

**snowflake_surrogate_key.sql**:
- Generate hash keys from multiple columns
- Useful when AutomateDV needs customization

**snowflake_get_sequence.sql**:
- Get next value from Snowflake sequence
- For surrogate key generation

**custom_schemas.sql**:
- Implement custom schema naming conventions
- Support environment-specific naming

**dbt_time_of_day.sql**:
- Get current time for audit columns

**copy_logs_to_snowflake.sql**:
- Log dbt executions to Snowflake table
- Enables audit trail

## How to Use This Template

### 1. **Initialization** (First Time)
```bash
# Copy template to your project
git clone <repo> my_project
cd my_project

# Setup environment
source env.sh  # or env.bat on Windows

# Install dependencies
dbt deps

# Verify setup
dbt debug
```

### 2. **Customization**
- [ ] Update `dbt_project.yml` with your project name
- [ ] Update `profiles.yml` with your Snowflake details
- [ ] Edit `sources.yml` with your actual data sources
- [ ] Customize staging views (`STAGE/`) for your data
- [ ] Create hub tables (`RAW_VAULT/`) for your entities
- [ ] Add satellite tables for changing attributes
- [ ] Update test files with your business rules

### 3. **Extension**
- Add more models by copying sample files
- Implement Link tables for relationships (if needed)
- Create PIT (Point-in-Time) tables for historical queries
- Add more custom tests for your requirements
- Extend macros for your Snowflake features

### 4. **Deployment**
- Set up CI/CD pipeline (dbt Cloud, GitHub Actions, GitLab CI)
- Configure Airflow DAG for orchestration
- Set up data quality monitoring (Elementary)
- Implement change notification workflows

## File Naming Conventions

| Type | Pattern | Example |
|------|---------|---------|
| Hub | `HUB_<ENTITY_NAME>` | `HUB_CUSTOMER.sql` |
| Satellite | `SAT_<ENTITY>_<ATTRIBUTE_GROUP>` | `SAT_CUSTOMER_PROFILE.sql` |
| Reference | `REF_<CODE_TYPE>` | `REF_STATUS_CODES.sql` |
| Staging | `V_STG_<PURPOSE>` | `V_STG_CUSTOMER_SOURCE.sql` |
| Test/Mart | `TEST_<BUSINESS_OBJECT>` | `TEST_CUSTOMER_ANALYSIS.sql` |
| Link | `LINK_<ENTITY1>_<ENTITY2>` | `LINK_CUSTOMER_ORDER.sql` |
| PIT | `PIT_<ENTITY>` | `PIT_CUSTOMER.sql` |

## Best Practices

### Development
1. **Always start with staging views** (STAGE/)
2. **Create hubs before satellites** (RAW_VAULT/)
3. **Write tests as you build** (TEST/)
4. **Use tags for model organization** (`tag:hub_load`)
5. **Document your models** with descriptions

### Git Workflow
```bash
# Create feature branch
git checkout -b feature/add-customer-hub

# Make changes
# Test locally
dbt run && dbt test

# Commit
git add models/
git commit -m "Add HUB_CUSTOMER and SAT_CUSTOMER_PROFILE"
git push origin feature/add-customer-hub

# Create Pull Request for review
```

### Code Review
- Check SQL syntax and dbt functions
- Verify test coverage
- Review documentation
- Confirm naming conventions
- Validate incremental load logic

---

**This template provides everything needed to build a production-grade Data Vault 2.0 system!**

For detailed instructions, see: **README.md** (comprehensive) or **QUICKSTART.md** (quick setup)
