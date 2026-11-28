# Native Ollama acceleration. No global environment changes or firewall rules.
[CmdletBinding()]
param([ValidateSet('Vulkan','Auto')][string]$Acceleration='Vulkan', [string]$VulkanDevices='', [switch]$HostNetworking)
$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
# Read only the two configured storage paths; do not execute .env contents.
if(Test-Path '.env'){
 foreach($line in Get-Content '.env'){
  if($line -match '^\s*(ANGEL_HOST_DATA|ANGEL_HOST_MODELS)\s*=\s*(.+?)\s*$'){
   $key=$Matches[1];$value=$Matches[2].Trim('"').Trim("'")
   if(![Environment]::GetEnvironmentVariable($key,'Process')){[Environment]::SetEnvironmentVariable($key,$value,'Process')}
  }
 }
}
if (-not $env:ANGEL_HOST_DATA) {$env:ANGEL_HOST_DATA="$env:USERPROFILE/Angel_AI_Standalone"}
if (-not $env:ANGEL_HOST_MODELS) {$env:ANGEL_HOST_MODELS="$env:USERPROFILE/.ollama/models"}
$state=Join-Path $env:ANGEL_HOST_DATA 'native-ollama-alpha3.json'
$composeFile=if($HostNetworking){'compose.amd.hostnet.yaml'}else{'compose.amd.yaml'}
$endpoint=if($HostNetworking){'http://127.0.0.1:11435'}else{'http://host.docker.internal:11435'}
$watchPath=Join-Path $env:ANGEL_HOST_DATA 'native-ollama-watch-alpha3.json'
$stopPath=Join-Path $env:ANGEL_HOST_DATA 'native-ollama-watch.stop'
function Invoke-Docker { & docker @args; if ($LASTEXITCODE -ne 0) {throw "Docker command failed: $args"} }
if (!(Test-Path (Join-Path $env:ANGEL_HOST_MODELS 'blobs')) -or !(Test-Path (Join-Path $env:ANGEL_HOST_MODELS 'manifests'))) {throw 'Existing model directory not found. No models will be downloaded.'}
if (!(Test-Path $env:ANGEL_HOST_DATA)) {throw 'Existing Angel memory directory not found. Set ANGEL_HOST_DATA correctly.'}
$exe=(Get-Command ollama.exe -ErrorAction SilentlyContinue).Source
if (!$exe) {$exe=Join-Path $env:LOCALAPPDATA 'Programs\Ollama\ollama.exe'}
if (!(Test-Path $exe)) {throw 'Native Ollama not found. Install the Windows release first.'}
if ($VulkanDevices -and $VulkanDevices -notmatch '^\d+(,\d+)*$') {throw 'Use a comma-separated list of Vulkan device indices.'}
if ((Test-Path $state) -or (Test-Path $watchPath)) {throw 'A managed native Ollama session is recorded. Use STOP_AMD.bat first, or Docker Desktop Start if the supervisor is active.'}
if (Get-Process -Name 'ollama*' -ErrorAction SilentlyContinue) {throw 'Quit the existing Windows Ollama tray app and server first. No unrelated processes were stopped.'}
if (Get-NetTCPConnection -LocalPort 11435 -State Listen -ErrorAction SilentlyContinue) {throw 'Port 11435 already in use.'}
Get-CimInstance Win32_VideoController | Select-Object Name,DriverVersion,Status | Format-Table -AutoSize
Invoke-Docker info --format '{{.ServerVersion}}'
Invoke-Docker compose -f compose.yaml config --quiet
Invoke-Docker compose -f $composeFile config --quiet
Invoke-Docker compose -f compose.yaml build angel
Write-Host 'Stopping Docker CPU mode before sharing the model library...' -ForegroundColor Cyan
Invoke-Docker compose -f compose.yaml stop
$env:OLLAMA_HOST='127.0.0.1:11435'
$env:OLLAMA_MODELS=$env:ANGEL_HOST_MODELS
$env:OLLAMA_NO_CLOUD='1'
$env:OLLAMA_KEEP_ALIVE='60m'
$env:OLLAMA_NUM_PARALLEL='1'
$env:OLLAMA_MAX_LOADED_MODELS='1'
$env:OLLAMA_VULKAN=if($Acceleration -eq 'Vulkan'){'1'}else{'0'}
if($VulkanDevices){$env:GGML_VK_VISIBLE_DEVICES=$VulkanDevices}
elseif(Test-Path Env:GGML_VK_VISIBLE_DEVICES){Remove-Item Env:GGML_VK_VISIBLE_DEVICES}
$logs=Join-Path $env:ANGEL_HOST_DATA 'native-ollama-logs'
New-Item -ItemType Directory -Force $logs | Out-Null
$proc=$null
$watcher=$null
try {
 $proc=Start-Process -FilePath $exe -ArgumentList 'serve' -RedirectStandardOutput (Join-Path $logs 'stdout.log') -RedirectStandardError (Join-Path $logs 'stderr.log') -WindowStyle Hidden -PassThru
 @{pid=$proc.Id;started=$proc.StartTime.ToUniversalTime().ToString('o');exe=$exe;mode=$Acceleration} | ConvertTo-Json | Set-Content $state -Encoding UTF8
 $ready=$false
 for($i=0;$i -lt 45;$i++){
   if($proc.HasExited){throw 'Native Ollama exited; review stderr.log.'}
   try{$tags=Invoke-RestMethod 'http://127.0.0.1:11435/api/tags' -TimeoutSec 2;$ready=$true;break}catch{Start-Sleep -Seconds 1}
 }
 if(!$ready){throw 'Native Ollama did not become ready.'}
 $tags.models | Select-Object name,size | Format-Table -AutoSize
 # Verify the loopback-only server is accessible from Docker before switching.
 Invoke-Docker compose -f $composeFile run --rm --no-deps --entrypoint python angel -c "from angel_platform.model_manager import ModelManager; print([m['name'] for m in ModelManager('/data','$endpoint').catalog()])"
 # Intentional mode change: obsolete CPU container removed, not its volume.
 Invoke-Docker compose -f $composeFile up -d --no-build --remove-orphans --wait
 $identity=Invoke-RestMethod http://127.0.0.1:8765/api/identity -TimeoutSec 10
 if($identity.build -ne "5.0.0-docker-alpha3.1"){throw "Angel did not report the expected Alpha 3.1 build."}
 Remove-Item -LiteralPath $stopPath -ErrorAction SilentlyContinue
 $watchScript=Join-Path $PSScriptRoot 'AMD_DESKTOP_WATCH.ps1'
 $watchArgs='-NoProfile -ExecutionPolicy Bypass -File "' + $watchScript + '" -StatePath "' + $state + '"'
 $watcher=Start-Process -FilePath 'powershell.exe' -ArgumentList $watchArgs -WindowStyle Hidden -PassThru -RedirectStandardOutput (Join-Path $logs 'supervisor.log') -RedirectStandardError (Join-Path $logs 'supervisor-errors.log')
 for($i=0;$i -lt 20 -and !(Test-Path $watchPath);$i++){if($watcher.HasExited){break};Start-Sleep -Milliseconds 250}
 if(!(Test-Path $watchPath) -or $watcher.HasExited){throw 'AMD desktop supervisor failed to initialize.'}
 Write-Host 'Native backend reachable. GPU acceleration is not verified until a model loads.' -ForegroundColor Green
 Write-Host 'Desktop Start/Stop is linked to native Ollama while the session supervisor runs. STOP_AMD.bat exits the entire AMD session.'
 Write-Host 'After Windows restarts, run STOP_AMD.bat to clear stale session metadata, then START_AMD.bat again.'
 Start-Process 'http://127.0.0.1:8765/'
} catch {
 Write-Warning $_
 if($watcher -and !$watcher.HasExited){New-Item -ItemType File -Path $stopPath -Force | Out-Null;$watcher.WaitForExit(20000) | Out-Null}
 if($watcher -and !$watcher.HasExited){Write-Warning 'Supervisor is still running; use STOP_AMD.bat before CPU mode.';exit 1}
 & docker compose -f $composeFile stop | Out-Host
 if($proc -and !$proc.HasExited){ & taskkill.exe /PID $proc.Id /T /F | Out-Host }
 if($proc -and !$proc.HasExited){Write-Warning 'Native process may still be running. Do not start Docker Ollama until it is stopped.'} else {Remove-Item $state,$watchPath,$stopPath -ErrorAction SilentlyContinue}
 Write-Warning 'No models or knowledge were deleted. Review logs, then use START_CPU.bat to restore Docker CPU mode.'
 exit 1
}

