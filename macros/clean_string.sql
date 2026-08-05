{% macro clean_string(column_name) %}
    initcap(trim({{ column_name }}))
{% endmacro %}

{#
  Usage: {{ clean_string('first_name') }}
  Returns the column trimmed of whitespace and title-cased.

  Parameters:
    column_name (str): The string column to clean.

  Example:
    '  aria  '  →  'Aria'
    'MARCUS'    →  'Marcus'
    ' sofia '   →  'Sofia'

  Why a macro: Name fields from multiple source systems arrive in
  inconsistent casing and with leading/trailing whitespace. This macro
  ensures a consistent display format across all staging models without
  repeating the same expression in every column definition.
#}
