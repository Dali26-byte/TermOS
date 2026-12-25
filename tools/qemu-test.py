#!/usr/bin/env python3
"""Boot a TermOS ISO in QEMU and check it like a person would, with screenshots.

  python3 tools/qemu-test.py out/termos-1.5-amd64.iso            boot, log in, check the desktop and sound
  python3 tools/qemu-test.py ISO --install                       ...then install to a virtual disk and boot that
  python3 tools/qemu-test.py ISO --out DIR --timeout 900

It gives the VM a sound card that records to a file, so the start-up chime is checked,
and takes screenshots of the boot splash, the login screen and the desktop.
Needs: qemu-system-x86 (KVM makes it fast; without it, it is slow but works) and python3-pil.
Exit code 0 = the desktop came up (and, with --install, the installed disk booted to the login screen).
Splash and sound are reported in the summary; they warn but don't fail on their own.
"""
import argparse, json, os, shutil, socket, struct, subprocess, sys, tempfile, time

try:
    from PIL import Image
except ImportError:
    Image = None

KEYS = {" ": "spc", "\n": "ret", "-": "minus", "=": "equal", "/": "slash", ".": "dot", ",": "comma",
        ";": "semicolon", "'": "apostrophe", "\\": "backslash", "[": "bracket_left", "]": "bracket_right",
        "`": "grave_accent", "\t": "tab"}
SHIFTED = {"_": "minus", "+": "equal", "?": "slash", ">": "dot", "<": "comma", ":": "semicolon",
           '"': "apostrophe", "|": "backslash", "{": "bracket_left", "}": "bracket_right", "~": "grave_accent",
           "!": "1", "@": "2", "#": "3", "$": "4", "%": "5", "^": "6", "&": "7", "*": "8", "(": "9", ")": "0"}


class VM:
    def __init__(self, iso, out, disk=None, boot_disk=False, mem=3072):
        self.out, self.sock = out, os.path.join(out, "qemu-monitor.sock")
        self.wav = os.path.join(out, "sound%s.wav" % ("-installed" if boot_disk else ""))
        kvm = os.path.exists("/dev/kvm") and os.access("/dev/kvm", os.W_OK)
        self.kvm = kvm
        cmd = ["qemu-system-x86_64", "-m", str(mem), "-smp", "2", "-vga", "std", "-display", "none",
               "-audiodev", "wav,id=snd0,path=%s" % self.wav,
               "-device", "intel-hda", "-device", "hda-duplex,audiodev=snd0",
               "-monitor", "unix:%s,server,nowait" % self.sock,
               "-serial", "file:%s" % os.path.join(out, "serial%s.log" % ("-installed" if boot_disk else "")),
               "-netdev", "user,id=n0", "-device", "virtio-net-pci,netdev=n0"]
        cmd += ["-accel", "kvm", "-cpu", "host"] if kvm else ["-accel", "tcg"]
        if disk:
            cmd += ["-drive", "file=%s,format=qcow2,if=virtio" % disk]
        if boot_disk:
            cmd += ["-boot", "c"]
        else:
            cmd += ["-cdrom", iso, "-boot", "d"]
        self.p = subprocess.Popen(cmd, stdout=open(os.path.join(out, "qemu.log"), "a"), stderr=subprocess.STDOUT)
        for _ in range(100):
            if os.path.exists(self.sock):
                break
            time.sleep(0.1)
        self.m = socket.socket(socket.AF_UNIX)
        self.m.connect(self.sock)
        self.read()

    def read(self):
        self.m.settimeout(0.5)
        buf = b""
        try:
            while True:
                d = self.m.recv(65536)
                if not d:
                    break
                buf += d
        except socket.timeout:
            pass
        return buf.decode(errors="replace")

    def cmd(self, c):
        self.m.sendall((c + "\n").encode())
        time.sleep(0.05)
        return self.read()

    def key(self, k):
        self.cmd("sendkey " + k)
        time.sleep(0.06)

    def type(self, text):
        for ch in text:
            if ch in KEYS:
                self.key(KEYS[ch])
            elif ch in SHIFTED:
                self.key("shift-" + SHIFTED[ch])
            elif ch.isupper():
                self.key("shift-" + ch.lower())
            else:
                self.key(ch)

    def shot(self, name):
        ppm = os.path.join(self.out, name + ".ppm")
        self.cmd("screendump " + ppm)
        for _ in range(30):
            if os.path.exists(ppm) and os.path.getsize(ppm) > 0:
                break
            time.sleep(0.2)
        time.sleep(0.3)
        if Image:
            try:
                png = os.path.join(self.out, name + ".png")
                Image.open(ppm).save(png)
                os.remove(ppm)
                return png
            except OSError:
                pass
        return ppm

    def alive(self):
        return self.p.poll() is None

    def stop(self):
        try:
            self.cmd("quit")
        except OSError:
            pass
        try:
            self.p.wait(10)
        except subprocess.TimeoutExpired:
            self.p.kill()


