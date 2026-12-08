# 02 — Image security

Tools: Trivy 0.77.0. Scans run on 2026-12-08.

## Task 1: non-root users

vote:

```
$ docker run --rm vote:secure id
uid=10001(app) gid=10001(app) groups=10001(app)
```

result:

```
$ docker run --rm result:secure id
uid=1000(node) gid=1000(node) groups=1000(node)
```

worker (scratch has no `id` command, so the configured user is shown):

```
$ docker image inspect --format '{{.Config.User}}' worker:secure
65532:65532
```

## Task 2: secrets stay out of the image

All three `.dockerignore` files exclude `.git`, `.env`, `*.pem` and `*.key`.

A fake `result/.env` was created and the result image was checked, both at the build stage and in the final image:

```
$ docker build --target build -t result:leakcheck -f result/Dockerfile result
$ docker run --rm --entrypoint sh result:leakcheck -c 'ls -la /app/.env; echo exit=$?'
ls: /app/.env: No such file or directory
exit=1

$ docker run --rm --entrypoint sh result:secure -c 'ls -la /app/.env; echo exit=$?'
ls: /app/.env: No such file or directory
exit=1
```

The file was removed from `result/` after the test.

## Task 3: base image comparison

Scan options: `--severity CRITICAL,HIGH --ignore-unfixed`.

| Image | Base | Result |
|-------|------|--------|
| `result:before` | `node:20` | `Total: 35 (HIGH: 33, CRITICAL: 2)` |
| `result:after` | `node:22-alpine` | 0 `CRITICAL` |

The `before` report contains two CRITICAL findings in the Alpine packages `perl-base` and `perl-modules-5.36` (CVE-2026-13221), and two in npm dependencies: `cross-spawn` (CVE-2026-137199) and `tar` (CVE-2026-59873).

Changes made between `before` and `after`, beyond the base image:

- `result/package.json` gained an `overrides` entry, `"cross-spawn": "^7.1.0"`. `package-lock.json` now resolves `cross-spawn` to 7.1.2.
- The final stage of `result/Dockerfile` removes the npm CLI shipped in the base image (`RUN rm -rf /usr/local/lib/node_modules/npm /usr/local/bin/npm /usr/local/bin/npx`). The Next.js standalone server does not need it at runtime, and the npm copy of `cross-spawn` 7.0.6 was still reported as CRITICAL.

Reports: `trivy-before.txt`, `trivy-after.txt`.

## Task 4: final images

- `trivy-vote.txt`: 0 CRITICAL
- `trivy-worker.txt`: 0 CRITICAL

## Task 5: tool and date

- Trivy version: 0.77.0
- Scan date: 2026-12-08