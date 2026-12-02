"""Diagnostic: run the senser authentication step by step and log every packet, to see where it
fails (or succeeds) on Windows. Read-only: it performs only the auth handshake, writes nothing.
On this body it shows StartSenser/StopSenser (vendor control-OUT) stalling while the bulk auth
still completes. Needs ZVE10II_KIT set."""
from _kitpath import load_kit

c, service = load_kit()
from pmca.usb.sony import SonySenserAuthDevice  # noqa: E402

with c.Session("diag_auth", test="CT6") as session:
    inner = service.connect(session)
    print("service usb id: %04x:%04x" % inner.getId())
    auth = SonySenserAuthDevice(inner)

    orig = auth._sendAuthPacket

    def logged(cmd, data=b""):
        try:
            ret, d = orig(cmd, data)
            print("   _sendAuthPacket(cmd=%d) -> ret=%d, %d bytes" % (cmd, ret, len(d)))
            return ret, d
        except Exception as e:
            print("   _sendAuthPacket(cmd=%d) -> EXC %r" % (cmd, e))
            raise
    auth._sendAuthPacket = logged

    print("\n-- start() (StartSenser; its failure is normally swallowed) --")
    auth.start()
    print("\n-- authenticate() step by step --")
    try:
        auth.authenticate()
        print("\n>>> AUTH OK <<<")
    except Exception as e:
        print("\n>>> AUTH FAILED: %r" % e)
    finally:
        auth.stop()
