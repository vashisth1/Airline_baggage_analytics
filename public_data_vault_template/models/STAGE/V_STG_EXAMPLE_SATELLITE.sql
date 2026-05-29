{{ config(materialized='view', tags='staging_views', schema='data_vault') }}

{#- STAGING/LOOKUP VIEW for Satellite Data
This view prepares detailed attributes for satellite tables.
Satellite staging views include all attributes that change over time.
-#}

SELECT 
    -- Reference to Hub
    STAGING.ID AS BUSINESS_KEY_1,
    STAGING.CODE AS BUSINESS_KEY_2,
    
    -- Attributes (these should change over time)
    STAGING.ATTRIBUTE_1,
    STAGING.ATTRIBUTE_2,
    STAGING.ATTRIBUTE_3,
    STAGING.ATTRIBUTE_4,
    STAGING.ATTRIBUTE_5,
    
    -- System Columns
    STAGING.LOAD_TIMESTAMP AS LOAD_DTML,
    'OPERATIONAL_SYSTEM' AS RECORD_SOURCE,
    
    -- Dbt metadata
    CURRENT_TIMESTAMP() AS PROCESSED_DTML

FROM {{ source('enterprise_staging', 'STAGING_TABLE_EXAMPLE') }} STAGING

WHERE 1=1
    AND STAGING.ID IS NOT NULL
    AND STAGING.CODE IS NOT NULL
