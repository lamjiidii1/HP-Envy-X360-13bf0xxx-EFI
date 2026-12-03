# OpenMac — HP Envy x360 13-bf0xxx (i7-1250U) OpenCore EFI

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="media/info_dark.png">
    <source media="(prefers-color-scheme: light)" srcset="media/info_light.png">
    <img src="media/info_light.png" alt="macOS Sequoia running on the HP ENVY x360 13-bf0xxx: About This Mac, Desktop and System Information" width="900">
  </picture>
</p>

<p align="center">
  <em>macOS Sequoia 15.8.2 on the HP ENVY x360 13-bf0xxx — 2880×1800 OLED at
  HiDPI “Looks like 1440 × 900”, Metal 2, native Wi-Fi.</em>
</p>

A reproducible OpenCore EFI for macOS Tahoe and Sequoia on the **HP ENVY x360
2-in-1 13-bf0xxx** (Alder Lake-U, Iris Xe `8086:46AA`, 2880×1800 OLED), built
around WhateverXe.

This repository is the result of auditing the machine's previous EFI, auditing
several public Xe-LP hackintosh EFIs, and rebuilding the configuration from
scratch with every payload pinned and hashed.

> **Status:** the machine dual-boots **macOS Sequoia 15.8.2 (24H232, Darwin
> 24.6.0)** and **macOS 26 Tahoe**. The default build targets Tahoe:
> WhateverXe 0.8.0-adlp-r2 (selected 0.8.7 fixes on the validated 0.8.0 fork)
> with IntelHybridCores 0.3.1, `ctrsmt=off`, WhateverXe Graphics 0.4.1
> (`AppleIntelTGLCompat` 0.8.0) and the `AirportItlwm` 2.4.1 Tahoe build.
> Tahoe 26 boots to the desktop with this EFI. `build/EFI-safe` is the previous
> 0.8.0-adlp build without the scheduler, and `--no-ihc` reproduces it. The
> Sequoia configuration is built from the same tree with
> `--gpu hp-adlp-edp --wifi airportitlwm-sequoia` and pairs with WhateverXe
> Graphics 0.3.1; the 0.8.0-adlp base is also verified on 15.8.2, but
> IntelHybridCores is Tahoe-only. Unmodified upstream WhateverXe
> 0.7.0 and 0.8.0 — although they support Sequoia/Tahoe and no longer need a
> build-matched MMIO constant — cannot drive this panel: they reject this
> machine's VBT with `Status::Conflict` and the VBT carries
> `panel_type = 0xFF`, so there is no panel record to work from. The fork's
> `-wex-adlp-edp` mode exists to drive exactly that configuration, and the
> `wex080-adlp` / `adlp-port` variants port it onto 0.8.0. Evidence and the
> reasoning are in [docs/03-graphics.md](docs/03-graphics.md#why-the-fork-is-still-required).
> The extra kexts and the published binaries are documented in
> [docs/15-kexts-and-releases.md](docs/15-kexts-and-releases.md).
>
> On Sequoia 15.8.2 (24H232) the 0.6.0 build selects a different MMIO
> routine, so the Tahoe patch is inert. The same class of build-matched check
> exists there: the ninth Sequoia guard comparison expects `E8 71 CB 02 00` at
> `_IOProtectCacheMode+0xCA`, but 24H232 has `E8 A1 CB 02 00`. Building the
> 0.6.0 variant (`--gpu hp-adlp-edp`) applies that one-byte constant change to
> the **built** kext; the payload in `efi/variants` stays the published
> `197da23b…` binary. Both 0.8.0-adlp variants (`wex080-adlp`, `adlp-port`)
> resolve MMIO dynamically and need no byte patch on either OS.
> `scripts/macos/patch-wex-sequoia-mmio.sh` can repair a stick in place after a
> macOS update. Graphics 0.4.1 already ships the fixed Metal (`impostor.dylib`)
> and VA (`TGLVA`) shims; `scripts/macos/patch-mtl-impostor.sh` and
> `scripts/macos/patch-va-tglva.sh` remain for a rollback to Graphics 0.3.1,
> whose shims accept only build 24H32 (this machine is 24H232).
>
> **Boot-tested on 15.8.2 from this repository (2026-11-03 / 0.8.0 verified
> 2026-11-07). The default `build/EFI` was boot-tested on Tahoe 26.7.1
> (2026-12-03):** WhateverXe r2, IntelHybridCores `state 1`, 10 physical cores,
> XE-PM active, and no WEX errors or GPU resets. The built stick boots to the
> desktop with either the 0.6.0 Sequoia build or a WhateverXe 0.8.0-adlp
> image. On the 0.8.0-adlp builds, MMIO is
> resolved dynamically (`TGLMMIOStrongUCRouted = Yes`) without binary patching.
> `IntelAccelerator` is present, `VRAM (Dynamic, Max)` is 1536 MB and
> `system_profiler` reports **Metal 2**. The internal 2880×1800 OLED is online
> at **Looks like 1440 × 900** HiDPI. The remaining known limits are Metal 2
> (not Metal 3) and the GPU's internal "Intel(R) TGL Unknown" name. Runtime
> shader compilation **works** through the OS-native AIR converter; the
> `XeCompilerAdapter` sandbox denials in the log are expected and harmless.
> The Battery pane, ControlCenter archive crashes and App Store HEIC hang are
> **fixed** by the Metal and VA shims included in Graphics 0.4.1 (first
> verified 2026-11-04/05 as the 0.4.0 shims). Two GPU
> resets were logged while App Store previews first loaded; that is being
> watched separately. The desktop itself is GPU-composited. See
> [docs/03-graphics.md](docs/03-graphics.md#heichevc-decode-and-the-tglva-guard)
> and
> [docs/08-troubleshooting.md](docs/08-troubleshooting.md#app-store-hangs-on-screenshots-or-quick-look-tglva-guard).

## Status: what works

Tested on this exact unit unless marked otherwise. "Untested" means no attempt
was made — it is not a claim that the feature fails.

### Working

| Area | Notes |
|---|---|
| Boot and install | OpenCore 1.0.8, macOS 26 Tahoe (default) and Sequoia 15.8.2 (24H232) |
| CPU | 2 P-cores + 8 E-cores / 12 threads, XCPM 400–4700 MHz; IntelHybridCores reports the real 10-core P/E topology and the Activity Monitor labels |
| Graphics | Internal 2880×1800 OLED, HiDPI **Looks like 1440×900**, Metal 2, hardware HEVC/HEIC decode |
| Wi-Fi | Intel AX211 via `AirportItlwm` 2.4.1 (Tahoe default) or 2.4.0 (Sequoia build), native menu |
| Bluetooth | Intel AX211 via `IntelBluetoothFirmware` |
| USB | USB-A and USB-C data; USB-C charging |
| Trackpad | I2C precision trackpad, full gestures (`VoodooI2C` + `VoodooI2CHID`) |
| Touchscreen | Intel THC panel via `ITHC.kext` + `VoodooI2CHID`; works on the undamaged half of this unit (the glass is cracked on the left). `-ithcoff` disables it |
| Keyboard | Works, including brightness keys (`BrightnessKeys`) and audio volume keys (F5/F6/F7) |
| Internal speakers | Stereo speakers fully working via Cirrus Logic **CS35L41** dual smart amps (`CirrusAudioFixup` 1.2.1 + `VoodooI2C` 2.9.2, layout-id 13) |
| Audio out / Switching | 3.5 mm combo jack, USB-C audio, and automatic speaker-to-headphone switching |
| Internal microphone | Dual digital DMIC array working via Intel cAVS 2.5 DSP ([`TGLDmic`](https://github.com/lamjiidii1/TGLDmic) 0.6.0 with signed `sof-adl.ri` + HAL driver) |
| Battery | Charge/percentage/health and the Battery settings pane (after the `impostor.dylib` fix) |
| App Store / Quick Look | HEIC/HEVC previews and screenshots work (after the `TGLVA` fix) |
| Power management | XCPM P-states, `balanced`/`battery`/`performance` profiles, EPP 96, timer coalescing, NVMe L1SS, Bluetooth idle-suspend |

### Not working

| Area | Cause | Status |
|---|---|---|
| **Camera** | The camera sits behind the Intel **Alder Lake Imaging Signal Processor** (`8086:465d`, IPU6) with a MIPI sensor. macOS has no IPU6/MIPI camera driver, and it is not a USB UVC device, so there is no fallback. | Not attempted; owner does not need it |
| **microSD card reader** | Realtek **RTS5288** PCIe SD UHC-I controller (`10ec:5228`) has no macOS driver. | Not attempted; not tested physically |
| **Sleep / wake** | HP firmware limit: the machine enters sleep but never wakes ("Sleep Wake failure in EFI"). Sleep is disabled rather than faked. | Known limit, see [docs/06](docs/06-usb-acpi-power.md#sleep--known-broken-on-this-platform) |

### Untested / partial

| Area | Notes |
|---|---|
| HDMI / external display | No cable test was recorded; USB-C video output is also untested |
| Thunderbolt / USB4 | The USB-C ports work as USB and for charging; Thunderbolt/USB4 alt modes are untested |
| Sensors | CPU temperature/voltage are exposed by `SMCProcessor`; fan RPM and board sensors are not (no `SMCSuperIO`), and the ambient-light stub is not a real sensor |
| Fingerprint / IR login | No fingerprint reader appears in the macOS USB/I2C inventory, and Windows Hello IR is unavailable for the same IPU6 reason as the camera. Not tested |

### Two numbers that look wrong but are not

- **`1,88 GHz`** in About This Mac is the invariant TSC (CPUID leaf 0x15:
  38.4 MHz × 98 / 2 = 1881.6 MHz), not the core clock. OpenCore 1.0.8 has no
  key for it, and changing it would break timekeeping. The CPU really runs
  400–4700 MHz; see [docs/08](docs/08-troubleshooting.md#cpu-speed-display-shows-188-ghz).
- **`2 Cores, 12 Threads`** in Geekbench belongs to the `--no-ihc` fallback,
  where CpuTopologyRebuild's SMT spoof is active. The shipped IHC image reports
  `hw.physicalcpu = 10` (2 P + 8 E) with 12 threads. All 12 threads are online
  and SMBIOS reports 10 physical cores; see
  [docs/14](docs/14-measurements.md#5-hybrid-topology-depends-on-the-scheduler-build).

## Hardware

| Component | Model |
|---|---|
| Laptop | HP ENVY x360 2-in-1 Laptop 13-bf0xxx |
| Board | HP 8A28 (21.49), BIOS F.35 (2025-11-17) |
| CPU | Intel Core i7-1250U, 2P + 8E / 12 threads |
| iGPU | Intel Iris Xe (Alder Lake-UP4 GT2), `8086:46AA`, rev 0x0c |
| Panel | 2880×1800 OLED, eDP |
| RAM | 16 GB LPDDR5 (soldered) |
| Storage | SK hynix BC901 HFS512GEJ9X108N, 512 GB NVMe |
| Wi-Fi / BT | Intel AX211 CNVi, `8086:51F0` |
| Audio | ALC245 over Intel SST (`8086:51CC`) + CS35L41 amplifiers |
| Card reader | Realtek RTS5288 (`10ec:5228`) |
| OS | macOS 26 Tahoe (default build) and macOS Sequoia 15.8.2 (24H232); OpenCore 1.0.8 |
| SMBIOS | `MacBookPro16,2` (existing activation identity preserved) |

## Repository layout

```
efi/base/                 OpenCore 1.0.8, 13 ACPI tables, common kexts, resources
drivers/ithc/             ITHC source, BSD-2-Clause license, reproducible build script
efi/variants/gpu-adlp-port/       WhateverXe 0.8.0-adlp-r2 (default; selected 0.8.7 fixes)
efi/variants/gpu-wex080-adlp/     WhateverXe 0.8.0 + adlp-edp (previous validated default)
efi/variants/ihc/                 IntelHybridCores 0.3.1 (P/E scheduler, Tahoe only, default)
efi/variants/gpu-wex087/          WhateverXe 0.8.7 upstream (control experiment)
efi/variants/gpu-hp-adlp-edp/     WhateverXe 0.6.0 + adlp-edp patches (proven Sequoia pairing)
efi/variants/gpu-wex070/          WhateverXe 0.7.0 upstream (control experiment)
efi/variants/wifi-airportitlwm-tahoe/ AirportItlwm 2.4.1, Tahoe build (native menu, default)
efi/variants/wifi-airportitlwm/   AirportItlwm 2.4.0, Sequoia build (native menu)
efi/variants/wifi-itlwm/          itlwm 2.3.0 + HeliPort (fallback)
scripts/build_efi.py      assembles an EFI, injects private identity
scripts/verify_efi.py     structural and payload checks for a built EFI
scripts/payload_inventory.py      regenerates audit/payloads.tsv
scripts/macos/patch-wex-tahoe-mmio.sh   repairs the 26.7.2 MMIO-UC signature
                                        (Tahoe history; not used on Sequoia)
scripts/macos/patch-wex-sequoia-mmio.sh repairs the 15.8.2 (24H232) signature
scripts/macos/patch-mtl-impostor.sh      installs the 0.4.x impostor.dylib
                                        (needed only after a 0.3.1 rollback)
scripts/macos/patch-va-tglva.sh         installs the 0.4.x TGLVA shim
                                        (needed only after a 0.3.1 rollback)
scripts/macos/test-metal-runtime-compile.sh  proves on-demand Metal compilation
                                        works despite XeCompilerAdapter denials
scripts/macos/metal-archive-workaround.plist  Metal archive agent (experiment)
scripts/macos/install-metal-archive-workaround.sh  installs/removes that agent
scripts/macos/check-metal-env.sh         verifies the agent and GUI environment
scripts/macos/openmac-diag.sh            continuous per-user diagnostics collector
scripts/macos/post-install-check.sh      one-shot CPU/GPU/display/battery report
scripts/macos/power-profile.sh           apply balanced/battery/performance pmset profiles
scripts/macos/install-power-daemon.sh    re-apply the power profile at every boot
scripts/macos/install-power-tuning.sh    timer coalescing + EPP at every boot
scripts/macos/power-now.sh               live battery watts and projected runtime
scripts/macos/power-audit.sh             measure CPU package power and XCPM state
scripts/macos/battery-watch.sh           real discharge watts and projected runtime
scripts/macos/battery-cap-compare.sh     cap-off run vs the recorded balanced baseline
scripts/macos/install-boot-capture.sh    black-screen boot capture daemon
scripts/macos/restore-opencode-migration.sh  restore chat + repo on macOS
scripts/migrate-to-macos.sh              build the Linux → macOS migration bundle
measure_power.command     double-click launcher for the battery drain monitor
scripts/measure_power.sh  pure-bash real-time power telemetry (no Python)
docs/                     hardware, audit, graphics, Wi-Fi, audio, install, bring-up, measurements
audit/                    reference matrix, config diff, log analysis, payload hashes
private/                  identity.example.plist (committed), identity.plist (ignored)
```

## Quick start

```sh
# 1. Put your own activation values in a private file (never committed).
cp private/identity.example.plist private/identity.plist
$EDITOR private/identity.plist

# 2. Build the default EFI (WhateverXe 0.8.0-adlp-r2 + IntelHybridCores +
#    AirportItlwm 2.4.1 Tahoe).
make build
make verify

# 3. Copy build/EFI to the ESP of the disk or USB stick you boot from.
#    Back up the existing EFI first. See docs/07-install.md.
```

Other combinations:

```sh
./scripts/build_efi.py --gpu hp-adlp-edp --wifi airportitlwm-sequoia \
  --out build/EFI-sequoia                   # Sequoia 15.8.2 pairing
./scripts/build_efi.py --gpu wex080-adlp --no-ihc \
  --out build/EFI-safe                      # previous default, no P/E scheduler
./scripts/build_efi.py --gpu wex087 --out build/EFI-wex087         # upstream 0.8.7 control
./scripts/build_efi.py --gpu wex070 --out build/EFI-wex070         # upstream 0.7.0 control
./scripts/build_efi.py --wifi itlwm --out build/EFI-itlwm
./scripts/build_efi.py --debug --out build/EFI-debug           # -v, debug=0x100
```

| Build | GPU driver | Wi-Fi | When to use |
|---|---|---|---|
| `build/EFI` (default) | WhateverXe 0.8.0-adlp-r2 + IntelHybridCores 0.3.1 | AirportItlwm 2.4.1 (Tahoe) | macOS 26 default; ported media/VDEnc/heap-depth/texture-copy/scheduler/recovery fixes, real P/E scheduling, dynamic MMIO without binary patching |
| `build/EFI-safe` (`--no-ihc`) | WhateverXe 0.8.0 + adlp-edp | AirportItlwm 2.4.1 (Tahoe) | Previous validated default; use it to tell an r2/IHC regression from a pre-existing one |
| `build/EFI-sequoia` | WhateverXe 0.6.0 + adlp-edp | AirportItlwm 2.4.0 (Sequoia) | macOS 15.8.2; proven pairing with Graphics 0.3.1 (24H232 MMIO patch applied at build time) |
| `build/EFI-itlwm` | WhateverXe 0.8.0-adlp-r2 + IntelHybridCores | itlwm + HeliPort | Fallback if AirportItlwm does not attach |
| `build/EFI-wex087` | WhateverXe 0.8.7 upstream | AirportItlwm 2.4.1 (Tahoe) | Control experiment; no fork arguments, needs Graphics 0.4.6 |
| `build/EFI-wex070` | WhateverXe 0.7.0 | AirportItlwm 2.4.1 (Tahoe) | Control experiment; needs Graphics 0.4.0 and is expected to leave the internal panel dark |
| `build/EFI-debug` | WhateverXe 0.8.0-adlp-r2 + IntelHybridCores | AirportItlwm 2.4.1 (Tahoe) | Verbose boot and kernel logging while debugging |

## From zero to a working install

The complete checklist — prerequisites, expected output, failure modes and
rollback — is [docs/13-bring-up.md](docs/13-bring-up.md). This is the short
version.

1. **Clone and create your identity.** Never reuse another machine's values.

   ```sh
   git clone https://github.com/lamjiidii1/OpenMac.git
   cd OpenMac
   cp private/identity.example.plist private/identity.plist
   $EDITOR private/identity.plist      # serial, MLB, UUID, ROM
   ```

2. **Build and verify.** `make build` assembles `build/EFI` and runs the
   structural checks; it fails on a blank SMBIOS identity.

   ```sh
   make build && make verify
   ```

3. **Prepare the boot medium.** Create the macOS installer USB, then copy
   `build/EFI` to its EFI System Partition. Back up any EFI you replace.
   The expected layout is `EFI/BOOT/BOOTx64.efi` and `EFI/OC/OpenCore.efi`.
   On an existing install, patch the EFI the machine actually boots from — on
   this unit that is the USB stick, not `disk0s1` (the HP/Windows ESP).

4. **Set the BIOS.** Secure Boot and Fast Boot off, VT-d on, DVMT at the HP
   default, no RAID. Record the BIOS version; a VBT change can break eDP.

5. **Install macOS** with the OpenCore picker, then complete the first boot
   checks in [docs/13 §6](docs/13-bring-up.md#6-first-boot-checks):
   WhateverXe/Compat **0.8.0/0.8.0** (`adlp-port`, default; `wex080-adlp`
   without IHC) or **0.6.0/0.6.0** (`hp-adlp-edp`, Sequoia), real CPU name,
   10 cores / 12 threads, panel at **Looks like 1440 × 900**, Metal 2,
   `TGLMMIOStrongUCRouted = Yes` on 0.8.0, or `TGLSequoiaMMIOGuard`
   entry 19 = `01` on the 0.6.0 Sequoia build. With IHC also check
   `debug.hc_stat` = `state 1` and `hw.physicalcpu` = `10`.

6. **Install the matching userspace package**: WhateverXe Graphics **0.4.1**
   for any 0.8.0-adlp build, or **0.3.1** for the Sequoia `hp-adlp-edp`
   pairing (never 0.3.2/0.4.0), then restart. The default build resolves MMIO
   dynamically; a `hp-adlp-edp` build already carries the 24H232 constant, and
   an older stick can be repaired with
   `scripts/macos/patch-wex-sequoia-mmio.sh`.

7. **Apply the post-install fixes** in the table below, in order.

### Post-install fixes

These are the problems that appear only after acceleration works.

| Symptom | Fix | Why |
|---|---|---|
| **Battery** pane crashes System Settings; ControlCenter crash-loops | Already fixed in Graphics 0.4.1; `patch-mtl-impostor.sh` only after a 0.3.1 rollback | The 0.3.1 Metal archive shim only enables on build 24H32; this install is 24H232 |
| **App Store** hangs on screenshots/Quick Look; HEIC previews spin | Already fixed in Graphics 0.4.1; `patch-va-tglva.sh` only after a 0.3.1 rollback | The 0.3.1 VA shim also gates on 24H32, so HEIC/HEVC decode never starts |
| Safari video freezes or Metal archive errors | `sudo bash scripts/macos/install-metal-archive-workaround.sh` (optional) | Same build-gate class |
| Hot, laggy normal use | HiDPI mode + fixed shims + power profile | 1× mode redraws 5.2 MP; a thrashing shim burns CPU |

The `1,88 GHz` line in About This Mac is not a bug and has no fix: it is the
invariant TSC, not the core clock. See **Two numbers that look wrong** above.

The scripts back up what they replace. The patch scripts support `--status`
and `--rollback`; the daemon installer supports `--uninstall`; the MMIO
repair supports `--dry-run`. Full reasoning is in
[docs/03](docs/03-graphics.md), [docs/06](docs/06-usb-acpi-power.md) and
[docs/08](docs/08-troubleshooting.md).

## Power, battery and thermals

The HP firmware gives macOS no fan control, so the reliable levers are XCPM
low power mode, the display mode and the idle timers.

| Profile | Battery | AC |
|---|---|---|
| `balanced` (default) | `lowpowermode 1` (cap), display sleep 5 s, TCP keepalive off | `lowpowermode 0` (uncapped), display sleep 10 s |
| `battery` | capped | also capped, display sleep 5 s |
| `performance` | uncapped | uncapped |

Apply once (it is source-aware, so macOS uses the battery values when
unplugged and the AC values when plugged in):

```sh
sudo bash scripts/macos/power-profile.sh balanced
```

To re-assert it at every boot — the battery menu's **Low Power Mode** toggle
writes the same key — install the daemon:

```sh
sudo bash scripts/macos/install-power-daemon.sh balanced
```

Measured on 2026-11-05 (AC, all-core): package power falls from **19.9 W to
10.3 W** with the cap, and sustained clock from about 3.6 GHz to 1.8 GHz.

Measured on 2026-11-07 (on battery, `balanced`, reading a PDF at 1440×900
with no background apps): **7.93 W average**, 10.51 W peak, **~6 h projected**
over 14 minutes (77 % → 74 %). That is the realistic document-reading figure;
the 1:51 projection seen under the agent UI was load, not the hardware. Full
method and caveats: [docs/14 §4](docs/14-measurements.md#4-battery-life-a-clean-run-and-why-load-dominates).

The same session with `lowpowermode 0` drew **11.74 W (+48 %)** and cut the
normalised full-charge runtime from **8.0 h to 5.4 h (−33 %)**. Keep the cap
for reading, not just for compiles; the orange icon is doing real work.

The orange battery icon **is** Low Power Mode; on battery it is expected, and
turning it off removes the cap (more heat, faster drain). Measure real runtime
with `bash scripts/macos/battery-watch.sh`; do not trust a benchmark taken
under the OpenCode desktop, whose helper and renderer keep about two cores
busy. Numbers and caveats:
[docs/06 § Measured effect](docs/06-usb-acpi-power.md#measured-effect-2026-11-05).

Two idle levers are independent of the cap and of `pmset`:

- the shipped WhateverXe kext defaults XE-PM to **EPP 96** (`-wex-pm`), which
  measured **−0.75 W** mean package at idle with no turbo loss
  (3828 → 3819 MHz) and about 2 % less sustained clock;
- a boot daemon widens timer coalescing (max 10 ms; tier-1 20 ms), measured
  **−0.7 to −1.6 W**.

Together they measured **−0.86 W** mean (the effects overlap). Install the
daemon; `power-now.sh` prints live draw without root:

```sh
sudo bash scripts/macos/install-power-tuning.sh
bash scripts/macos/power-now.sh --once
```

Details and the NVMe L1SS / Bluetooth idle changes:
[docs/06 § Idle power](docs/06-usb-acpi-power.md#idle-power-timers-epp-and-device-idle-2026-11-12).

## Graphics history: Sequoia and Tahoe

The original Tahoe 26.7.2 install never got past the first display modeset: the
accelerator probed and the panel was detected, but the first frame flip was
refused and WindowServer fell back to a virtual display. The trail is in
[docs/03-graphics.md](docs/03-graphics.md) and
[audit/log-analysis.md](audit/log-analysis.md) §9.2. That history is why the
Sequoia install became the reference; the `wex080-adlp` / `adlp-port` ports
below now also boot Tahoe 26.

On 2026-11-02 upstream released WhateverXe 0.7.0, which supports Sequoia
15.8.x, no longer requires an exact OS build match for MMIO, and claims
internal eDP for Alder Lake-H/P/U. 0.8.0 followed on 2026-11-07 with Raptor
Lake-U and fixes, but no change to this panel path. Neither release makes the
fork unnecessary, for two reasons checked by compiling the parsers and feeding
them this machine's real VBT:

- upstream's VBT parser returns `Status::Conflict` on the duplicate DDI 1
  child, so it keeps no ports at all;
- this panel is described with `panel_type = 0xFF` ("select by PnP id"), so
  even a parsed table yields no `panel` record for the upstream eDP path.

The fork handles both: `-wex-adlp-edp` parses with first-child-wins and adds
Combo A as a **fixed DP** output. That is the path the same-model reference
used to reach a working panel and Metal on Tahoe 26.7.1, and it is still the
only path that gets this panel past detection. 0.7.0 therefore ships on the
stick as `EFI-wex070` for a control experiment, not as the default. That rebase
has since been done: the `wex080-adlp` port below applies both behaviours to
0.8.0. Unmodified upstream 0.7.0/0.8.0 still cannot drive this panel. Details:
[docs/03 § 0.8.0](docs/03-graphics.md#upstream-whateverxe-080-2026-11-07-does-not-change-this).

### WhateverXe 0.8.0 port (`wex080-adlp`, `adlp-port`)

In November 2026, WhateverXe 0.8.0 was released by upstream introducing native
dynamic MMIO resolution (`TGLMMIOStrongUCRouted = Yes`), which removes the need
for kernel byte comparisons and binary patches across macOS updates.

The `adlp-edp` patchset was ported to 0.8.0 (`wex080-adlp`) with an essential
fix for Alder Lake: upstream 0.8.0 introduced automatic DP-alt Type-C port
enumeration in Display 13. On the HP Envy VBT (which defines Thunderbolt 4 /
USB-C ports on DDIs 3–6), this populated speculative Type-C routes that caused
internal eDP link training to be skipped (`selected() & 0x78` non-zero), resulting
in `FB0: Resources allocation failed (0xe00002bc)` and a black screen. Masking
speculative Type-C routes during panel bringup (`board.dp &= ~0x78U; board.typeC = 0;`)
restores Combo A link training and brings up the 2880×1800 OLED panel cleanly.

The port is binary compatible with WhateverXe Graphics 0.4.1
(`AppleIntelTGLCompat` 0.8.0 ABI; Graphics 0.3.1 remains the rollback pair).
The 0.8.0-adlp base was verified live on Sequoia 15.8.2 (24H232), and the
0.8.0 + Graphics 0.4.1 pair was verified on Tahoe 26.7.1 (25G241) on
2026-12-03: full Metal 2 acceleration, internal OLED at HiDPI, no WEX errors
and no GPU resets.

### WhateverXe 0.8.0-adlp-r2 (default)

r2 keeps the whole 0.8.0 panel route and ports only the independent upstream
0.8.1–0.8.7 kernel fixes that are useful on this GPU: ADL-P media/VCS routing,
the WebKit VA pixel-transfer dependency, Gen12 AVC VDEnc conversion, heap
texture depth resolve, texture-copy ordering, scheduler backpressure, and
single-stamp Blit recovery. The 0.8.4 display/IRQ rewrite, DSC and link-training
changes, DC6/PLL, DSI and the activation ABI were deliberately excluded.

The default EFI also includes IntelHybridCores 0.3.1 with `ctrsmt=off`, which
reports the real 2P + 8E topology (`hw.physicalcpu = 10`, `nperflevels = 2`)
and adds the Activity Monitor P/E labels. It is Tahoe-only; the 0.8.0-adlp
base remains the Sequoia route. Build `--no-ihc` for the previous default.
The full change list, verification commands, release assets and rollback
matrix are in [docs/15-kexts-and-releases.md](docs/15-kexts-and-releases.md).

## What changed compared with the previous EFI

The old EFI was not broken by its configuration: its graphics settings are
functionally identical to the working same-model reference. The rebuild fixes
provenance and removes dead weight, but the driver stack is the real variable.

- Rebuilt from OpenCore 1.0.8 release binaries (the old `ResetNvramEntry.efi`
  did not match any official 1.0.8 build).
- Added `SSDT-USB-Reset.aml` and `SSDT-USBW.aml`; the 12 ACPI tables present at
  the time now match the same-model reference byte-for-byte (except cosmetic
  OEM IDs in `SSDT-EC.aml`). A later `SSDT-HP-MICMUTE.aml` for the microphone
  mute key brings the total to 13.
- Removed the 13 disabled sample `Kernel/Patch` entries, the two disabled
  `ReservedMemory` entries, OpenCore's sample tools/entries, and
  `-vi2c-force-polling` (the touchpad works without extra polling).
- Removed the inert `rps-control` device property; kept the proven
  `framebuffer-stolenmem 0000c003` + `-igfxdvmt` pair for the 60 MB DVMT BIOS.
- Kext order now follows the reference: Lilu → AMFIPass → WhateverXe → …
- `WhateverGreen.kext` is gone entirely (it must never be enabled next to
  WhateverXe).
- Wi-Fi is a build-time choice; both stacks are pinned instead of carrying one
  permanent choice.
- Identity is injected at build time from `private/identity.plist`.

Full reasoning: [docs/02-audit.md](docs/02-audit.md) and
[docs/10-provenance.md](docs/10-provenance.md).

## Documentation

| Document | Contents |
|---|---|
| [docs/01-hardware.md](docs/01-hardware.md) | Hardware inventory and how it was collected |
| [docs/02-audit.md](docs/02-audit.md) | Old EFI audit, reference-repo audit, config diff |
| [docs/03-graphics.md](docs/03-graphics.md) | Current Sequoia state, VBT/parser evidence, Tahoe history |
| [docs/04-wifi-bluetooth.md](docs/04-wifi-bluetooth.md) | Both Wi-Fi variants, Bluetooth |
| [docs/05-audio.md](docs/05-audio.md) | ALC245 layout 13, CS35L41 dual smart amplifiers, Intel cAVS DMIC internal microphone, controls and LEDs |
| [docs/06-usb-acpi-power.md](docs/06-usb-acpi-power.md) | USB map, ACPI tables, power management |
| [docs/07-install.md](docs/07-install.md) | Backup, build, install, upgrade, rollback |
| [docs/08-troubleshooting.md](docs/08-troubleshooting.md) | Symptom → cause → action |
| [docs/09-test-plan.md](docs/09-test-plan.md) | Ordered hardware test checklist |
| [docs/10-provenance.md](docs/10-provenance.md) | Versions, hashes, sources, modifications |
| [docs/11-diagnostics.md](docs/11-diagnostics.md) | Continuous collector: install, schedules, output, privacy, uninstall |
| [docs/12-moving-to-macos.md](docs/12-moving-to-macos.md) | Move the chat, credentials, repository and OpenCode binary to macOS |
| [docs/13-bring-up.md](docs/13-bring-up.md) | End-to-end: clone → build → install → post-install fixes → verification |
| [docs/14-measurements.md](docs/14-measurements.md) | Power, thermal, Geekbench and battery numbers with their caveats |
| [docs/15-kexts-and-releases.md](docs/15-kexts-and-releases.md) | WhateverXe port, IntelHybridCores, published releases and rollback |

Official references (OpenCore `Configuration.pdf`, the Dortania install and
ACPI guides, upstream driver documentation) are listed in
[docs/10-provenance.md §9](docs/10-provenance.md#9-reference-standards). Where
a public EFI disagreed with them, the official documentation was followed and
the deviation is recorded in the audit.

## Credits

- [b00t0x](https://github.com/b00t0x) — WhateverXe, WhateverXe Graphics,
  AppleIntelTGLCompat, CpuTopologyRebuild, AMFIPass Mod.
- [retropineaple/whateverxe-hp-envy-x360](https://github.com/retropineaple/whateverxe-hp-envy-x360)
  — the same laptop model, the working adlp-edp kext, ACPI set and fix notes.
- [acidanthera](https://github.com/acidanthera) — OpenCore, Lilu, VirtualSMC,
  AppleALC, NVMeFix, RestrictEvents, BrightnessKeys, VoodooPS2.
- [OpenIntelWireless](https://github.com/OpenIntelWireless) — itlwm,
  AirportItlwm, IntelBluetoothFirmware, HeliPort.
- [laobamac](https://github.com/laobamac) — SimpleHDA and the
  `AirportItlwm-Sequoia` / `AirportItlwm-Tahoe` builds used here, which
  upstream does not release.
- [hoaugtr/CirrusAudioFixup](https://github.com/hoaugtr/CirrusAudioFixup) and
  [labrouss/TGLDmic](https://github.com/labrouss/TGLDmic) — CS35L41 amplifier
  and internal-microphone drivers, forked under `lamjiidii1`.
- [VoodooI2C](https://github.com/VoodooI2C), [USBToolBox](https://github.com/USBToolBox),
  [HoRNDIS](https://github.com/jwise/HoRNDIS), [corpnewt](https://github.com/corpnewt).
- [JulioNectar/Hackintosh-XPS13Plus-IrisXe-Tahoe](https://github.com/JulioNectar/Hackintosh-XPS13Plus-IrisXe-Tahoe),
  [labrouss/EliteBook840G8](https://github.com/labrouss/EliteBook840G8),
  [danyyok/Dell-Latitude-7420-EFI](https://github.com/danyyok/Dell-Latitude-7420-EFI),
  [daddyc00l69/Honor-MagicBook-WhateverXe-Hackintosh](https://github.com/daddyc00l69/Honor-MagicBook-WhateverXe-Hackintosh)
  — audited references; no files are copied from them except where noted in
  [docs/10-provenance.md](docs/10-provenance.md).
- [dwiwinarno911/opencore-msi-tigerlake-irisxe](https://github.com/dwiwinarno911/opencore-msi-tigerlake-irisxe)
  — first public report of WhateverXe Metal on 15.8.2 (24H232) on Tiger Lake.
  The Sequoia MMIO constant diagnosis and the Metal archive workaround are
  adapted from that repository; see [docs/10-provenance.md](docs/10-provenance.md).

## License

The documentation, scripts and configuration in this repository are released
under the MIT license (see `LICENSE`). Kexts, OpenCore binaries and Apple
payloads keep their own licenses — see `NOTICE.md` and
[docs/10-provenance.md](docs/10-provenance.md).
