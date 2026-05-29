# Dimensions and Facts Implementation Guide

## 📊 Overview

This template includes **Analytics/Reporting Layer** tables built on top of the Data Vault 2.0 core:

```
Data Vault Core (RAW_VAULT)          Analytics Layer (DIMS/FACTS)
├── HUBs (entities)           ──→    DIM_EXAMPLE (dimensions)
├── SATs (attributes)         ──→    DIM_DATE (conformed)
└── REFs (codes)              ──→    FACT_EXAMPLE (fact tables)
                                     V_STG_FACT_EXAMPLE (staging)
```

---

## 📁 Folder Structure

```
models/
├── DIMS/
│   ├── DIM_EXAMPLE.sql          # SCD2 dimension (tracks history)
│   └── DIM_DATE.sql             # Conformed date dimension
│
└── FACTS/
    ├── FACT_EXAMPLE.sql         # Core fact table (events)
    └── V_STG_FACT_EXAMPLE.sql   # Fact staging view
```

---

## 🔑 Understanding Dimensions

### What Are Dimensions?

**Dimensions** are lookup tables that provide context to facts:
- Who: Customer, Agent, Employee
- What: Product, Status, Category
- Where: Location, Region, Warehouse
- When: Date, Time, Period
- Why: Reason, Cause, Justification

### Types of Dimensions

#### 1. **Conformed Dimensions**
Large, shared dimensions used across multiple fact tables
- **Example**: DIM_DATE
- **Usage**: Joined from many different fact tables
- **Characteristics**: Slowly changing, widely reused

#### 2. **Role-Playing Dimensions**
Same dimension used multiple times with different contexts
- **Example**: Order Date, Ship Date, Delivery Date (all use DIM_DATE)
- **Usage**: Multiple foreign keys to same dimension
- **Implementation**: Use column aliases and different join logic

#### 3. **Degenerate Dimensions**
Dimension attributes stored directly in fact table (no separate dimension)
- **Example**: Order Number, Invoice ID
- **Usage**: When dimension has very few attributes
- **Benefit**: Avoids unnecessary joins

#### 4. **Slowly Changing Dimensions (SCD)**
Dimensions that change over time - 3 common types:

**Type 1 (SCD1) - Overwrite**
- Overwrites old values with new ones
- NO history preserved
- Used for: Corrections, non-important changes
- Example: Fixing a misspelled agent name
```
BEFORE: Agent = "Smith"
UPDATE: Agent = "Smyth"
AFTER: Agent = "Smyth" (old value lost)
```

**Type 2 (SCD2) - Add New Row**
- Creates new row with new effective dates
- COMPLETE history preserved
- Used for: Important changes that affect analysis
- Example: When customer changes status
```
BEFORE: Status = "Active", DIM_END = 9999-12-31
UPDATE: Insert new record: Status = "Inactive", DIM_END = 9999-12-31
RESULT: 2 rows for same customer (old + new)
```

**Type 3 (SCD3) - Add Column**
- Adds new column for previous value
- PARTIAL history (current + one previous)
- Less common, between Type 1 and Type 2

### DIM_EXAMPLE Implementation (Type 2 SCD)

```sql
{{ config(
    materialized='incremental',
    schema='analytical',
    tags='example_dim'
) }}

-- Creates slowly changing dimension with:
-- ✓ Surrogate key (EXAMPLE_ID)
-- ✓ Business key (EXAMPLE_IDENTIFIER)
-- ✓ Hash keys (EXAMPLE_HK from vault)
-- ✓ SCD1_HASHDIFF: Changes overwrite old values
-- ✓ SCD2_HASHDIFF: Changes create new rows
-- ✓ DIM_BEGIN_DTML: When version became active
-- ✓ DIM_END_DTML: When version ended (9999-12-31 = current)
-- ✓ Default record: For orphaned facts
```

**Key Features**:
- **Incremental Loading**: Only new/changed records
- **Deduplication**: Composite hash key (EXAMPLE_ID)
- **Default Record**: Handles missing dimension values
- **Audit Columns**: Track source and load time

