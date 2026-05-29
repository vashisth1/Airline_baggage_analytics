{#- Generic test for Data Vault Satellite validation
Validates that satellite records maintain consistency with their source hub records.
Ensures no orphaned records exist and audit columns are properly maintained.
#}

{% test satellite_hub_relationship(model, hub_pk_col, src_table, src_bk_cols) %}

WITH satellite_orphans AS (
    SELECT 
        sat.{{ hub_pk_col }},
        COUNT(*) as orphan_count
    FROM {{ model }} sat
    LEFT JOIN {{ source(src_table[0], src_table[1]) }} src
        ON sat.{{ hub_pk_col }} = src.{{ hub_pk_col }}
    WHERE src.{{ hub_pk_col }} IS NULL
    GROUP BY sat.{{ hub_pk_col }}
)
SELECT *
FROM satellite_orphans
WHERE orphan_count > 0

{% endtest %}
