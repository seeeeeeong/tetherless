import argparse
import socket
import struct
import sys
import threading

DNS_SERVER = ("8.8.8.8", 53)
IP_BOUND_IF = 25
IP_UNICAST_IF = 31
BUFFER = 65536


class FakePhone:
    def __init__(self, options):
        self.options = options
        self.interface = socket.if_nametoindex(options.interface)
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
            except (OSError, struct.error, LookupError):
                pass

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
        with self.open_cellular(socket.SOCK_STREAM) as remote:
            remote.settimeout(10)
            remote.connect((self.resolve(host), port))
            remote.settimeout(None)
            client.sendall(b"\x05\x00\x00\x01" + bytes(6))
            relay(client, remote)

    def read_host(self, client, kind):
        if kind == 1:
            return socket.inet_ntoa(receive(client, 4))
        (length,) = receive(client, 1)
        return receive(client, length).decode()

    def open_cellular(self, kind):
        cellular = socket.socket(socket.AF_INET, kind)
        if sys.platform == "win32":
            cellular.setsockopt(socket.IPPROTO_IP, IP_UNICAST_IF, struct.pack("!I", self.interface))
        else:
            cellular.setsockopt(socket.IPPROTO_IP, IP_BOUND_IF, struct.pack("I", self.interface))
        return cellular

    def resolve(self, host):
        try:
            return socket.inet_ntoa(socket.inet_aton(host))
        except OSError:
            pass
        labels = b"".join(bytes([len(label)]) + label.encode() for label in host.split("."))
        question = labels + b"\x00" + struct.pack("!2H", 1, 1)
        with self.open_cellular(socket.SOCK_DGRAM) as resolver:
            resolver.settimeout(5)
            resolver.sendto(struct.pack("!6H", 1, 0x0100, 1, 0, 0, 0) + question, DNS_SERVER)
            return first_address(resolver.recv(BUFFER), 12 + len(question))

    def log(self, line):
        with self.lock, open(self.options.log, "a", encoding="utf-8") as log:
            log.write(f"{line}\n")


def first_address(reply, offset):
    while True:
        while reply[offset] not in (0,) and reply[offset] < 0xC0:
            offset += reply[offset] + 1
        offset += 2 if reply[offset] >= 0xC0 else 1
        kind, _, _, length = struct.unpack_from("!HHIH", reply, offset)
        offset += 10
        if kind == 1:
            return socket.inet_ntoa(reply[offset : offset + length])
        offset += length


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
