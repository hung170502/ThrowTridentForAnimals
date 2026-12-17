$repoRoot = git rev-parse --show-toplevel
Set-Location $repoRoot
$clip = Get-Clipboard -Raw
[System.IO.File]::WriteAllText((Join-Path $repoRoot "init.luau"), $clip, (New-Object System.Text.UTF8Encoding($false)))
git add init.luau
git commit -m "Wrap applyAllStyles in pcall and guard nil references"
git push origin main
git log -1 --oneline