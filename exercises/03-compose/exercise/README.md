# 03 — Compose

Runs the whole voting app with one command. Each service starts only when what it needs is healthy.

All commands are run from `exercises/03-compose/exercise/`.

```bash
cd exercises/03-compose/exercise
```

## Setup

The credentials live in `.env`, which is excluded from Git. `.env.example` lists every variable with placeholder values.

```bash
cp .env.example .env
```

Edit `.env` and replace `change-me-redis` and `change-me-postgres` with your own values. Then validate the file:

```bash
docker compose config --quiet && echo "config ok"
```

Output:

```
config ok
```

## Start the application

```bash
docker compose up -d --build
```

```bash
docker compose ps
```

Output:

```
NAME                IMAGE                COMMAND                  SERVICE   STATUS                    PORTS
exercise-db-1       exercise-db          "docker-entrypoint.s…"   db        Up (healthy)              5432/tcp
exercise-redis-1    redis:8.8.4-alpine   "docker-entrypoint.s…"   redis     Up (healthy)              6379/tcp
exercise-result-1   exercise-result      "docker-entrypoint.s…"   result    Up (healthy)              0.0.0.0:8080->8080/tcp
exercise-vote-1     exercise-vote        "uvicorn vote.main:a…"   vote      Up (healthy)              0.0.0.0:5000->8080/tcp
exercise-vote-2     exercise-vote        "uvicorn vote.main:a…"   vote      Up (healthy)              0.0.0.0:5001->8080/tcp
exercise-vote-3     exercise-vote        "uvicorn vote.main:a…"   vote      Up (healthy)              0.0.0.0:5002->8080/tcp
exercise-worker-1   exercise-worker      "/worker"                worker    Up
```

`worker` has no healthcheck: its image is `scratch`, which has no tool to test it. It starts only after `redis` and `db` are healthy, through `depends_on`.

## Fixes made while bringing the stack up

- **`db` uses a small image built from `result/db/`.** A bind mount of `./result/db/init.sql` failed, because the Docker daemon runs on the host and did not see the file. Copying the file into an image during `build` avoids the bind mount.
- **`result` listens on all interfaces.** Without `HOSTNAME: "0.0.0.0"`, Next.js listened only on the container's network address, and the `localhost` healthcheck failed.

## Task 4: scaling and reaching the services

Each `vote` replica is published on its own host port, from the range `5000-5010`:

```yaml
ports:
  - "5000-5010:8080"
```

Scale the service:

```bash
docker compose up -d --scale vote=3
```

Output:

```
exercise-vote-2   Started
exercise-vote-3   Started
```

Reach the replicas on their host ports: `http://localhost:5000`, `http://localhost:5001` and `http://localhost:5002`. The `result` page is on `http://localhost:8080`.

Each replica shows its own container ID at the bottom of the page. Requesting the page from each container:

```bash
for c in exercise-vote-1 exercise-vote-2 exercise-vote-3; do docker exec $c python -c "import urllib.request; print(urllib.request.urlopen('http://localhost:8080/').read().decode())" | grep -o "container ID [a-f0-9]*"; done
```

Output:

```
container ID 6b1170ce8d88
container ID 8cae1b6f1b03
container ID ba2d8a9fc19d
```

Compose does not balance traffic between replicas: each one has its own host port, and the client chooses the port. A single entry point with load balancing would need an extra service, such as nginx or Traefik, in front of the replicas. That is not part of this exercise.

## Check the data path

Vote through the replica and read the Redis queue and the PostgreSQL count:

```bash
docker compose exec vote python -c "import urllib.request, json; req = urllib.request.Request('http://localhost:8080/api/votes', data=json.dumps({'vote': 'b'}).encode(), headers={'content-type': 'application/json'}, method='POST'); print(urllib.request.urlopen(req).read().decode())"
```

Output:

```
{"voter_id":"c0862dff493c2cd9","vote":"b"}
```

```bash
docker compose exec db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c "SELECT count(*) FROM votes;"'
```

The count went from 6 to 7 after the vote, which shows the path `vote` → Redis → `worker` → PostgreSQL.

## Stop and clean up

```bash
docker compose down
```

To also delete the database volume, run `docker compose down -v`. The `init.sql` script runs only when the volume is created, so the volume must be removed to run it again.