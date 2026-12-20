# 06 — Gateway API and NetworkPolicies

Exposes the vote and result front ends through a Gateway, and allows only the connections the voting app needs. From this session on, the app runs in its own namespace, `voting`.

The cluster is the Docker Desktop cluster (`docker-desktop`, kind, Kubernetes v1.37.0). The `docker` commands run in the Dev Container. The `kubectl` and `helm` commands run in PowerShell on Windows, where the `docker-desktop` context exists.

## Install Envoy Gateway

The version is pinned to match `sessions/06-gateway-netpol/install-envoy-gateway.sh`:

```powershell
helm install eg oci://docker.io/envoyproxy/gateway-helm --version v1.9.3 --namespace envoy-gateway-system --create-namespace --wait --timeout 5m
```

Output:

```
NAME    NAMESPACE               REVISION        UPDATED                                 STATUS          CHART                   APP VERSION
eg      envoy-gateway-system    1               2026-12-20 11:21:59.7560452 +0000 UTC   deployed        gateway-helm-v1.9.3     v1.9.3
```

```powershell
kubectl get pods -n envoy-gateway-system
```

Output:

```
NAME                             READY   STATUS    RESTARTS   AGE
envoy-gateway-6776489b4b-h29zr   1/1     Running   0          66s
```

The GatewayClass `eg` comes from `sessions/06-gateway-netpol/gateway.yaml`. Only that part was applied, because the tutorial's Gateway and HTTPRoute point to the nginx of session 04:

```powershell
kubectl apply -f "C:\Users\tiago\Documents\programacao\cloud-computing-syllabus\exercises\06-gateway-netpol\exercise\k8s\gatewayclass.yaml"
```

```powershell
kubectl get gatewayclass
```

Output:

```
NAME   CONTROLLER                                      ACCEPTED   AGE
eg     gateway.envoyproxy.io/gatewayclass-controller   True       11s
```

## Namespace and application

```powershell
kubectl create namespace voting
```

The manifests from session 05 were copied to `exercises/06-gateway-netpol/exercise/k8s/` and applied in `voting`, without the GatewayClass, which is cluster-wide:

```powershell
kubectl apply -n voting -f configmap.yaml -f secret.yaml -f db.yaml -f redis.yaml -f vote.yaml -f result.yaml -f worker.yaml
```

Output:

```
configmap/voting-config created
secret/voting-secret created
persistentvolumeclaim/db-data created
deployment.apps/db created
service/db created
deployment.apps/redis created
service/redis created
deployment.apps/vote created
service/vote created
deployment.apps/result created
service/result created
deployment.apps/worker created
```

The `vote` and `result` Pods were `0/1` at first. The readiness probe used a one-second timeout, and the first `/readyz` request took longer than that. Raising the timeout to three seconds fixed it:

```yaml
readinessProbe:
  httpGet:
    path: /readyz
    port: 8080
  initialDelaySeconds: 5
  periodSeconds: 5
  timeoutSeconds: 3
  failureThreshold: 3
```

The `votes` table did not exist in the new database, so the `init.sql` script was run inside the `db` Pod:

```powershell
Get-Content "C:\Users\tiago\Documents\programacao\cloud-computing-syllabus\exercises\06-gateway-netpol\exercise\result\db\init.sql" | kubectl exec -i -n voting db-86d479886d-qvw87 -- sh -c 'cat > /tmp/init.sql && psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -f /tmp/init.sql'
```

Output:

```
CREATE TABLE
INSERT 0 5
```

## Task 1: Gateway and HTTPRoutes

`k8s/gateway.yaml` has a Gateway `lab` in `voting`, class `eg`, listening on port 80, and two HTTPRoutes: `vote.localhost` to the `vote` Service, and `result.localhost` to the `result` Service.

```powershell
kubectl apply -n voting -f "C:\Users\tiago\Documents\programacao\cloud-computing-syllabus\exercises\06-gateway-netpol\exercise\k8s\gateway.yaml"
```

```powershell
kubectl get gateway,httproute -n voting
```

Output:

```
NAME                                    CLASS   ADDRESS      PROGRAMMED   AGE
gateway.gateway.networking.k8s.io/lab   eg      172.18.0.5   False        5s

NAME                                         HOSTNAMES              AGE
httproute.gateway.networking.k8s.io/result   ["result.localhost"]   5s
httproute.gateway.networking.k8s.io/vote     ["vote.localhost"]     5s
```

The Gateway had `ADDRESS` set, and became ready shortly after. The Service that Envoy creates for it:

```powershell
kubectl get service -n envoy-gateway-system -l gateway.envoyproxy.io/owning-gateway-name=lab
```

Output:

```
NAME                        TYPE           CLUSTER-IP     EXTERNAL-IP   PORT(S)        AGE
envoy-voting-lab-9681b61c   LoadBalancer   10.96.106.35   172.18.0.5    80:32250/TCP   2m8s
```

Forward that Service to the machine, in its own terminal:

```powershell
kubectl -n envoy-gateway-system port-forward service/envoy-voting-lab-9681b61c 8080:80
```

Output:

```
Forwarding from [::1]:8080 -> 80
```

## Task 4: the app answers through the Gateway

Both pages answer through the Gateway, with the `Host` header selecting the route:

```powershell
curl.exe -s -H "Host: vote.localhost" http://localhost:8080 | Select-String "Version"
```

Output:

