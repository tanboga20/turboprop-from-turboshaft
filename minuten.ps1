param([string]$Out)
# minuten.ps1 <file>: one line a minute while the tests of a machine run: time, free memory, every MATLAB (id: memory: seconds of
# processor: threads) and its drawing browsers. In the result's folder ci_out; it tells a machine out of memory from a test that hangs.
New-Item -ItemType Directory -Force (Split-Path $Out) | Out-Null
$c = Get-CimInstance Win32_ComputerSystem; $p = Get-CimInstance Win32_Processor | Select-Object -First 1
Add-Content $Out ("machine: {0}, {1} cores, {2:n0} MB" -f $p.Name, $c.NumberOfLogicalProcessors, ($c.TotalPhysicalMemory/1MB))
while ($true) {
  try {
    $o = Get-CimInstance Win32_OperatingSystem
    $q = Get-Process | Where-Object { $_.ProcessName -match '^(MATLAB|MATLABWindow|matlab)$' }
    $m = ($q | Where-Object { $_.ProcessName -ne 'MATLABWindow' } | Sort-Object Id | ForEach-Object { "{0}:{1:n0}MB:{2:n0}s:{3}th" -f $_.Id, ($_.PrivateMemorySize64/1MB), $_.CPU, $_.Threads.Count }) -join ' '
    $w = $q | Where-Object { $_.ProcessName -eq 'MATLABWindow' }
    $ws = ($w | Measure-Object PrivateMemorySize64 -Sum).Sum/1MB; $wc = ($w | Measure-Object CPU -Sum).Sum
    Add-Content $Out ("{0} free {1:n0} MB commit left {2:n0} MB | {3} | windows {4}: {5:n0} MB {6:n0} s" -f (Get-Date -Format HH:mm:ss), ($o.FreePhysicalMemory/1KB), ($o.FreeVirtualMemory/1KB), $m, @($w).Count, $ws, $wc)
  } catch { Add-Content $Out ("{0} {1}" -f (Get-Date -Format HH:mm:ss), $_) }
  Start-Sleep 60
}
