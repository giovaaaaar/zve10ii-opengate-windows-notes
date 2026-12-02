"""Read-only probe of the ZV-E10 II backup properties (what is tweakable on your body), reusing
the working ArcaneLantern transport. Only BACKUP_READ (bk r) is sent: nothing is written.
Property addresses are from jaluma/zv-e10ii-language-unlock. Needs ZVE10II_KIT set."""
from _kitpath import load_kit

c, service = load_kit()
from pmca.usb.sony import SonySenserAuthDevice, SonySenserDevice, SonySenserCamera  # noqa: E402


def rd(cam, addr, n=1):
    out = []
    for o in range(n):
        try:
            out.append(bytes(cam.readBackup(addr + o)))
        except Exception as e:
            out.append(("ERR:%s" % e).encode())
    return out


with c.Session("probe_features", test="CT6") as session:
    inner = service.connect(session)
    auth = SonySenserAuthDevice(inner)
    auth.start()
    auth.authenticate()
    cam = SonySenserCamera(SonySenserDevice(inner))
    try:
        print("\n================= BACKUP PROPERTIES (read-only) =================")

        def first(v):
            return v[0][0] if v and isinstance(v[0], bytes) and v[0][:3] != b"ERR" and len(v[0]) else None

        def show(label, addr, n, interp=None):
            vals = rd(cam, addr, n)
            hexs = " ".join(v.hex() if isinstance(v, bytes) and not v.startswith(b"ERR") else v.decode(errors="replace") for v in vals)
            line = "%-28s @0x%08x: %s" % (label, addr, hexs)
            if interp:
                line += "   -> " + interp(vals)
            print(line)

        show("PAL/NTSC selector", 0x01070148, 1,
             lambda v: ("HIDDEN (unlockable -> 25p/50p)" if first(v) == 0 else "ALREADY VISIBLE" if first(v) == 1 else "not readable (err) on this body"))
        show("Video rec limit (h,m,s)", 0x003C0373, 3,
             lambda v: ("stock 29m50s" if [first([v[0]]), first([v[1]]), first([v[2]])] == [0, 0x1d, 0x32] else "already unlimited/modified: " + " ".join(str(first([x])) for x in v)))
        show("4K rec limit (LE16 s)", 0x003C04B6, 2,
             lambda v: "2c01=300s(5min), ff7f=max")
        show("USB app installer", 0x01640001, 1,
             lambda v: "(no effect on ZV-E10 II)")
        print("--- info ---")
        show("modelName", 0x003E0005, 16)
        print("================================================================\n")
    finally:
        auth.stop()
