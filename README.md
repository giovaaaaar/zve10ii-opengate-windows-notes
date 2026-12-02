# ZV-E10 II open gate on Windows (NTSC body) — field notes & helper scripts

Getting the **Sony ZV-E10 II (ILCE-ZVE10M2), firmware 1.02** open-gate RAM patch to
run on **Windows**, on an **NTSC body**, with a **verified real open-gate result** — plus the
helper scripts that made it work and the measurements that prove it.

> **This is a documentation + tooling repo, not a kit.** The actual open-gate patch is
> [ArcaneLantern's kit](https://github.com/ArcaneLantern/zve10ii-open-gate-test) (and the
> others credited below). Nothing from those kits and **no Sony firmware** is redistributed
> here. You bring your own copy of the kit; these notes and scripts get it working on Windows.

> **Disclaimer.** Not affiliated with or endorsed by Sony. Everything here is RAM-only
> (a cold boot — battery out ~10 s — reverts the camera to stock). Unofficial; **use entirely
> at your own risk** (possible malfunction, overheating, lost clips, loss of warranty). See
> [DISCLAIMER.md](DISCLAIMER.md).

---

## TL;DR — what works on this body

| Result | Status |
|---|---|
| **4K open gate, 3840×2560, real extra field of view** | ✅ Works, up to **100M 4:2:2** |
| **5.7K open gate, 5760×3840** | ✅ Records (up to **300M 4:2:2 10-bit** on a V60, short clips) — but it is an **upscale** of the ~4336×2438 video front-end, **not true 5K detail** |
| **Which sensor window** | Use the **A6700 window** (`--a6700-window` / `W5`). The default `ogsq32` window is **rejected by this body's sensor** and produces a stretched 16:9, not real open gate |
| **Recording** | Keep **SteadyShot/stabilization fixed** before recording — toggling it with the patch applied crashes the camera |

### Verified real, not stretched
Frames pulled from two clips of the same locked-off scene (open gate vs normal 16:9), compared
by zero-mean normalized cross-correlation:

```
REAL   (16:9 fits 1:1 inside the 3:2, extra FOV):  NCC = 0.982
STRETCH(3:2 is 16:9 scaled vertically):            NCC = 0.925
```

REAL wins decisively → the A6700 window gives **genuine extra sensor field of view**. See
[`examples/fov_comparison.png`](examples/fov_comparison.png).

---

## The hard part: USB connection on Windows

The kits are proven on macOS/Linux (native libusb). The **Windows path (Zadig + libusb) was the
unsolved part.** What finally worked on Windows 11:

1. **Two different Zadig drivers** (this was the key):
   - Camera / mass-storage device **`054C:0EE6` → `libusb-win32`**
   - Service-mode device **`054C:0336` → `libusbK`**
   - (libusbK on 0EE6 breaks the MSC/SCSI stage; libusb-win32 on 0336 makes auth unreliable. They must be different.)
2. **The run must start from a fresh Mass-Storage state and do its own MSC→service switch.**
   Authenticating against a camera already sitting in service mode (stale) fails. The camera
   auto-reverts from service to MSC after a few idle seconds.
3. The `054C:0336` device only appears while in service mode. Use
   [`scripts/hold_service.py`](scripts/hold_service.py) to hold the camera in service mode
   (keep-alive) long enough to assign it the libusbK driver in Zadig.

Diagnostic finding: the `StartSenser`/`StopSenser` vendor control-OUT transfers **STALL
(Pipe error)** on Windows libusb, but the kit swallows that and the bulk authentication still
completes — so that stall is **not** the blocker (see [`scripts/diag_auth.py`](scripts/diag_auth.py)).

---

## The working recipe (this NTSC body, Windows)

