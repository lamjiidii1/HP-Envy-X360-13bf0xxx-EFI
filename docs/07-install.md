# 07 — Install, upgrade, rollback

## 0. Before touching anything

1. Keep the current EFI. It is the only known state that boots this machine.
   ```sh
   cp -a /path/to/ESP/EFI /path/to/backup/EFI-$(date +%F)
   ```
2. Keep a bootable USB with the same EFI. If the new EFI fails, the firmware
   may still prefer the internal disk; the USB is the escape hatch.
3. Have the macOS install's recovery or another Mac available for
   `kmutil`/`csrutil` work if the system does not reach the desktop.

## 1. BIOS settings

| Setting | Value |
|---|---|
| Secure Boot | Disabled |
| Fast Boot | Disabled |
| VT-d | can stay enabled (no `DisableIoMapper` needed with this config) |
| DVMT Pre-Allocated | leave at the HP default (60 MB); `-igfxdvmt` + `framebuffer-stolenmem` compensate |
| Intel PTT / TPM | Disabled if the boot hangs |
| SATA / storage mode | AHCI/NVMe (no RAID) |

The BIOS on this unit is F.35 (2025-11-17). Record the version before and after
any BIOS update: VBT changes can break eDP detection (see
[docs/03-graphics.md](03-graphics.md)).

## 2. Build the EFI

On Linux or macOS, in the repository:

```sh
cp private/identity.example.plist private/identity.plist
$EDITOR private/identity.plist        # serial, MLB, UUID, ROM
make build
make verify
```

`make build` writes `build/EFI` and refuses to continue if a payload is missing
or the SMBIOS is blank.

For the other variants:

```sh
./scripts/build_efi.py --gpu hp-adlp-edp --wifi airportitlwm-sequoia \
  --out build/EFI-sequoia --force     # macOS 15.8.2 pairing
./scripts/build_efi.py --gpu wex080-adlp --no-ihc \
  --out build/EFI-safe --force        # previous default, no P/E scheduler
./scripts/build_efi.py --gpu wex087 --out build/EFI-wex087 --force  # upstream 0.8.7 control
./scripts/build_efi.py --gpu wex070 --out build/EFI-wex070 --force  # upstream 0.7.0 control
./scripts/build_efi.py --debug --out build/EFI-debug --force
```

| Image | GPU stack | Scheduler | Use |
|---|---|---|---|
| `build/EFI` (default) | WhateverXe 0.8.0-adlp-r2 | IntelHybridCores 0.3.1 + `ctrsmt=off` | Tahoe daily driver |
| `build/EFI-safe` | WhateverXe 0.8.0-adlp | none | previous validated default for A/B and recovery |
| `build/EFI-sequoia` | WhateverXe 0.6.0 + adlp-edp | none | macOS 15.8.2 with Graphics 0.3.1 |

Both Tahoe images pair with WhateverXe Graphics 0.4.1. See
[15-kexts-and-releases.md](15-kexts-and-releases.md) for the full matrix.

## 3. Copy to the ESP

### From Linux

```sh
lsblk -f                                  # find the EFI System Partition (vfat, ~200-500 MB)
sudo mkdir -p /mnt/esp
sudo mount /dev/nvme0n1p1 /mnt/esp        # adjust the partition
sudo cp -a /mnt/esp/EFI /mnt/esp/EFI.backup-$(date +%F)
sudo rm -rf /mnt/esp/EFI
sudo cp -a build/EFI /mnt/esp/EFI
sync
sudo umount /mnt/esp
```

### From macOS

```sh
diskutil list
sudo diskutil mount disk0s1
sudo cp -a /Volumes/EFI/EFI /Volumes/EFI/EFI.backup-$(date +%F)
sudo rm -rf /Volumes/EFI/EFI
sudo cp -a build/EFI /Volumes/EFI/EFI
diskutil unmount /Volumes/EFI
```

Keep the folder structure exactly `EFI/BOOT/BOOTx64.efi` and
`EFI/OC/OpenCore.efi`.

## 4. Boot the new EFI, then check the matching graphics package

