# Data Vault 2.0 Architecture Overview

## System Architecture

```
┌─────────────────────────────────────────────────────────────────────┐
│                        Operational Systems                          │
│         (CRM, ERP, OLTP, APIs, Data Feeds, etc.)                   │
└─────────────────────────┬───────────────────────────────────────────┘
                          │
                          ▼
┌─────────────────────────────────────────────────────────────────────┐
│                     RAW LAYER                                       │
│              (Raw data dumps as-is)                                 │
│                  Schema: RAW_TRANSFORM                              │
└─────────────────────────┬───────────────────────────────────────────┘
                          │
                          ▼
┌─────────────────────────────────────────────────────────────────────┐
│                  STAGING LAYER (Views)                              │
│    (Data preparation, cleaning, transformations, business logic)   │
│         Schema: DATA_VAULT (materialized as views)                  │
│                                                                     │
│  ┌──────────────────────────────────────────────────────────────┐  │
│  │  V_STG_ENTITY_SOURCE - Join source systems & lookups       │  │
│  │  V_STG_ENTITY_SATELLITE - Attribute changes                │  │
│  │  V_STG_REFERENCE_CODES - Static lookup data               │  │
│  └──────────────────────────────────────────────────────────────┘  │
└─────────────────────────┬───────────────────────────────────────────┘
                          │
                          ▼
┌─────────────────────────────────────────────────────────────────────┐
│              DATA VAULT 2.0 LAYER (Core)                            │
│         Schema: DATA_VAULT (materialized as tables)                │
│         Framework: AutomateDV (dbt package)                         │
│                                                                     │
│  ┌─────────────────────────────────────────────────────────────┐  │
│  │ HUB TABLES (Entities & Business Keys)                      │  │
│  │  HUB_CUSTOMER, HUB_PRODUCT, HUB_ORDER, etc.               │  │
│  │  - Unique business keys                                    │  │
│  │  - Surrogate hash key                                      │  │
│  │  - Load date-time                                          │  │
│  │  - Record source                                           │  │
│  └─────────────────────────────────────────────────────────────┘  │
│                          │                                          │
│                          ├──► ┌─────────────────────────────────┐  │
│                          │    │ SAT TABLES (Attributes)        │  │
│                          │    │ SAT_CUSTOMER_PROFILE           │  │
│                          │    │ SAT_CUSTOMER_CONTACT           │  │
│                          │    │ SAT_CUSTOMER_PREFERENCES       │  │
│                          │    │ - Attributes                   │  │
│                          │    │ - Versioning (Type 2 SCD)      │  │
│                          │    │ - Change detection (hashdiff) │  │
│                          │    │ - Load date-time               │  │
│                          │    └─────────────────────────────────┘  │
│                          │                                          │
│                          └──► ┌─────────────────────────────────┐  │
│                               │ REF TABLES (References)        │  │
│                               │ REF_STATUS_CODES               │  │
│                               │ REF_PRODUCT_CATEGORY           │  │
│                               │ - Code values                  │  │
│                               │ - Descriptions                 │  │
│                               │ - Effective dates              │  │
│                               └─────────────────────────────────┘  │
└─────────────────────────┬───────────────────────────────────────────┘
                          │
                          ▼
┌─────────────────────────────────────────────────────────────────────┐
│            ANALYTICS/TEST LAYER (Optional)                          │
│          Schema: DATA_VAULT (tables, materialized views)            │
│                                                                     │
│  ┌──────────────────────────────────────────────────────────────┐  │
│  │ TEST_CUSTOMER_ANALYSIS - Denormalized for analytics        │  │
│  │ TEST_SALES_SUMMARY - Pre-calculated metrics                │  │
│  │ TEST_INVENTORY_SNAPSHOT - Point-in-time views              │  │
│  └──────────────────────────────────────────────────────────────┘  │
└─────────────────────────┬───────────────────────────────────────────┘
                          │
                          ▼
┌─────────────────────────────────────────────────────────────────────┐
│           CONSUMPTION LAYER                                         │
│    (BI Tools, Reporting, Data Science, Analytics)                   │
│                                                                     │
│  Tableau, Power BI, Looker, Python/R Analysis, ML Models, etc.    │
└─────────────────────────────────────────────────────────────────────┘
```

## Data Vault 2.0 Components

