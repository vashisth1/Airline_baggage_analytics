{#- Utility function for getting current time of day
Useful for operational/audit tracking in data vault loads.
#}

{% macro dbt_time_of_day() %}
    CAST(EXTRACT(HOUR FROM CURRENT_TIMESTAMP()) AS VARCHAR) 
    || ':' 
    || CAST(EXTRACT(MINUTE FROM CURRENT_TIMESTAMP()) AS VARCHAR)
{% endmacro %}
