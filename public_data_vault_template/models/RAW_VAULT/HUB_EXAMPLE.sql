{{ config(materialized='incremental', tags='hub_load', schema='data_vault') }}

{%- set yaml_metadata -%}
source_model: 
    - V_STG_EXAMPLE_SOURCE
src_pk: HUB_EXAMPLE_HK
src_nk: 
    - "BUSINESS_KEY_1"
    - "BUSINESS_KEY_2"
src_ldts:
    - source_column: "LOAD_DTML"
      alias: "HUB_LOAD_DTML"
src_source:
    - source_column: "RECORD_SOURCE"
      alias: 'HUB_RECORD_SOURCE'
{%- endset -%}

{% set metadata_dict = fromyaml(yaml_metadata) %}

{#- HUB Table using AutomateDV Framework
This macro creates a Data Vault 2.0 Hub table.
A Hub contains the unique business keys and surrogate keys for core entities.

Parameters:
  - src_pk: Surrogate key for the hub (typically a hash)
  - src_nk: Natural keys (business keys that identify the entity)
  - src_ldts: Load date-time stamp (when the record was loaded)
  - src_source: Record source (which system/process loaded the data)
  - source_model: Source staging table(s)
-#}

{{ automate_dv.hub(src_pk=metadata_dict["src_pk"],
                   src_nk=metadata_dict["src_nk"], 
                   src_ldts=metadata_dict["src_ldts"],
                   src_source=metadata_dict["src_source"],
                   source_model=metadata_dict["source_model"]) }}
