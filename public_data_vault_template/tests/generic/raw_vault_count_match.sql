{#- Custom test macro for Data Vault count validation
Compares record counts between raw (staging) and target (data vault) tables
with optional filtering to account for quality issues or late-arriving data.

Usage in YAML:
  tests:
    - raw_vault_count_match:
        rw_table: source('raw_transform', 'STAGING_TABLE')
        rw_criteria: 'count(*)'
        rw_filter: 'WHERE COLUMN IS NOT NULL'
        rt_table: ref('HUB_EXAMPLE')
        rt_filter: 'WHERE LOAD_DTML >= CURRENT_DATE - 1'
        config:
          tags: "hub_test"
#}

{% test raw_vault_count_match(model, rw_table, rw_criteria, rw_filter, rt_table, rt_filter) %}

WITH raw_count AS (
    SELECT {{ rw_criteria }} as record_count
    FROM {{ rw_table }}
    {{ rw_filter }}
),
target_count AS (
    SELECT COUNT(*) as record_count
    FROM {{ rt_table }}
    {{ rt_filter }}
),
comparison AS (
    SELECT 
        raw_count.record_count as raw_count_value,
        target_count.record_count as target_count_value,
        ABS(raw_count.record_count - target_count.record_count) as count_difference
    FROM raw_count, target_count
)
SELECT *
FROM comparison
WHERE count_difference > 0

{% endtest %}
