{% macro cents_to_dollars(column_name, scale=2) %}
    ({{ column_name }} / 100.0)::numeric(18, {{ scale }})
{% endmacro %}

{#
  Usage: {{ cents_to_dollars('amount_cents') }}
  Returns the column divided by 100, cast to a numeric with 2 decimal places.

  Parameters:
    column_name (str): The column containing the integer cent value.
    scale (int):       Number of decimal places. Default 2.

  Example:
    amount_cents = 9900  →  order_amount_usd = 99.00
    amount_cents = 49900 →  order_amount_usd = 499.00

  Why a macro: Applied in 3+ staging models. Centralizing the conversion
  logic means a single change here propagates everywhere — no risk of
  models silently using different divisors.
#}
