{% macro device_type(ua) -%}
CASE
    WHEN {{ ua }} IS NULL OR {{ ua }} = '' THEN 'unknown'
    WHEN REGEXP_CONTAINS({{ ua }}, r'(?i)ipad|tablet') THEN 'tablet'
    WHEN REGEXP_CONTAINS({{ ua }}, r'(?i)android')
        AND NOT REGEXP_CONTAINS({{ ua }}, r'(?i)mobile') THEN 'tablet'
    WHEN REGEXP_CONTAINS({{ ua }}, r'(?i)mobile|iphone|android') THEN 'mobile'
    ELSE 'desktop'
END
{%- endmacro %}

{% macro os_name(ua) -%}
CASE
    WHEN {{ ua }} IS NULL OR {{ ua }} = '' THEN 'unknown'
    WHEN REGEXP_CONTAINS({{ ua }}, r'(?i)android') THEN 'android'
    WHEN REGEXP_CONTAINS({{ ua }}, r'(?i)iphone|ipad|ipod') THEN 'ios'
    WHEN REGEXP_CONTAINS({{ ua }}, r'(?i)windows') THEN 'windows'
    WHEN REGEXP_CONTAINS({{ ua }}, r'(?i)mac os|macintosh') THEN 'mac'
    WHEN REGEXP_CONTAINS({{ ua }}, r'(?i)linux') THEN 'linux'
    ELSE 'other'
END
{%- endmacro %}

{% macro browser_name(ua) -%}
CASE
    WHEN {{ ua }} IS NULL OR {{ ua }} = '' THEN 'unknown'
    WHEN REGEXP_CONTAINS({{ ua }}, r'(?i)edg/') THEN 'edge'
    WHEN REGEXP_CONTAINS({{ ua }}, r'(?i)chrome/|crios/') THEN 'chrome'
    WHEN REGEXP_CONTAINS({{ ua }}, r'(?i)firefox/|fxios/') THEN 'firefox'
    WHEN REGEXP_CONTAINS({{ ua }}, r'(?i)safari/') THEN 'safari'
    ELSE 'other'
END
{%- endmacro %}
