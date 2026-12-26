# 10 — Platform

Creates the cluster and the platform with Terraform, runs the voting app in the namespace the platform creates, and removes everything cleanly.

The cluster is created by `infra/cluster` in the workspace `dev`. The platform is created by `infra/platform`, which reads the cluster through `terraform_remote_state`. The `kubectl` and `terraform` commands run in PowerShell on Windows. The image load runs in the Dev Container.

## Layout

```
exercises/10-platform/exercise/
  infra/cluster/      cluster (session 09 code), workspace dev
  infra/platform/     namespace, RBAC, Envoy Gateway (Helm)
  k8s/                application manifests, GatewayClass, NetworkPolicies
```

## Task 1: the platform reads the cluster

`infra/platform/main.tf` reads the outputs of the cluster with `terraform_remote_state`, with `workspace = terraform.workspace`. The `kubernetes` and `helm` providers take their host and certificates from those outputs, so none of them is copied by hand.

```powershell
cd infra\cluster
terraform workspace show
```

Output:

```
dev
```

```powershell
kubectl get nodes
```

Output:

```
NAME      STATUS   ROLES           AGE   VERSION
app-dev   Ready    control-plane   10m   v1.34.0
```

```powershell
cd ..\platform
terraform init
terraform console
```

Output of `terraform init`:

```
Terraform has been successfully initialized!
```

Output of `terraform console` for the remote state:

```
(known after apply)
```

Output of `terraform plan` (the remote state is read):

```
data.terraform_remote_state.cluster: Read complete after 0s
Plan: 5 to add, 0 to change, 0 to destroy.
```

## Task 2: namespace, RBAC and Envoy Gateway

The `platform` creates the namespace `voting` (the name is in the variable `namespace`), the ServiceAccount `voting-reader`, a Role `pod-reader` that only allows reading Pods, the RoleBinding `pod-reader-binding`, and the Helm release `envoy-gateway` with chart version `v1.9.3` in `envoy-gateway-system`.

```powershell
terraform apply
```

Output:

```
kubernetes_namespace_v1.app: Creation complete after 0s [id=voting]
kubernetes_service_account_v1.app: Creation complete after 0s [id=voting/voting-reader]
kubernetes_role_v1.pod_reader: Creation complete after 0s [id=voting/pod-reader]
kubernetes_role_binding_v1.pod_reader: Creation complete after 0s [id=voting/pod-reader-binding]
helm_release.envoy_gateway: Creation complete after 43s [id=envoy-gateway]

Apply complete! Resources: 5 added, 0 changed, 0 destroyed.

Outputs:

namespace = "voting"
```

Proof of the RBAC, for the ServiceAccount, with an allowed action and a denied one:

```powershell
kubectl auth can-i get pods -n voting --as=system:serviceaccount:voting:voting-reader
```

Output:

```
yes
```

```powershell
kubectl auth can-i delete pods -n voting --as=system:serviceaccount:voting:voting-reader
```

Output:

```
no
```

## Task 3: running the application

The images are loaded into the cluster node, because the node has its own container runtime. The `vote:1.0`, `result:1.0` and `worker:1.0` images are imported with `ctr` in the `k8s.io` namespace.

```bash
docker save vote:1.0 | docker exec -i app-dev ctr -n k8s.io images import --all-platforms -
```

Output:

```
docker.io/library/vote:1.0                      saved
application/vnd.oci.image.index.v1+json sha256:e84d08974961649cd1cd0d492354ff7d95a1e7eb00acf69acff5f95102db28a8
```

```bash
docker save result:1.0 | docker exec -i app-dev ctr -n k8s.io images import --all-platforms -
```

Output:

```
docker.io/library/result:1.0                    saved
application/vnd.oci.image.index.v1+json sha256:a6c99060dadf7cd31b2522ea61b825e564c8870c802e903ce8249bab9b85ab43
```

```bash
docker save worker:1.0 | docker exec -i app-dev ctr -n k8s.io images import --all-platforms -
```

Output:

```
docker.io/library/worker:1.0                    saved
application/vnd.oci.image.index.v1+json sha256:31d17817aef5ffec0190b2b8d6b92f21e5847b847f2659edc6d97be8ab96009f
```

```bash
docker exec app-dev crictl images | grep vote
```

Output:

```
vote                                      1.0                 0f8d7f5d39c50       146MB
```

The manifests reference the images by their full name, `docker.io/library/<image>:1.0`, which is the name the node stores them under. The `securityContext` (`runAsNonRoot: true`, `allowPrivilegeEscalation: false`) is set on `vote`, `result` and `worker`.

