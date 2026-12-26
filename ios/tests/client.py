"""Talk to the Mac test server the way the GPSemu plugin does."""
import calendar, socket, struct, sys, time
# In wifi mode, connect through the Mac's own Wi-Fi address.
HOST = sys.argv[2] if len(sys.argv) > 2 else '127.0.0.1'
def connect():
    for _ in range(50):
        try: return socket.create_connection((HOST, 52380), 2)
        except OSError: time.sleep(.1)
    raise SystemExit('FAIL no server')
def read(s):
    data = b''
    while len(data) < 244:
        part = s.recv(244 - len(data))
        assert part, 'closed early'
        data += part
    return data
if 'busy' in sys.argv:
    # Hold the port while the server starts, as a closing app can.
    b = socket.socket(); b.bind(('0.0.0.0', 52380)); b.listen(); print('holding', flush=True)
    time.sleep(1.5); b.close(); t = time.time(); s = connect(); s.settimeout(5); read(s)
    print('PASS recovers when the port was busy, %.1f s after it was free' % (time.time() - t)); raise SystemExit
s = connect()
if 'strict' in sys.argv:
    try:
        s.sendall(b'\n'); assert s.recv(1) == b'', 'outsider was served'
    except ConnectionError: pass
    print('PASS outsiders are refused'); raise SystemExit
s.settimeout(.6); s.sendall(b'\n')
try: s.recv(1); raise SystemExit('FAIL sent a position before a fix')
except socket.timeout: print('PASS silent before the first fix')
s.settimeout(4); read(s); print('PASS first fix arrives without asking')
s.settimeout(2); stamps = set()
for _ in range(12):
    s.sendall(b'\n'); d = read(s)
    y, mo, day, h, mi, sec, us, hdop, quality, mode, _r, lat, lon, alt, _r1, kmh, course = struct.unpack('<6hIfBBH6f', d[:48])
    assert abs(lat - 48.8584) < 1e-4 and abs(lon - 2.2945) < 1e-4 and alt == 30, (lat, lon, alt)
    assert abs(kmh - 36) < .01 and course == 90 and abs(hdop - 2) < .01 and (quality, mode, us) == (1, 2, 0)
    assert abs(calendar.timegm((y, mo, day, h, mi, sec)) - time.time()) < 3
    assert struct.unpack('<2h', d[48:52]) == (4, 0) and d[84:] == bytes(160)
    stamps.add(sec); time.sleep(.2)
assert len(stamps) > 1; print('PASS 12 packets decode and the clock advances')
s.sendall(b'\n' * 20); read(s); s.close()
s = connect(); s.settimeout(2); read(s); print('PASS a new connection gets a position without asking')
s.sendall(b'\n'); read(s); print('PASS burst and reconnect')
def ms(times): return 'median %.2f ms, worst %.2f ms' % (sorted(times)[len(times)//2]*1e3, max(times)*1e3)
first, asked = [], []
for _ in range(20):
    t = time.time(); n = socket.create_connection((HOST, 52380), 2); n.settimeout(2); read(n); first.append(time.time() - t)
    t = time.time(); n.sendall(b'\n'); read(n); asked.append(time.time() - t); n.close()
print('TIME connect to first position:', ms(first)); print('TIME request to position:', ms(asked))
