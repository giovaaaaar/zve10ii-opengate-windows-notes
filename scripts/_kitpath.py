"""Shared setup: locate the ArcaneLantern kit's transport and put it on sys.path.

Set the ZVE10II_KIT environment variable to the kit's camera_tests folder, e.g.:
  set ZVE10II_KIT=C:\\path\\to\\zve10ii-open-gate-test\\windows\\tools\\camera_tests
(That kit is NOT included here — clone it from
 https://github.com/ArcaneLantern/zve10ii-open-gate-test and bring your own.)
"""
import os
import sys
from pathlib import Path


def load_kit():
    kit = os.environ.get("ZVE10II_KIT")
    if not kit:
        sys.exit("Set ZVE10II_KIT to the kit's windows\\tools\\camera_tests folder. "
                 "See scripts/_kitpath.py.")
    KIT = Path(kit)
    CT6 = KIT / "CT6_memory_read_check"
    CT1 = KIT / "CT1_usb_first_contact"
    if not CT1.is_dir() or not CT6.is_dir():
        sys.exit("ZVE10II_KIT does not look right (no CT1_usb_first_contact / "
                 "CT6_memory_read_check under %s)" % KIT)
    for p in (CT1, CT6, CT6 / "helper", CT6 / "helper_zve10m2"):
        if str(p) not in sys.path:
            sys.path.insert(0, str(p))
    import ct1_common as c              # noqa: E402
    import ct1_stage2_service as service  # noqa: E402
    c.use_pmca()
    return c, service
