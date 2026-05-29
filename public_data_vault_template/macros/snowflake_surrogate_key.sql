{#- Custom Snowflake function: Generate surrogate keys
This macro creates a helper for generating hash keys used in Data Vault.
Useful when AutomateDV's built-in hashing needs customization.
#}

{% macro snowflake_surrogate_key(column_list) %}
    {%- if execute -%}
        {%- set column_list = column_list if column_list is iterable and column_list is not string else [column_list] -%}
        MD5(UPPER(CONCAT({{ column_list | join(", '|', ") }})))
    {%- endif -%}
{% endmacro %}