### 1. Hub Tables
**Purpose**: Core of the Data Vault, stores unique business entities

**Characteristics**:
- One row per unique business key combination
- Contains business key(s) from source system
- Contains hash key (surrogate key, MD5 of concatenated business keys)
- Contains load date-time (when first loaded)
- Contains record source (which system provided data)
- **Immutable** - rows are never updated, only inserted

**Example Structure**:
```
HUB_CUSTOMER
├── HUB_CUSTOMER_HK (hash key)
├── CUSTOMER_ID (business key 1)
├── CUSTOMER_CODE (business key 2)
├── HUB_LOAD_DTML (load date-time)
└── HUB_RECORD_SOURCE (system source)
```

### 2. Satellite Tables
**Purpose**: Track attributes and their changes over time

**Characteristics**:
- Multiple rows per hub key (one per change)
- Contains hash key (foreign key to Hub)
- Contains hash diff (detects changes)
- Contains attributes (descriptive data)
- Contains load date-time (version timestamp)
- Contains record source
- **Type 2 Slowly Changing Dimension** - all versions preserved

**Example Structure**:
```
SAT_CUSTOMER_PROFILE
├── HUB_CUSTOMER_HK (foreign key to hub)
├── SAT_HASHDIFF (hash of attributes)
├── FIRST_NAME
├── LAST_NAME
├── EMAIL
├── PHONE
├── SAT_LOAD_DTML (version date-time)
└── SAT_RECORD_SOURCE
```

### 3. Reference Tables
**Purpose**: Store static lookup/reference data

**Characteristics**:
- Stores code tables, hierarchies, dimensions
- Contains code value(s)
- Contains descriptions and attributes
- Contains effective dates (when valid)
- Type 2 SCD (multiple versions over time)

**Example Structure**:
```
REF_CUSTOMER_STATUS
├── REF_CUSTOMER_STATUS_HK (hash key)
├── STATUS_CODE (business key)
├── STATUS_DESCRIPTION
├── REF_LOAD_DTML
└── REF_RECORD_SOURCE
```

### 4. Link Tables (Optional)
**Purpose**: Track relationships between entities

**Characteristics**:
- Records transactions and relationships
- Contains hash keys from multiple related hubs
- Contains link hash key (surrogate key)
- Contains load date-time

**Example Structure**:
```
LINK_CUSTOMER_ORDER
├── LINK_CUSTOMER_ORDER_HK (hash key)
├── HUB_CUSTOMER_HK (FK to customer)
├── HUB_ORDER_HK (FK to order)
├── LINK_LOAD_DTML
└── LINK_RECORD_SOURCE
```

## Key Features of This Implementation

### 1. AutomateDV Framework
- **What**: dbt package that automates Data Vault 2.0 implementations
- **Benefits**:
  - Automatic hash key calculation
  - Change detection via hashdiff
  - Incremental load optimization
  - Type 2 SCD (slowly changing dimensions)
  - Supports both Snowflake and other warehouses

### 2. Incremental Loads
- Only new/changed records are processed
- Dramatically improves performance
- Configuration in `config()` block:
  ```sql
  {{ config(materialized='incremental', ...) }}
  ```

### 3. Staging Views
- Lightweight (materialized as views, not tables)
- Centralize business logic
- Enable reuse across multiple vault tables
- Support parameterized filtering

### 4. Testing Strategy
- **dbt built-in tests**: not_null, unique, relationships, accepted_values
- **Custom tests**: Raw vs vault count validation, consistency checks
- **Monitoring**: Elementary Data package integration available

### 5. Snowflake Integration
- Native Snowflake support via dbt-snowflake
- Leverages Snowflake's streaming capabilities
- Uses Snowflake streams for CDC (Change Data Capture)
- Private key authentication for security

## Data Flow Example: Customer Order Processing

### Scenario: Track customer order details over time

**Step 1: RAW Layer**
```
Raw data dumped as-is from CRM and ERP systems
- ERP provides updated customer master
- CRM provides order transactions
- Both loaded with no transformations
```

**Step 2: STAGING Layer**
```sql
-- V_STG_CUSTOMER: Join ERP customer with CRM data
SELECT 
    customer_id,
    customer_code,
    last_name,
    email,
    status,
    LOAD_DTML
FROM erp_customer
LEFT JOIN crm_customer ON erp.id = crm.ref_id

-- V_STG_ORDER: Transform order data
SELECT
    order_id,
    customer_id,
    order_date,
    total_amount,
    LOAD_DTML
FROM crm_orders
```