```
<div id="hostname">Version 1.0, processed by container ID vote-5976f7d47-b2dcx</div>
```

```powershell
curl.exe -s -H "Host: result.localhost" http://localhost:8080/api/results
```

Output:

```
{"a":4,"b":2,"total":6}
```

A vote cast through the Gateway reaches the result:

```powershell
curl.exe -s -H "Host: vote.localhost" -H "Content-Type: application/x-www-form-urlencoded" -d "vote=a" http://localhost:8080 | Select-String "Version"
```

Output:

```
<div id="hostname">Version 1.0, processed by container ID vote-5976f7d47-b2dcx</div>
```

The count in the database went from 5 to 6, and the result page in the browser at `http://result.localhost:8080` shows `Cats 67.0%`, `Dogs 33.0%` and `6 votes`.

The browser shows the page only with the right host name. Opening `http://localhost:8080` without the `Host` header returns `404`, because the Gateway does not know which route to use.

## Task 2 and 3: NetworkPolicies

Before the policies, the `result` Pod connects to `db:5432`:

```powershell
kubectl exec -n voting deploy/result -- node -e "const s=require('net').connect(5432,'db'); s.on('connect',()=>{console.log('CONNECTED'); s.end(); process.exit(0)}); s.on('error',e=>{console.log('ERR',e.code); process.exit(1)}); setTimeout(()=>{console.log('TIMEOUT'); process.exit(2)},3000)"
```

Output:

```
CONNECTED
```

`k8s/networkpolicy-deny.yaml` denies all incoming traffic in `voting`:

```powershell
kubectl apply -n voting -f "C:\Users\tiago\Documents\programacao\cloud-computing-syllabus\exercises\06-gateway-netpol\exercise\k8s\networkpolicy-deny.yaml"
```

```powershell
kubectl get networkpolicy -n voting
```

Output:

```
NAME               POD-SELECTOR   AGE
deny-all-ingress   <none>         7s
```

With the policy active, the same connection times out:

```powershell
kubectl exec -n voting deploy/result -- node -e "const s=require('net').connect(5432,'db'); s.on('connect',()=>{console.log('CONNECTED'); s.end(); process.exit(0)}); s.on('error',e=>{console.log('ERR',e.code); process.exit(1)}); setTimeout(()=>{console.log('TIMEOUT'); process.exit(2)},3000)"
```

Output:

```
TIMEOUT
command terminated with exit code 2
```

`k8s/networkpolicy-allow.yaml` opens only the paths the app needs: `db` from `worker` and `result` on 5432, `redis` from `vote` and `worker` on 6379, and `vote` and `result` from the `envoy-gateway-system` namespace on 8080.

```powershell
kubectl apply -n voting -f "C:\Users\tiago\Documents\programacao\cloud-computing-syllabus\exercises\06-gateway-netpol\exercise\k8s\networkpolicy-allow.yaml"
```

```powershell
kubectl get networkpolicy -n voting
```

Output:

```
NAME               POD-SELECTOR           AGE
allow-db           app=db                 4s
allow-gateway      app in (result,vote)   4s
allow-redis        app=redis              4s
deny-all-ingress   <none>                 3m11s
```

The `result` Pod is allowed again:

```powershell
kubectl exec -n voting deploy/result -- node -e "const s=require('net').connect(5432,'db'); s.on('connect',()=>{console.log('CONNECTED'); s.end(); process.exit(0)}); s.on('error',e=>{console.log('ERR',e.code); process.exit(1)}); setTimeout(()=>{console.log('TIMEOUT'); process.exit(2)},3000)"
```

Output:

```
CONNECTED
```

A temporary Pod in `voting` is blocked:

```powershell
kubectl run -n voting tmp --rm -i --image=curlimages/curl:8.23.0 --restart=Never -- sh -c 'curl -m 3 telnet://db:5432 -o /dev/null -s; echo exit=$?'
```

Output:

```
exit=28
```

`exit=28` is a timeout: the Pod is not allowed to reach the database.

## With the policies active

The Gateway still works, because `allow-gateway` lets the Envoy namespace in:

```powershell
curl.exe -s -H "Host: vote.localhost" http://localhost:8080 | Select-String "Version"
```

Output:

```
<div id="hostname">Version 1.0, processed by container ID vote-5976f7d47-b2dcx</div>
```

```powershell
curl.exe -s -H "Host: result.localhost" http://localhost:8080/api/results
```

Output:

```
{"a":4,"b":2,"total":6}
```

And a vote cast through the Gateway still reaches the result:

```powershell
curl.exe -s -H "Host: vote.localhost" -H "Content-Type: application/x-www-form-urlencoded" -d "vote=b" http://localhost:8080 | Select-String "Version"
```

```powershell
Start-Sleep -Seconds 3; curl.exe -s -H "Host: result.localhost" http://localhost:8080/api/results
```

Output:

```
{"a":4,"b":3,"total":7}
```

## Summary

- The GatewayClass `eg`, the Gateway `lab` and the two HTTPRoutes route `vote.localhost` and `result.localhost` through Envoy.
- Five NetworkPolicies control the traffic: `deny-all-ingress` denies everything, and `allow-db`, `allow-redis` and `allow-gateway` open only the paths the app needs.
- The vote path works with the policies active: `vote` → Redis → `worker` → PostgreSQL → `result`.
- A Pod without permission cannot reach the database (`exit=28`).
```

