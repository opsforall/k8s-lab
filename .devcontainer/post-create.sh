#!/usr/bin/env bash
# Exécuté une seule fois, à la création du codespace
set -euo pipefail

# 1. Wrapper ssh : "ssh controlplane" et "ssh node01" ouvrent un shell root dans le nœud
sudo tee /usr/local/bin/ssh >/dev/null <<'EOF'
#!/usr/bin/env bash
case "${1:-}" in
  controlplane) c=lab-control-plane ;;
  node01)       c=lab-worker ;;
  *)            exec /usr/bin/ssh "$@" ;;
esac
shift
tty=""; [ -t 0 ] && tty="-t"
if [ $# -eq 0 ]; then
  exec docker exec -i $tty "$c" bash
else
  exec docker exec -i $tty -e KUBECONFIG=/etc/kubernetes/admin.conf "$c" bash -c "$*"
fi
EOF
sudo chmod +x /usr/local/bin/ssh

# 2. Autocomplétion et raccourcis dans le terminal du codespace
if ! grep -q '# --- k8s-lab ---' ~/.bashrc; then
  cat >> ~/.bashrc <<'EOF'
# --- k8s-lab ---
alias k=kubectl
source <(kubectl completion bash)
complete -o default -F __start_kubectl k
source <(helm completion bash)
source <(kind completion bash)
export do="--dry-run=client -o yaml"
export now="--force --grace-period 0"
EOF
fi

# 3. Vim réglé pour le YAML, comme à l'examen
cat > ~/.vimrc <<'EOF'
set expandtab
set tabstop=2
set shiftwidth=2
set number
EOF
