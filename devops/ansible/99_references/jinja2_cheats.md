# Jinja2 Cheat Sheet for Ansible

Jinja2 powers `{{ variables }}` in playbooks and the `template` module.
Expressions are evaluated on the **control node**.

## Syntax

```jinja
{{ expression }}          {# output a value #}
{% statement %}           {# logic: if / for / set #}
{# comment #}
```

## Conditionals and loops

```jinja
{% if env == "prod" %}
log_level = warn
{% elif env == "stage" %}
log_level = info
{% else %}
log_level = debug
{% endif %}

{% for host in groups['web'] %}
server {{ hostvars[host]['ansible_host'] }}:80;   {# loop.index, loop.first, loop.last available #}
{% endfor %}

{% set port = app_port | default(8080) %}
```

## Filters you'll use constantly

| Filter | Example | Result |
| --- | --- | --- |
| `default` | `{{ x \| default('n/a') }}` | Fallback if undefined |
| `default(omit)` | `mode: "{{ m \| default(omit) }}"` | Leave the module arg out entirely |
| `mandatory` | `{{ x \| mandatory }}` | Fail if undefined |
| `bool` / `int` / `float` / `string` | `{{ "yes" \| bool }}` | Type conversion |
| `lower` / `upper` / `capitalize` | `{{ os \| lower }}` | |
| `replace` | `{{ s \| replace('-', '_') }}` | |
| `regex_replace` | `{{ s \| regex_replace('^v', '') }}` | |
| `regex_search` | `{{ out \| regex_search('ver=(\\S+)', '\\1') }}` | |
| `join` | `{{ list \| join(',') }}` | `a,b,c` |
| `split` | `{{ "a,b" \| split(',') }}` | `['a', 'b']` |
| `length` | `{{ list \| length }}` | |
| `first` / `last` / `min` / `max` / `sum` | `{{ nums \| max }}` | |
| `unique` / `sort` / `reverse` | `{{ list \| unique \| sort }}` | |
| `union` / `intersect` / `difference` | `{{ a \| difference(b) }}` | |
| `map` | `{{ users \| map(attribute='name') \| list }}` | List of names |
| `selectattr` / `rejectattr` | `{{ users \| selectattr('admin') \| list }}` | Filter list of dicts |
| `select` / `reject` | `{{ lines \| select('search', 'ERROR') \| list }}` | |
| `dict2items` / `items2dict` | `{{ d \| dict2items }}` | `[{key, value}, ...]` |
| `combine` | `{{ defaults \| combine(overrides, recursive=true) }}` | Merge dicts |
| `to_json` / `to_nice_json` / `to_nice_yaml` | `{{ data \| to_nice_yaml }}` | Serialize |
| `from_json` / `from_yaml` | `{{ out.stdout \| from_json }}` | Parse |
| `b64encode` / `b64decode` | | |
| `basename` / `dirname` / `expanduser` | `{{ path \| basename }}` | |
| `password_hash` | `{{ pw \| password_hash('sha512') }}` | Crypt hash for `user:` |
| `ipaddr` family | `{{ '10.0.0.5/24' \| ansible.utils.ipaddr('network') }}` | Needs `ansible.utils` + netaddr |
| `community.general.json_query` | `{{ data \| community.general.json_query('items[*].id') }}` | JMESPath (needs jmespath) |

## Tests (`is ...`)

```jinja
{% if x is defined %}            {% if x is none %}
{% if path is file %}            {% if result is failed %} / succeeded / changed / skipped
{% if "web" in group_names %}    {% if version is version('2.0', '>=') %}
{% if s is match('^web') %}      {% if s is search('prod') %}
```

## Lookups (run on the control node)

```yaml
content: "{{ lookup('ansible.builtin.file', 'files/motd.txt') }}"
key: "{{ lookup('ansible.builtin.file', '~/.ssh/id_ed25519.pub') }}"
home: "{{ lookup('ansible.builtin.env', 'HOME') }}"
pw: "{{ lookup('ansible.builtin.password', 'creds/' + inventory_hostname + '.pw length=24') }}"
files: "{{ query('ansible.builtin.fileglob', 'files/conf.d/*.conf') }}"
```

## Whitespace control

- `{%-` / `-%}` strip whitespace before/after a tag.
- `trim_blocks` (on by default in Ansible) removes the newline after a block tag.
- `#jinja2: lstrip_blocks: True` as the first line of a template strips leading indentation before tags.

## Escaping

```jinja
{% raw %}{{ this is not templated }}{% endraw %}
"{{ '{{' }} literal braces {{ '}}' }}"
```

## Test expressions quickly

```bash
ansible localhost -m debug -a "msg={{ [3,1,2] | sort | join('-') }}"
ansible localhost -m debug -a "msg={{ 'v1.4.2' | regex_replace('^v', '') }}"
```
