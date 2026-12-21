# Testing Roles with Molecule

Molecule spins up throwaway instances (usually containers), applies your role, checks idempotency,
runs verification, and tears everything down. Docs: <https://ansible.readthedocs.io/projects/molecule/>

## Install

```bash
python3 -m venv .venv && source .venv/bin/activate
pip install ansible molecule "molecule-plugins[docker]" pytest-testinfra
# Docker (or Podman with molecule-plugins[podman]) must be running
```

## Add a scenario to an existing role

```bash
cd roles/webserver
molecule init scenario default --driver-name docker
```

```text
roles/webserver/molecule/default/
├── molecule.yml     # platforms (images), driver, provisioner, test sequence
├── converge.yml     # playbook that applies the role
└── verify.yml       # assertions after converge
```

## molecule.yml

Testing **services** needs systemd in the container. Use images built for it, e.g.
`geerlingguy/docker-debian12-ansible` or `geerlingguy/docker-ubuntu2404-ansible`.

```yaml
---
driver:
  name: docker
platforms:
  - name: debian12
    image: geerlingguy/docker-debian12-ansible:latest
    pre_build_image: true
    privileged: true
    cgroupns_mode: host
    volumes:
      - /sys/fs/cgroup:/sys/fs/cgroup:rw
    command: ""            # use the image's /lib/systemd/systemd entrypoint
  - name: ubuntu2404
    image: geerlingguy/docker-ubuntu2404-ansible:latest
    pre_build_image: true
    privileged: true
    cgroupns_mode: host
    volumes:
      - /sys/fs/cgroup:/sys/fs/cgroup:rw
    command: ""
provisioner:
  name: ansible
verifier:
  name: ansible
```

## converge.yml

```yaml
---
- name: Converge
  hosts: all
  become: true
  roles:
    - role: webserver
      vars:
        webserver_port: 8080
```

## verify.yml

```yaml
---
- name: Verify
  hosts: all
  gather_facts: false
  tasks:
    - name: nginx is running
      ansible.builtin.service_facts:

    - name: Assert service state
      ansible.builtin.assert:
        that:
          - ansible_facts.services['nginx.service'].state == 'running'

    - name: Port 8080 answers
      ansible.builtin.uri:
        url: http://localhost:8080/
        status_code: 200
```

## The workflow

```bash
molecule create        # start instances
molecule converge      # apply the role (re-run as you iterate)
molecule login -h debian12   # shell into an instance to poke around
molecule verify        # run verify.yml
molecule idempotence   # converge again; fails if anything reports "changed"
molecule destroy

molecule test          # full sequence: lint → destroy → create → converge → idempotence → verify → destroy
molecule test --destroy=never   # keep instances after a failure for debugging
```

## CI (GitHub Actions)

```yaml
jobs:
  molecule:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-python@v5
        with: { python-version: "3.12" }
      - run: pip install ansible molecule "molecule-plugins[docker]"
      - run: molecule test
        working-directory: roles/webserver
```
