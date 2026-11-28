# Talkverse 번역 — Tailscale 기기(폰·노트북·맥미니)에서 PC 의 Ollama 를 부를 수 있게 연다. 2026-09-27
#   :11435 = 3090 인스턴스(TranslateGemma 12B 주력, TaxQA 와 공용) / :11434 = 2060 인스턴스(TranslateGemma 4B 백업)
# 두 Ollama 는 127.0.0.1 바인딩 그대로 두고(재시작 불필요), Tailscale IP 에만 portproxy + 방화벽(100.64.0.0/10 한정)을 건다.
# PC 에서 관리자 PowerShell 로 실행:  powershell -ExecutionPolicy Bypass -File D:\translate_tailnet.ps1
# 되돌리기:                          powershell -ExecutionPolicy Bypass -File D:\translate_tailnet.ps1 -Remove
param([switch]$Remove)
$ts = '100.127.143.37'
foreach ($p in 11435, 11434) {
  netsh interface portproxy delete v4tov4 listenaddress=$ts listenport=$p 2>$null | Out-Null
  Get-NetFirewallRule -DisplayName "Talkverse Ollama $p (Tailscale only)" -ErrorAction SilentlyContinue | Remove-NetFirewallRule
  if (-not $Remove) {
    netsh interface portproxy add v4tov4 listenaddress=$ts listenport=$p connectaddress=127.0.0.1 connectport=$p | Out-Null
    New-NetFirewallRule -DisplayName "Talkverse Ollama $p (Tailscale only)" -Direction Inbound -Protocol TCP `
      -LocalPort $p -LocalAddress $ts -RemoteAddress 100.64.0.0/10 -Action Allow | Out-Null
  }
}
netsh interface portproxy show v4tov4
