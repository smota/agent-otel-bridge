$ErrorActionPreference = 'Stop'

Push-Location (Split-Path -Parent $PSScriptRoot)
try {
    cargo check --locked --workspace
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

    cargo test --locked --workspace
    exit $LASTEXITCODE
} finally {
    Pop-Location
}
