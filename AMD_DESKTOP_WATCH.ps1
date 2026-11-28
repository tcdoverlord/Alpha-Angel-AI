# Session-scoped native Ollama supervisor. Docker Desktop controls the Angel
# container; this process mirrors that running state for its own Ollama child.
# It does not install a service, scheduled task, or firewall exception.
param([Parameter(Mandatory=$true)][string]$StatePath)
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $StatePath
$watchPath=Join-Path $root 'native-ollama-watch-alpha3.json'
$stopPath=Join-Path $root 'native-ollama-watch.stop'
$logs=Join-Path $root 'native-ollama-logs'
$inspectOut=Join-Path $logs 'docker-inspect.tmp'
$inspectErr=Join-Path $logs 'docker-inspect-error.tmp'
$state=Get-Content -LiteralPath $StatePath -Raw | ConvertFrom-Json
$exe=$state.exe
$owned=$null
$lastNotice=''
function Notice([string]$Message) {
 if($script:lastNotice -ne $Message){Write-Output "$(Get-Date -Format o) $Message";$script:lastNotice=$Message}
}
function Save-State([int]$ProcessId,[string]$Started){
 $script:state.pid=$ProcessId
 $script:state.started=$Started
 $tmp="$StatePath.tmp"
 $script:state | ConvertTo-Json | Set-Content -LiteralPath $tmp -Encoding UTF8
 Move-Item -LiteralPath $tmp -Destination $StatePath -Force
}
function Resolve-Owned {
 if(!$script:state.pid){return $null}
 $p=Get-Process -Id $script:state.pid -ErrorAction SilentlyContinue
 if(!$p){return $null}
 if($p.ProcessName -ne 'ollama' -or $p.StartTime.ToUniversalTime().ToString('o') -ne $script:state.started -or $p.Path -ne $exe){throw 'Recorded native PID does not match its original executable and creation time. Refusing to stop it.'}
 return $p
}
function Stop-Owned {
 if($script:owned -and !$script:owned.HasExited){
  $verified=Resolve-Owned
  if($verified){
   & taskkill.exe /PID $verified.Id /T /F | Out-Host
   if($LASTEXITCODE -ne 0 -and !$verified.HasExited){throw 'Could not stop owned native Ollama.'}
   $verified.WaitForExit(10000) | Out-Null
   if(!$verified.HasExited){throw 'Native Ollama did not stop.'}
  }
 }
 $script:owned=$null
 Save-State 0 ''
}
function Get-AngelRunning {
 # A transient CLI failure is UNKNOWN, not a request to shut down inference.
 try {
  $p=Start-Process -FilePath 'docker.exe' -ArgumentList 'inspect --format "{{json .State.Running}}|{{json .Config.Env}}" alpha-angel-ai-angel-1' -RedirectStandardOutput $inspectOut -RedirectStandardError $inspectErr -WindowStyle Hidden -PassThru
  try {
   if(!$p.WaitForExit(6000)){try{$p.Kill()}catch{};return 'unknown'}
   $p.Refresh()
   if($p.ExitCode -ne 0){return 'unknown'}
   $value=(Get-Content -LiteralPath $inspectOut -Raw).Trim()
    $parts=$value -split '\|',2
   if($parts.Count -ne 2){return 'unknown'}
   $envList=ConvertFrom-Json -InputObject $parts[1]
   if($parts[0] -eq 'false' -or $envList -notcontains 'ANGEL_BACKEND_MODE=native-amd'){return 'stopped'}
   if($parts[0] -eq 'true'){return 'running'}
   return 'unknown'
  } finally {$p.Dispose()}
 } catch {Notice "Docker inspection failed: $_";return 'unknown'}
 finally {Remove-Item -LiteralPath $inspectOut,$inspectErr -ErrorAction SilentlyContinue}
}
function Start-Owned {
 if(Get-Process -Name 'ollama*' -ErrorAction SilentlyContinue){Notice 'Native start blocked: another Ollama process is running.';return}
 if(Get-NetTCPConnection -LocalPort 11435 -State Listen -ErrorAction SilentlyContinue){Notice 'Native start blocked: port 11435 is occupied.';return}
 $script:owned=Start-Process -FilePath $exe -ArgumentList 'serve' -RedirectStandardOutput (Join-Path $logs 'stdout.log') -RedirectStandardError (Join-Path $logs 'stderr.log') -WindowStyle Hidden -PassThru
 Save-State $script:owned.Id $script:owned.StartTime.ToUniversalTime().ToString('o')
 Notice 'Native Ollama started in response to Docker Desktop Start.'
}
try{
 $owned=Resolve-Owned
 $me=Get-Process -Id $PID
 @{pid=$PID;started=$me.StartTime.ToUniversalTime().ToString('o')} | ConvertTo-Json | Set-Content -LiteralPath $watchPath -Encoding UTF8
 Notice 'Native AMD desktop supervisor running.'
 $misses=0
 while(!(Test-Path -LiteralPath $stopPath)){
  try {
   $running=Get-AngelRunning
   if($running -eq 'running'){
    $misses=0
    if(!$owned -or $owned.HasExited){
     if($owned){Notice 'Native Ollama exited. Retrying after cooldown.';Start-Sleep -Seconds 8}
     if(!(Test-Path -LiteralPath $stopPath) -and (Get-AngelRunning) -eq 'running'){Start-Owned}
    }
   } elseif($running -eq 'stopped') {
    $misses++
    if($misses -ge 2 -and $owned){Stop-Owned;Notice 'Native Ollama stopped because Angel was explicitly stopped.'}
   } else {
    $misses=0
    Notice 'Docker state unknown; preserving native backend. Use STOP_AMD.bat for explicit shutdown.'
   }
  } catch {Notice "Supervisor loop error; retaining session: $_";Start-Sleep -Seconds 5}
  Start-Sleep -Seconds 2
 }
}finally{
 try{if($owned){Stop-Owned}}catch{Write-Warning $_}
 Remove-Item -LiteralPath $watchPath -ErrorAction SilentlyContinue
 Notice 'Native AMD desktop supervisor exited.'
}

