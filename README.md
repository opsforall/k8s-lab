# K8s Lab

Cluster Kubernetes prêt à l'emploi dans GitHub Codespaces :
un nœud `controlplane` et un worker `node01`, montés avec kubeadm (via kind).

## Démarrer

1. Cliquer sur **Use this template** puis **Open in a codespace** (machine 2 cœurs).
2. Patienter pendant le démarrage du cluster. Le premier démarrage prend généralement 2 à 4 minutes. Vérifier que le message `Prêt.` apparaît dans le terminal avant de continuer.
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



## Ouvrir une application dans le navigateur

Un Service de type NodePort sur le port 30080, 30081 ou 30082 apparaît dans l'onglet **Ports** de VS Code.
Pour un autre port, utiliser `kubectl port-forward`.

## Quota

Votre compte GitHub gratuit donne 120 heures-cœur par mois, soit 60 h sur une machine 2 cœurs.
Arrêtez le codespace à la fin de chaque séance et supprimez ceux que vous n'utilisez plus.
