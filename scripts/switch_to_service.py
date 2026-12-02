"""Switch the ZV-E10 II to service mode and leave it there (no authentication, no stop
request), so the 054C:0336 service device stays present long enough to assign it a driver with
Zadig. Read-only: only the mode-switch command is sent; no library is written, no camera memory
is changed. Needs ZVE10II_KIT set (see _kitpath.py)."""
from _kitpath import load_kit

c, service = load_kit()

with c.Session("switch_only", test="CT6") as session:
    try:
        service.connect(session)   # MSC -> service-mode switch, opens 0336, NO auth
        print("\n>>> Camera is now in SERVICE mode (054C:0336). Not authenticated, nothing written.")
        print(">>> Now assign Zadig: 0336 -> libusbK, WITHOUT powering the camera off.")
    except c.StopTest as e:
        print("\n>>> Camera is in service mode (054C:0336), kit reported: %s" % e)
        print(">>> You can still Zadig the 0336 device now.")