# SIG # Begin signature block
# MIIFggYJKoZIhvcNAQcCoIIFczCCBW8CAQExCzAJBgUrDgMCGgUAMGkGCisGAQQB
# gjcCAQSgWzBZMDQGCisGAQQBgjcCAR4wJgIDAQAABBAfzDtgWUsITrck0sYpfvNR
# AgEAAgEAAgEAAgEAAgEAMCEwCQYFKw4DAhoFAAQU8/SbNpMyVETcuDhF2/l+6/9+
# S+OgggMWMIIDEjCCAfqgAwIBAgIQHMcFXO2KFp1HcmXs+nRW/DANBgkqhkiG9w0B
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
# BgkqhkiG9w0BCQQxFgQUht0Ao4OCSGXWGTqUdpwWtBkbZrcwDQYJKoZIhvcNAQEB
# BQAEggEAimHg24nvuxZdpMIOeSRKZzyj3t70+gXJTZ/SGtA+XqzFceDxPkDkpHgB
# rVQLRYS+IXxB6a8OmU4wxwEkVKQr7CiYUbi3WfzT7B+PSoAIqDVCgt/tGXLqdISC
# sFzS7a2HszBJTAScG4XEegO4dss8JKcb7f0iQVH5+lvqO4NxTtjtVv4qIfG1T0ip
# 9ZEeMXBOB8kHqL+hm36rlTT/6AJwePOypM2cU747LwvplngwVWiznL6tRFGCErIm
# 82rwxq741ddnDS67911nx9Oryr1+miQbHe0szaBLX+PDiEYV5WCeq8daHQ+frJum
# aPi01ZcUzYSwZsxSZBoWlwWEzpwYhA==
# SIG # End signature block
