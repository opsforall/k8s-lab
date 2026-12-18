# K8s Lab

Cluster Kubernetes prêt à l'emploi dans GitHub Codespaces, sur le modèle de Killercoda :
un nœud `controlplane` et un worker `node01`, montés avec kubeadm (via kind).

## Démarrer

1. Cliquer sur **Use this template** puis **Open in a codespace** (machine 2 cœurs).
2. Attendre le message `Prêt.` dans le terminal (2 à 4 minutes la première fois).
3. Vérifier :

```bash
k get nodes
```

## Accès aux nœuds

```bash
ssh controlplane   # shell root sur le control plane
ssh node01         # shell root sur le worker
exit               # retour au terminal du codespace
```

Fichiers utiles sur `controlplane` : `/etc/kubernetes/manifests/`, `/etc/kubernetes/pki/`, `/var/lib/kubelet/config.yaml`.

## Raccourcis

* `k` = `kubectl`, avec autocomplétion
* `$do` = `--dry-run=client -o yaml` (ex. `k run nginx --image=nginx $do > pod.yaml`)
* `$now` = `--force --grace-period 0`

## Quota

Votre compte GitHub gratuit donne 120 heures-cœur par mois, soit 60 h sur une machine 2 cœurs.
Arrêtez le codespace à la fin de chaque séance et supprimez ceux que vous n'utilisez plus.
