{{ config(materialized='table', tags='test_layer', schema='data_vault') }}

{#- TEST/MART LAYER View
This is a sample view that demonstrates how to consume data vault tables
for analytics, reporting, or business intelligence purposes.

Note: This layer is optional and depends on your organization's needs.
-#}

SELECT 
    -- Keys
    HUB.HUB_EXAMPLE_HK,
    HUB.BUSINESS_KEY_1,
    HUB.BUSINESS_KEY_2,
    
    -- Hub data
    HUB.HUB_LOAD_DTML,
    
    -- Latest satellite attributes
    SAT.ATTRIBUTE_1,
    SAT.ATTRIBUTE_2,
    SAT.ATTRIBUTE_3,
    SAT.SAT_LOAD_DTML,
    
    -- Reference data
    REF.CODE_DESCRIPTION,
    
    -- Metadata
    COALESCE(HUB.HUB_RECORD_SOURCE, SAT.SAT_RECORD_SOURCE) AS RECORD_SOURCE,
    CURRENT_TIMESTAMP() AS REPORT_EXTRACT_DTML

FROM {{ ref('HUB_EXAMPLE') }} HUB

LEFT JOIN {{ ref('SAT_EXAMPLE_ATTRIBUTES') }} SAT
    ON HUB.HUB_EXAMPLE_HK = SAT.HUB_EXAMPLE_HK
    AND SAT.DATEDIFF(DAY, SAT.SAT_LOAD_DTML, CURRENT_DATE) = 0  -- Latest version

LEFT JOIN {{ ref('REF_EXAMPLE_CODES') }} REF
    ON HUB.BUSINESS_KEY_2 = REF.CODE

WHERE 1=1
    -- Only include current records
    AND SAT.DATEDIFF(SECOND, HUB.HUB_LOAD_DTML, CURRENT_TIMESTAMP) >= 0
