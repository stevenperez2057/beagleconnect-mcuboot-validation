# BeagleConnect Freedom MCUboot Build Validation

## Overview

This report documents the independent reproduction and
validation of an MCUboot build failure affecting BeagleConnect
Freedom C5 and C7 boards.

Related issue: [MCUboot #3058](https://github.com/mcu-tools/mcuboot/pull/3058)

## 1. Test Environment

| Component | Version |
|---|---|
| Operating system | Windows |
| PowerShell | 5.1 |
| Zephyr | 4.5.99 |
| Zephyr revision | 26eed0756cdb |
| MCUboot baseline | c06775a76b2f |
| Zephyr SDK | 1.0.1 |
| GNU Arm GCC | 14.3.0 |
| Python | 3.12.10 |
| West | 1.5.0 |
| CMake | 4.4.4 |

## 2. Original Failure

Both board configurations failed during MCUboot Kconfig
processing with strict deprecation checks enabled.

The original error was:

    warning: Deprecated symbol BOOT_SWAP_USING_SCRATCH is enabled.
    error: Aborting due to Kconfig deprecation warnings

The board configuration selected scratch-based swapping,
which was deprecated in the tested MCUboot revision.

## 3. Applied Changes

The following upstream changes by @Ayush1325 were used
for this independent validation.

- [Zephyr PR #129563](https://github.com/zephyrproject-rtos/zephyr/pull/129563)
- [MCUboot PR #3068](https://github.com/mcu-tools/mcuboot/pull/3068)

The combined changes enable offset-based swapping and
configure matching 8 KiB logical sector sizes.

Strict Kconfig deprecation checks remained enabled.

## 4. Before and After

| Board | Original configuration | Patched build | Exit code |
|---|---|---|---|
| Freedom C5 | FAILED | PASSED | 0 |
| Freedom C7 | FAILED | PASSED | 0 |

The baseline failures occurred during configuration.
Both patched builds completed compilation and linking.

## 5. Application Memory Usage

| Board | Flash used | Flash usage | RAM used | RAM usage |
|---|---:|---:|---:|---:|
| C5 | 141,940 B | 48.18% | 41,272 B | 50.38% |
| C7 | 142,712 B | 22.35% | 41,272 B | 27.99% |

## 6. MCUboot Memory Usage

| Board | Flash used | Flash usage | RAM used | RAM usage |
|---|---:|---:|---:|---:|
| C5 | 36,308 B | 88.64% | 31,104 B | 37.97% |
| C7 | 36,308 B | 63.32% | 31,104 B | 21.09% |

## 7. Configuration Verification

| Configuration | C5 | C7 |
|---|---|---|
| Strict deprecation checks | Enabled | Enabled |
| Offset-based swap | Enabled | Enabled |
| Scratch-based swap | Disabled | Disabled |
| MCUboot logical sector size | 8192 B | 8192 B |
| Application sector size | 8192 B | 8192 B |

[View validation results](validation.csv)

[View verification script](../scripts/verify.ps1)

## 8. Test Scope

The following scenario was tested locally.

`sample.mcumgr.smp_svr.udp.802154.subg`

Both board targets completed successful sysbuild builds.

- `beagleconnect_freedom@C5/cc1352p`
- `beagleconnect_freedom@C7/cc1352p7`

## 9. Limitations

- No physical hardware testing was performed.
- Firmware upgrade and rollback behavior remain unverified.
- The complete upstream CI suite was not executed.
- The local Zephyr revision differs from the original CI revision.

## Conclusion

The combined upstream changes resolved the reproduced
build failure on both tested board variants while preserving
strict Kconfig deprecation checks.
