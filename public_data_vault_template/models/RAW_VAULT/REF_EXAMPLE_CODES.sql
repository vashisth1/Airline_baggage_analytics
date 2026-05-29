{{ config(materialized='incremental', tags='ref_load', schema='data_vault') }}

{%- set yaml_metadata -%}
source_model: 
    - V_STG_REFERENCE_EXAMPLE
src_pk: REF_EXAMPLE_HK
src_code:
    - "CODE_COLUMN"
src_ldts:
    - source_column: "LOAD_DTML"
      alias: "REF_LOAD_DTML"
src_source:
    - source_column: "RECORD_SOURCE"
      alias: 'REF_RECORD_SOURCE'
{%- endset -%}

{% set metadata_dict = fromyaml(yaml_metadata) %}

{#- REFERENCE Table using AutomateDV Framework
Reference tables store static reference data (lookup tables, codes, mappings).

Parameters:
  - src_pk: Surrogate key for the reference
  - src_code: The reference code column(s)
  - src_ldts: Load date-time stamp
  - src_source: Record source
  - source_model: Source staging table
-#}

{{ automate_dv.ref(src_pk=metadata_dict["src_pk"],
                   src_code=metadata_dict["src_code"],
                   src_ldts=metadata_dict["src_ldts"],
                   src_source=metadata_dict["src_source"],
                   source_model=metadata_dict["source_model"]) }}
