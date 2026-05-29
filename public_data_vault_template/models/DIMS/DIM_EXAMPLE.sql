{{ config(
    materialized='incremental',
    schema='analytical',
    tags='example_dim',
    pre_hook="{% if is_incremental() %}
                -- Pre-load processing if needed
             {% endif %}",
    post_hook="{% if is_incremental() %}
                -- Post-load processing if needed
              {% endif %}"
) }}

{#-
DIMENSION TABLE - DIM_EXAMPLE
Purpose: Slowly Changing Dimension (SCD2) for core business entities
Tracks: All changes to entity attributes with effective dates
Pattern: Uses SCD1 and SCD2 hash columns for efficient change detection

Columns:
  - EXAMPLE_ID: Surrogate key (unique identifier)
  - EXAMPLE_IDENTIFIER: Business key from source system
  - EXAMPLE_HK: Hash key from data vault hub
  - SCD1_HASHDIFF: Hash of SCD1 columns (overwritten on change)
  - SCD2_HASHDIFF: Hash of SCD2 columns (creates new version on change)
  - DIM_BEGIN_DTML: When this version became active
  - DIM_END_DTML: When this version ended (9999-12-31 = current)
  - LOAD_DTML: When record was loaded
  - UPDATE_DTML: When record was updated
  - DIM_REC_SRC: Record source system
  - DAG_RUN_ID: dbt/Airflow run identifier
-#}

WITH staged_data AS (
  -- Stage 1: Get distinct records from staging view
  SELECT DISTINCT
    EXAMPLE_IDENTIFIER,
    EXAMPLE_HK,
    SCD1_HASHDIFF,
    SCD2_HASHDIFF,
    DIM_BEGIN_DTML,
    DIM_END_DTML,
    LOAD_DTML,
    UPDATE_DTML,
    DIM_REC_SRC,
    DAG_RUN_ID
  FROM {{ ref('V_STG_DIM_EXAMPLE') }}
),

union_data AS (
  {% if is_incremental() %}
    -- Stage 2a: For SCD2 changes - select existing records that have changed
    SELECT
      *,
      CAST(MD5_BINARY(NULLIF(CONCAT_WS('||',
        IFNULL(NULLIF(UPPER(TRIM(CAST(EXAMPLE_IDENTIFIER AS VARCHAR))), ''), '^^'),
        IFNULL(NULLIF(UPPER(TRIM(CAST(LOAD_DTML AS VARCHAR))), ''), '^^')
      ), '^^||^^')) AS BINARY(16)) AS EXAMPLE_ID
    FROM staged_data vdd
    WHERE EXISTS (
      SELECT 1 FROM {{ this }} dd 
      WHERE dd.EXAMPLE_HK = vdd.EXAMPLE_HK 
        AND vdd.SCD2_HASHDIFF <> dd.SCD2_HASHDIFF
    )
    UNION
  {% endif %}
  
  -- Stage 2b: New records
  SELECT
    *,
    CAST(MD5_BINARY(NULLIF(CONCAT_WS('||',
      IFNULL(NULLIF(UPPER(TRIM(CAST(EXAMPLE_IDENTIFIER AS VARCHAR))), ''), '^^'),
      IFNULL(NULLIF(UPPER(TRIM(CAST(LOAD_DTML AS VARCHAR))), ''), '^^')
    ), '^^||^^')) AS BINARY(16)) AS EXAMPLE_ID
  FROM staged_data vdd
  {% if is_incremental() %}
    WHERE NOT EXISTS (
      SELECT 1 FROM {{ this }} dd 
      WHERE dd.EXAMPLE_HK = vdd.EXAMPLE_HK
    )
  {% endif %}
  
  UNION
  
  -- Stage 2c: Unknown/Default record (required for referential integrity)
  SELECT
    'Unknown' AS EXAMPLE_IDENTIFIER,
    CAST(MD5_BINARY(NULLIF(CONCAT_WS('||', 
      IFNULL(NULLIF(UPPER(TRIM(CAST(NULL AS VARCHAR))), ''), '^^')
    ), '^^||^^')) AS BINARY(16)) AS EXAMPLE_HK,
    CAST(MD5_BINARY(NULLIF(CONCAT_WS('||',
      IFNULL(NULLIF(UPPER(TRIM(CAST(NULL AS VARCHAR))), ''), '^^')
    ), '^^||^^')) AS BINARY(16)) AS SCD1_HASHDIFF,
    CAST(MD5_BINARY(NULLIF(CONCAT_WS('||',
      IFNULL(NULLIF(UPPER(TRIM(CAST(NULL AS VARCHAR))), ''), '^^')
    ), '^^||^^')) AS BINARY(16)) AS SCD2_HASHDIFF,
    TRY_TO_TIMESTAMP('1900-01-01 00:00:00.000') AS DIM_BEGIN_DTML,
    TRY_TO_TIMESTAMP('1900-01-01 00:00:00.000') AS DIM_END_DTML,
    TRY_TO_TIMESTAMP('1900-01-01 00:00:00.000') AS LOAD_DTML,
    TRY_TO_TIMESTAMP('1900-01-01 00:00:00.000') AS UPDATE_DTML,
    'DEFAULT_RECORD' AS DIM_REC_SRC,
    '-1' AS DAG_RUN_ID,
    CAST(MD5_BINARY(NULLIF(CONCAT_WS('||',
      IFNULL(NULLIF(UPPER(TRIM(CAST(NULL AS VARCHAR))), ''), '^^')
    ), '^^||^^')) AS BINARY(16)) AS EXAMPLE_ID
  FROM DUAL d
  {% if is_incremental() %}
    WHERE NOT EXISTS (
      SELECT 1 FROM {{ this }} db 
      WHERE db.DIM_REC_SRC = 'DEFAULT_RECORD'
    )
  {% endif %}
)

SELECT * FROM union_data
