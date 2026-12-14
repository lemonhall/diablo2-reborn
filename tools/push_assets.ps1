Set-Location 'E:\development\diablo2-reborn'
$ErrorActionPreference = 'Stop'
$batchNo = 0
$limit = 7000000

$staged = @(& git diff --cached --name-only)
if ($staged.Count -gt 0) {
    $batchNo++
    & git commit -q -m "Assets batch $batchNo"
    if ($LASTEXITCODE -ne 0) { throw "commit failed" }
    & git -c http.version=HTTP/1.1 push origin main
    if ($LASTEXITCODE -ne 0) { throw "push failed" }
    Write-Host "batch $batchNo ok (pre-staged $($staged.Count) files)"
}

$files = @(& git ls-files --others --exclude-standard | Sort-Object)
Write-Host "untracked=$($files.Count)"
$batch = New-Object System.Collections.Generic.List[string]
$bytes = 0
foreach ($f in $files) {
    $len = (Get-Item -LiteralPath $f).Length
    if ($bytes + $len -gt $limit -and $batch.Count -gt 0) {
        $batchNo++
        & git add -- $batch.ToArray()
        if ($LASTEXITCODE -ne 0) { throw "add failed" }
        & git commit -q -m "Assets batch $batchNo"
        if ($LASTEXITCODE -ne 0) { throw "commit failed" }
        & git -c http.version=HTTP/1.1 push origin main
        if ($LASTEXITCODE -ne 0) { throw "push failed" }
        Write-Host "batch $batchNo ok ($($batch.Count) files, $([math]::Round($bytes/1MB,1)) MB)"
        $batch.Clear()
        $bytes = 0
    }
    $batch.Add($f)
    $bytes += $len
}
if ($batch.Count -gt 0) {
    $batchNo++
    & git add -- $batch.ToArray()
    if ($LASTEXITCODE -ne 0) { throw "add failed" }
    & git commit -q -m "Assets batch $batchNo"
    if ($LASTEXITCODE -ne 0) { throw "commit failed" }
    & git -c http.version=HTTP/1.1 push origin main
    if ($LASTEXITCODE -ne 0) { throw "push failed" }
    Write-Host "batch $batchNo ok ($($batch.Count) files, $([math]::Round($bytes/1MB,1)) MB)"
}
Write-Host "ALL DONE batches=$batchNo"
