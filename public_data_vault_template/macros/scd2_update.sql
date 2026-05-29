{#-
Macro: SCD2_UPDATE
Purpose: Handle Type 2 Slowly Changing Dimensions (create new versions)

Type 2 SCD: When attribute values change, create a new version of the record
           with new effective dates (History IS preserved with multiple rows)

Parameters:
  - source_table: Staging table with new data
  - target_table: Dimension table to update
  - business_key: Column(s) identifying the dimension
  - scd2_hashdiff: Hash column for detecting SCD2 changes (default: 'SCD2_HASHDIFF')
  - dim_end_dtml: End date column (default: 'DIM_END_DTML')

Example Usage:
  {{ scd2_update(
      source_table=source('staging', 'DIM_AGENT'),
      target_table=ref('DIM_AGENT'),
      business_key='AGENT_HK',
      scd2_hashdiff='SCD2_HASHDIFF'
  ) }}

How It Works:
  1. Detects changes by comparing SCD2_HASHDIFF values
  2. Updates DIM_END_DTML of old version to CURRENT_TIMESTAMP
  3. Leaves new version with DIM_END_DTML = 9999-12-31 (current/open)
  4. Preserves complete history of changes

Use Case: When you need to track historical changes
         (e.g., when customer address changed, when employee moved departments)

Pattern:
  - Old version: DIM_BEGIN_DTML = 2021-01-01, DIM_END_DTML = 2021-06-15
  - New version: DIM_BEGIN_DTML = 2021-06-15, DIM_END_DTML = 9999-12-31
  - Query current: WHERE DIM_END_DTML = '9999-12-31'
  - Query history: WHERE DIM_END_DTML != '9999-12-31'
  - Point-in-time: WHERE DIM_BEGIN_DTML <= '2021-03-15' AND DIM_END_DTML > '2021-03-15'
-#}

{% macro scd2_update(source_table, target_table, business_key, scd2_hashdiff='SCD2_HASHDIFF', dim_end_dtml='DIM_END_DTML') %}

  UPDATE {{ target_table }} dd
  SET {{ dim_end_dtml }} = CURRENT_TIMESTAMP()
  WHERE EXISTS (
    SELECT 1 FROM {{ source_table }} vdd
    WHERE dd.{{ business_key }} = vdd.{{ business_key }}
      AND vdd.{{ scd2_hashdiff }} <> dd.{{ scd2_hashdiff }}
  )
  AND dd.{{ dim_end_dtml }} = TRY_TO_TIMESTAMP('9999-12-31 00:00:00.000')

{% endmacro %}
