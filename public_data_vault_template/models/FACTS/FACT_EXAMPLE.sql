{{ config(
    materialized='incremental',
    schema='analytical',
    tags='example_fact',
    pre_hook="{% if is_incremental() %}
                -- Pre-load processing
             {% endif %}",
    post_hook="{% if is_incremental() %}
                -- Post-load processing
              {% endif %}"
) }}

{#-
FACT TABLE - FACT_EXAMPLE
Purpose: Core fact table for business events/transactions
Grain: One row per business event (e.g., bag activity, transaction)

Key Features:
  - Foreign keys to all relevant dimensions
  - Incremental load (only new records)
  - Includes unknown/default records for data integrity
  - Composite key for deduplication (EXAMPLE_EVENT_ID)
  - Includes record source and lineage

Pattern:
  1. Load source data from staging view
  2. Generate composite hash key for deduplication
  3. Add only new records in incremental load
  4. Include default record for referential integrity
-#}

WITH source_data AS (
  -- Stage 1: Load from staging view
  SELECT
    TAG_ID,
    EVENT_DATE_UTC,
    EVENT_TIME_OF_DAY_UTC,
    EVENT_DATE_LOCAL,
    EVENT_TIME_OF_DAY_LOCAL,
    ACTIVITY_ID,
    LOCATION_ID,
    AGENT_ID,
    DEVICE_ID,
    STATUS_ID,
    FACT_REC_SRC,
    DAG_RUN_ID
  FROM {{ ref('V_STG_FACT_EXAMPLE') }}
),

cte_fact AS (
  -- Stage 2: Create composite key for deduplication
  SELECT
    *,
    CAST(MD5_BINARY(NULLIF(CONCAT_WS('||',
      IFNULL(NULLIF(UPPER(TRIM(CAST(TAG_ID AS VARCHAR))), ''), '^^'),
      IFNULL(NULLIF(UPPER(TRIM(CAST(EVENT_DATE_UTC AS VARCHAR))), ''), '^^'),
      IFNULL(NULLIF(UPPER(TRIM(CAST(EVENT_TIME_OF_DAY_UTC AS VARCHAR))), ''), '^^'),
      IFNULL(NULLIF(UPPER(TRIM(CAST(EVENT_DATE_LOCAL AS VARCHAR))), ''), '^^'),
      IFNULL(NULLIF(UPPER(TRIM(CAST(EVENT_TIME_OF_DAY_LOCAL AS VARCHAR))), ''), '^^'),
      IFNULL(NULLIF(UPPER(TRIM(CAST(LOCATION_ID AS VARCHAR))), ''), '^^'),
      IFNULL(NULLIF(UPPER(TRIM(CAST(AGENT_ID AS VARCHAR))), ''), '^^'),
      IFNULL(NULLIF(UPPER(TRIM(CAST(DEVICE_ID AS VARCHAR))), ''), '^^'),
      IFNULL(NULLIF(UPPER(TRIM(CAST(STATUS_ID AS VARCHAR))), ''), '^^')
    ), '^^||^^')) AS BINARY(16)) AS EXAMPLE_EVENT_ID
  FROM source_data cf
)

SELECT * FROM cte_fact cf
{% if is_incremental() %}
  -- Only load records not already in the fact table
  WHERE NOT EXISTS (
    SELECT 1 FROM {{ this }} dd 
    WHERE dd.EXAMPLE_EVENT_ID = CF.EXAMPLE_EVENT_ID
  )
{% endif %}

UNION ALL

-- Add default record for referential integrity (orphaned records go here)
(
  SELECT
    CAST(MD5_BINARY(NULLIF(CONCAT_WS('||', 
      IFNULL(NULLIF(UPPER(TRIM(CAST(NULL AS VARCHAR))), ''), '^^')
    ), '^^||^^')) AS BINARY(16)) AS TAG_ID,
    TO_DATE(NULL) AS EVENT_DATE_UTC,
    TO_TIMESTAMP(NULL) AS EVENT_TIME_OF_DAY_UTC,
    TO_DATE(NULL) AS EVENT_DATE_LOCAL,
    TO_TIMESTAMP(NULL) AS EVENT_TIME_OF_DAY_LOCAL,
    CAST(MD5_BINARY(NULLIF(CONCAT_WS('||',
      IFNULL(NULLIF(UPPER(TRIM(CAST(NULL AS VARCHAR))), ''), '^^')
    ), '^^||^^')) AS BINARY(16)) AS ACTIVITY_ID,
    CAST(MD5_BINARY(NULLIF(CONCAT_WS('||',
      IFNULL(NULLIF(UPPER(TRIM(CAST(NULL AS VARCHAR))), ''), '^^')
    ), '^^||^^')) AS BINARY(16)) AS LOCATION_ID,
    CAST(MD5_BINARY(NULLIF(CONCAT_WS('||',
      IFNULL(NULLIF(UPPER(TRIM(CAST(NULL AS VARCHAR))), ''), '^^')
    ), '^^||^^')) AS BINARY(16)) AS AGENT_ID,
    CAST(MD5_BINARY(NULLIF(CONCAT_WS('||',
      IFNULL(NULLIF(UPPER(TRIM(CAST(NULL AS VARCHAR))), ''), '^^')
    ), '^^||^^')) AS BINARY(16)) AS DEVICE_ID,
    CAST(MD5_BINARY(NULLIF(CONCAT_WS('||',
      IFNULL(NULLIF(UPPER(TRIM(CAST(NULL AS VARCHAR))), ''), '^^')
    ), '^^||^^')) AS BINARY(16)) AS STATUS_ID,
    'DEFAULT_RECORD' AS FACT_REC_SRC,
    '-1' AS DAG_RUN_ID,
    CAST(MD5_BINARY(NULLIF(CONCAT_WS('||',
      IFNULL(NULLIF(UPPER(TRIM(CAST(NULL AS VARCHAR))), ''), '^^')
    ), '^^||^^')) AS BINARY(16)) AS EXAMPLE_EVENT_ID
  FROM DUAL d
  {% if is_incremental() %}
    WHERE NOT EXISTS (
      SELECT 1 FROM {{ this }} db 
      WHERE db.FACT_REC_SRC = 'DEFAULT_RECORD'
    )
  {% endif %}
)
