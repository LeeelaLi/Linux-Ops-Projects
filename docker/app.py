import os, socket, time, pathlib
from flask import Flask, jsonify

app = Flask(__name__)
COUNTER = pathlib.Path(os.environ.get("DATA_DIR", "/var/lib/flaskapp")) / "counter.txt"

@app.get("/")
def index():
    return jsonify(message="Hello from Flask", host=socket.gethostname())

@app.get("/health")
def health():
    return jsonify(status="ok", ts=int(time.time()))

@app.get("/count")
def count():
    COUNTER.parent.mkdir(parents=True, exist_ok=True)
    n = int(COUNTER.read_text()) + 1 if COUNTER.exists() else 1
    COUNTER.write_text(str(n))
    return jsonify(visits=n)
