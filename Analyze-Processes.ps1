param(
    [int]$MemoryThresholdMB = 100
)

Write-Host "Process Resource Analyzer Started..."
Write-Host "Memory Threshold: $MemoryThresholdMB MB"
Write-Host ""

Write-Host "Getting process list..." -ForegroundColor Yellow
$tasklistOutput = tasklist.exe /FO CSV /NH
Write-Host "Found $($tasklistOutput.Count) processes"
Write-Host ""

Write-Host "Parsing process data..." -ForegroundColor Yellow
$processes = $tasklistOutput | ConvertFrom-Csv -Header "ImageName", "PID", "SessionName", "SessionNumber", "MemUsage"

$processes | Select-Object -First 5 | Format-Table

Write-Host "Cleaning memory data..." -ForegroundColor Yellow
$cleanedProcesses = $processes | ForEach-Object {
    # Remove space, comma and K from MemUsage and convert to MB
    $memoryKB = $_.MemUsage -replace '[,\s]','' -replace 'K',''
    $memoryMB = [math]::Round([decimal]$memoryKB / 1024, 2)
    
    # create new object with cleaned data
    [PSCustomObject]@{
        ImageName = $_.ImageName
        PID = $_.PID
        MemUsageMB = $memoryMB
        OriginalMemUsage = $_.MemUsage
    }
}


$cleanedProcesses | Select-Object -First 5 | Format-Table


Write-Host "`nGenerating report..." -ForegroundColor Green
$highMemoryProcesses = $cleanedProcesses | Where-Object { $_.MemUsageMB -gt $MemoryThresholdMB }

Write-Host "PROCESSES EXCEEDING MEMORY THRESHOLD ($MemoryThresholdMB MB):" -ForegroundColor Red
Write-Host "=" * 60


$groupedProcesses = $highMemoryProcesses | Group-Object ImageName

foreach ($group in $groupedProcesses) {
    Write-Host "`nProcess: $($group.Name)" -ForegroundColor Yellow
    Write-Host "Instance Count: $($group.Count)" -ForegroundColor Cyan
    
    foreach ($process in $group.Group) {
        Write-Host "  PID: $($process.PID) | Memory: $($process.MemUsageMB) MB (was: $($process.OriginalMemUsage))"
    }
    Write-Host "-" * 50
}

# Summary
Write-Host "`nSUMMARY:" -ForegroundColor Green
Write-Host "Total processes analyzed: $($processes.Count)"
Write-Host "Processes exceeding threshold: $($highMemoryProcesses.Count)"
Write-Host "Unique high-memory processes: $($groupedProcesses.Count)"