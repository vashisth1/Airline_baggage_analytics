{#-
Macro: MERGE_LOGIC
Purpose: Generic MERGE statement builder for dimension updates

This macro simplifies writing MERGE statements for common dimension operations.
Useful for combining SCD1 and SCD2 logic in a single operation.

Parameters:
  - target_table: Dimension table to update
  - source_table: Staging/source table
  - join_condition: ON clause conditions (can include AND conditions)
  - update_columns: Dict of columns to update {col: value}
  - insert_columns: List of columns to insert
  - matched_action: 'update', 'delete', or 'both'

Example Usage:
  {% set update_cols = {'AGENT_NAME': 'vdd.AGENT_NAME', 'LAST_UPDATE_DTML': 'CURRENT_TIMESTAMP()'} %}
  {{ merge_logic(
      target_table=ref('DIM_AGENT'),
      source_table=source('staging', 'DIM_AGENT'),
      join_condition='dd.AGENT_HK = vdd.AGENT_HK AND dd.DIM_END_DTML = TRY_TO_TIMESTAMP("9999-12-31")',
      update_columns=update_cols,
      matched_action='update'
  ) }}
-#}

{% macro merge_logic(target_table, source_table, join_condition, update_columns, insert_columns=none, matched_action='update') %}

  MERGE INTO {{ target_table }} dd
  USING (SELECT * FROM {{ source_table }}) AS vdd
  ON {{ join_condition }}
  
  {%- if matched_action in ['update', 'both'] %}
  
  WHEN MATCHED THEN UPDATE SET
  {%- for column, value in update_columns.items() %}
    dd.{{ column }} = {{ value }}{% if not loop.last %},{% endif %}
  {%- endfor %}
  
  {%- endif %}
  
  {%- if matched_action in ['delete', 'both'] and matched_action != 'both' %}
  
  WHEN MATCHED THEN DELETE
  
  {%- endif %}
  
  {%- if insert_columns %}
  
  WHEN NOT MATCHED THEN INSERT (
  {%- for column in insert_columns %}
    {{ column }}{% if not loop.last %},{% endif %}
  {%- endfor %}
  )
  VALUES (
  {%- for column in insert_columns %}
    vdd.{{ column }}{% if not loop.last %},{% endif %}
  {%- endfor %}
  )
  
  {%- endif %}

{% endmacro %}
