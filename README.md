# BeagleConnect Freedom MCUboot Build Validation

![C5](https://img.shields.io/badge/C5-Build%20Passed-brightgreen)
![C7](https://img.shields.io/badge/C7-Build%20Passed-brightgreen)
![Platform](https://img.shields.io/badge/Platform-Zephyr-blue)
![Validation](https://img.shields.io/badge/Validation-Build%20Only-orange)

Independent reproduction and validation of the MCUboot build
failure affecting BeagleConnect Freedom C5 and C7 boards.

Both board variants successfully compiled and linked after
integrating the proposed upstream changes, with strict Kconfig
deprecation checks remaining enabled.

**Related CI discussion:** [MCUboot #3058](https://github.com/mcu-tools/mcuboot/pull/3058)

## Results

| Validation | Freedom C5 | Freedom C7 |
|---|---|---|
| Original failure reproduced | Yes | Yes |
| Patched application build | PASS | PASS |
| Patched MCUboot build | PASS | PASS |
| Build exit code | 0 | 0 |
| Strict deprecation checks | Enabled | Enabled |
| Offset-based swapping | Enabled | Enabled |
| Scratch-based swapping | Disabled | Disabled |
| Logical sector size | 8 KiB | 8 KiB |

[Full build report](results/build-summary.md) ·
[Validation data](results/validation.csv) ·
[Integration guide](patches/README.md)

## Background

The MCUboot CI discussion in
[#3058](https://github.com/mcu-tools/mcuboot/pull/3058)
identified build failures affecting the following targets.

- `beagleconnect_freedom@C5/cc1352p`
- `beagleconnect_freedom@C7/cc1352p7`

The affected test scenario is:

```text
sample.mcumgr.smp_svr.udp.802154.subg
```

The objective of this investigation was to reproduce the
failure locally and determine whether the proposed upstream
changes resolve it without disabling strict Kconfig checks.

## Root Cause

The original board configuration selected:

```text
MCUBOOT_MODE_SWAP_SCRATCH
```

This enabled the deprecated MCUboot configuration:

```text
CONFIG_BOOT_SWAP_USING_SCRATCH=y
```

With strict deprecation handling enabled, configuration
terminated before compilation could begin.

### Reproduced failure

![Baseline failure reproduction](screenshots/baseline-failure.png)

[View extracted failure messages](results/baseline-failures.txt)

## Technical Solution

Two complementary upstream changes were integrated and tested.

### 1. Zephyr board configuration

[Zephyr PR #129563](https://github.com/zephyrproject-rtos/zephyr/pull/129563)

- Remove forced scratch-based swapping.
- Update flash partition layouts.
- Configure the application sector size.
- Allow offset-based swapping.

### 2. MCUboot board configuration

[MCUboot PR #3068](https://github.com/mcu-tools/mcuboot/pull/3068)

Configure the logical sector size for both board variants.

```ini
CONFIG_MCUBOOT_LOGICAL_SECTOR_SIZE=0x2000
```

The resulting application and bootloader configurations
use matching 8 KiB sector sizes.

[Detailed patch integration instructions](patches/README.md)

## Configuration Validation

The generated configuration files were checked after
successful compilation of both targets.

![Successful configuration validation](screenshots/validation-success.png)

| Configuration | Expected |
|---|---|
| `SB_CONFIG_DEPRECATED_KCONFIGS_AS_ERRORS` | y |
| `CONFIG_BOOT_SWAP_USING_OFFSET` | y |
| `CONFIG_BOOT_SWAP_USING_SCRATCH` | Disabled |
| `CONFIG_MCUBOOT_LOGICAL_SECTOR_SIZE` | 0x2000 |
| `CONFIG_IMG_CUSTOM_SECTOR_SIZE` | 8192 |

## Memory Usage

### Application

| Board | Flash | RAM |
|---|---:|---:|
| C5 | 141,940 B (48.18%) | 41,272 B (50.38%) |
| C7 | 142,712 B (22.35%) | 41,272 B (27.99%) |

### MCUboot

| Board | Flash | RAM |
|---|---:|---:|
| C5 | 36,308 B (88.64%) | 31,104 B (37.97%) |
| C7 | 36,308 B (63.32%) | 31,104 B (21.09%) |

## Test Environment

| Component | Version |
|---|---|
| Zephyr | 4.5.99 |
| Zephyr baseline | `26eed0756cdb` |
| MCUboot baseline | `c06775a76b2f` |
| Zephyr SDK | 1.0.1 |
| GNU Arm GCC | 14.3.0 |
| West | 1.5.0 |
| Python | 3.12.10 |
| CMake | 4.4.4 |
| PowerShell | 5.1 |

## Reproduction Guide

### Prerequisites

- An initialized Zephyr west workspace.
- Zephyr SDK with the ARM GNU toolchain.
- Clean baseline repositories at the tested revisions.
- A PowerShell environment that permits local scripts.

The default workspace is `$HOME\zephyrproject`.

The baseline MCUboot checkout is expected at
`$HOME\david-ci\bootloader\mcuboot`.

### Step 1. Reproduce the original failure

Run from the root of this validation repository.

```powershell
.\scripts\reproduce.ps1
```

The script checks the baseline revisions and searches
for the specific Kconfig deprecation failure on both targets.

### Step 2. Apply the upstream changes

Follow the [integration guide](patches/README.md)
to prepare isolated patched checkouts.

### Step 3. Build both patched targets

Use fresh build directories for the following commands.

```powershell
$workspace = "$HOME\zephyrproject"
$zFix = "$workspace\zephyr-david".Replace('\','/')
$mcFix = "$HOME\david-ci\fixed\mcuboot".Replace('\','/')

$targets = [ordered]@{
    c5 = 'beagleconnect_freedom@C5/cc1352p'
    c7 = 'beagleconnect_freedom@C7/cc1352p7'
}

Push-Location $workspace -ErrorAction Stop

try {
    foreach ($board in $targets.Keys) {
        $out = "$HOME\david-ci\$board-full"

        if (Test-Path $out) {
            throw "Build directory already exists: $out"
        }

        $options = @(
            '-z', $zFix
            'build', '--sysbuild'
            '-b', $targets[$board]
            '-d', $out
            '-T', 'sample.mcumgr.smp_svr.udp.802154.subg'
            "$zFix/samples/subsys/mgmt/mcumgr/smp_svr"
            '--'
            "-DZEPHYR_BASE:PATH=$zFix"
            "-DEXTRA_ZEPHYR_MODULES=$mcFix"
            '-DSB_CONFIG_DEPRECATED_KCONFIGS_AS_ERRORS=y'
        )

        & .\.venv\Scripts\west.exe @options

        if ($LASTEXITCODE -ne 0) {
            throw "Build failed for $board"
        }
    }
}
finally {
    Pop-Location
}
```

### Step 4. Verify the resulting configurations

```powershell
.\scripts\verify.ps1
```

The verification script checks all five configuration
conditions for both board variants.

## Repository Contents

| Resource | Description |
|---|---|
| [Reproduction script](scripts/reproduce.ps1) | Reproduce baseline failures |
| [Verification script](scripts/verify.ps1) | Validate generated configurations |
| [Patch guide](patches/README.md) | Apply the upstream changes |
| [Build report](results/build-summary.md) | Compilation and memory results |
| [Validation CSV](results/validation.csv) | Machine-readable results |
| [Failure evidence](results/baseline-failures.txt) | Extracted error messages |
| [Screenshots](screenshots/) | Visual evidence |

## Validation Scope and Limitations

This investigation covers local build and configuration
validation for the two specified targets.

The following remain unverified.

- Physical hardware operation
- Firmware upgrade and rollback
- Existing storage preservation after partition changes
- Complete upstream CI regression testing

The local Zephyr revision differs from the original CI revision.

## Credits

The upstream fixes were authored by
[Ayush Singh](https://github.com/Ayush1325).

- [Zephyr #129563](https://github.com/zephyrproject-rtos/zephyr/pull/129563)
- [MCUboot #3068](https://github.com/mcu-tools/mcuboot/pull/3068)

Related CI investigation by
[David Brown](https://github.com/d3zd3z).

This repository contributes independent failure reproduction,
combined patch integration, automated configuration verification,
and documented build results.
