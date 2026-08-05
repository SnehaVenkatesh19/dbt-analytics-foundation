{% macro generate_surrogate_key(field_list) %}
    md5(
        concat_ws('|',
            {% for field in field_list %}
                coalesce(cast({{ field }} as varchar), '')
                {%- if not loop.last %}, {% endif %}
            {% endfor %}
        )
    )
{% endmacro %}

{#
  Usage: {{ generate_surrogate_key(['customer_id', 'order_date']) }}
  Returns an MD5 hash of the concatenated fields separated by '|'.
  Nulls are coerced to empty string before hashing.

  Parameters:
    field_list (list): List of column names to hash into a surrogate key.

  Example:
    generate_surrogate_key(['customer_id', 'order_date'])
    →  md5(coalesce(cast(customer_id as varchar), '') || '|' || coalesce(cast(order_date as varchar), ''))

  Why a macro: Surrogate key generation logic is applied in multiple
  mart models. Centralizing here ensures consistent null handling and
  delimiter choice across all models.
#}
