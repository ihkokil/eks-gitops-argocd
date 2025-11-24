# myapp HTTP Server

A lightweight, production-ready Go HTTP server used for GitOps deployments on EKS.

## Endpoints

- `GET /` — Returns status, active environment (`ENV`), current app version (`VERSION`), and pod hostname.
- `GET /health` — Liveness probe endpoint returning `{"healthy": true}`.
- `GET /ready` — Readiness probe endpoint returning `{"ready": true}`.

## Environment Variables

| Variable  | Default        | Description                          |
|-----------|----------------|--------------------------------------|
| `ENV`     | `development`  | Active environment (dev/prod)        |
| `VERSION` | `1.0.0`        | Deployment version (or Git SHA)     |
| `PORT`    | `8080`         | HTTP listen port                     |

## Local Development

```bash
cd app
go run src/main.go
```

## Docker Build

```bash
docker build -t myapp:latest .
docker run -p 8080:8080 -e ENV=dev -e VERSION=1.0.0 myapp:latest
```
