"""Hold the ZV-E10 II in service mode (054C:0336) with periodic harmless keep-alive reads, so
it does NOT auto-revert to mass storage before Zadig can assign the 0336 a driver. Read-only: it
only switches to service mode and reads the device descriptor as keep-alive; it never
authenticates and never writes. Exits when the device detaches (what happens when Zadig replaces
the driver) or after the time limit. Needs ZVE10II_KIT set (see _kitpath.py)."""
import sys
import time
from _kitpath import load_kit

c, service = load_kit()
HOLD_SECONDS = 150


def get_service_handle(session):
    last = None
    for _ in range(4):
        try:
            return service.connect(session)
        except Exception as e:  # the MSC stage is flaky on Windows libusb-win32
            last = e
            time.sleep(1.5)
    raise last


with c.Session("hold_service", test="CT6") as session:
    inner = get_service_handle(session)
    dev = inner.backend.dev    # the pyusb device for 0336
    print("\n==================================================================")
    print(">>> CAMERA HELD IN SERVICE MODE (054C:0336).")
    print(">>> Assign Zadig now: 0336 -> libusbK (do NOT power the camera off).")
    print(">>> This process exits by itself once Zadig installs the driver.")
    print("==================================================================\n")
    sys.stdout.flush()
    for i in range(HOLD_SECONDS):
        try:
            dev.ctrl_transfer(0x80, 0x06, 0x0100, 0, 18)   # GET_DESCRIPTOR(device): harmless keep-alive
        except Exception as e:
            print(">>> Device detached (Zadig took it, or it reset): %s" % e)
            break
        if i % 5 == 0:
            print("service alive, ~%ds left ... Zadig the 0336 -> libusbK" % (HOLD_SECONDS - i))
            sys.stdout.flush()
        time.sleep(1)
    print(">>> Hold finished.")
