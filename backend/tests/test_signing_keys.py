import json
from datetime import UTC, datetime, timedelta
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from threading import Thread
from uuid import uuid4

import jwt
import pytest
from cryptography.hazmat.primitives.asymmetric import ec, rsa

from app.core.auth import project_keys
from app.core.settings import settings


@pytest.mark.parametrize("algorithm", ["RS256", "ES256"])
def test_configured_jwks_endpoint(clients, monkeypatch, algorithm):
    key = (
        ec.generate_private_key(ec.SECP256R1())
        if algorithm == "ES256"
        else rsa.generate_private_key(public_exponent=65537, key_size=2048)
    )
    signer = jwt.algorithms.get_default_algorithms()[algorithm]
    public = {
        **json.loads(signer.to_jwk(key.public_key())),
        "kid": "test-key",
        "alg": algorithm,
        "use": "sig",
    }

    class Keys(BaseHTTPRequestHandler):
        def do_GET(self):
            if self.path != "/auth/v1/.well-known/jwks.json":
                self.send_error(404)
                return
            self.send_response(200)
            self.end_headers()
            self.wfile.write(json.dumps({"keys": [public]}).encode())

    server = ThreadingHTTPServer(("127.0.0.1", 0), Keys)
    thread = Thread(target=server.serve_forever, daemon=True)
    thread.start()
    try:
        issuer = f"http://127.0.0.1:{server.server_port}/auth/v1"
        monkeypatch.setenv("SUPABASE_ISSUER", issuer)
        monkeypatch.setenv("SUPABASE_ALGORITHM", algorithm)
        settings.cache_clear()
        claims = {
            "iss": issuer,
            "sub": str(uuid4()),
            "aud": "authenticated",
            "exp": datetime.now(UTC) + timedelta(minutes=5),
            "role": "authenticated",
        }
        token = jwt.encode(
            claims, key, algorithm=algorithm, headers={"kid": "test-key"}
        )
        assert (
            clients[0]
            .get("/api/v1/me/plans", headers={"Authorization": "Bearer " + token})
            .status_code
            == 200
        )
    finally:
        server.shutdown()
        thread.join()
        server.server_close()
        project_keys.cache_clear()
        settings.cache_clear()