# SIG # Begin signature block
# MIIFggYJKoZIhvcNAQcCoIIFczCCBW8CAQExCzAJBgUrDgMCGgUAMGkGCisGAQQB
# gjcCAQSgWzBZMDQGCisGAQQBgjcCAR4wJgIDAQAABBAfzDtgWUsITrck0sYpfvNR
# AgEAAgEAAgEAAgEAAgEAMCEwCQYFKw4DAhoFAAQUGMSdBjR6pDREd47Zrk1SLKXU
# 2N2gggMWMIIDEjCCAfqgAwIBAgIQHMcFXO2KFp1HcmXs+nRW/DANBgkqhkiG9w0B
# AQsFADAhMR8wHQYDVQQDDBZIVi1Db2RlU2lnbi0yMDI2LUdFTjAxMB4XDTI2MDYx
# NzIxNTE1OVoXDTI4MDYxNzIyMDIwMFowITEfMB0GA1UEAwwWSFYtQ29kZVNpZ24t
# MjAyNi1HRU4wMTCCASIwDQYJKoZIhvcNAQEBBQADggEPADCCAQoCggEBALV12gWV
# R1hHoSdHbVR5dyp99H5SL+b0VGPyxoZqPLz4GGGSzn3qdxgSEwduofW56UGcHFMF
# N3zI/YNh7tuyEIsLSQXKc1TiwqtD1b0D+XwGKY9Ns0Hc9eSSmCL2Yk7TTNVyMyyH
# P3fbK5aMokWFrSTbZnTmU0+ufcQkQaNygjrR2j3O+JOZyey6XlqV8WKxl5RN76WX
# v2baG0OP6ypswPFabSwrYblCfyfPgIQRtD1VFEG0B0WO3u+Agr9TMdrgDUW+JFPI
# eM06JfOHh2emr8lw/ijNFBojDxLDBnzcKUjbCn24QlC+qsLc3dRKv1JIDWP5DAuF
# PKa7E0h4zucm/LkCAwEAAaNGMEQwDgYDVR0PAQH/BAQDAgeAMBMGA1UdJQQMMAoG
# CCsGAQUFBwMDMB0GA1UdDgQWBBTv7z2lwMtf0vCCeuDDIyD3JiQKkzANBgkqhkiG
# 9w0BAQsFAAOCAQEAAtYpBx4018O+twFqLjZxMjRFPLI9rdN4+9msTd3e0bAmzPFU
# jRQO/8H/PsWNbKcPihugAc66YV8rWtQvDGO1XBy414jdgRzCOXLvrJWrt2N2nmBV
# opWK40pPzIhCC+EX1oX/mEEZVjoyzALXL5S55pygDCqY9n6ccG1qdDZ4Uy30Mz2A
# cAL1e8Try2gejKLJCUFoZErzmK289b2B8F7Howe9h8bekD1xWuUUR3+MGKYqP4Go
# HQ+dn8hpP2v2SslGouppBVs+T3MknKt1pP1f8VGpW53rzKZkxcNxQ/LzJO9gKzON
# mmlY+EWUXaYp9a0+7qCRvosdkf1bcx/y236y7zGCAdYwggHSAgEBMDUwITEfMB0G
# A1UEAwwWSFYtQ29kZVNpZ24tMjAyNi1HRU4wMQIQHMcFXO2KFp1HcmXs+nRW/DAJ
# BgUrDgMCGgUAoHgwGAYKKwYBBAGCNwIBDDEKMAigAoAAoQKAADAZBgkqhkiG9w0B
# CQMxDAYKKwYBBAGCNwIBBDAcBgorBgEEAYI3AgELMQ4wDAYKKwYBBAGCNwIBFTAj
# BgkqhkiG9w0BCQQxFgQUxNqpCjKVQ8J+94wLk8QwfKpD8AkwDQYJKoZIhvcNAQEB
# BQAEggEArktargrhF+iYkaA2+fhSy06lXEg7LWAw2mU5SlFXvx2Ntv2iLC5VgH82
# ztEnDnx5u997/S8vhNYVHdEKfDd38vL7WIek+Ijlj/zlBYC3CsvE+ZiEf7al37Gp
# VZpka3jT4iXxsCWIffLb4RcgRh9mdoAvvmk6yzp4AL8+98Rfnkl7FOYjN2fHpFD6
# 5t+VzC9+l3zARhlNhgJUSFtFytIgnsJligulvNCsMCX+EBcsHzDCD0SXJg+2BXEm
# keipUBG45syxRB3OWhQZEkkGRKMKjtPWp21NkravWmn/+9LgyIcPPtJsc+O5/MLz
# eaQoDE3PAHCuhjeLZmv+nUkMn6gfPA==
# SIG # End signature block
