{#-
Macro: SCD1_MERGE
Purpose: Handle Type 1 Slowly Changing Dimensions (overwrite old values)

Type 1 SCD: When attribute values change, overwrite the existing record
           (History is NOT preserved, only current state)

Parameters:
  - source_table: Staging table with new data
  - target_table: Dimension table to update
  - business_key: Column(s) identifying the dimension
  - scd1_columns: List of columns that overwrite (not versioned)
  - scd1_hashdiff: Hash column for detecting SCD1 changes (default: 'SCD1_HASHDIFF')
  - dim_end_dtml: End date column (default: 'DIM_END_DTML')

Example Usage:
  {% set scd1_columns = ['ATTRIBUTE_1', 'ATTRIBUTE_2', 'ATTRIBUTE_3'] %}
  {{ scd1_merge(
      source_table=source('staging', 'DIM_AGENT'),
      target_table=ref('DIM_AGENT'),
      business_key='AGENT_HK',
      scd1_columns=scd1_columns,
      scd1_hashdiff='SCD1_HASHDIFF'
  ) }}

Use Case: When you have attributes that should always show the latest value
         (e.g., current address, current status) without history
-#}

{% macro scd1_merge(source_table, target_table, business_key, scd1_columns, scd1_hashdiff='SCD1_HASHDIFF', dim_end_dtml='DIM_END_DTML') %}

  MERGE INTO {{ target_table }} dd
  USING (SELECT * FROM {{ source_table }}) AS vdd
  ON (
    dd.{{ business_key }} = vdd.{{ business_key }}
    AND vdd.{{ scd1_hashdiff }} <> dd.{{ scd1_hashdiff }}
    AND dd.{{ dim_end_dtml }} = TRY_TO_TIMESTAMP('9999-12-31 00:00:00.000')
  )
  
  -- Update matching records with new SCD1 values
  WHEN MATCHED THEN UPDATE SET
  {%- for column in scd1_columns %}
    dd.{{ column }} = vdd.{{ column }}{% if not loop.last %},{% endif %}
  {%- endfor %}

{% endmacro %}
