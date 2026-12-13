# Windows twin of scripts/collect.sh: downloads every encrypted artifact of one run
# and decrypts it locally into runs\<run_id>\, with no sh, no WSL and no hand-typed
# openssl commands. Only names, counts and statuses are printed: never the private
# key, never a passphrase, never the decrypted text.
#
# From anywhere (the repo root is found from this script's own location):
#   powershell -ExecutionPolicy Bypass -File scripts\collect.ps1 -RunId 12345678901
#   powershell -ExecutionPolicy Bypass -File scripts\collect.ps1 -RunId 123 -PrivateKey C:\keys\me.pem -OutDir D:\runs\123
#
# Defaults: the key setup.ps1/setup.sh created (~\.mobile-agent-testers\<owner_repo>.pem)
# and runs\<run_id> under the repo root. Exit code 0 only when at least one report.md
# came out of the archives.

[CmdletBinding()]
param(
  [Parameter(Mandatory = $true, Position = 0)]
  [ValidatePattern('^[0-9]+$')]
  [string]$RunId,
  [Parameter(Position = 1)][string]$PrivateKey,
  [Parameter(Position = 2)][string]$OutDir
)

# Continue, not Stop: in Windows PowerShell 5.1 a native tool that writes to stderr
# would otherwise turn into a terminating NativeCommandError. Every native call below
# is checked against $LASTEXITCODE instead.
$ErrorActionPreference = 'Continue'
$NoBom = New-Object System.Text.UTF8Encoding($false)

function Find-Gh {
  $fixed = 'C:\Program Files\GitHub CLI\gh.exe'
  if (Test-Path -LiteralPath $fixed) { return $fixed }
  $cmd = Get-Command gh.exe -ErrorAction SilentlyContinue
  if ($cmd) { return $cmd.Source }
  throw 'gh.exe not found: install the GitHub CLI (https://cli.github.com/) or fix C:\Program Files\GitHub CLI\gh.exe'
}

function Find-OpenSsl {
  $candidates = @()
  # the OpenSSL bundled with the local tooling, whatever its version folder is called
  $hermes = Join-Path $env:LOCALAPPDATA 'hermes\tools'
  if (Test-Path -LiteralPath $hermes) {
    $found = Get-ChildItem -Path $hermes -Filter 'openssl.exe' -Recurse -File -ErrorAction SilentlyContinue
    foreach ($f in $found) { $candidates += $f.FullName }
  }
  $candidates += 'C:\Users\qusay\AppData\Local\hermes\tools\git-2.56.1+1-win32-x64\usr\bin\openssl.exe'
  if ($env:ProgramFiles) { $candidates += (Join-Path $env:ProgramFiles 'Git\usr\bin\openssl.exe') }
  if (${env:ProgramFiles(x86)}) { $candidates += (Join-Path ${env:ProgramFiles(x86)} 'Git\usr\bin\openssl.exe') }
  foreach ($c in $candidates) {
    if ($c -and (Test-Path -LiteralPath $c)) { return $c }
  }
  $cmd = Get-Command openssl.exe -ErrorAction SilentlyContinue
  if ($cmd) { return $cmd.Source }
  throw 'openssl.exe not found: install Git for Windows (it ships one) or put openssl on PATH'
}

function Join-Three {
  param([string]$A, [string]$B, [string]$C)
  return [System.IO.Path]::Combine($A, $B, $C)
}

