{#- Custom macro: Get sequence for Snowflake
Retrieves the next value from a Snowflake sequence.
Used for generating surrogate keys when needed.
#}

{% macro get_sequence(sequence_name) %}
    SELECT {{ sequence_name }}.NEXTVAL
{% endmacro %}
