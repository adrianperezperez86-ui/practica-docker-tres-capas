# Práctica Docker: infraestructura web en 3 capas securizada

Balanceador NGINX + 2 réplicas stateless de una app Flask + PostgreSQL, en dos redes aisladas y con hardening de contenedores.

## Arquitectura

```
Cliente --(8080)--> [ NGINX ] --> app1 \
                    frontend_net        >--> [ PostgreSQL ]
                                 app2 /      backend_net (internal)
```

| Servicio | Imagen | Redes | Puertos al host |
|----------|--------|-------|-----------------|
| nginx | nginxinc/nginx-unprivileged:1.27-alpine | frontend_net | **8080** |
| app1, app2 | practica-app:1.0 (Python 3.12-slim + Flask + gunicorn) | frontend_net, backend_net | ninguno |
| db | postgres:16-alpine | backend_net | ninguno |

La base de datos solo está en `backend_net` y no publica puertos.

## Controles de seguridad

- Imagen de la app: `python:3.12-slim`, usuario sin root, `pip --no-cache-dir`, `HEALTHCHECK`.
- Todos los contenedores sin root (nginx-unprivileged, usuario 10001 en la app, usuario postgres en la BD).
- Mínimo privilegio: `cap_drop: ALL` y `no-new-privileges`.
- Solo nginx publica puerto (8080). La app y la BD no tienen puertos al host.
- Dos redes: `frontend_net` (nginx + apps) y `backend_net` (apps + BD).
- Contraseña de la BD en un fichero `.env` que no se sube a GitHub.
- nginx con `server_tokens off`.
- Healthchecks y `depends_on` con `service_healthy`.
- Volumen `pgdata` para la persistencia.

## Despliegue

```bash
git clone <URL-DEL-REPO> && cd practica-docker
cp .env.example .env        # y cambia la contraseña
docker compose up -d --build
```

Abrir http://localhost:8080

## Verificación

```bash
docker compose ps                                     # solo nginx publica puertos, todo healthy
for i in $(seq 1 10); do curl -s localhost:8080/ | grep -o 'Atendido por: [^<]*'; done   # balanceo
curl -sI localhost:8080/ | grep X-Served-By           # cabecera con el HOSTNAME

docker compose stop app1                              # alta disponibilidad
curl -s localhost:8080/ | grep -o 'Atendido por: [^<]*'
docker compose start app1

for s in app1 app2 nginx db; do docker compose exec -T $s whoami; done   # no root

curl -s -X POST -d "texto=hola" localhost:8080/add -o /dev/null          # persistencia
docker compose rm -sf db && docker compose up -d db
curl -s localhost:8080/api/registros
```

También hay un script con todo: `bash scripts/verify.sh`.

## Auditoría con Trivy

```bash
bash scripts/scan.sh        # imágenes + configuración, informes en reports/
```

## Parar y limpiar

```bash
docker compose down         # mantiene los datos
docker compose down -v      # borra también el volumen
```
