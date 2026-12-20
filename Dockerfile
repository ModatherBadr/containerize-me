# Stage 1: Build (Node 22 Alpine) - minify assets
FROM node:22-alpine AS build

WORKDIR /app

COPY index.html ./
COPY style.css ./
COPY script.js ./
COPY 404.html ./
COPY package.json ./

RUN mkdir -p dist && \
    cp index.html dist/index.html && \
    cp style.css dist/style.css && \
    cp 404.html dist/404.html && \
    npx -y esbuild script.js --minify --outfile=dist/script.js

# Stage 2: Serve (Nginx Alpine)
FROM nginx:alpine

COPY --from=build /app/dist /usr/share/nginx/html
COPY default.conf.template /etc/nginx/templates/default.conf.template
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 8080

ENTRYPOINT ["/entrypoint.sh"]
