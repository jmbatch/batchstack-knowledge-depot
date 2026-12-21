# Real-World: Install Docker Engine on Debian/Ubuntu

Install Docker Engine + Compose plugin from Docker's official apt repo, the Ansible equivalent of
[../../docker/00_basics/basic_setup_deb_container.md](../../docker/00_basics/basic_setup_deb_container.md).

## Playbook: `playbooks/docker.yml`

```yaml
---
- name: Install Docker Engine
  hosts: docker_hosts
  become: true
  vars:
    docker_users: ["{{ ansible_user | default('admin') }}"]
    docker_distro: "{{ ansible_facts['distribution'] | lower }}"   # debian | ubuntu
    docker_arch_map: { x86_64: amd64, aarch64: arm64 }

  tasks:
    - name: Remove conflicting distro packages
      ansible.builtin.apt:
        name: [docker.io, docker-doc, docker-compose, podman-docker, containerd, runc]
        state: absent

    - name: Install prerequisites
      ansible.builtin.apt:
        name: [ca-certificates, curl]
        state: present
        update_cache: true

    - name: Add Docker apt repository (deb822 format, key fetched from URL)
      ansible.builtin.deb822_repository:
        name: docker
        types: [deb]
        uris: "https://download.docker.com/linux/{{ docker_distro }}"
        suites: ["{{ ansible_facts['distribution_release'] }}"]
        components: [stable]
        architectures: ["{{ docker_arch_map[ansible_facts['architecture']] }}"]
        signed_by: "https://download.docker.com/linux/{{ docker_distro }}/gpg"

    - name: Install Docker packages
      ansible.builtin.apt:
        name:
          - docker-ce
          - docker-ce-cli
          - containerd.io
          - docker-buildx-plugin
          - docker-compose-plugin
        state: present
        update_cache: true

    - name: Ensure Docker is running and enabled
      ansible.builtin.service:
        name: docker
        state: started
        enabled: true

    - name: Add users to the docker group (root-equivalent access!)
      ansible.builtin.user:
        name: "{{ item }}"
        groups: docker
        append: true
      loop: "{{ docker_users }}"

    - name: Reset the SSH connection so the new group applies to later tasks
      ansible.builtin.meta: reset_connection

    - name: Smoke test
      ansible.builtin.command: docker run --rm hello-world
      register: hello
      changed_when: false
      become: false

    - name: Show result
      ansible.builtin.debug:
        msg: "{{ hello.stdout_lines | select('search', 'Hello from Docker') | list }}"
```

## Run

```bash
ansible-galaxy collection install community.docker   # only needed for the optional tasks below
ansible-playbook -i inventories/lab/hosts.ini playbooks/docker.yml --check --diff
ansible-playbook -i inventories/lab/hosts.ini playbooks/docker.yml
```

## Optional: manage containers with `community.docker`

```yaml
- name: Run a container
  community.docker.docker_container:
    name: whoami
    image: traefik/whoami:latest
    ports: ["8080:80"]
    restart_policy: unless-stopped

- name: Deploy a compose project
  community.docker.docker_compose_v2:
    project_src: /opt/stack
    state: present
```

These modules need the Docker SDK for Python on the **managed** host (`python3-docker` via apt).

## Off-the-shelf alternative

The well-maintained `geerlingguy.docker` role does all of this with more options:

```bash
ansible-galaxy role install geerlingguy.docker
```
