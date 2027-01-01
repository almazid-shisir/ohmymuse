"""A small proxy that writes down every website a setup talks to. Everything passes through it unchanged.

Usage: hosts.py <folder>     writes <folder>/port once, and <folder>/hosts as it goes. A website named in
<folder>/refuse is refused, like one the user has not allowed. Behind another proxy it uses that one.
"""
import os
import socket
import sys
import threading
from pathlib import Path
from urllib.parse import urlsplit

box = Path(sys.argv[1])
behind = urlsplit(os.environ.get("HTTPS_PROXY", ""))


def pipe(a, b):
    try:
        while data := a.recv(65536):
            b.sendall(data)
    except OSError:
        pass
    for end, how in ((b, socket.SHUT_WR), (a, socket.SHUT_RD)):
        try:
            end.shutdown(how)
        except OSError:
            pass


def serve(client):
    head = b""
    while b"\r\n\r\n" not in head:
        if not (data := client.recv(65536)):
            return
        head += data
    host, _, port = head.split(b" ")[1].decode().rpartition(":")
    with (box / "hosts").open("a") as f:
        f.write(f"{host}\n")
    refused = box / "refuse"
    if refused.is_file() and host in refused.read_text().split():
        client.sendall(b"HTTP/1.1 403 Forbidden\r\n\r\n")
    else:
        try:
            if behind.hostname:
                there = socket.create_connection((behind.hostname, behind.port))
                there.sendall(head)
            else:
                there = socket.create_connection((host, int(port)))
                client.sendall(b"HTTP/1.1 200 Connection established\r\n\r\n")
            threading.Thread(target=pipe, args=(client, there), daemon=True).start()
            pipe(there, client)
        except OSError:
            pass
    client.close()


door = socket.create_server(("127.0.0.1", 0), backlog=256)
(box / "port.new").write_text(str(door.getsockname()[1]))
(box / "port.new").rename(box / "port")
while True:
    threading.Thread(target=serve, args=(door.accept()[0],), daemon=True).start()
