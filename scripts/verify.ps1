param([string]$BuildRoot = "$HOME\david-ci")

    $ErrorActionPreference = 'Stop'

    $rows = foreach ($board in 'c5','c7') {
        $dir = Join-Path $BuildRoot "$board-full"

        $sys = Get-Content "$dir\zephyr\.config"
        $boot = Get-Content "$dir\mcuboot\zephyr\.config"
        $app = Get-Content "$dir\smp_svr\zephyr\.config"

        [PSCustomObject]@{
            Board = $board.ToUpper()
            StrictChecks = $sys -contains 'SB_CONFIG_DEPRECATED_KCONFIGS_AS_ERRORS=y'
            OffsetSwap = $boot -contains 'CONFIG_BOOT_SWAP_USING_OFFSET=y'
            ScratchSwap = $boot -contains 'CONFIG_BOOT_SWAP_USING_SCRATCH=y'
            Boot8KiB = $boot -contains 'CONFIG_MCUBOOT_LOGICAL_SECTOR_SIZE=0x2000'
            App8KiB = $app -contains 'CONFIG_IMG_CUSTOM_SECTOR_SIZE=8192'
        }
    }

    foreach ($row in $rows) {
        if ($row.ScratchSwap -or -not (
            $row.StrictChecks -and
            $row.OffsetSwap -and
            $row.Boot8KiB -and
            $row.App8KiB
        )) {
            throw "Validation failed for $($row.Board)"
        }
    }

    $rows
