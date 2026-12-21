# YAML Basics for Ansible

Just enough YAML to read and write playbooks, inventories, and variable files without tripping on whitespace.

## What is YAML?

- **YAML Ain't Markup Language**, a human-friendly data format.
- Used by Ansible for playbooks, inventories, and variables.
- Think of it as **structured indentation**: spaces matter.

---

## Core rules

- Use **spaces, not tabs** (2 spaces per level is the Ansible convention).
- Indentation = structure.
- Strings usually don't need quotes; see the pitfalls below for when they do.
- Playbooks conventionally start with `---` (document start marker).
- `#` starts a comment.

---

## Data types

### Key-value (scalar)

```yaml
package: nginx
port: 8080          # integer
enabled: true       # boolean
ratio: 0.5          # float
nothing: null       # or ~
```

### Lists

```yaml
packages:
  - curl
  - vim
  - git

# inline (flow) style
packages: [curl, vim, git]
```

### Dictionaries (nested structure)

```yaml
service:
  name: nginx
  state: started

# inline (flow) style
service: { name: nginx, state: started }
```

### List of dictionaries (what most task lists are)

```yaml
users:
  - name: alice
    groups: sudo
  - name: bob
    groups: dev
```

### Multi-line strings

```yaml
# | keeps newlines (good for file content, scripts)
motd: |
  Welcome to the lab.
  Authorized use only.

# > folds newlines into spaces (good for long one-line commands)
long_cmd: >
  curl -fsSL https://example.com/install.sh
  -o /tmp/install.sh
```

## Common pitfalls

1. **Tabs break YAML.** Configure your editor to insert spaces.
2. **`:` needs a space after it.** `name: value` is correct and `name:value` is not.
3. **Quote strings that contain `: ` or start with special characters** (`{`, `[`, `*`, `&`, `!`, `%`, `@`, `` ` ``).
4. **Quote a value that starts with a Jinja2 expression:**

    ```yaml
    msg: "{{ greeting }} world"    # correct
    msg: {{ greeting }} world      # YAML parses this as a dict and fails
    ```

5. **Surprise type conversion:** `yes`/`no`/`on`/`off` may become booleans, `0755` may become an
   octal number, and `1.10` becomes the float `1.1`. Quote them when you mean strings:

    ```yaml
    mode: "0644"          # file modes: always quote
    version: "1.10"
    country: "NO"         # Norway, not false
    ```

6. **Use `true`/`false`** for booleans (ansible-lint's `yaml[truthy]` rule enforces this).

## Quick validation

```bash
yamllint playbook.yml                       # style + syntax (pip/pipx install yamllint)
ansible-playbook playbook.yml --syntax-check   # Ansible-level check
python3 -c 'import sys,yaml; yaml.safe_load(open(sys.argv[1]))' playbook.yml   # pure parse
```