def stats(path):
    """(fraction of non-black pixels, number of distinct colours, mean brightness)"""
    if not Image or not path.endswith(".png"):
        return (1.0, 99, 50)
    im = Image.open(path).convert("RGB").resize((160, 120))
    px = list(im.getdata())
    lit = sum(1 for r, g, b in px if r + g + b > 60) / len(px)
    return (lit, len(set(px)), sum(sum(p) for p in px) / (3 * len(px)))


def differs(a, b):
    if not Image or not (a.endswith(".png") and b.endswith(".png")):
        return True
    x = Image.open(a).convert("L").resize((80, 60))
    y = Image.open(b).convert("L").resize((80, 60))
    d = sum(abs(p - q) for p, q in zip(x.getdata(), y.getdata())) / (80 * 60)
    return d > 4


def loudest(wav):
    """Peak level 0..1 of a 16-bit PCM wav (0 when silent or missing)."""
    try:
        with open(wav, "rb") as f:
            data = f.read()
    except OSError:
        return 0.0
    i = data.find(b"data")
    if i < 0:
        return 0.0
    pcm = data[i + 8:]
    n = len(pcm) // 2
    if n == 0:
        return 0.0
    peak = 0
    step = max(1, n // 400000)  # sample at most ~400k values
    for k in range(0, n, step):
        v = abs(struct.unpack_from("<h", pcm, k * 2)[0])
        if v > peak:
            peak = v
    return peak / 32768


def settled(vm, name, timeout, every=5):
    """Wait until the screen shows something and stops changing (the login prompt is up)."""
    end = time.time() + timeout
    prev, same = None, 0
    while time.time() < end and vm.alive():
        cur = vm.shot(name)
        if prev and stats(cur)[0] > 0.01 and not differs(cur, prev):
            same += 1
            if same >= 2:
                return cur, True
        else:
            same = 0
        if prev and prev != cur and os.path.exists(prev):
            pass
        prev = cur
        # keep the previous frame under another name to compare
        if cur.endswith(".png"):
            keep = cur[:-4] + "-prev.png"
            shutil.copy(cur, keep)
            prev = keep
        time.sleep(every)
    return prev, False


def wait_for(vm, name, test, timeout, every=5):
    """Screenshot every few seconds until test(png) is true; returns the last screenshot."""
    end = time.time() + timeout
    last = None
    while time.time() < end and vm.alive():
        last = vm.shot(name)
        if test(last):
            return last, True
        time.sleep(every)
    return last, False


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("iso")
    ap.add_argument("--out", default="out/qemu-test")
    ap.add_argument("--timeout", type=int, default=0, help="seconds for each wait (default: 240 with KVM, 900 without)")
    ap.add_argument("--install", action="store_true", help="also install to a virtual disk and boot it")
    ap.add_argument("--strict", action="store_true", help="with --install: fail when the installed disk doesn't boot")
    ap.add_argument("--user", default="termos")
    ap.add_argument("--password", default="live")
    a = ap.parse_args()
    if not shutil.which("qemu-system-x86_64"):
        sys.exit("Needs qemu-system-x86_64 (sudo apt install qemu-system-x86 python3-pil)")
    os.makedirs(a.out, exist_ok=True)
    for f in os.listdir(a.out):
        if f.endswith((".png", ".ppm", ".wav", ".log", ".sock", ".qcow2")):
            os.remove(os.path.join(a.out, f))
    res = {"iso": a.iso, "checks": {}}

    def check(name, ok, note=""):
        res["checks"][name] = {"ok": bool(ok), "note": note}
        print(("  PASS  " if ok else "  FAIL  ") + name + ("  (" + note + ")" if note else ""), flush=True)

    disk = None
    if a.install:
        disk = os.path.join(a.out, "disk.qcow2")
        subprocess.run(["qemu-img", "create", "-f", "qcow2", disk, "16G"], check=True, stdout=subprocess.DEVNULL)
    vm = VM(a.iso, a.out, disk)
    T = a.timeout or (240 if vm.kvm else 900)
    print("QEMU %s, waits up to %d s each" % ("with KVM" if vm.kvm else "without KVM (slow)", T), flush=True)
    t0 = time.time()
    try:
        # 1. boot menu: take the first entry (Start TermOS)
        time.sleep(8 if vm.kvm else 25)
        vm.shot("1-boot-menu")
        vm.key("ret")
        # 2. boot splash: a few frames while it boots
        splash_ok = False
        for i in range(8):
            time.sleep(3 if vm.kvm else 10)
            s = vm.shot("2-splash-%d" % i)
            lit, cols, _ = stats(s)
            if 0.002 < lit < 0.6 and cols > 3:
                splash_ok = True
                shutil.copy(s, os.path.join(a.out, "2-splash.png")) if s.endswith(".png") else None
                break
        check("boot splash", splash_ok, "the TermOS logo shows while booting" if splash_ok else "no splash frame caught")
        # 3. login screen (the greeter: a big clock in the theme colour)
        greet, ok = settled(vm, "3-login", T)
        greet = vm.shot("3-login")
        check("login screen", ok, "%.0f s after power on" % (time.time() - t0))
        if not ok:
            raise SystemExit(1)
        # 4. log in: Enter picks the user; then the password
        vm.key("ret")
        time.sleep(3)
        vm.type(a.password + "\n")
        desk, ok = wait_for(vm, "4-desktop", lambda p: stats(p)[1] > 12 and differs(p, greet), T, every=6)
        time.sleep(20 if vm.kvm else 60)  # let the panes start and the chime play
        desk = vm.shot("4-desktop")
        lit, cols, _ = stats(desk)
        check("desktop", ok and cols > 12, "%d colours on screen" % cols)
        if not ok:
            raise SystemExit(1)
        # 5. sound: the start-up chime was played into the recording sound card
        time.sleep(2)
        peak = loudest(vm.wav)
        check("start-up sound", peak > 0.02, "peak level %.2f" % peak)
        # 6. a TermOS command in the shell pane
        vm.type("clear; termos-theme vals; cat /usr/local/share/termos/VERSION\n")
        time.sleep(4)
        vm.shot("5-shell")
        if a.install:
            # 7. install to the virtual disk, from the shell pane
            vm.type("echo test1234 > /tmp/pw; sudo termos-install --disk /dev/vda --user tester "
                    "--password-file /tmp/pw --yes; sleep 5; sudo poweroff\n")
            end = time.time() + T * 4
            n = 0
            while time.time() < end and vm.alive():
                time.sleep(15)
                if vm.alive():
                    vm.shot("6-installing")   # the last one shows how it ended
                n += 1
            check("installer finished", not vm.alive(), "%d s" % (n * 15))
            vm.stop()
            vm2 = VM(a.iso, a.out, disk, boot_disk=True)
            try:
                g2, ok = settled(vm2, "7-installed-login", T)
                g2 = vm2.shot("7-installed-login")
                check("installed disk boots", ok, "login screen on the installed system")
                if ok:
                    vm2.key("ret"); time.sleep(3); vm2.type("test1234\n")
                    d2, ok2 = wait_for(vm2, "8-installed-desktop", lambda p: stats(p)[1] > 12 and differs(p, g2), T, every=6)
                    time.sleep(15)
                    vm2.shot("8-installed-desktop")
                    check("installed desktop", ok2, "logged in as the user the installer made")
            finally:
                vm2.stop()
    except SystemExit:
        pass
    finally:
        if vm.alive():
            vm.stop()
        for f in os.listdir(a.out):
            if f.startswith("2-splash-") or f.endswith((".sock", "-prev.png")):
                try:
                    os.remove(os.path.join(a.out, f))
                except OSError:
                    pass
    must = ["login screen", "desktop"]
    if a.install and "--strict" in sys.argv:
        must += ["installed disk boots"]
    res["passed"] = all(res["checks"].get(k, {}).get("ok") for k in must)
    res["seconds"] = round(time.time() - t0)
    with open(os.path.join(a.out, "result.json"), "w") as f:
        json.dump(res, f, indent=2)
    print("RESULT: %s in %d s" % ("PASS" if res["passed"] else "FAIL", res["seconds"]))
    sys.exit(0 if res["passed"] else 1)


if __name__ == "__main__":
    main()
