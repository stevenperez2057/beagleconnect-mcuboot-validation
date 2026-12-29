param(
        [string]$Workspace = "$HOME\zephyrproject",
        [string]$MCUboot = "$HOME\david-ci\bootloader\mcuboot"
    )

    $west = Join-Path $Workspace '.venv\Scripts\west.exe'
    $zephyr = Join-Path $Workspace 'zephyr'

    if (-not (Test-Path $west)) {
        throw 'West executable was not found.'
    }

    function Assert-BaselineRevision {
        param($Path, $Expected)

        $revision = git -C $Path rev-parse HEAD

        if ($LASTEXITCODE -ne 0 -or $revision -ne $Expected) {
            throw "Unexpected revision in $Path"
        }

        $changes = git -C $Path status --porcelain

        if ($LASTEXITCODE -ne 0 -or $changes) {
            throw "Baseline repository is not clean: $Path"
        }
    }

    Assert-BaselineRevision $zephyr `
        '26eed0756cdb6c79632d02a6923e1e189e638771'

    Assert-BaselineRevision $MCUboot `
        'c06775a76b2fdb2a55d6ff2e28002e9bc7b92c5f'

    $zephyr = $zephyr.Replace('\','/')
    $MCUboot = $MCUboot.Replace('\','/')

    $targets = [ordered]@{
        C5 = 'beagleconnect_freedom@C5/cc1352p'
        C7 = 'beagleconnect_freedom@C7/cc1352p7'
    }

    $scenario = 'sample.mcumgr.smp_svr.udp.802154.subg'
    $sample = "$zephyr/samples/subsys/mgmt/mcumgr/smp_svr"

    $run = Join-Path $env:TEMP (
        'bcf-' + [guid]::NewGuid().ToString('N').Substring(0,8)
    )

    New-Item -ItemType Directory -Path $run -ErrorAction Stop |
        Out-Null

    Push-Location $Workspace -ErrorAction Stop

    try {
        foreach ($board in $targets.Keys) {

            Write-Host "Testing $board..." -ForegroundColor Cyan

            $buildDir = Join-Path $run $board

            $options = @(
                '-z', $zephyr
                'build', '--sysbuild', '--cmake-only'
                '-b', $targets[$board]
                '-d', $buildDir
                '-T', $scenario
                $sample
                '--'
                "-DZEPHYR_BASE:PATH=$zephyr"
                "-DEXTRA_ZEPHYR_MODULES=$MCUboot"
                '-DSB_CONFIG_DEPRECATED_KCONFIGS_AS_ERRORS=y'
            )

            $output = & $west @options 2>&1
            $code = $LASTEXITCODE
            $log = $output -join "`n"

            $log | Out-File "$run\$board.log" -Encoding UTF8

            $warningFound = $log -match `
                'Deprecated symbol BOOT_SWAP_USING_SCRATCH is enabled'

            $errorFound = $log -match `
                'Aborting due to Kconfig deprecation warnings'

            if ($code -ne 0 -and $warningFound -and $errorFound) {
                Write-Host "$board - FAILURE REPRODUCED" `
                    -ForegroundColor Green
            }
            else {
                throw "Unexpected result for $board. Check $run\$board.log"
            }
        }

        Write-Host 'Both baseline failures reproduced.' `
            -ForegroundColor Green

        Write-Host "Logs saved in $run"
    }
    finally {
        Pop-Location
    }
