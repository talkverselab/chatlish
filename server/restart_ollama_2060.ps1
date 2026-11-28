# Restart the hung 2060 Ollama (:11434) through its scheduled task. The 3090 instance (:11435) is not touched.
# Run by the user:  ssh Administrator@100.127.143.37 "powershell -NoProfile -ExecutionPolicy Bypass -File D:\restart_ollama_2060.ps1"
$ProgressPreference = "SilentlyContinue"
$t = "Talkverse Ollama (2060)"
$p = (Get-NetTCPConnection -LocalPort 11434 -State Listen -ErrorAction SilentlyContinue | Select-Object -First 1).OwningProcess
Stop-ScheduledTask -TaskName $t
if ($p) {
  Get-CimInstance Win32_Process | Where-Object { $_.ParentProcessId -eq $p -and $_.Name -eq "llama-server.exe" } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
  Stop-Process -Id $p -Force -ErrorAction SilentlyContinue
}
Start-Sleep 3
Start-ScheduledTask -TaskName $t
Start-Sleep 10
try { "2060 :11434 -> " + (Invoke-WebRequest -UseBasicParsing -TimeoutSec 10 http://127.0.0.1:11434/api/tags).StatusCode } catch { "2060 :11434 -> no answer yet" }
try { "3090 :11435 -> " + (Invoke-WebRequest -UseBasicParsing -TimeoutSec 10 http://127.0.0.1:11435/api/tags).StatusCode } catch { "3090 :11435 -> no answer" }