$RepoRoot = Split-Path -Parent $PSScriptRoot
$exitCode = 0
Push-Location $RepoRoot
try {
  $Gh = Find-Gh
  $OpenSsl = Find-OpenSsl

  $Repo = & $Gh repo view --json nameWithOwner -q .nameWithOwner
  if ($LASTEXITCODE -ne 0 -or -not $Repo) {
    throw 'gh could not read this repository: run "gh auth login", and start this script from inside the repo'
  }
  $Repo = ([string]($Repo | Select-Object -First 1)).Trim()

  if (-not $PrivateKey) {
    $PrivateKey = Join-Path (Join-Path $HOME '.mobile-agent-testers') (($Repo -replace '[/\\]', '_') + '.pem')
  }
  if (-not (Test-Path -LiteralPath $PrivateKey)) {
    throw "private key not found: $PrivateKey (setup.ps1 / setup.sh puts it in ~\.mobile-agent-testers)"
  }

  if (-not $OutDir) {
    $OutDir = Join-Path (Join-Path $RepoRoot 'runs') $RunId
  } elseif (-not [System.IO.Path]::IsPathRooted($OutDir)) {
    $OutDir = Join-Path $RepoRoot $OutDir
  }
  $OutDir = [System.IO.Path]::GetFullPath($OutDir)
  if ($OutDir.TrimEnd('\') -eq [System.IO.Path]::GetPathRoot($OutDir).TrimEnd('\')) {
    throw "refusing a drive root as the output folder: $OutDir"
  }

  $EncDir = Join-Path $OutDir 'enc'
  # a clean start: what an earlier try left there makes gh refuse to extract
  if (Test-Path -LiteralPath $EncDir) { Remove-Item -LiteralPath $EncDir -Recurse -Force }
  New-Item -ItemType Directory -Path $EncDir -Force | Out-Null

  # Only the testers' results, one folder each (not the app, nor the build log).
  # The jq filter carries no string literal on purpose: Windows PowerShell strips the
  # inner double quotes of an argument before gh sees them, which breaks startswith("x").
  # So gh prints one artifact object per line and the filtering happens here.
  $Lines = @(& $Gh api "repos/$Repo/actions/runs/$RunId/artifacts" --paginate --jq '.artifacts[]')
  if ($LASTEXITCODE -ne 0) {
    throw "gh api could not list the artifacts of run ${RunId}: no such run, or no permission"
  }
  $Artifacts = @()
  foreach ($line in $Lines) {
    if (-not $line -or ([string]$line).Trim() -eq '') { continue }
    try { $artifact = [string]$line | ConvertFrom-Json } catch { continue }
    if ($artifact.expired) { continue }
    if (-not ("$($artifact.name)".StartsWith('results-'))) { continue }
    $Artifacts += "$($artifact.name)"
  }
  if ($Artifacts.Count -eq 0) {
    throw "run $RunId has no unexpired results-* artifact: it is still running, or its artifacts expired after 14 days"
  }
  foreach ($art in $Artifacts) {
    Write-Host "Downloading $art"
    & $Gh run download $RunId -n $art -D (Join-Path $EncDir $art) | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "gh run download failed for artifact $art" }
  }

  $Keys = @(Get-ChildItem -Path $EncDir -Recurse -File -Filter '*.key.bin' -ErrorAction SilentlyContinue)
  if ($Keys.Count -eq 0) {
    throw "nothing to decrypt in run ${RunId}: no *.key.bin arrived (the jobs produced no results)"
  }

  $Reports = 0
  foreach ($key in $Keys) {
    $name = $key.Name -replace '\.key\.bin$', ''
    $dir = $key.DirectoryName
    $tgzEnc = Join-Path $dir ($name + '.tgz.enc')
    $tgz = Join-Path $dir ($name + '.tgz')
    if (-not (Test-Path -LiteralPath $tgzEnc)) { throw "missing encrypted archive for ${name}: $tgzEnc" }

    # passphrase of this archive: RSA-OAEP unwrap with the local private key
    $pass = & $OpenSsl pkeyutl -decrypt -inkey $PrivateKey -pkeyopt rsa_padding_mode:oaep -in $key.FullName
    if ($LASTEXITCODE -ne 0 -or -not $pass) {
      throw "cannot unwrap the key of $name with $PrivateKey (wrong private key for this run?)"
    }
    # The passphrase travels in an environment variable (openssl -pass env:), the same way
    # the workflow does it: never on a command line, never on disk. Piping it instead would
    # fail silently, because Windows PowerShell 5.1 appends CRLF to a piped string while
    # openssl removes only the LF, so the key would arrive one byte too long.
    $env:MFZ_COLLECT_PASS = ([string]($pass | Select-Object -First 1)).Trim()
    try {
      & $OpenSsl enc -d -aes-256-cbc -pbkdf2 -in $tgzEnc -pass env:MFZ_COLLECT_PASS -out $tgz
    } finally {
      Remove-Item Env:MFZ_COLLECT_PASS -ErrorAction SilentlyContinue
    }
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $tgz)) { throw "cannot decrypt $name.tgz.enc" }

    # The archive was built by jobs that ran untrusted code (the app's own build and the
    # agent that reads the app): allow only relative regular files and directories,
    # refusing traversal, links and special files.
    $list = @(& tar -tzf $tgz)
    if ($LASTEXITCODE -ne 0) { Remove-Item -LiteralPath $tgz -Force; throw "cannot read ${name}: not a tar archive" }
    foreach ($member in $list) {
      if ($member -match '(^|[/\\])\.\.([/\\]|$)' -or $member -match '^[/\\]' -or $member -match '^[A-Za-z]:') {
        Remove-Item -LiteralPath $tgz -Force
        throw "refusing ${name}: an archive member escapes the output folder"
      }
    }
    $verbose = @(& tar -tvzf $tgz)
    if ($LASTEXITCODE -ne 0) { Remove-Item -LiteralPath $tgz -Force; throw "cannot read ${name}: not a tar archive" }
    foreach ($line in $verbose) {
      if ($line -and $line.Trim() -ne '' -and $line -notmatch '^[-d]') {
        Remove-Item -LiteralPath $tgz -Force
        throw "refusing ${name}: the archive contains a link or special file"
      }
    }

    $dest = Join-Path $OutDir $name
    New-Item -ItemType Directory -Path $dest -Force | Out-Null
    & tar -xzf $tgz -C $dest
    if ($LASTEXITCODE -ne 0) { throw "cannot extract ${name}.tgz into $dest" }
    Remove-Item -LiteralPath $tgz -Force

    $agentOut = Join-Three $dest 'results' 'agent-output.json'
    # no agent-output.json: no agent ran (map=robot, the map maker with no model)
    if (Test-Path -LiteralPath $agentOut) {
      $pyStatus = Get-Command python.exe -ErrorAction SilentlyContinue
      if ($pyStatus) {
        & $pyStatus.Source (Join-Path $RepoRoot 'scripts\agent_status.py') $agentOut (Join-Three $dest 'results' 'agent-errors.txt') $name
      }
    }
    # a decrypted folder only counts as a result when an agent (or the map maker) left a
    # report in it: it writes results/<persona>/report.md
    $found = @(Get-ChildItem -Path $dest -Recurse -File -Filter 'report.md' -ErrorAction SilentlyContinue)
    if ($found.Count -gt 0) { $Reports = $Reports + 1 }
  }

  if ($Reports -eq 0) {
    throw "no report.md in the decrypted results of run ${RunId}: SUMMARY.md was not written - read the run log to see where the agents stopped"
  }
  Write-Host "Decrypted $Reports report(s) into $OutDir"

  $py = Get-Command python.exe -ErrorAction SilentlyContinue
  if ($py) {
    $summary = Join-Path $OutDir 'SUMMARY.md'
    $text = @(& $py.Source (Join-Path $RepoRoot 'scripts\summarize.py') $OutDir)
    if ($LASTEXITCODE -eq 0) {
      [System.IO.File]::WriteAllText($summary, (($text -join "`n") + "`n"), $NoBom)
      Write-Host "Summary: $summary"
    } else {
      Write-Host 'summarize.py failed: the decrypted results are there, only SUMMARY.md is missing'
    }
    if ($env:SUMMARY_WEBHOOK_URL) {
      & $py.Source (Join-Path $RepoRoot 'scripts\notify.py') $OutDir
    }
  }
} catch {
  Write-Host ('::error::' + $_.Exception.Message)
  $exitCode = 1
} finally {
  Pop-Location
}
exit $exitCode