Using [ArcaneLantern's kit](https://github.com/ArcaneLantern/zve10ii-open-gate-test):

**4K open gate (recommended — real detail):**
```
zve10m2_apply.py apply --a6700-window
```
then on the camera: **XAVC HS 4K, 24p, up to 100M 4:2:2**, SteadyShot fixed, record.

**5.7K open gate (bigger container, upscaled detail):**
```
zve10m2_apply.py apply57 --a6700-window
```
Cold boot between `apply` and `apply57` (they conflict). V60 cards are at their limit at 300M —
long clips may drop; lower the bitrate or use a V90 for long takes.

**Revert:** cold boot (battery out ~10 s).

### One-click (Windows)
Instead of typing commands, double-click a ready-made launcher in
[`windows/`](windows/):

- [`windows/apply-opengate-4k.cmd`](windows/apply-opengate-4k.cmd) — applies the 4K open gate.
- [`windows/apply-opengate-5.7k.cmd`](windows/apply-opengate-5.7k.cmd) — applies the 5.7K open gate.

On first run they ask once for the path to the ArcaneLantern kit's `windows` folder
(download the kit and run its `setup.cmd` + Zadig drivers first), remember it, and from then on
apply the open gate with a double-click. They auto-answer the kit's `1.02` / `YES` prompts after a
confirmation. RAM-only; revert with a cold boot.

---

## Findings on this body

- **Sensor window:** the exact-3:2 `ogsq32` window is **rejected** (→ stretch). The **A6700
  window is accepted** (→ real open gate; geometry ~2.4% too tall, trivially fixed in post).
- **Crash cause:** the red-screen `CAM_VD_SEQUENCE` crashes at REC were tied to the rejected
  window + state, **not purely bitrate**. With the A6700 window, 100M 4:2:2 (4K) and 300M
  4:2:2 10-bit (5.7K) both record.
- **5.7K is an upscale** (not more real detail than 4K). Real video readout ≈ 4K on this body;
  the full 26 MP sensor is photo-only.
- **Backup properties** (read-only probe, [`scripts/probe_features.py`](scripts/probe_features.py)):
  the video recording limit is **already unlocked** (13h01m) on this body. The **PAL/NTSC
  selector property (`0x01070148`) returns error 129 on read** — its backup subsystem isn't
  exposed the way the JP-body language kit expects, so **25p/50p is not a confirmed unlock here.**
- **Not possible** (code the firmware doesn't ship, or hardware): improved histogram / waveform /
  Cine EI / timecode, advanced AI subject AF (bird/insect), IBIS, EVF, fan, CFexpress.

---

## Scripts

All read-only or RAM-only. They import the kit's transport at runtime — set `ZVE10II_KIT` to
the kit's `windows/tools/camera_tests` folder first (see each script's header).

| Script | What it does |
|---|---|
| [`scripts/switch_to_service.py`](scripts/switch_to_service.py) | Switch the camera to service mode and leave it there (no auth, no write) so you can Zadig the `0336` device |
| [`scripts/hold_service.py`](scripts/hold_service.py) | Hold the camera in service mode with keep-alive so Zadig has time to assign libusbK to `0336` |
| [`scripts/probe_features.py`](scripts/probe_features.py) | Read-only probe of backup properties (what's tweakable on your body) |
| [`scripts/compare_stretch_vs_real.py`](scripts/compare_stretch_vs_real.py) | Decide REAL open gate vs vertical stretch from two frames, by cross-correlation |
| [`scripts/diag_auth.py`](scripts/diag_auth.py) | Diagnostic: step-by-step service authentication (shows the StartSenser stall) |

---

## Credits — the projects this builds on

Huge thanks to the people who did the real reverse engineering. **This repo only documents and
links; it does not copy their code.**

- **[ArcaneLantern/zve10ii-open-gate-test](https://github.com/ArcaneLantern/zve10ii-open-gate-test)** — the ZV-E10 II open-gate kit used here (GPL-3.0).
- **[ArcaneLantern/a6700-open-gate-test](https://github.com/ArcaneLantern/a6700-open-gate-test)** — the A6700 kit it is based on (and the `--a6700-window` design that works on this body).
- **[VariadAgency/zve10ii-open-gate-test](https://github.com/VariadAgency/zve10ii-open-gate-test)** — independent HEVC-only fork (first to confirm 4K 24p on hardware).
- **[ma1co/Sony-PMCA-RE](https://github.com/ma1co/Sony-PMCA-RE)** — the USB service-mode transport the kits vendor.
- **[jaluma/zv-e10ii-language-unlock](https://github.com/jaluma/zv-e10ii-language-unlock)** — backup-property / language unlock kit (used here for the read-only probe).

## License

The scripts and documentation in this repo are MIT (see [LICENSE](LICENSE)). The upstream kits
have their own licenses (ArcaneLantern is GPL-3.0) — go to their repos for their code.
