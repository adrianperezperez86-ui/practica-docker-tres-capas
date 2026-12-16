#!/usr/bin/env bash
# Comandos de verificacion (una captura de terminal por cada bloque)
set -u

echo "### 1. Exposicion de puertos y healthchecks"
docker compose ps

echo; echo "### 2. Balanceo (10 peticiones)"
for i in $(seq 1 10); do
  curl -s http://localhost:8080/ | grep -o 'Atendido por: [^<]*'
done

echo; echo "### 3. Alta disponibilidad: paro app1"
docker compose stop app1
for i in 1 2 3 4; do
  curl -s http://localhost:8080/ | grep -o 'Atendido por: [^<]*'
done
docker compose start app1

echo; echo "### 4. Usuario no root"
for s in app1 app2 nginx db; do
  echo -n "$s -> "; docker compose exec -T "$s" whoami
done

echo; echo "### 5. Persistencia"
curl -s -X POST -d "texto=registro-persistente" http://localhost:8080/add -o /dev/null
curl -s http://localhost:8080/api/registros
docker compose rm -sf db
docker compose up -d db
sleep 15
curl -s http://localhost:8080/api/registros
