#!/usr/bin/env bash
# bootstrap_docker_ansible_hosts.sh: local Ansible practice lab using containers as "hosts".
#
# Builds a small Alpine+Python image, starts N containers, and writes an inventory
# that reaches them with the community.docker.docker connection plugin (no SSH).
#
# Usage:
#   ./bootstrap_docker_ansible_hosts.sh [COUNT] [PREFIX]
#   ./bootstrap_docker_ansible_hosts.sh          # 5 containers: alpine1..alpine5
#   ./bootstrap_docker_ansible_hosts.sh 8 lab    # 8 containers: lab1..lab8
#
# Then:
#   cd ansible-lab-local
#   ansible all -m ping
#   ansible all -a "uname -a"
#   ansible-playbook 00_sanity.yml
#
# Notes:
#   - Requires Docker and the community.docker collection on the control node
#     (included in the full 'ansible' package; with ansible-core run:
#      ansible-galaxy collection install community.docker).
#   - The containers have no init system, so service/systemd tasks won't work here.
set -euo pipefail

# ── Tunables ────────────────────────────────────────────────────────────────
LAB_DIR="${PWD}/ansible-lab-local"
IMAGE_NAME="ansible-alpine-python"
COUNT="${1:-5}"
PREFIX="${2:-alpine}"

[[ "$COUNT" =~ ^[0-9]+$ ]] || { echo "COUNT must be a number (got: $COUNT)" >&2; exit 1; }

# ── Pre-reqs on the control node ────────────────────────────────────────────
command -v docker >/dev/null || { echo "Docker is required." >&2; exit 1; }
docker info >/dev/null 2>&1 || { echo "Docker daemon not reachable (is it running? are you in the docker group?)" >&2; exit 1; }
if command -v ansible-galaxy >/dev/null; then
  grep -q community.docker <<<"$(ansible-galaxy collection list community.docker 2>/dev/null)" \
    || echo "[note] community.docker collection not found: ansible-galaxy collection install community.docker"
else
  echo "[note] Ansible not found yet; install it before using the lab."
fi

mkdir -p "${LAB_DIR}"

# ── Dockerfile (Alpine + Python) ────────────────────────────────────────────
cat > "${LAB_DIR}/Dockerfile" <<'EOF'
FROM alpine:3.22
# Minimal but Ansible-friendly:
#  - python3: needed by most modules
#  - py3-pip: handy for extra deps in role tests
#  - bash, coreutils: ergonomics for debugging
RUN apk add --no-cache python3 py3-pip bash coreutils
CMD ["sleep", "infinity"]
EOF

echo "[+] Building image ${IMAGE_NAME}..."
docker build -q -t "${IMAGE_NAME}" "${LAB_DIR}" >/dev/null

# ── Create / recreate containers ────────────────────────────────────────────
echo "[+] Launching ${COUNT} containers..."
existing="$(docker ps -a --format '{{.Names}}')"
for i in $(seq 1 "${COUNT}"); do
  NAME="${PREFIX}${i}"
  if grep -qx "${NAME}" <<<"${existing}"; then
    docker rm -f "${NAME}" >/dev/null
  fi
  docker run -d --name "${NAME}" --hostname "${NAME}" \
    --label "ansible_lab=1" \
    "${IMAGE_NAME}" >/dev/null
done

# ── Inventory (docker connection, no SSH) ───────────────────────────────────
INV_DIR="${LAB_DIR}/inventory"
mkdir -p "${INV_DIR}"
INV_FILE="${INV_DIR}/local-docker.ini"
{
  echo "[${PREFIX}]"
  for i in $(seq 1 "${COUNT}"); do
    echo "${PREFIX}${i}"
  done
  echo
  echo "[all:vars]"
  echo "ansible_connection=community.docker.docker"
  echo "ansible_python_interpreter=/usr/bin/python3"
} > "${INV_FILE}"

# ── ansible.cfg ─────────────────────────────────────────────────────────────
CFG_FILE="${LAB_DIR}/ansible.cfg"
cat > "${CFG_FILE}" <<EOF
[defaults]
inventory = ${INV_FILE}
callback_result_format = yaml
# speed up repeated runs in the lab:
gathering = smart
fact_caching = jsonfile
fact_caching_connection = ${LAB_DIR}/.facts
fact_caching_timeout = 7200
interpreter_python = auto_silent
EOF

# ── Sanity playbook ─────────────────────────────────────────────────────────
PLAYBOOK="${LAB_DIR}/00_sanity.yml"
cat > "${PLAYBOOK}" <<'EOF'
---
- name: Sanity check against local docker "hosts"
  hosts: all
  gather_facts: true
  tasks:
    - name: Show container basics
      ansible.builtin.debug:
        msg:
          - "whoami: {{ ansible_facts['user_id'] }}"
          - "python: {{ ansible_facts['python']['executable'] }}"
          - "distro: {{ ansible_facts['distribution'] }} {{ ansible_facts['distribution_version'] }}"

    - name: Ensure a package exists (uses apk under the hood)
      ansible.builtin.package:
        name: curl
        state: present
EOF

echo
echo "[✓] Inventory: ${INV_FILE}"
echo "[✓] Config   : ${CFG_FILE}"
echo "[✓] Playbook : ${PLAYBOOK}"
echo
echo "Try:"
echo "  cd ${LAB_DIR}"
echo "  ansible all -m ping"
echo "  ansible all -a 'cat /etc/os-release'"
echo "  ansible-playbook 00_sanity.yml"
echo
echo "Tear down:"
echo "  docker rm -f \$(docker ps -aq --filter label=ansible_lab=1)"
echo
echo "Scale up later:"
echo "  ./$(basename "$0") 10    # launches ${PREFIX}1..${PREFIX}10"
