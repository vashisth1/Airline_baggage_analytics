{{ config(
    materialized='view',
    schema='analytical',
    tags='example_fact'
) }}

{#-
STAGING VIEW FOR FACT TABLE - V_STG_FACT_EXAMPLE
Purpose: Prepare and transform raw data for fact table loading
Materializes as VIEW (not table) to save storage - acts as transformation layer

Key Responsibilities:
  1. Join data vault tables (HUBS, SATS) with dimensions
  2. Apply business logic and calculations
  3. Handle date/time transformations
  4. Enrich with dimensional context
  5. Filter valid records only
  6. Map to fact table grain

Pattern:
  - Join HUBs (entity keys) with SATs (attributes)
  - Join to dimensions for ID lookups
  - Apply business calculations
  - Clean null values with defaults or exclusion
  - Select only required fact columns
-#}

WITH dim_location AS (
  -- Get location dimension
  SELECT DISTINCT
    HUB_BAG_HK,
    LOCATION_NAME AS LOCATION_IDENTIFIER,
    LOCATION_ID
  FROM {{ ref('DIM_LOCATION') }}
  WHERE LOCATION_ID IS NOT NULL
),

dim_agent AS (
  -- Get agent dimension
  SELECT DISTINCT
    AGENT_HK,
    AGENT_NAME AS AGENT_IDENTIFIER,
    AGENT_ID
  FROM {{ ref('DIM_EXAMPLE') }}
  WHERE AGENT_ID IS NOT NULL
),

dim_device AS (
  -- Get device/scanner dimension
  SELECT DISTINCT
    DEVICE_HK,
    DEVICE_NAME,
    DEVICE_ID
  FROM {{ ref('DIM_DEVICE') }}
  WHERE DEVICE_ID IS NOT NULL
),

dim_status AS (
  -- Get status dimension
  SELECT DISTINCT
    STATUS_CODE,
    STATUS_ID
  FROM {{ ref('DIM_STATUS') }}
  WHERE STATUS_ID IS NOT NULL
),

source_transactions AS (
  -- Main fact grain: One row per business event
  SELECT
    -- Business keys from vault
    BT.BAG_TAG_ID,
    HB.HUB_BAG_HK,
    
    -- Event date/time (UTC)
    CASE
      WHEN RIGHT(SPI.PROCESS_TIME, 1) = 'Z' THEN
        TO_DATE(CONCAT(SPI.PROCESS_DATE, YEAR(SPI.SAT_LOAD_DTML)), 'DDMONYYYY')
      ELSE NULL
    END AS EVENT_DATE_UTC,
    
    CASE
      WHEN RIGHT(SPI.PROCESS_TIME, 1) = 'Z' THEN
        TO_TIMESTAMP_NTZ(
          CONCAT(
            TO_DATE(CONCAT(SPI.PROCESS_DATE, YEAR(SPI.SAT_LOAD_DTML)), 'DDMONYYYY'),
            ' ',
            LEFT(SPI.PROCESS_TIME, 6)
          ),
          'YYYY-MM-DD HH24MISS'
        )
      ELSE NULL
    END AS EVENT_TIME_OF_DAY_UTC,
    
    -- Event date/time (Local)
    CASE
      WHEN RIGHT(SPI.PROCESS_TIME, 1) = 'L' THEN
        TO_DATE(CONCAT(SPI.PROCESS_DATE, YEAR(SPI.SAT_LOAD_DTML)), 'DDMONYYYY')
      ELSE NULL
    END AS EVENT_DATE_LOCAL,
    
    CASE
      WHEN RIGHT(SPI.PROCESS_TIME, 1) = 'L' THEN
        TO_TIMESTAMP_NTZ(
          CONCAT(
            TO_DATE(CONCAT(SPI.PROCESS_DATE, YEAR(SPI.SAT_LOAD_DTML)), 'DDMONYYYY'),
            ' ',
            LEFT(SPI.PROCESS_TIME, 6)
          ),
          'YYYY-MM-DD HH24MISS'
        )
      ELSE NULL
    END AS EVENT_TIME_OF_DAY_LOCAL,
    
    -- Activity type ID
    DBA.ACTIVITY_ID,
    
    -- Location IDs
    COALESCE(DL.LOCATION_ID, -1) AS LOCATION_ID,
    
    -- Agent IDs
    COALESCE(DA.AGENT_ID, -1) AS AGENT_ID,
    
    -- Device/Scanner ID
    COALESCE(DD.DEVICE_ID, -1) AS DEVICE_ID,
    
    -- Status ID
    COALESCE(DS.STATUS_ID, -1) AS STATUS_ID,
    
    -- Audit columns
    'SAT_PROCESSING_INFO' AS FACT_REC_SRC,
    'dbt-cli' AS DAG_RUN_ID

  FROM {{ source('enterprise_dv', 'HUB_BAG') }} HB
  
  -- Join to dimension tables
  LEFT JOIN {{ ref('DIM_BAG_TAG') }} BT
    ON HB.HUB_BAG_HK = BT.BAG_TAG_HK
    AND BT.BAG_TAG_ID IS NOT NULL
    
  LEFT JOIN {{ source('enterprise_dv', 'SAT_BAG_PROCESSING_INFO') }} SPI
    ON HB.HUB_BAG_HK = SPI.HUB_BAG_HK
    
  LEFT JOIN dim_location DL
    ON HB.HUB_BAG_HK = DL.HUB_BAG_HK
    
  LEFT JOIN dim_agent DA
    ON SPI.AGENT_HK = DA.AGENT_HK
    
  LEFT JOIN dim_device DD
    ON SPI.DEVICE_HK = DD.DEVICE_HK
    
  LEFT JOIN dim_status DS
    ON SPI.STATUS_CODE = DS.STATUS_CODE
    
  -- Quality filters
  WHERE 1=1
    AND BT.BAG_TAG_ID IS NOT NULL  -- Must have valid bag tag
    AND SPI.PROCESS_TIME IS NOT NULL  -- Must have process time
)

SELECT *
FROM source_transactions

-- Only return records with valid dates
WHERE EVENT_DATE_UTC IS NOT NULL
   OR EVENT_DATE_LOCAL IS NOT NULL
