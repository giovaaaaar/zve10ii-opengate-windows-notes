# ZV-E10 II open gate on Windows (NTSC body) — field notes & helper scripts

Getting the **Sony ZV-E10 II (ILCE-ZVE10M2), firmware 1.02** open-gate RAM patch to
run on **Windows**, on an **NTSC body**, with a **verified real open-gate result** — plus the
helper scripts that made it work and the measurements that prove it.

![16:9 vs open gate — same scale: the open-gate 3:2 frame shows genuinely more field of view, not a stretch](examples/fov_comparison.png)

*Left: normal 16:9. Right: open gate (A6700 window), same scale — genuinely more field of view, not stretched.*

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
| **Recording** | SteadyShot/stabilization **can be changed, no problem** — just don't *toggle it repeatedly* in one session, which can reboot the camera and clear the (RAM) patch. If it reboots, just re-apply |
| **De-Squeeze Display** | The launchers also add this menu item, for **anamorphic lenses** — [what it is & how to use it](#de-squeeze-display-for-anamorphic-lenses) |
| **HDMI 3:2 output to an external monitor** | ✅ Works (Wave 3 `--hdmi32 --hdmi32-pro`) — monitor shows the full open gate in 3:2 automatically. **Connect the monitor after applying.** Bonus: with the monitor connected the open gate **survives dial Photo↔Video switches** without the usual crash |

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

## Easy app — one window, no command line (recommended)

**The simplest way to do all of this.** Double-click **[`windows/ZVE10II-Unlock.exe`](windows/ZVE10II-Unlock.exe)** —
a normal Windows program (no console window, nothing scary). One window: tick what you want, press one
button. Everything is **RAM-only**, so a cold boot (battery out ~10 s) always returns the camera to stock.

![The ZV-E10 II Unlock app — one window with USB status, options and a step-by-step guide](docs/gui.png)

It's built for someone who only uses the camera in a basic way:
- **One click to apply** everything you tick (4K Open Gate, extras, De-Squeeze…) in a single USB session —
  it even handles stacking several patches together without a cold boot in between.
- **Live USB status** with a *Refresh* button that turns **green** when the camera is ready.
- **Built-in driver setup** — it downloads and opens Zadig for you the first time and explains each step.
- **Step-by-step guide** always visible on the right, plus **?** help bubbles that appear on hover.
- **Progress bar** and a **PATCH COMPLETE** badge when it finishes.
- **English / Español** switch at the top right (it remembers your choice).

> On first launch Windows SmartScreen may say *"Windows protected your PC"*. Click **More info → Run anyway**.
> It's just because the `.exe` is unsigned.

### What you do — complete steps
1. **Cold boot:** turn the camera off, take the **battery out ~10 seconds**, put it back. (Gives a clean start.)
2. **Set USB once** so the camera never asks and won't cause errors while applying:
   on the camera **MENU → suitcase (Setup) → USB → USB Connection → Mass Storage (MSC)**.
   Then put the **top dial on VIDEO** and plug the USB cable into the PC.
3. **First time on this PC only:** press **Set up drivers** and follow Zadig (it changes a *PC* driver, not
   the camera, and is reversible).
4. Press **Refresh** — both USB-status lines should turn **green**.
5. **Choose how to record:** tick **4K Open Gate** (recommended). Using an **external HDMI monitor**?
   also tick **HDMI 3:2 monitor** (sends the full open gate over HDMI; **connect the monitor *after* applying**).
   Anamorphic lens? also tick **De-Squeeze**. Add any **Extras** you want (Card-speed 400, NR Off).
6. Press the big **APPLY**. Watch the text at the bottom: when it asks, **unplug and plug the USB cable
   back in** — do **not** turn the camera off at that moment.
7. When the bar fills and says **PATCH COMPLETE**, you're done. Use the camera on **VIDEO** as usual.

**To revert:** cold boot (battery out ~10 s). Nothing permanent is written — it's all RAM.

The app auto-detects the kits you have as sibling `kit-*` folders and routes each patch to the right one;
options whose kit is missing are greyed out. (A PowerShell version, `ZVE10II-Unlock.ps1`, and the per-patch
`.cmd` launchers are also included if you prefer them. The manual command-line recipe is further below.)

## Quick start — step by step (Windows)

**What you need:** a ZV-E10 II on **firmware 1.02**, a **USB-C data cable** (not charge-only), a
Windows PC, a memory card, and a charged battery.

**1. Download the two pieces**
- This repo (the launchers + notes).
- The open-gate kit: **https://github.com/ArcaneLantern/zve10ii-open-gate-test** (click *Code → Download ZIP*, unzip it).

**2. Set up the kit (once)**
- Open the kit's `windows` folder and double-click **`setup.cmd`** (installs Python + the needed packages). You need Python 3.10+ from python.org.

**3. Install the USB drivers with [Zadig](https://zadig.akeo.ie) (once — this is the fiddly part)**
- On the camera: **MENU → Setup → USB → USB Connection Mode → Mass Storage**. Connect it by USB.
- Open Zadig as administrator → **Options → List All Devices**.
- Pick the device **`ZV-E10M2` / USB ID `054C 0EE6`** → set the driver to **libusb-win32** → **Replace Driver**.
- Now the service device: double-click **`scripts/hold_service.py`** from this repo (set `ZVE10II_KIT` first — see the script header) — it puts the camera in service mode and holds it. While it holds, in Zadig pick **`Sony USB Device` / USB ID `054C 0336`** → set the driver to **libusbK** → **Install Driver**.
  > Two different drivers on purpose: `0EE6 → libusb-win32`, `0336 → libusbK`.

**4. Apply the open gate (every time — one click)**
- Cold boot the camera (battery out ~10 s), set **XAVC HS 4K 24p**, **dial on VIDEO**, USB in **Mass Storage**. (The cold boot can be in Photo or Video; what matters is **patching with the dial already on Video** — see the mode note below.)
- Double-click **[`windows/apply-opengate-4k.cmd`](windows/apply-opengate-4k.cmd)**. First run asks for the kit's `windows` folder path (once). It opens a second **LOG** window; wait for **“steps passed.”**

**5. Record — and don't change the dial mode**
- Keep the dial on **VIDEO**, **XAVC HS 4K 24p** (up to 100M). Record. The 3:2 clip is `3840×2560`.
- **Do NOT switch dial modes (Photo↔Video) after patching.** Switching re-initializes the video pipeline and disturbs the RAM patch → a black line appears at the bottom and recording crashes. **Patch in Video and stay in Video.** If you must switch (or the camera sleeps/reboots), just **re-apply** (one click).
- You *can* adjust **SteadyShot/stabilization** — just avoid toggling it on/off repeatedly, which can reboot the camera and clear the patch.
- **Focus works — autofocus (AF) and manual focus (MF) both operate normally** with the open gate. *Not yet fully verified:* whether sharpness is unchanged and whether every AF point works across the taller frame — but from testing so far it appears to work fine. (Only the *AI bird/insect* subject models are missing.)

**6. Revert**
- **Battery out ~10 seconds.** Everything is back to stock (it was only in RAM).

**If something goes wrong:** red screen / reboot while recording → just cold boot and try a lower
bitrate; the patch is gone after any reboot, so re-run step 4. USB not detected → unplug/replug,
or use a different (rear / USB 2.0) port. Full troubleshooting is in the sections below.

---

## De-Squeeze Display (for anamorphic lenses)

**Both one-click launchers add this**, and it's one of the most useful extras — so here's what it
is and how to use it.

**What is it for?** If you shoot with an **anamorphic lens** (or adapter), the lens *squeezes* a
wide image horizontally onto the sensor, so on the camera's screen everyone looks **tall and
thin**. **De-Squeeze Display un-squeezes the picture on the screen in real time**, so you see the
correct, natural-looking wide image **while filming** (the recorded file stays squeezed — you
de-squeeze it the same way in your editor). It's a **monitoring aid**: it changes only the live
view, not the recording.

**How to use it**
1. Apply the open gate with either launcher (both include it), or run the kit with `--dsq-menu`.
2. On the camera, go to **Menu → (Brightness Setup page) → De-Squeeze Display**.
3. Pick the ratio that matches your anamorphic lens: **1.33×, 1.5×, 1.6×, 1.7×** (for lenses
   turned 90°, the `V` options) and **2:1, 2.25:1, 2.39:1, 2.55:1**. **3:2** is the normal
   (non-anamorphic) open-gate view.
4. The live view is now un-squeezed; frame your shot normally. In post, apply the same de-squeeze.

**Notes:** it's RAM-only (gone after a cold boot) and marked *untested on the ZV-E10 II* by the
kit authors — if the item doesn't appear in your menu, nothing else is affected and the open gate
still works. No custom button is assigned in this version.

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

- [`windows/apply-opengate-4k.cmd`](windows/apply-opengate-4k.cmd) — applies the 4K open gate **+ De-Squeeze Display menu**.
- [`windows/apply-opengate-5.7k.cmd`](windows/apply-opengate-5.7k.cmd) — applies the 5.7K open gate **+ De-Squeeze Display menu**.

Both launchers use the A6700 window and also add the **De-Squeeze Display** menu item (for
anamorphic lenses; appears under *Brightness Setup* in the camera menu). All RAM-only.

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
- **In-camera playback (refined on this body):** **4K open gate (3840×2560) clips play back fine
  in-camera** — no freeze. It is only **5.7K open gate (5760×3840)** that can freeze the camera on
  in-camera playback (power switch and dial stop responding; a **battery pull** is the only recovery).
  With a clean (unpatched) camera the 3:2 clips also play fine. So on this body a playback fix would
  only be needed for 5.7K, not 4K. (No playback fix exists in this kit yet.)
- **5.7K clip-length / Proxy:** by default the 5.7K (300 Mbps) stopped after ~12 s on a V60. Turning
  **Proxy recording OFF** plus a card-speed patch fixes it. With `cardspeed400` a V60 recorded a clean
  **51 s** clip (manual stop) and with the Wave 3 **`cardspeed_off`** (fully uncapped) a clean
  **11.5 min** clip (manual stop, ~40 °C body). *Note:* both clips were stopped by hand, so the true
  duration cap of either patch was never actually hit — only that 5.7K is stable for long clips with
  Proxy OFF + a card-speed patch. Proxy ON makes 5.7K fail.
- **Dial mode matters:** patch with the **dial already on Video** (the cold boot itself can be in
  Photo or Video). Switching dial modes (Photo↔Video) *after* patching re-initializes the pipeline
  and disturbs the RAM patch → a **black line at the bottom + crash on record**. Patch in Video and
  stay in Video; after any mode switch, sleep or reboot, **re-apply**.
- **Mode-switch workaround found (new):** applying the Wave 3 **`--hdmi32 --hdmi32-pro`** patches
  **and keeping an external HDMI monitor connected** (set to clean video output) lets the open gate
  **survive drive-mode switches (Photo↔Video↔S&Q) + AF + record** with no corruption/crash on this
  body. Isolation showed: `keep-records` had no effect, `no-vdseq-panic` made it *worse* (hard freeze),
  a connected monitor **alone** only delayed the crash, but **hdmi32 + hdmi32-pro + monitor** was
  reliable. This strongly suggests the `CAM_VD_SEQUENCE` fault is tied to the **display/HDMI output
  pipeline** teardown on the mode switch. (Still RAM-only; a persistent fix would mean flashing — brick risk.)
- **Autofocus:** AF and MF both work with the open gate applied. *Not yet fully verified* whether
  sharpness is identical and whether every AF point behaves correctly over the taller frame, but it
  appears to work normally in testing.
- **Backup properties** (read-only probe, [`scripts/probe_features.py`](scripts/probe_features.py)):
  the video recording limit is **already unlocked** (13h01m) on this body. The **PAL/NTSC
  selector property (`0x01070148`) returns error 129 on read** — its backup subsystem isn't
  exposed the way the JP-body language kit expects, so **25p/50p is not a confirmed unlock here.**
- **50p / 60p open gate — tested, does NOT work.** Applied with the Variad kit's `--path50`
  (`python zve10ii_apply.py --go --firmware-shown 1.02 --hevc-only --path50`): all steps applied,
  but on hardware the live view showed **green/multicolour lines and a black bottom band, and it
  crashed on record or autofocus.** Root cause is **sensor readout speed** — the tall open-gate
  window can't be read fast enough above 24p. **24p is the only usable open-gate frame rate** on
  this body (same hardware wall as "real 5K").
- **Not possible** (code the firmware doesn't ship, or hardware): higher open-gate frame rates
  (50p/60p/120p), real 5K detail, improved histogram / waveform / Cine EI / timecode, advanced AI
  subject AF (bird/insect), IBIS, EVF, fan, CFexpress.

---

## Community PR tests (ArcaneLantern PR #12 / #13) — on real hardware

These are **unmerged community PRs** (by Maximapple, "offline-emulated"), tested here on a real
NTSC body. All RAM-only, guard intact.

**Wave 1 (PR #12):**

| Patch | Result |
|---|---|
| **`cardspeed400`** (raise card cap to ≤400 Mbps) | ✅ **Works.** With it + Proxy OFF, 5.7K (300M, 4:2:2 10-bit) recorded a clean **51 s** clip on a V60 (was ~12 s). Applies clean (`c36` READY, `c37` DONE). |
| **`xml3x2`** (3:2 NRT XML sidecar) | ❌ Applies (`X19` DONE) but **no effect** — the clip's XML still says `HEVC_3840_2160…` while the file is 3840×2560. |
| **`battpct`** (3rd-party battery %) | ➖ N/A here (a Tilta battery already reports % normally). |
| **`ddxbase`** (dead/hot-pixel fix) | ⏳ Not verified (no visible stuck pixels to test against). |

**Wave 2 (PR #13):**

| Patch | Result |
|---|---|
| **`nr-off`** (video Noise Reduction off) | ✅ **Works.** A/B (nr-off vs stock, ISO 6400→max) shows raw sensor grain + chroma noise instead of the smoothed NR look. Trade-off: more detail/post-denoise control, but heavy noise at high ISO. |
| **`brightmag`** (focus magnifier in Bright Monitoring) | ➖ **Not needed.** The Focus Magnifier already works during Bright Monitoring on the stock ZV-E10 II (either order, no patch). Apply reports `NOTHING TO DO` — the target bytes already match stock, so the patch is a no-op here (the restriction exists on other bodies, not this one). |

`cardspeed400` raises the *cap*; the 5.7K clip still records at 300 Mbps.

**Wave 3 (branch `feat/wave3-video-zve10ii`, not yet a PR):**

| Patch | Result |
|---|---|
| **`cardspeed`** (`cardspeed_off`, fully uncapped card speed) | ✅ **Works.** 5.7K recorded 11.5 min clean (manual stop). Conflicts with Wave 1 `cardspeed400` — cold boot first. (Duration-cap difference vs `cardspeed400` not actually measured — both runs were manual stops.) |
| **`--hdmi32`** (clean 3:2 pillarboxed HDMI) | ✅ **Works.** HDMI output auto-signals 3:2 and an external monitor shows it in 3:2 automatically. **Connect the monitor *after* applying** — connect it before and the HDMI handshake stays 16:9 and the open gate won't display. |
| **`--hdmi32-pro`** (Cinema OSD over the 3:2 HDMI) | ✅ **Works** with `--hdmi32`; also gives the **mode-switch workaround** above when a monitor is connected. |
| **`--hbr`** (200/300 Mbps for 4K Long-GOP) | ❌ **No effect on this body.** XAVC HS 4K 24p (the open-gate format) stays 100M max; XAVC S 4K 24p stays 100M. The 200M/280M entries that show at 60p/120p and in XAVC S-I 4K are stock, not added by hbr. Same pattern as `xml3x2`. |
| **`desqueeze-af`** (AF/tracking box bounds with de-squeeze) | ⏳ Not tested (needs an anamorphic lens). |

Also tested from the main kit and **not effective** against the mode-switch crash: **`keep-records`**
(no effect) and **`no-vdseq-panic`** (made it *worse* — hard freeze needing a battery pull). The only
thing that reliably prevents that crash here is **`--hdmi32 --hdmi32-pro` + a connected HDMI monitor**.

### Using the community extras
These subcommands live in the PR branches, **not** in the main kit. To use them:

1. Get the branch of the ArcaneLantern kit: `git fetch origin pull/12/head:wave1 && git checkout wave1`
   (or `pull/13/head:wave2` for `nr-off`), then run its `windows\setup.cmd`.
2. Double-click [`windows/apply-cardspeed400.cmd`](windows/apply-cardspeed400.cmd) or
   [`windows/apply-nr-off.cmd`](windows/apply-nr-off.cmd) from this repo. On first run they ask once
   for that branch-kit's `windows` folder path (saved separately from the open-gate launchers).

These are experimental community patches — RAM-only, revert with a cold boot.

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

---

## Keywords

Sony ZV-E10 II open gate · ZV-E10M2 / ILCE-ZVE10M2 open gate hack · ZVE10II 3:2 full-sensor
video · open gate 3840×2560 · 5.7K open gate 5760×3840 · Sony APS-C open gate · firmware 1.02
mod · BIONZ XR open gate · open gate on **Windows** · Zadig + libusb / libusbK Sony service mode ·
Sony-PMCA-RE · NTSC body 25p/50p question · A6700 open gate window · real vs stretched open gate ·
XAVC HS 4K 24p · Sony vlogging camera hack · mirrorless filmmaking · ArcaneLantern ZV-E10 II kit.