```powershell
kubectl config current-context
kubectl apply -n voting -f "C:\Users\tiago\Documents\programacao\cloud-computing-syllabus\exercises\10-platform\exercise\k8s"
```

Output:

```
configmap/voting-config unchanged
persistentvolumeclaim/db-data unchanged
deployment.apps/db unchanged
service/db unchanged
gateway.gateway.networking.k8s.io/lab configured
httproute.gateway.networking.k8s.io/vote configured
httproute.gateway.networking.k8s.io/result configured
gatewayclass.gateway.networking.k8s.io/eg unchanged
networkpolicy.networking.k8s.io/allow-db unchanged
networkpolicy.networking.k8s.io/allow-redis unchanged
networkpolicy.networking.k8s.io/allow-gateway unchanged
networkpolicy.networking.k8s.io/deny-all-ingress unchanged
deployment.apps/redis unchanged
service/redis unchanged
deployment.apps/result configured
service/result unchanged
secret/voting-secret configured
deployment.apps/vote configured
service/vote unchanged
deployment.apps/worker created
```

The Pods are running:

```powershell
kubectl get pods -n voting
```

Output:

```
NAME                      READY   STATUS    RESTARTS   AGE
db-5c4b49bcf-mpvm8        1/1     Running   0          23h
redis-867dd9959d-z8cmc    1/1     Running   0          23h
result-67cbc7df55-7mfdw   1/1     Running   0          65s
vote-7dcbbb4789-2vl4c     1/1     Running   0          49s
vote-7dcbbb4789-g8tgr     1/1     Running   0          65s
vote-7dcbbb4789-kxjsr     1/1     Running   0          35s
worker-8f5cddc47-525gr    1/1     Running   0          65s
```

The process of the `vote` Pod does not run as root:

```powershell
kubectl exec -n voting deploy/vote -- id
```

Output:

```
uid=10001(app) gid=10001(app) groups=10001(app)
```

### Requests through the Gateway: not completed

The Gateway `lab` stays `PROGRAMMED: False`, and the Envoy proxy does not open its listener: its startup probe fails with `connection refused` on port 19003. The proxy reaches the control plane by the DNS name `envoy-gateway.envoy-gateway-system.svc.cluster.local`, and that name does not resolve from inside the cluster (`getent` returns exit 2). The Service answers on its ClusterIP (`10.108.29.10:18000`, tested with `nc` from the `db` Pod).

```powershell
kubectl get gateway -n voting
```

Output:

```
NAME   CLASS   ADDRESS   PROGRAMMED   AGE
lab    eg                False        22h
```

```powershell
kubectl get service -n envoy-gateway-system -l gateway.envoyproxy.io/owning-gateway-name=lab
```

Output:

```
NAME                        TYPE           CLUSTER-IP      EXTERNAL-IP   PORT(S)        AGE
envoy-voting-lab-9681b61c   LoadBalancer   10.101.157.47   <pending>     80:31707/TCP   22h
```

```powershell
kubectl -n envoy-gateway-system port-forward service/envoy-voting-lab-9681b61c 8080:80
```

Output:

```
Forwarding from [::1]:8080 -> 10080
error forwarding port 10080 to pod ... socat ... Connection refused
```

```powershell
kubectl exec -n voting deploy/db -- sh -c 'getent hosts envoy-gateway.envoy-gateway-system.svc.cluster.local; echo exit=$?'
```

Output:

```
exit=2
```

This is not resolved in this environment. The live check of task 3 (the requests through the Gateway) is not met.

## Task 4: clean up

The order matters: the application manifests first, then the platform, then the cluster.

```powershell
kubectl delete -n voting -f "C:\Users\tiago\Documents\programacao\cloud-computing-syllabus\exercises\10-platform\exercise\k8s"
```

Output:

```
<paste the output of the delete>
```

```powershell
cd infra\platform
terraform destroy
```

Output:

```
kubernetes_role_binding_v1.pod_reader: Destruction complete after 0s
kubernetes_service_account_v1.app: Destruction complete after 0s
kubernetes_role_v1.pod_reader: Destruction complete after 0s
kubernetes_namespace_v1.app: Destruction complete after 6s
helm_release.envoy_gateway: Destruction complete after 1s

Destroy complete! Resources: 5 destroyed.
```

```powershell
cd ..\cluster
terraform workspace show
terraform destroy
```

Output:

```
dev
minikube_cluster.app: Destruction complete after 22s

Destroy complete! Resources: 1 destroyed.
```

After the clean up, the `dev` cluster is no longer in `minikube profile list`, and its context is no longer in `kubectl config get-contexts`.

## What remains open

- The requests through the Gateway, as explained above.
- The `staging` cluster from session 09 still runs (`app-staging`, 2 nodes). It is not part of this session.