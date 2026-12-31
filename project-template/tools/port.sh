#!/usr/bin/env bash
# Prints a free port, so that several agents can test on one computer at the same time.
exec python3 -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1])'
