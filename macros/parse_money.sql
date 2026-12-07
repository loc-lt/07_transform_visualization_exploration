{% macro parse_money(expr) -%}
CASE
    WHEN {{ expr }} IS NULL OR TRIM({{ expr }}) = '' THEN NULL
    WHEN STRPOS({{ expr }}, ',') > 0
        THEN SAFE_CAST(
            REPLACE(
                REPLACE(REPLACE(TRIM({{ expr }}), CHR(39), ''), '.', ''),
                ',',
                '.'
            ) AS NUMERIC
        )
    ELSE SAFE_CAST(
        REPLACE(REPLACE(TRIM({{ expr }}), CHR(39), ''), '٫', '.') AS NUMERIC
    )
END
{%- endmacro %}
