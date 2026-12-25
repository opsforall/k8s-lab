#!/usr/bin/env bash
# Exécuté à chaque démarrage du codespace : crée ou relance le cluster "lab"
set -uo pipefail

CLUSTER=lab
CP=lab-control-plane
W1=lab-worker
CONFIG="$(cd "$(dirname "$0")" && pwd)/kind-config.yaml"

echo "Attente de Docker..."
until docker info >/dev/null 2>&1; do sleep 2; done

# Limites trop basses pour Argo CD et Prometheus (« too many open files ») : on les relève, jamais l'inverse
relever() {
  local actuel; actuel=$(sysctl -n "$1" 2>/dev/null || echo 0)
  [ "$actuel" -ge "$2" ] || sudo sysctl -qw "$1=$2" || echo "Limite $1 non modifiée"
}
relever fs.inotify.max_user_instances 512
relever fs.inotify.max_user_watches 524288

cluster_exists() { kind get clusters 2>/dev/null | grep -qx "$CLUSTER"; }
cluster_ok()     { kubectl get nodes >/dev/null 2>&1; }

# Relance après un arrêt du codespace (on garde le travail des stagiaires)
if cluster_exists; then
  echo "Cluster existant, redémarrage des nœuds..."
  docker start "$CP" "$W1" >/dev/null || { echo "Échec du redémarrage des nœuds"; exit 1; }
  for i in $(seq 1 60); do cluster_ok && break; sleep 5; done
  # On ne supprime jamais le cluster ici : il contient le travail du stagiaire
  if ! cluster_ok; then
    echo "Le cluster ne répond pas encore. Relancez : bash .devcontainer/start-cluster.sh"
    echo "Pour repartir de zéro (travail perdu) : kind delete cluster --name $CLUSTER, puis la même commande"
    exit 1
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

# kindnet a démarré avec l'ancien nom des nœuds : sans ce redémarrage, les NetworkPolicy ne sont pas appliquées
kubectl rollout restart daemonset/kindnet -n kube-system >/dev/null
kubectl rollout status daemonset/kindnet -n kube-system --timeout=120s >/dev/null

echo
if ! kubectl wait --for=condition=Ready node --all --timeout=300s; then
  kubectl get nodes -o wide
  echo "Un nœud n'est pas prêt. Relancez : bash .devcontainer/start-cluster.sh"
  exit 1
fi
kubectl get nodes -o wide
echo
echo "Prêt. Accès aux nœuds : ssh controlplane | ssh node01"
