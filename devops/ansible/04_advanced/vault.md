# Ansible Vault

Encrypt secrets (passwords, API keys, private keys) so they can live in Git alongside your playbooks.
Vault uses AES-256. Anyone with the vault password can decrypt, so protect the password, not the file.

## Encrypt whole files

```bash
ansible-vault create group_vars/prod/vault.yml     # opens $EDITOR on a new encrypted file
ansible-vault edit   group_vars/prod/vault.yml     # decrypt → edit → re-encrypt
ansible-vault view   group_vars/prod/vault.yml
ansible-vault encrypt secrets.yml                  # encrypt an existing file in place
ansible-vault decrypt secrets.yml                  # back to plaintext (careful: don't commit it)
ansible-vault rekey   group_vars/prod/vault.yml    # change the password
```

## Encrypt a single value

```bash
ansible-vault encrypt_string 'S3cr3t!' --name 'db_password'
```

Paste the output straight into a vars file:

```yaml
db_password: !vault |
  $ANSIBLE_VAULT;1.1;AES256
  6231386437313863...
```

## The `vault_` indirection pattern (recommended)

Keep variable **names** greppable and plaintext, with **values** encrypted:

```text
group_vars/prod/
├── vars.yml      # plaintext
└── vault.yml     # encrypted
```

```yaml
# vault.yml (encrypted)
vault_db_password: "S3cr3t!"

# vars.yml (plaintext)
db_password: "{{ vault_db_password }}"
```

Now `grep -r db_password` finds where it's used, without decrypting anything.

## Supplying the password at runtime

```bash
ansible-playbook site.yml --ask-vault-pass
ansible-playbook site.yml --vault-password-file ~/.ansible/vault_pass.txt
```

Or set it once in `ansible.cfg`:

```ini
[defaults]
vault_password_file = ~/.ansible/vault_pass.txt
```

```bash
# create the password file securely, outside the repo
umask 077
openssl rand -base64 32 > ~/.ansible/vault_pass.txt
```

The password file can also be an **executable script** that prints the password, e.g. one that
pulls it from a password manager (`pass`, 1Password CLI, Bitwarden CLI) or an OS keyring.

## Multiple vault IDs (dev/prod with different passwords)

```bash
ansible-vault encrypt_string --vault-id prod@prompt 'prod-secret' --name api_key
ansible-playbook site.yml --vault-id dev@~/.ansible/dev_pass --vault-id prod@prompt
```

## Keeping secrets out of logs

```yaml
- name: Create DB user
  community.mysql.mysql_user:
    name: app
    password: "{{ db_password }}"
  no_log: true
```

## Gotchas

- Vault encrypts **at rest**. Values are plaintext in memory and in `-vvv` output unless you use `no_log`.
- Add `*.vault_pass*` and decrypted copies to `.gitignore`.
- A pre-commit hook that rejects unencrypted `vault.yml` files catches accidents:
  `head -1 vault.yml | grep -q '^\$ANSIBLE_VAULT'`.
- For larger teams, consider an external secrets store (HashiCorp Vault, AWS Secrets Manager) via
  lookup plugins (`community.hashi_vault.vault_kv2_get`, `amazon.aws.secretsmanager_secret`).
