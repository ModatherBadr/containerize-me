#!/bin/sh
set -e

# Remove default symlinks so nginx writes real files into the volume
rm -f /var/log/nginx/access.log /var/log/nginx/error.log

# Process the nginx template with environment variables
if [ -f /etc/nginx/templates/default.conf.template ]; then
    envsubst '${NGINX_PORT} ${SITE_ROOT} ${LOG_LEVEL}' \
        < /etc/nginx/templates/default.conf.template \
        > /etc/nginx/conf.d/default.conf
fi

exec nginx -g "daemon off;"