Order matters: **boot the target macOS with the selected WEX EFI first, then
install the matching graphics package.** The EFI provides the WEX binary; the
package provides `AppleIntelTGLCompat` and the patched Apple kexts. The default
`build/EFI` uses the dynamic-MMIO 0.8.0-adlp-r2 port and needs no byte patch.
Only the Sequoia 0.6.0 build (`--gpu hp-adlp-edp`) applies the 24H232 MMIO
constant, and it does so automatically. A stick copied from an older build does
need the patch; see step 4.

1. Copy `build/EFI` (r2 default), `build/EFI-safe` (previous default) or
   `build/EFI-sequoia` (0.6.0 Sequoia) to the ESP/USB and boot macOS from it
   (§3 and §5). Confirm the injected driver:
   ```sh
   kmutil showloaded | grep -iE 'whateverxe|intelhybridcores'
   kmutil showloaded | grep -i tglcompat     # must match the kext
   ```
   Both 0.8.0-adlp images still report `WhateverXe (0.8.0)`; the Sequoia
   image reports 0.6.0. The distinguishing check for r2 is the properties or
   the executable hash (§5).
2. If the Compat version does not match, install the paired package:
   **WhateverXe Graphics 0.4.1** for any 0.8.0-adlp image (default r2 or
   `--no-ihc`), or **0.3.1** for the Sequoia `hp-adlp-edp` pairing. Do **not**
   install 0.3.2 or 0.4.0: 0.3.2 ships Compat 0.6.1 and 0.4.0 ships Compat
   0.7.0.

```sh
# all 0.8.0-adlp images
shasum -a 256 WhateverXe-Graphics-0.4.1.pkg
sudo installer -pkg WhateverXe-Graphics-0.4.1.pkg -target /

# 0.6.0 Sequoia
shasum -a 256 WhateverXe-Graphics-0.3.1.pkg
sudo installer -pkg WhateverXe-Graphics-0.3.1.pkg -target /
```

Graphics 0.4.1 keeps the 0.5.0 compatibility floor and ships the same Apple
kernel driver text (and Metal/VA bundle text) as 0.3.1, so the 0.8.0-adlp ports
run unchanged; only the OpenGL driver was rebuilt for the extra GPU IDs. The
0.6.0 Sequoia pairing remains documented with 0.3.1 until 0.4.1 is boot-tested
against it.

3. The package rebuilds the Auxiliary Kernel Collection. **Restart** after it
   succeeds.
4. On the next boot, check the OS-specific MMIO verdict and acceleration (§5).
   The default 0.8.0 build resolves MMIO dynamically. If you built the 0.6.0
   Sequoia variant from a stick made before 2026-11-03 (or the guard says
   `00`), repair it in place:
   ```sh
   sudo scripts/macos/patch-wex-sequoia-mmio.sh \
     --kext /Volumes/EFI/EFI/OC/Kexts/WhateverXe.kext --dry-run
   sudo scripts/macos/patch-wex-sequoia-mmio.sh \
     --kext /Volumes/EFI/EFI/OC/Kexts/WhateverXe.kext
   ```

Do not install Graphics 0.3.2/0.4.0 with this EFI, and do not boot the
`wex070`/`wex087` variants expecting a picture. The supported pairings are
WhateverXe 0.8.0-adlp (`adlp-port` or `wex080-adlp`) + Graphics 0.4.1 for
Tahoe, and WhateverXe 0.6.0 (`adlp-edp`) + Graphics 0.3.1 for Sequoia.

### Testing upstream 0.7.0 (optional control)

1. Copy `EFI-wex070` to the ESP and boot it.
2. Install `WhateverXe-Graphics-0.4.0.pkg` (on the support stick) and restart.
3. Expect the internal panel to stay dark: upstream discards this VBT. The
   useful output is IORegistry evidence, not a working display.
4. To revert, restore the default EFI and reinstall Graphics 0.4.1 (or 0.3.1
   for the Sequoia 0.6.0 build).

## 5. First boot

1. Select the OpenCore entry, then the macOS volume.
2. If the picker is OpenCanopy (`PickerMode External`), the macOS entry may be
   under the auxiliary/spacebar view depending on `HideAuxiliary`.
