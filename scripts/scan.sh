#!/usr/bin/env bash
# Auditoria con Trivy: imagenes construidas + configuracion (Dockerfile / compose)
set -u
mkdir -p reports

for img in practica-app:1.0 nginxinc/nginx-unprivileged:1.27-alpine postgres:16-alpine; do
  name=$(echo "$img" | tr '/:' '__')
  echo "=== Escaneando $img ==="
  trivy image --severity HIGH,CRITICAL --ignore-unfixed "$img" | tee "reports/trivy_${name}.txt"
done

echo "=== Escaneando configuracion (Dockerfile y compose) ==="
trivy config . | tee reports/trivy_config.txt
