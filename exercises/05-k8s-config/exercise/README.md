# 05 — Kubernetes config and persistence

Runs the whole voting app in the cluster, configured from outside the images, and keeps the votes when the PostgreSQL Pod is replaced.

The cluster is the Docker Desktop cluster (`docker-desktop`, kind, Kubernetes v1.37.0). The minikube profile `lab` could not start from the Dev Container, so the Redis and PostgreSQL Pods are created here instead of coming from the tutorial.

The `docker` commands run in the Dev Container. The `kubectl` commands run in PowerShell on Windows, where the `docker-desktop` context exists.

## Build the worker image

From the root of the repository:

```bash
docker build -t worker:1.0 -f exercises/05-k8s-config/exercise/worker/Dockerfile exercises/05-k8s-config/exercise/worker
```

The image is shared with the cluster through the Docker daemon of the host, so `scripts/load-images.sh` is not needed.

## Task 1: ConfigMap and Secret

`k8s/configmap.yaml` holds the configuration that is not a credential: option names, Redis and PostgreSQL hosts and ports, the database name and user, and the log settings. `k8s/secret.yaml` holds `PGPASSWORD`. The password in the file is a placeholder, `change-me-postgres`, because this is a local exercise cluster.

Check the keys in the ConfigMap:

```powershell
kubectl get configmap voting-config -o jsonpath="{.data}"
```

Output:

```
{"LOG_FORMAT":"text","LOG_LEVEL":"info","OPTION_A":"Cats","OPTION_B":"Dogs","PGDATABASE":"postgres","PGHOST":"db","PGPORT":"5432","PGUSER":"postgres","REDIS_HOST":"redis","REDIS_PORT":"6379"}
```

No credential is in the ConfigMap.

## Task 2: probes and resources

`vote` and `result` have a readiness probe on `/readyz` and a liveness probe on `/healthz`, port 8080. The readiness probe only succeeds when the service can reach its dependency (Redis for `vote`, PostgreSQL for `result`). The liveness probe only checks that the process is alive, so a database outage does not restart the Pod.

Each container declares requests and limits. For example, `vote`:

```yaml
resources:
  requests:
    cpu: 50m
    memory: 64Mi
  limits:
    cpu: 250m
    memory: 128Mi
```

## Task 3: PostgreSQL with a PVC

`k8s/db.yaml` has a PersistentVolumeClaim `db-data` of 1 GiB, a Deployment of 1 replica with the `Recreate` strategy, and a Service `db`. The data is mounted at `/var/lib/postgresql`. The password comes from the Secret, and the user and database name come from the ConfigMap.

```powershell
kubectl apply -f "C:\Users\tiago\Documents\programacao\cloud-computing-syllabus\exercises\05-k8s-config\exercise\k8s"
```

Output:

```
configmap/voting-config created
persistentvolumeclaim/db-data created
deployment.apps/db created
service/db created
deployment.apps/result unchanged
service/result unchanged
secret/voting-secret created
deployment.apps/vote unchanged
service/vote unchanged
```

```powershell
kubectl get pvc db-data
```

Output:

```
NAME      STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS
db-data   Bound    pvc-22bd8ba3-6c57-4582-b5f8-9acca58a33f5   1Gi        RWO            standard
```

The `init.sql` script of the Compose exercise is not part of the image on the cluster, so the `votes` table did not exist. It was created by running the script inside the Pod:

```powershell
Get-Content "C:\Users\tiago\Documents\programacao\cloud-computing-syllabus\exercises\05-k8s-config\exercise\result\db\init.sql" | kubectl exec -i db-86d479886d-4x6nm -- sh -c 'cat > /tmp/init.sql && psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -f /tmp/init.sql'
```

Output:

```
CREATE TABLE
INSERT 0 5
```

## Redis

Redis is not in `apply -f k8s/` because the exercise says so. It is applied separately:

```powershell
kubectl apply -f "C:\Users\tiago\Documents\programacao\cloud-computing-syllabus\exercises\05-k8s-config\exercise\k8s\redis.yaml"
```

Output:

```
deployment.apps/redis created
service/redis created
```

## Task 4: worker

`k8s/worker.yaml` has a Deployment of 1 replica of `worker:1.0`. It gets its configuration from the ConfigMap and its password from the Secret, and it has requests and limits. The image is `scratch`, so it has no probes.

```powershell
kubectl logs deploy/worker --tail=10
```

Output:

```
time=2026-12-19T11:27:46.969Z level=INFO msg=connected service=postgres
time=2026-12-19T11:27:46.990Z level=INFO msg=connected service=redis
time=2026-12-19T11:27:46.990Z level=INFO msg="processing votes"
```

## Task 5: the votes survive the deletion of the PostgreSQL Pod

Two port-forwards, each in its own terminal, expose the services on the Windows machine:

```powershell
kubectl port-forward service/vote 5000:80
```

```powershell
kubectl port-forward service/result 5001:80
```

Output:

```
Forwarding from [::1]:5000 -> 8080
Forwarding from 127.0.0.1:5001 -> 8080
Forwarding from [::1]:5001 -> 8080
```

The service ports are 80 and the containers listen on 8080, which is why the forwards use 80.

Count the votes before the test:

```powershell
kubectl exec -it db-86d479886d-4x6nm -- sh
```

```sh
psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -tAc "SELECT count(*) FROM votes;"
```

Output:

```
5
```

A vote was cast on `http://localhost:5000`, and the count was checked again in the same shell:

```
6
```

The `result` page at `http://localhost:5001` shows the vote: `<confirm the percentage on the page>`.

Delete the PostgreSQL Pod:

```powershell
kubectl delete pod db-86d479886d-4x6nm
```

Output:

```
pod "db-86d479886d-4x6nm" deleted from default namespace
```

The Deployment created a new Pod with the `Recreate` strategy, and it became ready:

```powershell
kubectl get pods -l app=db
```

Output:

```
NAME                  READY   STATUS    RESTARTS   AGE
db-86d479886d-q2ttq   1/1     Running   0          2m52s
```

The new Pod mounts the same PVC. Counting the votes again:

```powershell
kubectl exec -it db-86d479886d-q2ttq -- sh
```

```sh
psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -tAc "SELECT count(*) FROM votes;"
```

Output:

```
6
```

The PVC is the same volume as before:

```powershell
kubectl get pvc db-data
```

Output:
```
NAME      STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE
db-data   Bound    pvc-22bd8ba3-6c57-4582-b5f8-9acca58a33f5   1Gi        RWO            standard       <unset>                 38h
```

The votes survived because the data is on the PVC `db-data`, which is a volume on the node and not on the Pod. Deleting the Pod does not delete the volume. The PV has the reclaim policy `Delete`, so deleting the PVC itself would remove the data, which is why the PVC was not touched.