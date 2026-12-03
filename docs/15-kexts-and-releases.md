# 15 — WhateverXe port, IntelHybridCores, and published builds

The shipped EFI contains two kexts that are not plain upstream releases:

| Kext | Version | Source | Shipped in |
|---|---|---|---|
| `WhateverXe.kext` | 0.8.0 (adlp-port r2) | [lamjiidii1/WhateverXe](https://github.com/lamjiidii1/WhateverXe) `main` = `port/upstream-select` @ `baf38b4` | `build/EFI` (default) |
| `IntelHybridCores.kext` | 0.3.1 (labels) | [lamjiidii1/IntelHybridCores](https://github.com/lamjiidii1/IntelHybridCores) `main` = `port/tahoe-labels` @ `041dcdd` | `build/EFI` (default) |

Both are also published as GitHub releases with the exact binaries that were
booted on this machine. The rest of this page records what changed, what was
left out, and how to reproduce or roll back.

## 1. Shipped images

| Image | How to build | Contents | Use |
|---|---|---|---|
| `build/EFI` | `make build` (default) | `adlp-port` WhateverXe + IntelHybridCores 0.3.1 + `ctrsmt=off`, AirportItlwm 2.4.1 | Tahoe daily driver |
| `build/EFI-safe` | `./scripts/build_efi.py --gpu wex080-adlp --no-ihc --out build/EFI-safe --force` | the previous default: `wex080-adlp` WhateverXe (`a84472e2…`), no IHC, no `ctrsmt` | one-command A/B and recovery |
| `build/EFI-sequoia` | `./scripts/build_efi.py --gpu hp-adlp-edp --wifi airportitlwm-sequoia --out build/EFI-sequoia --force` | WhateverXe 0.6.0 + adlp-edp, Graphics 0.3.1 pairing | Sequoia 15.8.2 |
| `build/EFI-wex087` | `./scripts/build_efi.py --gpu wex087 --out build/EFI-wex087 --force` | upstream WhateverXe 0.8.7, no fork arguments | control experiment |

`build/EFI` and `build/EFI-safe` use the same userspace package, WhateverXe
Graphics 0.4.1 (`AppleIntelTGLCompat` 0.8.0). No userspace reinstall is needed
when switching between them.

`--no-ihc` is the only switch for the scheduler. `--intelhybridcores` is still
accepted as a hidden alias so older command lines keep working; it is no longer
required.

## 2. WhateverXe 0.8.0-adlp r2

The base is the validated 0.8.0 fork that already drives this machine's panel:

- dynamic MMIO resolution, no build-matched binary patch;
- `firstWins` VBT parsing and the fixed Combo A DP route (`-wex-adlp-edp`);
- Type-C route masking during Display 13 bring-up;
- `-wex-mtl-poshfix` and `-wex-flip-dedupe`;
- XE-PM with HWP-unit cap conversion and EPP 96 (`-wex-pm`).

r2 adds selected changes from upstream 0.8.1–0.8.7 that are independent of the
display rewrite and useful on this GPU:

| Ported change | Runtime proof |
|---|---|
| Primary ADL-P media contexts routed to the fused physical VCS instance | no error, `TGLVDEncReady = Yes` |
| Physical VCS acknowledged before selecting another engine | no VCS timeout |
| WebKit VA pixel-transfer dependency allowed | `TGL…` transfer path stays up |
| Gen12 AVC VDEnc packet conversion, scoped to the Media context finalizer | `TGLVDEncReady = Yes` |
| Heap texture depth resolve from `ResourceInfoEntry` | `TGLHeapDepthResolveReady = Yes` |
| Deferred render submitted before texture-copy decoding | `TGLBlitCopyReplayReady = Yes` |
| Scheduler backpressure for the 512-entry per-stamp queue | `TGLSchedulerPushWaitReady = Yes` |
| Single-stamp Blit recovery after a successful reset | `TGLRecoverySinglePassReady = Yes` |

The accelerator also reports `TGLAcceleratorAdmissionReady = Yes`. The
remaining `TGL…Ready = No` properties (`CompletionConstAlternative`,
`ContextCacheIndirect`, `GSYNCDisable`, `RPCSFullSlice`, `SameTailRestore`,
`SubmitHistory`) come from the 0.8.0 fork's optional donor patches and are not
touched by r2.

### Deliberately not ported

Merging all of 0.8.7 would have replaced the working display route. The
following were left out for that reason:

- the 0.8.4 mobile display and IRQ rewrite;
- eDP DSC handoff and DP link-training changes;
- display IRQ-well resume;
- TGL DC6/PLL work;
- MIPI DSI;
- the graphics activation ABI change.

Upstream 0.8.7 is *not* the shipped base. It is available as the separate
`wex087` control build and as the `upstream/0.8.7-pm` branch in the fork (0.8.7
plus XE-PM). Neither has been validated on this panel.

### Compatibility

- The 0.8.0 base is verified on Sequoia 15.8.2 (24H232) and on Tahoe 26.7.1
  (25G241).
- r2 is verified on Tahoe 26.7.1 (25G241). It has not been boot-tested on
  Sequoia. Each r2 hook validates its instruction bytes before patching and
  disables itself on a mismatch, so a Sequoia mismatch degrades to the 0.8.0
  behaviour rather than patching the wrong code.
- The kext deliberately keeps `CFBundleVersion = 0.8.0` and
  `OSBundleCompatibleVersion = 0.8.0` so it pairs with the installed Graphics
  0.4.1 package.

### Verify on the running system

```sh
ioreg -l -w0 | grep -E '"TGL[A-Za-z]*Ready"'
sysctl debug.xepm
```

Expect the six ported hooks above plus `debug.xepm.epp: 96`, `cst: 1`,
`route: 1`. A missing `TGL…Ready` property means the booted kext is not r2.

## 3. IntelHybridCores 0.3.1 (labels)

IntelHybridCores gives the kernel the real P/E topology and applies the
scheduler QoS preference Apple Silicon uses: background work prefers E-cores,
the foreground app prefers P-cores. The fork adds the Activity Monitor
`Performance` / `Efficiency` labels even when `hw.perflevel1` is absent.

Observed on this machine (i7-1250U, 2P + 8E) with the shipped image:

```text
debug.hc_stat: state 1 strict-ok smt mode 2 P 0xf E 0xff0 ...
debug.hc_log:  CPUs: P 0xf E 0xff0
debug.hc_smt:  1
debug.hc_perf: 2
hw.physicalcpu: 10
hw.logicalcpu:  12
hw.nperflevels: 2
```

### Requirements

- macOS **26.7.x** (`xnu-12377`). This build declares Tahoe as both minimum
  and maximum kernel and refuses Sequoia, whose xnu layout is different.
- Lilu 1.6.4 or newer, loaded immediately before it. `build_efi.py` inserts it
  after Lilu.
- **CpuTopologyRebuild disabled, or `ctrsmt=off`.** With CpuTopologyRebuild's
  default mapping the E-cores become SMT siblings of the P-cores,
  IntelHybridCores sees the wrong topology, and `debug.hc_stat` reports
  `state 6`. The build adds `ctrsmt=off` whenever IHC is included.

### Reading `debug.hc_stat`

| Value | Meaning |
|---|---|
| `1` | hooked and scheduling; the `P 0x…` / `E 0x…` masks are the real affinity sets |
| `6` | topology check failed; check `debug.hc_log` and remove CpuTopologyRebuild or add `ctrsmt=off` |
| `N` (for example `hc_stat=600`) | occupancy sampler mode: reports busy P/E cores over time; reset with `sysctl -w debug.hc_stat=0` |

Other knobs: `debug.hc_mode` (2 = strict P/E preference), `debug.hc_tput`
(throughput mode, off by default), `debug.hc_perf`, `debug.hc_power`,
`debug.hc_smt`.

### Verify

```sh
sysctl debug.hc_stat debug.hc_log
sysctl hw.physicalcpu hw.logicalcpu hw.nperflevels
kmutil showloaded | grep -i intelhybridcores
```

`hw.physicalcpu` is `10` with IHC. Without IHC the machine falls back to
CpuTopologyRebuild's `hw.physicalcpu = 2` SMT spoof; both report 12 logical
CPUs.

### Sequoia status

The 0.3.1 release is **Tahoe-only**. It cannot be made to work on Sequoia by a
boot argument: the offsets are derived from xnu-12377, and the bundle version
gate rejects the older kernel. A Sequoia port would need its own xnu offset
set and a separate test pass; it is not part of this release.

## 4. Tahoe and Sequoia support

| Component | Tahoe 26.7.x | Sequoia 15.8.x |
|---|---|---|
| WhateverXe `adlp-port` (0.8.0 base + r2 hooks) | verified 26.7.1 | 0.8.0 base verified on 15.8.2; r2 hooks byte-gated, not boot-tested |
| WhateverXe `wex080-adlp` (previous default) | verified 26.7.1 | verified 15.8.2 |
| WhateverXe 0.6.0 `adlp-edp` | not the target | verified 15.8.2 with Graphics 0.3.1 |
| IntelHybridCores 0.3.1 | verified 26.7.1 | **not supported** |

BIOS F.35 is the reference. A BIOS or VBT change can break the eDP route
regardless of kext version; see [03-graphics.md](03-graphics.md).

## 5. Published releases

| Repository | Tag | Asset | SHA-256 |
|---|---|---|---|
| `lamjiidii1/WhateverXe` | [`v0.8.0-adlp-r2`](https://github.com/lamjiidii1/WhateverXe/releases/tag/v0.8.0-adlp-r2) | `WhateverXe-0.8.0-adlp-r2-RELEASE.zip` (642,373 B) | `994996400fdde8737a6c996dea683b79ec7e77cf1e8f429f4be9fd3712706e52` |
| `lamjiidii1/IntelHybridCores` | [`v0.3.1-labels`](https://github.com/lamjiidii1/IntelHybridCores/releases/tag/v0.3.1-labels) | `IntelHybridCores-0.3.1-labels-macOS-26.7.3-25G342.zip` (21,368 B) | `0f57e52cf3a36387d3c1f9054886aea55a21998f86c2e97a6e1a83360f71b57b` |

Each release also carries a `SHA256SUMS` file. The kernel binaries inside the
zips are:

| Binary | SHA-256 |
|---|---|
| `WhateverXe.kext/Contents/MacOS/WhateverXe` | `5c04c06c380ef5f3c2c49894c0a5eceb495a51d39e32b8a030161962a81eaa69` |
| `IntelHybridCores.kext/Contents/MacOS/IntelHybridCores` | `3da68a5bc943dea37cc425b8e36ae2b9be1dd48edc976dc7c49ce278b8f54448` |

These are the exact binaries booted on the test machine. A local rebuild from
the same source is the same size and the same code but is **not**
byte-identical: the linker UUID (`LC_UUID`) and the signature that covers it
differ. That is expected; compare the code by hash only against the release,
not against a rebuild.

### Git references

| Repository | Ref | Commit |
|---|---|---|
| `lamjiidii1/WhateverXe` | `main` / `port/upstream-select` | `baf38b4` |
| `lamjiidii1/WhateverXe` | `upstream/0.8.7-pm` | `be578a3` (experiment, not shipped) |
| `lamjiidii1/IntelHybridCores` | `main` / `port/tahoe-labels` | `041dcdd` |
| `lamjiidii1/OpenMac` | `master` / `tahoe` | this documentation pass |

The fork also carries the original `adlp-0.8.0`, `fix/xepm-hwp-caps`,
`tune/xepm-epp96` and `merge/upstream-086` branches, every upstream release tag
from `0.2.2` to `0.8.7`, `v0.8.0-adlp`, and the preservation anchor
`preserve/adlp-0.8.0-964e159`. `git describe` resolves and every branch base is
available from the remote.

## 6. Rollback

- **Scheduler problem:** boot `build/EFI-safe`, or rebuild with `--no-ihc`.
  The same pair can be built as any two directories for an A/B test.
- **Graphics problem:** `build/EFI-safe` keeps the previous `wex080-adlp`
  kext and does not touch the userspace package.
- **Panel will not light at all:** restore the live `SECONDEFI` copy and keep
  WhateverXe Graphics 0.4.1. A Sequoia rollback also reinstalls Graphics 0.3.1.

Do not mix an r2 kext with a Graphics package other than 0.4.1, and do not
combine IntelHybridCores with CpuTopologyRebuild's SMT mapping.
