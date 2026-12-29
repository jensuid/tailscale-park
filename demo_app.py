from http.server import BaseHTTPRequestHandler, HTTPServer

class H(BaseHTTPRequestHandler):
    def do_GET(self):
        body = ("<html lang=id><meta charset=utf-8><body style='font-family:system-ui;background:#0b0d10;color:#e7edf4;padding:40px'>"
                "<h1>Halo dari aplikasi di port 8771</h1>"
                "<p>Path yang saya terima: <code>%s</code></p></body></html>" % self.path).encode()
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)
    def log_message(self, *a):
        pass

HTTPServer(("127.0.0.1", 8771), H).serve_forever()
