{#- Macro for copying dbt logs to Snowflake
Enables centralized logging and auditing of dbt model executions.
Useful for monitoring data vault builds.
#}

{% macro copy_logs_to_snowflake() %}
    {% if execute %}
        {% set schema = "dbt_logs" %}
        {% set table = "dbt_execution_logs" %}
        
        {# Create log table if it doesn't exist #}
        {% set sql %}
            CREATE TABLE IF NOT EXISTS {{ schema }}.{{ table }} (
                execution_date TIMESTAMP,
                model_name VARCHAR,
                execution_status VARCHAR,
                duration_seconds NUMBER,
                row_count NUMBER
            );
        {% endset %}
        
        {% do run_query(sql) %}
        
    {% endif %}
{% endmacro %}
