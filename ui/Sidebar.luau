$repoRoot = git rev-parse --show-toplevel
Set-Location $repoRoot
$target = Join-Path $repoRoot "ui/Sidebar.luau"
$clip = Get-Clipboard -Raw
[System.IO.File]::WriteAllText($target, $clip, (New-Object System.Text.UTF8Encoding($false)))
git add ui/Sidebar.luau
git commit -m "Set default colors and auto-layout guards in Sidebar"
git push origin main