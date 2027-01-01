"""Read Nothing Ear (3) battery reports on the already connected device."""
import json
import os
from pathlib import Path
import socket
import sys
import time


# Nothing SPP framing: github.com/ncr/omarchy-headphones/blob/main/PROTOCOL.md
def crc(data):
    value = 0xffff
    for byte in data:
        value ^= byte
        for _ in range(8):
            value = (value >> 1) ^ (0xa001 if value & 1 else 0)
    return value.to_bytes(2, 'little')


def query(command):
    packet = bytes([0x55, 0x60, 1, command, 0xc0, 0, 0, 1])
    return packet + crc(packet)


def frames(buf):
    while buf:
        start = buf.find(b'\x55')
        if start < 0:
            buf.clear()
            return
        del buf[:start]
        if len(buf) < 8:
            return
        size = 10 + int.from_bytes(buf[5:7], 'little')
        if size > 4096 or buf[2] != 1:
            del buf[0]
            continue
        if len(buf) < size:
            return
        if crc(buf[:size-2]) != buf[size-2:size]:
            del buf[0]
            continue
        yield int.from_bytes(buf[3:5], 'little'), buf[8:size-2]
        del buf[:size]


def levels(payload):
    if not payload or len(payload) != 1 + 2 * payload[0]:
        return None
    result = [None] * 3
    for part, raw in zip(payload[1::2], payload[2::2]):
        percent = raw & 127
        if 2 <= part <= 4 and percent <= 100:
            result[part-2] = percent
    return result


class CaseReading:
    """Keep the most recent docked reading across reconnects and shell reloads."""
    def __init__(self, address):
        cache = Path(os.getenv("XDG_CACHE_HOME") or Path.home() / ".cache")
        self.path = cache / "quickshell" / ("ear-" + address.replace(":", "") + ".json")
        self.percent = None
        self.seen = 0
        try:
            percent, seen = json.loads(self.path.read_text())
            if type(percent) is int and 0 <= percent <= 100 and type(seen) is int:
                self.percent, self.seen = percent, seen
        except (OSError, ValueError, TypeError):
            pass

    def report(self, values):
        now = int(time.time())
        case = values[2]
        if case is not None:
            save = case != self.percent or now - self.seen >= 60
            if save:
                self.percent, self.seen = case, now
                try:
                    self.path.parent.mkdir(parents=True, exist_ok=True)
                    self.path.write_text(json.dumps([case, now]))
                except OSError:
                    pass
        elif 0 <= now - self.seen < 86400 and self.percent is not None:
            return [*values[:2], self.percent, True]
        return [*values, False]


def watch(sock, history):
    buf = bytearray()
    sock.sendall(query(6))  # Wake the protocol. Discard device info.
    next_poll = time.monotonic() + 1.5
    deadline = None
    while True:
        now = time.monotonic()
        if deadline and now >= deadline:
            raise TimeoutError("No battery response")
        if now >= next_poll:
            sock.settimeout(4)
            sock.sendall(query(7))
            next_poll = now + 60
            deadline = now + 6
        sock.settimeout((deadline or next_poll) - now)
        try:
            chunk = sock.recv(4096)
        except TimeoutError:
            continue
        if not chunk:
            raise ConnectionError("Earbuds disconnected")
        buf.extend(chunk)
        for command, payload in frames(buf):
            if command == 0x4006:
                next_poll = 0
            elif command in (0x4007, 0xe001):
                values = levels(payload)
                if values is not None:
                    print(json.dumps(history.report(values)), flush=True)
                    deadline = None


if __name__ == '__main__':
    try:
        with socket.socket(socket.AF_BLUETOOTH, socket.SOCK_STREAM,
                           socket.BTPROTO_RFCOMM) as connection:
            connection.settimeout(7)
            connection.connect((sys.argv[1], 15))
            watch(connection, CaseReading(sys.argv[1]))
    except OSError as error:
        sys.exit(f"Ear (3) battery: {error}")
