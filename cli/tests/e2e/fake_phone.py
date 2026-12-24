import argparse
import json
import socket
import ssl
import struct
import sys
import threading

RESOLVER = ("8.8.8.8", 443)
RESOLVER_NAME = "dns.google"
A_RECORD = 1
IP_BOUND_IF = 25
IP_UNICAST_IF = 31
BUFFER = 65536


class FakePhone:
    def __init__(self, options):
        self.options = options
        self.interface = interface_index(options.interface)
        self.tls = ssl.create_default_context()
        self.addresses = {}
        self.lock = threading.Lock()

    def run(self):
        proxy = threading.Thread(target=self.listen, args=(self.options.port, self.serve_proxy))
        proxy.start()
        self.listen(self.options.port + 1, self.serve_control)

    def listen(self, port, serve):
        with socket.create_server((self.options.address, port), backlog=128) as server:
            while True:
                client, _ = server.accept()
                threading.Thread(target=self.handle, args=(client, serve), daemon=True).start()

    def handle(self, client, serve):
        with client:
            try:
                serve(client)
            except (OSError, struct.error, LookupError, ValueError) as error:
                self.log(f"error: {error!r}")

    def serve_control(self, client):
        command = client.recv(BUFFER).decode().strip()
        replies = {"id": self.options.id, "status": f"running {self.options.port} 1", "stop": "stopping"}
        client.sendall(f"{replies.get(command, 'unknown')}\n".encode())

    def serve_proxy(self, client):
        _, methods = receive(client, 2)
        receive(client, methods)
        client.sendall(b"\x05\x00")
        _, command, _, kind = receive(client, 4)
        host = self.read_host(client, kind)
        (port,) = struct.unpack("!H", receive(client, 2))
        if command != 1:
            client.sendall(b"\x05\x07\x00\x01" + bytes(6))
            return
        self.log(f"{host}:{port}")
        with self.connect((self.resolve(host), port)) as remote:
            client.sendall(b"\x05\x00\x00\x01" + bytes(6))
            relay(client, remote)

    def read_host(self, client, kind):
        if kind == 1:
            return socket.inet_ntoa(receive(client, 4))
        (length,) = receive(client, 1)
        return receive(client, length).decode()

    def connect(self, address):
        cellular = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        if sys.platform == "win32":
            cellular.setsockopt(socket.IPPROTO_IP, IP_UNICAST_IF, struct.pack("!I", self.interface))
        else:
            cellular.setsockopt(socket.IPPROTO_IP, IP_BOUND_IF, struct.pack("I", self.interface))
        cellular.settimeout(10)
        cellular.connect(address)
        cellular.settimeout(None)
        return cellular

    def resolve(self, host):
        try:
            return socket.inet_ntoa(socket.inet_aton(host))
        except OSError:
            pass
        if host not in self.addresses:
            self.addresses[host] = self.ask_resolver(host)
        return self.addresses[host]

    def ask_resolver(self, host):
        request = f"GET /resolve?name={host}&type=A HTTP/1.0\r\nHost: {RESOLVER_NAME}\r\n\r\n"
        with self.connect(RESOLVER) as plain:
            with self.tls.wrap_socket(plain, server_hostname=RESOLVER_NAME) as secure:
                secure.sendall(request.encode())
                reply = b"".join(iter(lambda: secure.recv(BUFFER), b""))
        answers = json.loads(reply.partition(b"\r\n\r\n")[2])["Answer"]
        return next(answer["data"] for answer in answers if answer["type"] == A_RECORD)

    def log(self, line):
        with self.lock, open(self.options.log, "a", encoding="utf-8") as log:
            log.write(f"{line}\n")


def interface_index(interface):
    return int(interface) if interface.isdigit() else socket.if_nametoindex(interface)


def receive(connection, size):
    data = b""
    while len(data) < size:
        chunk = connection.recv(size - len(data))
        if not chunk:
            raise ConnectionError
        data += chunk
    return data


def relay(client, remote):
    upstream = threading.Thread(target=pump, args=(client, remote), daemon=True)
    upstream.start()
    pump(remote, client)
    upstream.join()


def pump(source, target):
    try:
        while chunk := source.recv(BUFFER):
            target.sendall(chunk)
        target.shutdown(socket.SHUT_WR)
    except OSError:
        for connection in (source, target):
            connection.close()


def parse_options():
    parser = argparse.ArgumentParser()
    parser.add_argument("--address", required=True)
    parser.add_argument("--port", type=int, default=1080)
    parser.add_argument("--interface", required=True)
    parser.add_argument("--id", required=True)
    parser.add_argument("--log", required=True)
    return parser.parse_args()


if __name__ == "__main__":
    FakePhone(parse_options()).run()