### DIM_DATE Implementation (Conformed Dimension)

```sql
-- Static pre-computed date dimension
-- Generated using dbt_utils.date_spine macro
-- Spans 2018 to 5 years in future
-- Contains 50+ date attributes (day, month, quarter, year, etc.)
-- Materialized as TABLE for performance
```

**Benefits**:
- Fast joins (no calculations during queries)
- Standard attributes across organization
- Consistent business definitions (fiscal year, quarters)
- Performance optimization for large joins

---

## 📊 Understanding Facts

### What Are Facts?

**Facts** are event/transaction tables:
- One row per business event
- Measured numeric values (counts, amounts)
- Foreign keys to dimensions
- Immutable (facts don't change)

### Types of Facts

#### 1. **Transaction Facts**
Individual business transactions
- Grain: One row per transaction
- Example: Sale, Order, Invoice, Activity
- Update: Append only (not modified)

#### 2. **Period Snapshot Facts**
State at end of period
- Grain: One row per entity per period
- Example: Account balance at month-end
- Update: Append only (accumulating)

#### 3. **Accumulating Snapshot Facts**
Track lifecycle events
- Grain: One row per request/process
- Columns updated as lifecycle progresses
- Example: Order from receipt → shipment → delivery

### FACT_EXAMPLE Implementation

```sql
{{ config(
    materialized='incremental',
    schema='analytical',
    tags='example_fact'
) }}

-- Creates fact table with:
-- ✓ Foreign keys to all dimensions
-- ✓ Composite key for deduplication (EXAMPLE_EVENT_ID)
-- ✓ Incremental loading (only new events)
-- ✓ Default record (for orphaned facts)
-- ✓ Audit columns (source, lineage)
```

**Key Characteristics**:
- **Grain**: One row per business event
- **Keys**: Foreign keys to dimensions
- **Deduplication**: Composite hash prevents duplicates
- **Incremental**: Only loads new events
- **Referential Integrity**: Default records handle missing dimensions

### V_STG_FACT_EXAMPLE (Fact Staging)

**Purpose**: Bridge between Data Vault and Fact Table

**Responsibilities**:
1. Join vault HUBS and SATELLITES
2. Lookup dimension IDs
3. Apply business logic
4. Handle date/time transformations
5. Filter quality records
6. Select fact grain columns

**Key Pattern**:
```sql
-- Get dimensions
dim_location AS (SELECT location_id FROM ref('DIM_LOCATION'))
dim_agent AS (SELECT agent_id FROM ref('DIM_AGENT'))

-- Join to vault
FROM hub_bag
LEFT JOIN satellite_processing ON ...
LEFT JOIN dim_location ON ...
LEFT JOIN dim_agent ON ...
```

---

## 🔄 SCD Macros

### scd1_merge Macro

**Purpose**: Overwrite attributes without preserving history

**Use When**:
- Fixing data quality issues (typos, corrections)
- Attributes are not important for analysis
- Only current state matters

**Example**:
```sql
{% set scd1_columns = ['AGENT_NAME', 'AGENT_STATUS'] %}
{{ scd1_merge(
    source_table=source('staging', 'DIM_AGENT'),
    target_table=ref('DIM_AGENT'),
    business_key='AGENT_HK',
    scd1_columns=scd1_columns
) }}
```

### scd2_update Macro

**Purpose**: Create new versions of dimension when attributes change

**Use When**:
- Changes affect business analysis
- Need to track history
- Want to know "what changed when"

**How It Works**:
1. Detects changes via hashdiff comparison
2. Updates old version's DIM_END_DTML to CURRENT_TIMESTAMP
3. Leaves new version with DIM_END_DTML = 9999-12-31 (open)

**Query Pattern**:
```sql
-- Current values only
SELECT * FROM DIM_EXAMPLE
WHERE DIM_END_DTML = '9999-12-31'

-- Historical values
SELECT * FROM DIM_EXAMPLE
WHERE DIM_END_DTML != '9999-12-31'

-- Point-in-time (as of specific date)
SELECT * FROM DIM_EXAMPLE
WHERE DIM_BEGIN_DTML <= '2021-03-15'
  AND DIM_END_DTML > '2021-03-15'
```

### merge_logic Macro

**Purpose**: Generic MERGE statement builder

**Use When**: Need more complex merge logic combining multiple conditions

---

## 📈 Analytics Star Schema

### Dimensional Model

```
┌─────────────────────────┐
│   FACT_EXAMPLE          │
│  (Core Fact Table)      │
├─────────────────────────┤
│ PK: EXAMPLE_EVENT_ID    │
│ FK: TAG_ID         ────→ DIM_TAG
│ FK: ACTIVITY_ID    ────→ DIM_ACTIVITY
│ FK: LOCATION_ID    ────→ DIM_LOCATION
│ FK: AGENT_ID       ────→ DIM_AGENT
│ FK: DEVICE_ID      ────→ DIM_DEVICE
│ FK: STATUS_ID      ────→ DIM_STATUS
│ FK: EVENT_DATE ... ────→ DIM_DATE
├─────────────────────────┤
│ Metrics:                │
│ - COUNT(*)              │
│ - Event Timestamp       │
│ - Event Date/Time       │
└─────────────────────────┘
```

### Typical Query Pattern

```sql
SELECT
  d.CALENDAR_YEAR_MONTH,
  da.AGENT_NAME,
  ds.STATUS_NAME,
  COUNT(*) as event_count,
  COUNT(DISTINCT f.TAG_ID) as unique_tags
FROM FACT_EXAMPLE f
JOIN DIM_DATE d ON f.EVENT_DATE = d.DATE_DT
JOIN DIM_AGENT da ON f.AGENT_ID = da.AGENT_ID
  AND da.DIM_END_DTML = '9999-12-31'  -- Current version only
JOIN DIM_STATUS ds ON f.STATUS_ID = ds.STATUS_ID
GROUP BY 1, 2, 3
ORDER BY 1, 2, 3
```

---

## 📝 Implementation Steps

### 1. Create Dimensions

**Order matters**:
1. Conformed dimensions first (DIM_DATE, DIM_LOOKUP tables)
2. Small dimensions (DIM_AGENT, DIM_DEVICE)
3. Large dimensions (DIM_CUSTOMER with SCD2)

**For each dimension**:
```sql
-- 1. Create staging view (V_STG_DIM_*)
-- 2. Create dimension table (DIM_*)
-- 3. Add tests (DIMS_FACTS_TESTS.yml)
-- 4. Run: dbt run --select DIM_*
```

### 2. Create Fact Table

**After dimensions exist**:
```sql
-- 1. Create staging view (V_STG_FACT_*)
--    - Join vault tables
--    - Lookup dimension IDs
--    - Apply business logic
-- 2. Create fact table (FACT_*)
--    - Ensure foreign keys valid
--    - Include deduplication key
-- 3. Add tests
-- 4. Run: dbt run
```

### 3. Create Analytics Views

**After facts & dimensions**:
```sql
-- Create views/tables that denormalize for reporting
-- Example: Customer_Monthly_Summary, Agent_Daily_Performance
-- These consume from FACT_* and DIM_* tables
```

---

## 🧪 Testing Dimensions and Facts

### Dimension Tests

```yaml
- name: DIM_EXAMPLE
  tests:
    - unique:
        column_name: EXAMPLE_ID
    - not_null:
        column_name: EXAMPLE_IDENTIFIER
    - relationships:
        to: ref('DIM_PARENT')
        field: PARENT_ID
```

### Fact Table Tests

```yaml
- name: FACT_EXAMPLE
  tests:
    - relationships:
        to: ref('DIM_AGENT')
        field: AGENT_ID
    - relationships:
        to: ref('DIM_DATE')
        field: EVENT_DATE
    - unique:
        column_name: EXAMPLE_EVENT_ID  # Dedup key
```

---

## 📊 Performance Considerations

### Dimension Performance
- **Materialization**: TABLE (materialized views for complex dims)
- **Indexes**: Create on business keys and foreign keys
- **SCD2 Queries**: Add WHERE clause for current rows (DIM_END_DTML)

### Fact Table Performance
- **Materialization**: INCREMENTAL (append-only)
- **Partitioning**: By DATE (allows efficient pruning)
- **Clustering**: By common join/filter columns
- **Statistics**: Refresh regularly for optimizer

### Query Optimization
```sql
-- Bad: Slow (joins to all historical versions)
SELECT * FROM FACT_EXAMPLE f
JOIN DIM_AGENT da ON f.AGENT_ID = da.AGENT_ID
WHERE da.AGENT_NAME = 'Smith'

-- Good: Fast (filters to current dimension version)
SELECT * FROM FACT_EXAMPLE f
JOIN DIM_AGENT da ON f.AGENT_ID = da.AGENT_ID
  AND da.DIM_END_DTML = '9999-12-31'
WHERE da.AGENT_NAME = 'Smith'
```

---

## 🔍 Common Issues

### Issue: Orphaned Facts
**Problem**: Fact records with invalid dimension keys

**Solution**: 
- Use LEFT JOIN in staging view
- Replace NULLs with -1 (unknown ID)
- Include DEFAULT_RECORD in dimension

### Issue: Slow Dimension Queries
**Problem**: SCD2 dimensions slow to query

**Solution**:
- Filter by DIM_END_DTML = '9999-12-31' for current
- Index business key columns
- Partition by DIM_BEGIN_DTML if very large

### Issue: Fact Duplicates
**Problem**: Same event loaded multiple times

**Solution**:
- Create composite key (EXAMPLE_EVENT_ID)
- Check uniqueness in incremental load
- Add: WHERE NOT EXISTS in dbt run

---

## 🎯 Best Practices

### Dimension Design
- ✅ Include surrogate key (primary key)
- ✅ Include business key (from source)
- ✅ Include hash key (from vault)
- ✅ Include audit columns (load date, source)
- ✅ For SCD2: Include DIM_BEGIN_DTML, DIM_END_DTML
- ✅ Include default/unknown record
- ❌ Don't store facts in dimensions
- ❌ Don't join multiple facts to dimensions in dimension

### Fact Table Design
- ✅ Foreign keys only (no embedded dimensions)
- ✅ Composite key for deduplication
- ✅ Immutable (facts never updated)
- ✅ Include audit columns
- ✅ Grain clearly documented
- ✅ Default record for orphaned keys
- ❌ Don't store calculations (do in views)
- ❌ Don't update facts (only insert)

### Testing
- ✅ Test uniqueness of dimension keys
- ✅ Test foreign key relationships
- ✅ Test for orphaned facts
- ✅ Test date logic
- ✅ Monitor record counts
- ❌ Don't skip tests
- ❌ Don't test with incomplete data

---

## 🎓 Further Learning

### Dimensional Modeling
- Reference: Ralph Kimball's "The Data Warehouse Toolkit"
- Concepts: Facts, Dimensions, Grain, Conformed Dimensions
- Patterns: Star schema, Snowflake schema, Constellation schema

### Slowly Changing Dimensions
- SCD Type 1: Overwrite (simple)
- SCD Type 2: New row (history)
- SCD Type 3: New column (hybrid)
- Hybrid SCD: Combine multiple types

### Advanced Topics
- Bridge tables (many-to-many dimensions)
- Junk dimensions (low-cardinality codes)
- Role-playing dimensions (same dim, different uses)
- Degenerate dimensions (fact attributes)

---

**Next Steps**: 
1. Review DIM_EXAMPLE.sql and DIM_DATE.sql
2. Customize V_STG_FACT_EXAMPLE.sql for your data
3. Run sample models: `dbt run --select DIMS,FACTS`
4. Write analytics queries on fact/dimension tables
5. Create reporting views/dashboards

---

For more details on Data Vault foundations, see [ARCHITECTURE.md](../ARCHITECTURE.md)
