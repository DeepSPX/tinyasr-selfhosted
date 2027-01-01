# TinyASR Self-Hosted — static web + Nginx only (no backend, no Rust/CUDA/GPU)
FROM nginx:stable-alpine

# Bake the PWA manifest MIME type into the stock mime.types
# (nginx:stable-alpine ships without application/manifest+json; without it
#  the browser "downloads" manifest.webmanifest instead of parsing it).
RUN sed -i 's/^}$/    application\/manifest+json webmanifest;\n}/' /etc/nginx/mime.types

# web assets (html, js, wasm) — served under /web/
COPY web/ /usr/share/nginx/html/

# nginx site config (COOP/COEP/CORP headers, wasm MIME, /healthz)
COPY docker/nginx.conf /etc/nginx/conf.d/default.conf

# models/manifest.json ships with the image as a fallback;
# the real models/*.gz live in a bind-mounted volume (see docker-compose.yml)
COPY models/manifest.json /usr/share/nginx/html/models/manifest.json

# NOTE: the root-path redirect (= / -> /web/) and /healthz are defined
# in docker/nginx.conf (see default.conf); no extra conf.d file is needed.

EXPOSE 80

HEALTHCHECK --interval=30s --timeout=5s --start-period=5s --retries=3 \
    CMD wget -qO- http://127.0.0.1/healthz || exit 1