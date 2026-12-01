# 01 — Dockerfile

Packaging the three services as container images: `vote` (Python), `result` (Node.js), and `worker` (Go).

## Build commands

From the repository root:

```bash
docker build --build-arg APP_VERSION=1.0 -t vote:exercise -f exercises/01-dockerfile/exercise/vote/Dockerfile exercises/01-dockerfile/exercise/vote
```

```bash
docker build -t result:exercise -f exercises/01-dockerfile/exercise/result/Dockerfile exercises/01-dockerfile/exercise/result
```

```bash
docker build -t worker:exercise -f exercises/01-dockerfile/exercise/worker/Dockerfile exercises/01-dockerfile/exercise/worker
```

Build stage of the worker, used for the "single stage" measurement:

```bash
docker build --target build -t worker:single -f exercises/01-dockerfile/exercise/worker/Dockerfile exercises/01-dockerfile/exercise/worker
```

## Run the vote service

```bash
docker run --rm -p 5000:8080 --name vote-ex vote:exercise
```

Version check, in another terminal:

```bash
docker exec vote-ex python -c "import urllib.request; print(urllib.request.urlopen('http://localhost:8080/').read().decode())" | grep "1.0"
```

Output:

```
<div id="hostname">Version 1.0, processed by container ID de93109125da</div>
```

## Measurements

| Measure | Value |
|---------|-------|
| Worker image size, single stage (build stage only) | 1.67 GB (382 MB content) |
| Worker image size, multi-stage | 15.6 MB (4.09 MB content) |
| Vote rebuild time after changing `vote/main.py`, code copied before install | 13.1 s |
| Vote rebuild time after changing `vote/main.py`, code copied after install | 2.9 s |

Notes on the measurements:

- Image sizes come from `docker image ls`, in the `DISK USAGE` column. The `CONTENT SIZE` column is shown in parentheses.
- The final worker image only contains the binary (`COPY /out/worker /worker`, 11.5 MB), as confirmed by `docker history worker:exercise`. There is no Go toolchain layer.
- In both rebuild measurements, the change was a blank line appended to `vote/vote/main.py`, reverted afterwards. When the code is copied before the install, `pip install` (7.7 s) runs again on every change. When the code is copied after, only the last layer is rebuilt, and the install shows as `CACHED`.
- A second measurement of the "code before install" version took 12.5 s, in the same order of magnitude.

## Structure

```
exercises/01-dockerfile/exercise/
  vote/      Dockerfile, .dockerignore, vote/ package
  result/    Dockerfile, .dockerignore, Next.js (standalone output)
  worker/    Dockerfile, .dockerignore, cmd/worker, internal/
```