**Step 3: DATA VAULT Layer**
```sql
-- HUB_CUSTOMER: Unique customers
hub_customer_hk | customer_id | customer_code | load_dtml
    AABBCC...   |     123     |     CUST001   | 2024-01-01

-- SAT_CUSTOMER_PROFILE: Customer attributes (versioned)
hub_hk     | last_name | email           | load_dtml  | hashdiff
AABBCC...  | Smith     | smith@co.com    | 2024-01-01 | 1111AA...
AABBCC...  | Smith     | smith@newco.com | 2024-01-15 | 2222BB...
(Change detected: email updated)

-- SAT_CUSTOMER_STATUS: Customer status (versioned)
hub_hk     | status    | load_dtml  | hashdiff
AABBCC...  | ACTIVE    | 2024-01-01 | 3333CC...
AABBCC...  | INACTIVE  | 2024-02-01 | 4444DD...
(Change detected: status updated)

-- LINK_CUSTOMER_ORDER: Relationships
link_hk    | hub_customer_hk | hub_order_hk | load_dtml
DDEEFF...  | AABBCC...       | XXYYZZ...    | 2024-01-05

-- REF_CUSTOMER_STATUS: Lookup table
ref_hk     | status_code | description | load_dtml
GGHHII...  | ACTIVE      | Active      | 2024-01-01
GGHHII...  | INACTIVE    | Inactive    | 2024-01-01
```

**Step 4: ANALYTICS Layer**
```sql
-- TEST_CUSTOMER_ORDER_ANALYSIS: Denormalized for reporting
customer_id | last_name | email           | status   | order_count | total_spent
    123     | Smith     | smith@newco.com | ACTIVE   | 5           | $10,000
(Latest attributes from satellites, linked orders, computed metrics)
```

## Benefits of Data Vault 2.0

| Aspect | Benefit |
|--------|---------|
| **Flexibility** | Add new sources without restructuring |
| **Scalability** | Incremental loads handle massive data volumes |
| **Auditability** | Complete history and lineage preserved |
| **Reusability** | Core tables support multiple use cases |
| **Maintainability** | Standardized structure across organization |
| **Performance** | Optimized for both operational and analytical queries |
| **Governance** | Clear data lineage and ownership |
| **Compliance** | Support for data retention and audit trails |

## Comparison: Traditional Star Schema vs Data Vault 2.0

| Aspect | Star Schema | Data Vault 2.0 |
|--------|------------|-----------------|
| **Design** | Report-centric | Source-centric |
| **Change Handling** | Requires redesign | Additive, non-breaking |
| **History** | Limited, requires ETL logic | Built-in, automatic |
| **Flexibility** | Low, rigid structure | High, flexible |
| **New Sources** | Redesign required | Simple addition |
| **Performance** | Optimized for single use case | Optimized for all use cases |
| **Complexity** | Low upfront | Higher upfront, lower long-term |

## Implementation Best Practices

### 1. Source Data Quality
- Validate data in RAW layer before using
- Implement data quality checks early
- Document data quality issues
- Create data quality rules in STAGE layer

### 2. Business Key Selection
- Choose immutable, unique identifiers
- Avoid composite keys when possible
- Document business key rules
- Handle soft deletes appropriately

### 3. Incremental Load Strategy
- Implement proper date-time filtering
- Track processing date vs. event date
- Handle late-arriving data
- Document cutoff rules

### 4. Testing Strategy
- Test at each layer (RAW → STAGE → VAULT)
- Validate record counts
- Check for duplicates
- Monitor data freshness

### 5. Documentation
- Document business entities
- Create data dictionaries
- Maintain lineage diagrams
- Keep architecture documentation current

## Next Steps

1. **Customize this template** for your domain
2. **Add your source systems** to sources.yml
3. **Create staging views** for data preparation
4. **Build hub and satellite tables** for core entities
5. **Implement comprehensive tests** for quality
6. **Generate dbt documentation** for visibility
7. **Set up orchestration** in Airflow
8. **Monitor and maintain** the vault

---

For more information, see the README.md and individual SQL files with detailed comments.
