#!/usr/bin/env bash
# Exécuté à chaque démarrage du codespace : crée ou relance le cluster "lab"
set -uo pipefail

CLUSTER=lab
CP=lab-control-plane
W1=lab-worker
CONFIG="$(cd "$(dirname "$0")" && pwd)/kind-config.yaml"

echo "Attente de Docker..."
until docker info >/dev/null 2>&1; do sleep 2; done

# Limites trop basses pour Argo CD et Prometheus (« too many open files »)
sudo sysctl -qw fs.inotify.max_user_instances=512 fs.inotify.max_user_watches=524288 2>/dev/null \
  || echo "Limites inotify non modifiées"

# Accès à Internet depuis les nœuds, comme dans docker-lab
sudo iptables-legacy -P FORWARD ACCEPT 2>/dev/null || true

cluster_exists() { kind get clusters 2>/dev/null | grep -qx "$CLUSTER"; }
cluster_ok()     { kubectl get nodes >/dev/null 2>&1; }

# Relance après un arrêt du codespace (on garde le travail des stagiaires)
if cluster_exists; then
  echo "Cluster existant, redémarrage des nœuds..."
  docker start "$CP" "$W1" >/dev/null 2>&1
  for i in $(seq 1 36); do cluster_ok && break; sleep 5; done
  if ! cluster_ok; then
    echo "Cluster injoignable, recréation..."
    kind delete cluster --name "$CLUSTER"
  fi
fi

# Création
if ! cluster_exists; then
  kind create cluster --config "$CONFIG" --wait 300s || { echo "Échec de création du cluster"; exit 1; }
fi

# Préparation des nœuds façon Killercoda : hostname, /etc/hosts, prompt, vim, autocomplétion
CP_IP=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "$CP")
W1_IP=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "$W1")

setup_node() {
  local container=$1 name=$2
  docker exec -i "$container" bash -s "$name" "$CP_IP" "$W1_IP" <<'EOF'
NAME=$1; CP_IP=$2; W1_IP=$3

hostname "$NAME" 2>/dev/null

# /etc/hosts (fichier monté par Docker : on réécrit le contenu sans le remplacer)
grep -vE ' (controlplane|node01)$' /etc/hosts > /tmp/hosts
echo "$CP_IP controlplane" >> /tmp/hosts
echo "$W1_IP node01" >> /tmp/hosts
cat /tmp/hosts > /etc/hosts

# Le reste une seule fois par nœud
grep -q '# --- k8s-lab ---' /root/.bashrc 2>/dev/null && exit 0

if ! command -v vim >/dev/null; then
  apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq vim bash-completion >/dev/null
fi

printf 'set expandtab\nset tabstop=2\nset shiftwidth=2\nset number\n' > /root/.vimrc

cat >> /root/.bashrc <<RC
# --- k8s-lab ---
[ -f /etc/kubernetes/admin.conf ] && export KUBECONFIG=/etc/kubernetes/admin.conf
export PS1='${NAME}:\w$ '
[ -f /usr/share/bash-completion/bash_completion ] && . /usr/share/bash-completion/bash_completion
alias k=kubectl
source <(kubectl completion bash) 2>/dev/null
complete -o default -F __start_kubectl k 2>/dev/null
cd /root
RC
EOF
}

echo "Préparation des nœuds..."
setup_node "$CP" controlplane
setup_node "$W1" node01

echo
kubectl get nodes -o wide
echo
echo "Prêt. Accès aux nœuds : ssh controlplane | ssh node01"
