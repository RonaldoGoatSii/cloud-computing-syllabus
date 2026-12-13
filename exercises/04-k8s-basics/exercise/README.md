# 04 — Kubernetes basics

Runs the vote and result front ends in a Kubernetes cluster, updates vote without stopping it, and rolls it back.

The cluster is the one from Docker Desktop (`docker-desktop`, kind, Kubernetes v1.37.0). The minikube profile `lab` could not start from the Dev Container: the node's SSH port on `127.0.0.1` was not reachable. The images are shared with the cluster through the Docker daemon of the host, so `scripts/load-images.sh` is not needed in this session.

The `docker` commands run in the Dev Container. The `kubectl` commands run in PowerShell on Windows, where the `docker-desktop` context exists.

## Task 1: build the images

From `exercises/04-k8s-basics/exercise/`:

```bash
docker build --build-arg APP_VERSION=1.0 -t vote:1.0 -f vote/Dockerfile vote
```

```bash
docker build --build-arg APP_VERSION=2.0 -t vote:2.0 -f vote/Dockerfile vote
```

```bash
docker build -t result:1.0 -f result/Dockerfile result
```

The `1.0` tags for `vote` and `result` point to the images built in session 02, which have the same content:

```bash
docker tag vote:secure vote:1.0
```

```bash
docker tag result:secure result:1.0
```

Check the tags:

```bash
docker images vote
```

Output:

```
IMAGE       ID             DISK USAGE   CONTENT SIZE
vote:1.0    e84d08974961   216MB        51.9MB
vote:2.0    00cce6ec1cad   252MB        61.3MB
```

```bash
docker images result
```

Output:

```
IMAGE         ID             DISK USAGE   CONTENT SIZE
result:1.0    a6c99060dadf   334MB        85.7MB
```

## Task 2: manifests and deployment

`k8s/vote.yaml` has a Deployment of 3 replicas of `vote:1.0` and a ClusterIP Service on port 80. `k8s/result.yaml` has a Deployment of 1 replica of `result:1.0` and a ClusterIP Service on port 80. Both use `imagePullPolicy: IfNotPresent`, so the cluster uses the images already on the host.

Create everything from the YAML files:

```powershell
kubectl apply -f "C:\Users\tiago\Documents\programacao\cloud-computing-syllabus\exercises\04-k8s-basics\exercise\k8s"
```

Output:

```
deployment.apps/result created
service/result created
deployment.apps/vote created
service/vote created
```

```powershell
kubectl get pods
```

Output:

```
NAME                      READY   STATUS    RESTARTS   AGE
result-7b786f88b9-v2xxq   1/1     Running   0          100s
vote-6c8d466ff4-2666k     1/1     Running   0          99s
vote-6c8d466ff4-k97d5     1/1     Running   0          99s
vote-6c8d466ff4-lbfxn     1/1     Running   0          99s
```

The `result` Pod is `1/1`, but its logs show `Waiting for db`, which is expected until session 05.

## Task 3: the vote Service answers by its DNS name

A temporary Pod requests `http://vote`. The name resolves inside the cluster to the Service, which sends the request to one of the three `vote` Pods.

```powershell
kubectl run curl-test --rm -i --image=curlimages/curl:8.23.0 --restart=Never -- sh -c "curl -s -m 5 http://vote | grep -o 'Version [0-9.]*'; echo exit=$?"
```

Output:

```
Version 1.0
```

The `--rm` flag deletes the Pod when the command ends.

## Task 4: update and roll back

Update `vote` to `2.0`:

```powershell
kubectl set image deployment/vote vote=vote:2.0
```

Output:

```
deployment.apps/vote image updated
```

```powershell
kubectl rollout status deployment/vote
```

Output:

```
deployment "vote" successfully rolled out
```

Roll back to revision 1:

```powershell
kubectl rollout undo deployment/vote --to-revision=1
```

Output:

```
Warning: resource deployments/vote was previously managed with 'kubectl apply'. Rolling back will not update the kubectl.kubernetes.io/last-applied-configuration annotation, which may cause unexpected behavior on future 'kubectl apply' operations. Consider using 'kubectl apply' with your previous configuration file instead.
deployment.apps/vote rolled back
```

The warning is expected: the image was changed on the cluster without changing the annotation saved by `kubectl apply`. The file `k8s/vote.yaml` says `vote:1.0`, which matches the cluster after the rollback.

Check the history:

```powershell
kubectl rollout history deployment/vote
```

Output:

```
deployment.apps/vote
REVISION  CHANGE-CAUSE
2         <none>
3         <none>
```

The rollback creates a new revision (3) with the configuration of revision 1. The history shows the update (2) and the rollback (3).

## Task 5: deleting a vote Pod

Before the deletion:

```powershell
kubectl get pods -l app=vote
```

Output:

```
NAME                    READY   STATUS    RESTARTS   AGE
vote-6c8d466ff4-c5vnh   1/1     Running   0          28m
vote-6c8d466ff4-dlhgt   1/1     Running   0          28m
vote-6c8d466ff4-kcrvf   1/1     Running   0          28m
```

Delete one of them:

```powershell
kubectl delete pod vote-6c8d466ff4-kcrvf
```

Output:

```
pod "vote-6c8d466ff4-kcrvf" deleted from default namespace
```

After the deletion:

```powershell
kubectl get pods -l app=vote
```

Output:

```
NAME                    READY   STATUS    RESTARTS   AGE
vote-6c8d466ff4-4kprh   1/1     Running   0          9s
vote-6c8d466ff4-c5vnh   1/1     Running   0          29m
vote-6c8d466ff4-dlhgt   1/1     Running   0          29m
```

The Pod `vote-6c8d466ff4-4kprh` is new. The other two were not recreated, so they keep their age. The Deployment does not create Pods itself: it manages a ReplicaSet, and the ReplicaSet keeps the number of Pods at `replicas: 3`. When one Pod is deleted, the ReplicaSet sees two Pods instead of three, and creates a new one.

The event that shows the creation:

```powershell
kubectl get events --field-selector involvedObject.kind=ReplicaSet --sort-by=.metadata.creationTimestamp | Select-Object -Last 5
```

Output:

```
PS C:\Users\tiago> kubectl get events --field-selector involvedObject.kind=ReplicaSet --sort-by=.metadata.creationTimestamp | Select-Object -Last 5
30m         Normal   SuccessfulCreate   replicaset/vote-6c8d466ff4   Created pod: vote-6c8d466ff4-kcrvf
30m         Normal   SuccessfulDelete   replicaset/vote-6c6c957d79   Deleted pod: vote-6c6c957d79-8xxwz
30m         Normal   SuccessfulCreate   replicaset/vote-6c8d466ff4   Created pod: vote-6c8d466ff4-c5vnh
30m         Normal   SuccessfulDelete   replicaset/vote-6c6c957d79   Deleted pod: vote-6c6c957d79-hmhj5
76s         Normal   SuccessfulCreate   replicaset/vote-6c8d466ff4   Created pod: vote-6c8d466ff4-4kprh

```