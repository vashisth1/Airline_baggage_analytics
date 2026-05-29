{#- Custom test macro for Data Vault source to target validation
Validates that data transformation from source to target is correct.
Useful for detecting data loss or transformation errors.
#}

{% test src_tgt_counts_check(model, source_table, target_table, source_filter, target_filter) %}

WITH source_data AS (
    SELECT 
        COUNT(*) as source_count,
        COUNT(DISTINCT BUSINESS_KEY_1) as distinct_bk1,
        COUNT(DISTINCT BUSINESS_KEY_2) as distinct_bk2
    FROM {{ source_table }}
    WHERE 1=1 {{ source_filter | default('') }}
),
target_data AS (
    SELECT 
        COUNT(*) as target_count,
        COUNT(DISTINCT BUSINESS_KEY_1) as distinct_bk1,
        COUNT(DISTINCT BUSINESS_KEY_2) as distinct_bk2
    FROM {{ target_table }}
    WHERE 1=1 {{ target_filter | default('') }}
),
validation AS (
    SELECT 
        source.source_count,
        target.target_count,
        source.distinct_bk1 as source_distinct_bk1,
        target.distinct_bk1 as target_distinct_bk1,
        source.distinct_bk2 as source_distinct_bk2,
        target.distinct_bk2 as target_distinct_bk2,
        CASE 
            WHEN source.source_count != target.target_count THEN 'Count mismatch'
            WHEN source.distinct_bk1 != target.distinct_bk1 THEN 'BK1 distinct count mismatch'
            WHEN source.distinct_bk2 != target.distinct_bk2 THEN 'BK2 distinct count mismatch'
            ELSE 'Valid'
        END as validation_status
    FROM source_data source, target_data target
)
SELECT *
FROM validation
WHERE validation_status != 'Valid'

{% endtest %}
