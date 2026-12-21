# Ansible Notes

My growing collection of Ansible notes, organized as a learning path from basics to real-world playbooks.
Examples target Debian/Ubuntu managed nodes and use fully qualified module names (`ansible.builtin.*`).

## Learning path

| # | Section | Contents |
| --- | --- | --- |
| 0 | [Basics](00_basics/) | [Learning path](00_basics/00_ansible_learning_path.md) · [Install](00_basics/01_installing_ansible.md) · [Project setup](00_basics/02_setting_up_a_project.md) · [YAML](00_basics/03_yaml_basics.md) · [Inventory](00_basics/04_inventory_basics.md) · [Ad-hoc vs playbooks](00_basics/05_adhoc_vs_playbooks.md) · [Ad-hoc commands](00_basics/06_adhoc_commands.md) · [Playbook & inventory commands](00_basics/07_playbook_commands.md) |
| 1 | [Core concepts](01_core_concepts/) | [Playbook parameters](01_core_concepts/playbook_parameters.md) · [Variables & facts](01_core_concepts/variables_and_facts.md) · [Conditionals & loops](01_core_concepts/conditional_loops.md) · [Handlers](01_core_concepts/handlers.md) |
| 2 | [Modules](02_modules/) | [file/copy](02_modules/file_module.md) · [template](02_modules/template_module.md) · [package/apt](02_modules/package_module.md) · [service/systemd](02_modules/service_module.md) |
| 3 | [Roles & structure](03_roles_structure/) | [Role basics](03_roles_structure/role_basics.md) · [Galaxy & collections](03_roles_structure/galaxy_usage.md) · [Best practices](03_roles_structure/role_best_practices.md) |
| 4 | [Advanced](04_advanced/) | [Vault](04_advanced/vault.md) · [Dynamic inventory](04_advanced/dynamic_inventory.md) · [Linting](04_advanced/linting.md) · [Testing with Molecule](04_advanced/testing_molecule.md) |
| 5 | [Real-world examples](05_real_world_examples/) | [Install Docker](05_real_world_examples/docker_install.md) · [Patching](05_real_world_examples/patching_playbook.md) · [Web server](05_real_world_examples/webserver_setup.md) |
| 99 | [References](99_references/) | [ansible.cfg](99_references/ansible_cfg_cheatsheets.md) · [Inventory parameters](99_references/inventory_parameters.md) · [Jinja2](99_references/jinja2_cheats.md) · [Upgrade via backports](99_references/upgrade_to_backport.md) |

## Helper scripts

| Script | What it does |
| --- | --- |
| [ansible_project_init.sh](ansible_project_init.sh) | Scaffolds a starter project: `ansible.cfg`, lab inventory, `common` / `ssh_hardening` / `apt_patching` roles, playbooks, Makefile. Run `./ansible_project_init.sh --help`. |
| [bootstrap_docker_ansible_hosts.sh](bootstrap_docker_ansible_hosts.sh) | Spins up N Alpine containers and an inventory that reaches them with the `docker` connection plugin (no SSH). Instant practice targets. |

## Quick start

```bash
# 1) Practice targets (containers) and an inventory
./bootstrap_docker_ansible_hosts.sh 3
cd ansible-lab-local
ansible all -m ping

# 2) Or scaffold a real project for SSH-reachable VMs
./ansible_project_init.sh my-ansible
cd my-ansible && make graph
```

## Quick links

- [Playbook parameters](01_core_concepts/playbook_parameters.md)
- [Common modules](02_modules/)
- [Vault](04_advanced/vault.md)
- [ansible.cfg reference](99_references/ansible_cfg_cheatsheets.md)
- Official docs: <https://docs.ansible.com/ansible/latest/>
