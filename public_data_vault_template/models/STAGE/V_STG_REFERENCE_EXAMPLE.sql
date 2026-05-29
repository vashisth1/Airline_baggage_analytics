{{ config(materialized='view', tags='staging_views', schema='data_vault') }}

{#- LOOKUP VIEW for Staging/Reference Data
This view provides cleaned and prepared lookup data from the operational system.
Used as source for REF (reference) tables and enrichment joins.
-#}

SELECT 
    -- Reference Code
    CODE,
    
    -- Description and attributes
    CODE_DESCRIPTION,
    CODE_CATEGORY,
    EFFECTIVE_FROM_DATE,
    EFFECTIVE_TO_DATE,
    
    -- System Columns
    LOAD_TIMESTAMP AS LOAD_DTML,
    'OPERATIONAL_SYSTEM' AS RECORD_SOURCE

FROM {{ source('raw_operational_system', 'REFERENCE_TABLE_EXAMPLE') }}

WHERE 1=1
    AND CODE IS NOT NULL
    AND EFFECTIVE_TO_DATE IS NULL  -- Get active records only
