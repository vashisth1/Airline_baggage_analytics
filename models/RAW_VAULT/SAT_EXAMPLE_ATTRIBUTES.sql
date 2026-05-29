{{ config(apply_source_filter=true, materialized='incremental', tags='sat_load', schema='data_vault') }}

{%- set yaml_metadata -%}
source_model: V_STG_EXAMPLE_SATELLITE
src_pk: HUB_EXAMPLE_HK
src_hashdiff: 
  source_column: "SAT_EXAMPLE_PAYLOAD_HASH"
  alias: "SAT_HASHDIFF"
src_payload:
    - source_column: "ATTRIBUTE_1"
      alias: "ATTRIBUTE_1" 
    - source_column: "ATTRIBUTE_2"
      alias: "ATTRIBUTE_2"
    - source_column: "ATTRIBUTE_3"
      alias: "ATTRIBUTE_3"
src_ldts:
    - source_column: "LOAD_DTML"
      alias: "SAT_LOAD_DTML"
src_source:
    - source_column: "RECORD_SOURCE"
      alias: 'SAT_RECORD_SOURCE'
{%- endset -%}

{% set metadata_dict = fromyaml(yaml_metadata) %}

{#- SATELLITE Table using AutomateDV Framework
This macro creates a Data Vault 2.0 Satellite table.
Satellites store descriptive attributes and their changes over time.

Parameters:
  - src_pk: Primary key linking to the Hub (hash key)
  - src_hashdiff: Hash of all payload columns for change detection
  - src_payload: Descriptive attributes being tracked
  - src_ldts: Load date-time stamp (when the record version was loaded)
  - src_source: Record source (which system provided this version)
  - source_model: Source staging table

Configuration:
  - apply_source_filter: Enables filtering via dbt meta or config
  - materialized: incremental - only loads new/changed records
-#}

{{ automate_dv.sat(src_pk=metadata_dict["src_pk"],
                   src_ldts=metadata_dict["src_ldts"],
                   src_hashdiff=metadata_dict["src_hashdiff"],
                   src_payload=metadata_dict["src_payload"],
                   src_source=metadata_dict["src_source"],
                   source_model=metadata_dict["source_model"]) }}
