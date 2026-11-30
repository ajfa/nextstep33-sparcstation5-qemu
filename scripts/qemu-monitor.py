# Drives a headless QEMU through its HMP monitor on TCP (default port 4571).
#   python qemu-monitor.py shot NAME          -> $NEXTSTEP_WORK/captures/NAME.png
#   python qemu-monitor.py type "text"        -> one sendkey per character ("\n" = Return)
#   python qemu-monitor.py key ret [ret ...]  -> raw sendkey names (ctrl-c, ret, ...)
#   python qemu-monitor.py click X Y          -> pointer to (X, Y), left click
#   python qemu-monitor.py dclick X Y         -> pointer to (X, Y), double click
#   python qemu-monitor.py goto X Y           -> pointer to (X, Y)
#   python qemu-monitor.py bootv              -> wait for the NEXTSTEP "boot:" prompt, type -v
#   python qemu-monitor.py cmd "info status"  -> raw monitor command
# The guest pointer is relative (Sun mouse): it is sent to the top-left corner and then
# walked in 8-pixel steps, which the guest does not accelerate, so it lands exactly.
import os, socket, struct, sys, time, zlib

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORK = os.environ.get("NEXTSTEP_WORK", os.path.join(REPO, "work"))
PORT = int(os.environ.get("MONPORT", "4571"))

def conn():
    s = socket.create_connection(("127.0.0.1", PORT), timeout=5)
    time.sleep(0.3)
    s.settimeout(0.5)
    try: s.recv(65536)
    except socket.timeout: pass
    return s

def run(s, c, wait=0.3):
    s.sendall((c + "\n").encode())
    time.sleep(wait)
    s.settimeout(0.5 if wait >= 0.3 else 0.02)
    out = b""
    try:
        while True:
            d = s.recv(65536)
            if not d: break
            out += d
    except socket.timeout:
        pass
    return out.decode(errors="replace")

def ppm_to_png(src, dst):
    data = open(src, "rb").read()
    parts = []
    i = 0
    while len(parts) < 4:
        while data[i:i+1].isspace(): i += 1
        if data[i:i+1] == b"#":
            while data[i:i+1] != b"\n": i += 1
            continue
        j = i
        while not data[j:j+1].isspace(): j += 1
        parts.append(data[i:j]); i = j
    i += 1
    w, h = int(parts[1]), int(parts[2])
    px = data[i:i + w * h * 3]
    raw = b"".join(b"\x00" + px[y*w*3:(y+1)*w*3] for y in range(h))
    def chunk(t, d): return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xffffffff)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) \
        + chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b"")
    open(dst, "wb").write(png)

SHIFT = {'!':'1','@':'2','#':'3','$':'4','%':'5','^':'6','&':'7','*':'8','(':'9',')':'0',
         '_':'minus','+':'equal','{':'bracket_left','}':'bracket_right','|':'backslash',
         ':':'semicolon','"':'apostrophe','<':'comma','>':'dot','?':'slash','~':'grave_accent'}
PLAIN = {' ':'spc','\n':'ret','-':'minus','=':'equal','[':'bracket_left',']':'bracket_right',
         '\\':'backslash',';':'semicolon',"'":'apostrophe',',':'comma','.':'dot','/':'slash',
         '`':'grave_accent','\t':'tab'}

def keyname(ch):
    if ch.isalpha():
        return ("shift-" + ch.lower()) if ch.isupper() else ch
    if ch.isdigit(): return ch
    if ch in PLAIN: return PLAIN[ch]
    if ch in SHIFT: return "shift-" + SHIFT[ch]
    raise SystemExit("no key for %r" % ch)

def screendump(s):
    ppm = os.path.join(WORK, "shot.ppm")
    before = os.path.getmtime(ppm) if os.path.exists(ppm) else 0
    run(s, "screendump " + ppm.replace("\\", "/"), 1.0)
    for _ in range(30):
        if os.path.exists(ppm) and os.path.getmtime(ppm) > before and os.path.getsize(ppm) > 100: break
        time.sleep(0.3)
    time.sleep(0.3)
    return ppm

def main():
    op = sys.argv[1]
    os.makedirs(os.path.join(WORK, "captures"), exist_ok=True)
    s = conn()
    if op == "shot":
        dst = os.path.join(WORK, "captures", sys.argv[2] + ".png")
        ppm_to_png(screendump(s), dst)
        print(dst)
    elif op == "bootv":
        # yellow OpenBIOS screen with text on the "boot:" line (y 143..153 at 1024x768)
        for n in range(60):
            try: data = open(screendump(s), "rb").read()
            except OSError: continue
            off = len(data) - 1024 * 768 * 3
            def px(x, y):
                i = off + (y * 1024 + x) * 3
                return data[i:i+3]
            bg = px(900, 700)
            if bg[0] > 200 and bg[2] < 230:
                dark = sum(1 for y in range(143, 153) for x in range(0, 40) if px(x, y)[0] < 100)
                if dark > 20:
                    for ch in "-v\n": run(s, "sendkey " + keyname(ch) + " 80", 0.12)
                    print("sent -v after", n); return
            time.sleep(1)
        print("no boot prompt")
    elif op in ("goto", "click", "dclick"):
        x, y = int(sys.argv[2]), int(sys.argv[3])
        for _ in range(70): run(s, "mouse_move -20 -20", 0.03)
        while x > 0 or y > 0:
            dx, dy = min(8, x), min(8, y)
            run(s, "mouse_move %d %d" % (dx, dy), 0.03)
            x -= dx; y -= dy
        time.sleep(0.3)
        if op != "goto":
            for _ in range(2 if op == "dclick" else 1):
                run(s, "mouse_button 1", 0.08); run(s, "mouse_button 0", 0.08)
    elif op == "type":
        for ch in sys.argv[2].encode().decode("unicode_escape"):
            run(s, "sendkey " + keyname(ch) + " 80", 0.12)
    elif op == "key":
        for k in sys.argv[2:]:
            run(s, "sendkey " + k + " 80", 0.15)
    elif op == "cmd":
        for c in sys.argv[2:]:
            print(run(s, c, 1.0))

main()
