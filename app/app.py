import os, socket, psycopg2
from flask import Flask, request, redirect, jsonify
from markupsafe import escape

app = Flask(__name__)
NODE = socket.gethostname()  # HOSTNAME del contenedor

def run(sql, args=(), fetch=False):
    c = psycopg2.connect(host=os.environ["DB_HOST"], dbname=os.environ["DB_NAME"],
                         user=os.environ["DB_USER"], password=os.environ["DB_PASSWORD"], connect_timeout=3)
    try:
        with c, c.cursor() as cur:
            cur.execute(sql, args)
            return cur.fetchall() if fetch else None
    finally:
        c.close()

@app.after_request
def header(r):
    r.headers["X-Served-By"] = NODE
    return r

@app.get("/")
def index():
    rows = run("SELECT id, texto, nodo FROM registros ORDER BY id DESC LIMIT 20", fetch=True)
    li = "".join(f"<li>#{i} {escape(t)} <small>({escape(n)})</small></li>" for i, t, n in rows)
    return (f"<h1>Atendido por: {escape(NODE)}</h1><form method='post' action='/add'>"
            f"<input name='texto' maxlength='100' required><button>Insertar</button></form><ul>{li}</ul>")

@app.post("/add")
def add():
    run("INSERT INTO registros (texto, nodo) VALUES (%s, %s)", (request.form["texto"][:100], NODE))
    return redirect("/")

@app.get("/api/registros")
def api():
    rows = run("SELECT id, texto, nodo FROM registros ORDER BY id", fetch=True)
    return jsonify(atendido_por=NODE, registros=[dict(id=i, texto=t, nodo=n) for i, t, n in rows])

@app.get("/health")
def health():
    return "ok"
