{{ config(materialized='view', tags='staging_views', schema='data_vault') }}

{#- STAGING/LOOKUP VIEW
This view serves as a cleaned and prepared staging layer for data vault loads.
It includes business logic for data transformation and filtering.
These views are the source for HUB, SAT, and REF tables.

Naming Convention: V_STG_* = View Staging
Purpose: 
  - Join raw source tables with necessary lookups
  - Apply data quality rules and transformations
  - Filter and prepare data for incremental loads
  - Add hash columns needed by AutomateDV
-#}

{% set filter_record_ids = var('filter_record_ids', '') %}

-- Get the maximum load timestamp from configuration
WITH MAX_LOAD_TIMESTAMP AS (
    SELECT CONFIG_VALUE AS MAX_LOAD_TS
    FROM {{ source('enterprise_staging', 'STAGING_TABLE_EXAMPLE') }}
    WHERE CONFIG_NAME = 'MAX_LOAD_TIMESTAMP'
)

SELECT 
    -- Business Keys
    SOURCE_TABLE.ID AS BUSINESS_KEY_1,
    SOURCE_TABLE.CODE AS BUSINESS_KEY_2,
    
    -- Hash Keys (will be calculated by AutomateDV)
    -- MD5(UPPER(CONCAT(BUSINESS_KEY_1, BUSINESS_KEY_2))) AS HUB_EXAMPLE_HK,
    
    -- Attributes
    SOURCE_TABLE.ATTRIBUTE_1,
    SOURCE_TABLE.ATTRIBUTE_2,
    SOURCE_TABLE.ATTRIBUTE_3,
    
    -- System Columns
    SOURCE_TABLE.LOAD_TIMESTAMP AS LOAD_DTML,
    'OPERATIONAL_SYSTEM' AS RECORD_SOURCE,
    CURRENT_TIMESTAMP() AS STAGE_LOAD_DTML,
    
    -- Hash for satellite change detection
    -- MD5(CONCAT(ATTRIBUTE_1, ATTRIBUTE_2, ATTRIBUTE_3)) AS SAT_EXAMPLE_PAYLOAD_HASH

FROM {{ source('raw_operational_system', 'SOURCE_TABLE_EXAMPLE') }} SOURCE_TABLE

LEFT JOIN {{ source('enterprise_staging', 'STAGING_TABLE_EXAMPLE') }} STAGING
    ON SOURCE_TABLE.ID = STAGING.SOURCE_ID

WHERE 1=1
    -- Optional: Filter by specific record IDs if provided
    {% if filter_record_ids != '' %}
        AND SOURCE_TABLE.ID IN ({{ filter_record_ids }})
    {% endif %}
    -- Only process records up to max load timestamp
    AND SOURCE_TABLE.LOAD_TIMESTAMP <= (SELECT MAX_LOAD_TS FROM MAX_LOAD_TIMESTAMP)
    -- Data quality filters
    AND SOURCE_TABLE.ID IS NOT NULL
    AND SOURCE_TABLE.CODE IS NOT NULL
