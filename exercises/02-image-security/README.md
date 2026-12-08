# 02 — Image security

Scanner: Trivy 0.77.0. Scans run on 2026-12-08.

All commands are run from `exercises/02-image-security/exercise/`.

```bash
cd exercises/02-image-security/exercise
```

## Task 1: non-root users

```bash
docker build --build-arg APP_VERSION=1.0 -t vote:secure -f vote/Dockerfile vote
```

```bash
docker run --rm vote:secure id
```

```bash
docker build -t result:secure -f result/Dockerfile result
```

```bash
docker run --rm result:secure id
```

```bash
docker build -t worker:secure -f worker/Dockerfile worker
```

```bash
docker image inspect --format '{{.Config.User}}' worker:secure
```

Output:

```
uid=10001(app) gid=10001(app) groups=10001(app)
uid=1000(node) gid=1000(node) groups=1000(node)
65532:65532
```

`worker` is based on `scratch`, which has no `id` command, so the configured user is inspected instead.

## Task 2: secrets stay out of the image

Add the missing rules to the `.dockerignore` of each service:

```bash
for s in vote result worker; do printf '\n*.pem\n*.key\n' >> $s/.dockerignore; done
```

```bash
grep -n -E '^\.git$|^\.env$|\*\.pem|\*\.key' vote/.dockerignore result/.dockerignore worker/.dockerignore
```

Create a fake secret and check that it is not in the build stage or in the final image:

```bash
echo "SECRET_TOKEN=fake-value-123" > result/.env
```

```bash
docker build --target build -t result:leakcheck -f result/Dockerfile result
```

```bash
docker run --rm --entrypoint sh result:leakcheck -c 'ls -la /app/.env; echo exit=$?'
```

```bash
docker run --rm --entrypoint sh result:secure -c 'ls -la /app/.env; echo exit=$?'
```

```bash
rm result/.env
```

Output of the two checks:

```
ls: /app/.env: No such file or directory
exit=1
```

```
ls: /app/.env: No such file or directory
exit=1
```

## Task 3: base image comparison

Trivy needs its vulnerability database. Download it once into a volume:

```bash
docker run --rm -v trivy-cache:/root/.cache/ aquasec/trivy:latest image --download-db-only
```

Build the "before" image with `node:20` and scan it:

```bash
sed -i 's/node:22-alpine/node:20/g' result/Dockerfile
```

```bash
docker build -t result:before -f result/Dockerfile result
```

```bash
docker run --rm -v /var/run/docker.sock:/var/run/docker.sock -v trivy-cache:/root/.cache/ aquasec/trivy:latest image --skip-db-update --scanners vuln --severity CRITICAL,HIGH --ignore-unfixed result:before > trivy-before.txt
```

Restore `node:22-alpine`, build the "after" image and scan it:

```bash
sed -i 's/node:20/node:22-alpine/g' result/Dockerfile
```

```bash
docker build -t result:after -f result/Dockerfile result
```

```bash
docker run --rm -v /var/run/docker.sock:/var/run/docker.sock -v trivy-cache:/root/.cache/ aquasec/trivy:latest image --skip-db-update --scanners vuln --severity CRITICAL,HIGH --ignore-unfixed result:after > trivy-after.txt
```

Check the results:

```bash
grep -E "^Total" trivy-before.txt
```

```bash
grep -c CRITICAL trivy-after.txt
```

Output:

```
Total: 35 (HIGH: 33, CRITICAL: 2)
0
```

Changes between "before" and "after":

- Base image: `node:20` changed to `node:22-alpine`.
- `result/package.json` gained an `overrides` entry: `"cross-spawn": "^7.1.0"`. `package-lock.json` now resolves `cross-spawn` to 7.1.2.
- The final stage of `result/Dockerfile` removes the npm CLI shipped in the base image, because the npm copy of `cross-spawn` 7.0.6 was still reported as CRITICAL. The Next.js standalone server does not use npm at runtime:

```dockerfile
RUN rm -rf /usr/local/lib/node_modules/npm /usr/local/bin/npm /usr/local/bin/npx
```

The "before" report was produced from the original files, without the `overrides` entry and without the npm removal. To repeat the "before" scan exactly, temporarily remove those two changes, build `result:before`, and restore them.

Confirm the after image starts without npm and serves on port 8080:

```bash
docker run --rm --entrypoint sh result:after -c 'which npm; echo "npm_exit=$?"'
```

```bash
docker run --rm -d -p 3000:8080 --name result-check result:after
```

```bash
sleep 5 && docker logs result-check
```

```bash
docker rm -f result-check
```

Output:

```
npm_exit=1
```

```
▲ Next.js 16.4.5
- Local:         http://<container-id>:8080
- Network:       http://<container-id>:8080
✓ Ready in 0ms
```

## Task 4: final vote and worker images

```bash
docker run --rm -v /var/run/docker.sock:/var/run/docker.sock -v trivy-cache:/root/.cache/ aquasec/trivy:latest image --skip-db-update --scanners vuln --severity CRITICAL,HIGH --ignore-unfixed vote:secure > trivy-vote.txt
```

```bash
docker run --rm -v /var/run/docker.sock:/var/run/docker.sock -v trivy-cache:/root/.cache/ aquasec/trivy:latest image --skip-db-update --scanners vuln --severity CRITICAL,HIGH --ignore-unfixed worker:secure > trivy-worker.txt
```

```bash
grep -c CRITICAL trivy-vote.txt trivy-worker.txt
```

Output:

```
trivy-vote.txt:0
trivy-worker.txt:0
```

## Task 5: tool and date

```bash
docker run --rm aquasec/trivy:latest --version
```

```bash
date +%F
```

Output:

```
Version: 0.77.0
2026-12-08
```