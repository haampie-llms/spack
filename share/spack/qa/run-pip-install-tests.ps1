# Copyright Spack Project Developers. See COPYRIGHT file for details.
#
# SPDX-License-Identifier: (Apache-2.0 OR MIT)

# Smoke tests for a Spack that was installed with pip. The spack command of that
# installation has to be in the Path.

function Assert-LastExit {
    if ($LASTEXITCODE -ne 0) {
        throw "FAIL: $args"
    }
}

# Run from an empty directory, so that nothing is picked up from a checkout
$work_dir = Join-Path ([System.IO.Path]::GetTempPath()) ("spack-pip-" + [System.Guid]::NewGuid())
New-Item -ItemType Directory $work_dir | Out-Null
Set-Location $work_dir

# The prefix is the spack Python package, and it has the files spack needs
$root = spack location --spack-root
Assert-LastExit "spack location"
Write-Output "==> Testing the Spack installed in $root"
if (!(Test-Path "$root\__init__.py")) { throw "FAIL: the prefix is not the spack package" }
if (Test-Path "$root\bin\spack") { throw "FAIL: this is a source checkout" }
if (!(Test-Path "$root\etc\spack\defaults")) { throw "FAIL: etc/spack/defaults is missing" }
if (Test-Path "$root\test") { throw "FAIL: the unit tests are installed" }

Write-Output "==> Testing spack commands"
spack config get config | Out-Null
Assert-LastExit "spack config get"
spack python -c "import clingo, spack.paths; assert spack.paths.prefix == r'$root'"
Assert-LastExit "spack python"

# Activating an environment only works with shell support
$env_dir = Join-Path $work_dir "env"
spack env create -d $env_dir | Out-Null
Assert-LastExit "spack env create"

Write-Output "==> Testing shell support in cmd"
@"
call "$root\share\spack\setup-env.bat"
call spack env activate $env_dir
if not "%SPACK_ENV%"=="$env_dir" exit /b 1
call spack env deactivate
if defined SPACK_ENV exit /b 1
"@ | Set-Content test.bat
cmd /c test.bat
Assert-LastExit "shell support in cmd"

Write-Output "==> Testing shell support in PowerShell"
. "$root\share\spack\setup-env.ps1"
spack env activate $env_dir
if ($Env:SPACK_ENV -ne $env_dir) { throw "FAIL: spack env activate in PowerShell" }
spack env deactivate
if ($Env:SPACK_ENV) { throw "FAIL: spack env deactivate in PowerShell" }

Write-Output "==> All tests passed"
