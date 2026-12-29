# Upstream Patches and Integration Guide

## Overview

This directory documents the upstream changes used to resolve
the BeagleConnect Freedom MCUboot configuration failure.

The changes were originally authored by
[Ayush Singh](https://github.com/Ayush1325).

This repository provides independent reproduction, integration,
and build validation of the combined changes.

## 1. Baseline Revisions

| Repository | Tested revision |
|---|---|
| Zephyr | `26eed0756cdb6c79632d02a6923e1e189e638771` |
| MCUboot | `c06775a76b2fdb2a55d6ff2e28002e9bc7b92c5f` |

## 2. Zephyr Board Configuration Fix

**Pull request:** [Zephyr #129563](https://github.com/zephyrproject-rtos/zephyr/pull/129563)

**Commit:** [7a2becbbe60f](https://github.com/zephyrproject-rtos/zephyr/commit/7a2becbbe60f1b46a8349a2d2fa564f83f7a612a)

### Changes

- Remove the forced scratch-based swap configuration.
- Update flash partition layouts.
- Configure the application sector size to 8192 bytes.
- Allow offset-based swapping.

### Affected files

- `Kconfig.sysbuild`
- `Kconfig.defconfig`
- `beagleconnect_freedom_cc1352p.dts`
- `beagleconnect_freedom_cc1352p7.dts`

These files are located under
`boards/beagle/beagleconnect_freedom/`.

## 3. MCUboot Logical Sector Configuration

**Pull request:** [MCUboot #3068](https://github.com/mcu-tools/mcuboot/pull/3068)

**Commit:** [1d45da31ce2d](https://github.com/mcu-tools/mcuboot/commit/1d45da31ce2d1e84b498fb5eb7a1b8386c023df5)

### Changes

Configure MCUboot to use an 8 KiB logical sector size.

```ini
CONFIG_MCUBOOT_LOGICAL_SECTOR_SIZE=0x2000
```

### Affected files

- `boot/zephyr/boards/beagleconnect_freedom_cc1352p.conf`
- `boot/zephyr/boards/beagleconnect_freedom_cc1352p7.conf`

## 4. Application Instructions

The following PowerShell commands assume the baseline repositories
are available at the tested revisions and the destination
directories do not already exist.

### Prepare an isolated Zephyr checkout

```powershell
$zBase = "$HOME\zephyrproject\zephyr"
$zFix = "$HOME\zephyrproject\zephyr-david"

git clone --local "$zBase" "$zFix"

git -C "$zFix" switch --detach 26eed0756cdb
```

### Apply the Zephyr board changes

```powershell
$patch = "$HOME\david-ci\zephyr-129563.patch"

$url = "https://github.com/zephyrproject-rtos/zephyr/commit/7a2becbbe60f1b46a8349a2d2fa564f83f7a612a.patch"

Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile "$patch"

git -C "$zFix" apply --check --include="boards/beagle/beagleconnect_freedom/*" "$patch"

git -C "$zFix" apply --include="boards/beagle/beagleconnect_freedom/*" "$patch"
```

Only the relevant board changes were applied during validation.

### Prepare an isolated MCUboot checkout

```powershell
$base = "$HOME\david-ci\bootloader\mcuboot"
$mcFix = "$HOME\david-ci\fixed\mcuboot"

git -C "$base" worktree add --detach "$mcFix" c06775a76b2f
```

### Apply the MCUboot board configurations

```powershell
$revision = "1d45da31ce2d1e84b498fb5eb7a1b8386c023df5"

git -C "$mcFix" fetch --depth=1 origin $revision

git -C "$mcFix" restore --source=$revision --worktree -- boot/zephyr/boards/beagleconnect_freedom_cc1352p.conf boot/zephyr/boards/beagleconnect_freedom_cc1352p7.conf
```

The two board configuration files were applied on top of
the tested MCUboot baseline to preserve the original
deprecation behavior.

Check each command for errors before continuing.

## 5. Expected Configuration

| Configuration | Expected value |
|---|---|
| BOOT_SWAP_USING_OFFSET | Enabled |
| BOOT_SWAP_USING_SCRATCH | Disabled |
| MCUBOOT_LOGICAL_SECTOR_SIZE | 0x2000 |
| IMG_CUSTOM_SECTOR_SIZE | 8192 |
| DEPRECATED_KCONFIGS_AS_ERRORS | Enabled |

## 6. Validation Evidence

- [Original failure evidence](../results/baseline-failures.txt)
- [Build summary](../results/build-summary.md)
- [Configuration validation](../results/validation.csv)
- [Reproduction script](../scripts/reproduce.ps1)
- [Verification script](../scripts/verify.ps1)

## 7. Hardware Testing

The flash partition layout changes require separate
hardware validation before deployment.

Firmware upgrades, rollback behavior and preservation
of existing storage remain unverified.
