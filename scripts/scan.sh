#!/usr/bin/env bash
# Escaneo de las tres imagenes con Trivy (solo HIGH y CRITICAL)
for img in nginxinc/nginx-unprivileged:1.27-alpine postgres:16-alpine practica-app:1.0; do
  docker run --rm -v /var/run/docker.sock:/var/run/docker.sock aquasec/trivy:latest image --severity HIGH,CRITICAL --table-mode summary "$img"
done
