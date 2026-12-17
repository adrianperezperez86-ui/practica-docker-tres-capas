# Práctica Docker: infraestructura web en tres capas

Monté una web con Docker Compose y tres capas: un nginx que reparte las peticiones, dos copias de una app en Flask y una base de datos PostgreSQL.

## Arquitectura

Hay dos redes:

- frontend_net: nginx y las dos apps.
- backend_net: las dos apps y la base de datos.

La base de datos solo está en backend_net, así que desde fuera no se llega a ella. Solo nginx tiene un puerto abierto, el 8080.

## Seguridad

- Ningún contenedor corre como root.
- Con cap_drop: ALL y no-new-privileges les quito permisos que no necesitan.
- La contraseña de la base de datos va en un .env que no se sube a GitHub.
- nginx no enseña su versión (server_tokens off).
- Cada servicio tiene su healthcheck, y nginx y las apps esperan a que estén sanos.
- Los datos de la base de datos se guardan en el volumen pgdata.

## Cómo arrancarlo

```
git clone https://github.com/adrianperezperez86-ui/practica-docker-tres-capas.git
cd practica-docker-tres-capas
cp .env.example .env
docker compose up -d --build
```

Antes de arrancar, cambia la contraseña del .env. Después abre http://localhost:8080

## Comprobar que funciona

```
# solo nginx publica puerto y todo sale healthy
docker compose ps

# balanceo: el nombre del contenedor va cambiando
for i in $(seq 1 10); do curl -s localhost:8080/ | grep -o 'Atendido por: [^<]*'; done

# alta disponibilidad: paro app1 y la web sigue funcionando
docker compose stop app1
curl -s localhost:8080/ | grep -o 'Atendido por: [^<]*'
docker compose start app1

# usuario no root
for s in app1 app2 nginx db; do docker compose exec -T $s whoami; done

# persistencia: borro la base de datos y el registro sigue ahí
curl -s -X POST -d "texto=hola" localhost:8080/add -o /dev/null
docker compose rm -sf db && docker compose up -d db
curl -s localhost:8080/api/registros
```

Todo esto también está en `scripts/verify.sh`.

## Trivy

`bash scripts/scan.sh` escanea las tres imágenes y enseña solo las vulnerabilidades HIGH y CRITICAL.

## Parar

```
docker compose down       # guarda los datos
docker compose down -v    # borra también el volumen
```
