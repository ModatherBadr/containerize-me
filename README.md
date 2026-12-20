# Containerize Me — Week 1 Static Site in Nginx

## Overview
This project takes the Week 1 static site (HTML/CSS/JS form project) and serves it from an Nginx container using a multi-stage Dockerfile, custom `nginx.conf` template, `docker-compose.yml`, and environment variables.

## Project Structure
- `Dockerfile` — multi-stage build (Node 22 Alpine for minification, Nginx Alpine for serving).
- `.dockerignore` — excludes `.git`, `node_modules`, `dist`, `*.swp`, `.env`, etc.
- `default.conf.template` — Nginx server block using `${NGINX_PORT}`, `${SITE_ROOT}`, `${LOG_LEVEL}`.
- `entrypoint.sh` — removes default log symlinks, runs `envsubst` on the template, then starts Nginx.
- `docker-compose.yml` — defines the `web` service and named volume `nginx-logs`.
- `.env.example` — documents `NGINX_PORT`, `SITE_ROOT`, `LOG_LEVEL`.
- `index.html`, `style.css`, `script.js`, `404.html` — source assets.
- `package.json` — build script metadata.

## Why Multi-Stage?
Stage 1 (`node:22-alpine`) installs/uses `esbuild` via `npx` to minify `script.js` into `dist/script.js` and copies `index.html`, `style.css`, and `404.html` into `dist/`. Stage 2 (`nginx:alpine`) copies only `/app/dist` into `/usr/share/nginx/html`. The build stage is discarded, so the final image contains **no Node.js, no npm, and no source tooling** — only Nginx and the minified static assets.

## Why Nginx Instead of a Python Server?
Nginx is designed for serving static files with high concurrency, low memory usage, and built-in caching/compression options. A Python `http.server` is single-threaded/development-oriented and not meant for production static serving.

## Why Is the Container Disposable?
All state that matters (logs) is stored in a named Docker volume (`nginx-logs`), not inside the container's writable layer. Configuration is injected via environment variables at runtime (`NGINX_PORT`, `SITE_ROOT`, `LOG_LEVEL`). Therefore, the container can be removed and recreated at any time without data loss.

## Build Context Size (with `.dockerignore`)
- **Without `.dockerignore`:** ~224B transferred
- **With `.dockerignore`:** ~147B transferred
*(Measured via `docker compose build --no-cache` output: "transferring context".)*

## Clean Clone Reproduction
```bash
git clone <repo-url>
cd containerize-me
cp .env.example .env
docker compose up --build -d
curl -i http://localhost:8080
curl -i http://localhost:8080/does-not-exist   # 404 page

##Configuration Variables (.env.example)
NGINX_PORT=8080
SITE_ROOT=/usr/share/nginx/html
LOG_LEVEL=warn

##Volume Persistence Proof
docker volume ls                       # shows containerize-me_nginx-logs
docker compose exec -T web tail -n 10 /var/log/nginx/access.log
docker compose down
docker compose up -d
docker compose exec -T web tail -n 10 /var/log/nginx/access.log   # logs still present

##port Change Proof
bash
sed -i 's/NGINX_PORT=8080/NGINX_PORT=9090/' .env
docker compose up -d
curl -I http://localhost:9090           # HTTP/1.1 200 OK
sed -i 's/NGINX_PORT=9090/NGINX_PORT=8080/' .env
docker compose up -d

##Nginx Configuration Explanation

default.conf.template defines a server block listening on ${NGINX_PORT} with root ${SITE_ROOT} and index index.html. try_files $uri $uri/ =404; serves existing files/directories and returns 404 for missing paths. A custom error_page 404 /404.html; serves the static 404.html file.

Verified locally with Docker Compose on WSL Ubuntu.
