{% test accepted_range(model, column_name, min_value=none, max_value=none) %}

with validation as (
    select {{ column_name }} as value_field
    from {{ model }}
    where {{ column_name }} is not null
)

select value_field
from validation
where
    {% if min_value is not none and max_value is not none %}
        value_field < {{ min_value }} or value_field > {{ max_value }}
    {% elif min_value is not none %}
        value_field < {{ min_value }}
    {% elif max_value is not none %}
        value_field > {{ max_value }}
    {% else %}
        false
    {% endif %}

{% endtest %}
