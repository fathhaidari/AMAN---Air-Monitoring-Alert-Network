"""Loopback-only, read-only Nagios CGI viewer for the WSL demo."""
import mimetypes
import os
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import subprocess
from urllib.parse import urlsplit

BASE = Path.cwd()
HTML = BASE / 'usr/share/nagios4/htdocs'
ASSETS = {'stylesheets': BASE / 'etc/nagios4/stylesheets',
          'images': HTML / 'images', 'js': HTML / 'js'}
PAGES = {'status.cgi', 'extinfo.cgi', 'history.cgi', 'showlog.cgi', 'tac.cgi'}


class StatusHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        url = urlsplit(self.path)
        page = url.path.rsplit('/', 1)[-1]
        if url.path in ('/', '/nagios4/'):
            self.send_response(302)
            self.send_header('Location', '/nagios4/cgi-bin/status.cgi?host=all')
            self.end_headers()
            return
        if page in PAGES and url.path in ('/nagios4/cgi-bin/'+page, '/cgi-bin/nagios4/'+page):
            if len(url.query) > 1024:
                return self.send_error(400)
            env = dict(NAGIOS_CGI_CONFIG=str(BASE / 'local.cfg'), REQUEST_METHOD='GET',
                       SCRIPT_NAME=url.path, QUERY_STRING=url.query, REMOTE_USER='demo',
                       PATH=os.defpath, TZ='Asia/Jakarta')
            try:
                raw = subprocess.run([BASE / 'usr/lib/cgi-bin/nagios4' / page],
                                     env=env, capture_output=True, timeout=5).stdout
            except (OSError, subprocess.TimeoutExpired):
                return self.send_error(503)
            headers, _, data = raw.replace(b'\r\n', b'\n').partition(b'\n\n')
            if not data or b'text/html' not in headers.lower():
                return self.send_error(502)
            self.send_response(200)
            self.send_header('Refresh', '5')
            mime = 'text/html; charset=utf-8'
        else:
            parts = url.path.split('/')
            if len(parts) < 4 or parts[1] != 'nagios4' or parts[2] not in ASSETS:
                return self.send_error(404)
            path = ASSETS[parts[2]].joinpath(*parts[3:]).resolve()
            if not path.is_relative_to(BASE) or not path.is_file() or '..' in parts:
                return self.send_error(404)
            if path.suffix not in {'.js', '.css', '.png', '.gif', '.jpg', '.ico', '.svg'}:
                return self.send_error(404)
            data = path.read_bytes()
            mime = mimetypes.guess_type(path)[0] or 'application/octet-stream'
            self.send_response(200)
        self.send_header('Content-Type', mime)
        self.send_header('Content-Length', str(len(data)))
        self.send_header('Cache-Control', 'no-store')
        self.send_header('Content-Security-Policy', "default-src 'self'; style-src 'self' 'unsafe-inline'; script-src 'self' 'unsafe-inline'; frame-ancestors 'none'")
        self.end_headers()
        self.wfile.write(data)


if __name__ == '__main__':
    ThreadingHTTPServer(('127.0.0.1', 8089), StatusHandler).serve_forever()