3. Check the result:
   ```sh
   system_profiler SPDisplaysDataType
   ioreg -l | grep -o '"TGLMMIOStrongUCRouted" = <[^>]*>'
   ioreg -l | grep -o '"TGLSequoiaMMIOGuard" = <[^>]*>'
   ioreg -rc AppleIntelFramebuffer | head
   ioreg -rc IntelAccelerator | head
   ```
   On the 0.8.0-adlp default, `TGLMMIOStrongUCRouted` must report `Yes` (MMIO is
   resolved dynamically). On the Sequoia 0.6.0 build, entry 19 of
   `TGLSequoiaMMIOGuard` must be `01`; that build patches the ninth comparison
   for 24H232 automatically, see
   [docs/03-graphics.md](03-graphics.md#the-24h232-mmio-signature).
   If the image includes IntelHybridCores (the default), also confirm that the
   scheduler hooked and the real topology is visible:
   ```sh
   sysctl debug.hc_stat hw.physicalcpu hw.logicalcpu hw.nperflevels
   ioreg -l -w0 | grep -E '"TGL(VDEnc|HeapDepthResolve|BlitCopyReplay|SchedulerPushWait|RecoverySinglePass|AcceleratorAdmission)Ready"'
   ```
   Expect `state 1`, `physicalcpu 10`, `logicalcpu 12`, `nperflevels 2`, and
   `Yes` for the r2 hooks. `state 6` means `ctrsmt=off` did not take or
   CpuTopologyRebuild is still remapping the topology; see
   [15-kexts-and-releases.md](15-kexts-and-releases.md#3-intelhybridcores-031-labels).
4. If ControlCenter crash-loops or Safari video freezes **after** Metal is
   reported, install the archive workaround from
   [docs/08-troubleshooting.md](08-troubleshooting.md#metal-apps-crash-or-safari-video-freezes-24h232).
5. If the screen is black but the machine is alive, boot the `--debug` build
   with `-v` and capture the last screen; see
   [docs/08-troubleshooting.md](08-troubleshooting.md).

## 6. Switching Wi-Fi stack

The default build uses AirportItlwm 2.4.1 (Tahoe). On Sequoia 15.8.2 build the
`airportitlwm-sequoia` variant instead; if either does not attach, build the
`itlwm` fallback and copy only the OC folder:

```sh
./scripts/build_efi.py --wifi airportitlwm-sequoia \
  --out build/EFI-sequoia --force
./scripts/build_efi.py --wifi itlwm --out build/EFI-itlwm --force
```

The build script copies exactly one Wi-Fi kext and points the single config
entry at it. Keep HeliPort installed even when using AirportItlwm, so you can
switch back without network access problems.

## 7. Resetting NVRAM

`ResetNvramEntry.efi` is enabled. Use it from the OpenCore picker after
changing SMBIOS or boot arguments. After a reset, re-check:

```sh
nvram boot-args
nvram csr-active-config
```

`csr-active-config = 03080000` is required by the graphics stack and is written
by the config on every boot, so a reset is safe.

## 8. Rollback

1. Boot the backup EFI from the USB stick (or restore `EFI.backup-*` from
   Linux/macOS), or boot `build/EFI-safe` when only the scheduler or the r2
   hooks are suspect.
2. Keep WhateverXe Graphics 0.4.1 for any 0.8.0-adlp image. Reinstall Graphics
   0.3.1 only when returning to the 0.6.0 `hp-adlp-edp` Sequoia build. If you
   cannot boot macOS, the package can be reinstalled from Recovery with
   `installer -pkg … -target /Volumes/…`. (The default EFI is rebuilt from the
   published payload, so there is no patched kext to restore;
   `patch-wex-sequoia-mmio.sh --restore` only undoes a repair made with that
   script.)
3. The old EFI in `mine/EFI` is the exact previous state; it is not in Git.
   The live `SECONDEFI` ESP is the untouched rollback copy on this machine.

## 9. Notes for a clean reinstall

- The SMBIOS identity in `private/identity.plist` is the machine's **current,
  activated** identity. Reuse it; do not generate a new serial or iCloud/
  iMessage will require re-authentication.
- A clean install needs only the EFI and a macOS installer; the Graphics
  package is installed after first boot.
- The USB installer must include `HfsPlus.efi` (or `OpenHfsPlus.efi`) to see
  the installer volume; this EFI uses `HfsPlus.efi`.
