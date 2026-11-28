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
if (!$env:ANGEL_HOST_DATA){$env:ANGEL_HOST_DATA="$env:USERPROFILE/Angel_AI_Standalone"}
$state=Join-Path $env:ANGEL_HOST_DATA 'native-ollama-alpha3.json'
$watchPath=Join-Path $env:ANGEL_HOST_DATA 'native-ollama-watch-alpha3.json'
$stopPath=Join-Path $env:ANGEL_HOST_DATA 'native-ollama-watch.stop'
if(!(Test-Path $state) -and !(Test-Path $watchPath)){Write-Host 'No managed AMD session recorded.';exit 0}
# Signal the supervisor even when Docker Desktop is not reachable.
New-Item -ItemType File -Path $stopPath -Force | Out-Null
& docker compose -f compose.amd.yaml stop
$dockerStopped=($LASTEXITCODE -eq 0)
if(!$dockerStopped){Write-Warning 'Docker unavailable or Angel stop failed. The managed native session will still be stopped; verify the container when Docker returns.'}
if(Test-Path $watchPath){
 $watch=Get-Content -LiteralPath $watchPath -Raw | ConvertFrom-Json
 $wp=Get-Process -Id $watch.pid -ErrorAction SilentlyContinue
 if($wp -and $wp.ProcessName -eq 'powershell' -and $wp.StartTime.ToUniversalTime().ToString('o') -eq $watch.started){
  $wp.WaitForExit(30000) | Out-Null
  if(!$wp.HasExited){throw 'AMD supervisor is still stopping. Do not start the CPU backend yet.'}
 }
 Remove-Item -LiteralPath $watchPath -ErrorAction SilentlyContinue
}
if(Test-Path $state){
 $saved=Get-Content $state -Raw | ConvertFrom-Json
 $proc=if($saved.pid){Get-Process -Id $saved.pid -ErrorAction SilentlyContinue}else{$null}
 if($proc){
  if($proc.ProcessName -ne 'ollama' -or $proc.StartTime.ToUniversalTime().ToString('o') -ne $saved.started -or $proc.Path -ne $saved.exe){Write-Warning 'Stale PID or process identity mismatch. No unrelated process will be stopped.';$proc=$null}
 }
 if($proc){
  & taskkill.exe /PID $proc.Id /T /F
  if($LASTEXITCODE -ne 0){throw 'Could not stop managed Ollama.'}
  $proc.WaitForExit(10000) | Out-Null
  if(!$proc.HasExited){throw 'Managed Ollama did not exit.'}
 }
 Remove-Item $state
}
Remove-Item -LiteralPath $stopPath -ErrorAction SilentlyContinue
Write-Host 'Managed AMD session stopped. Model and knowledge files preserved.' -ForegroundColor Green
if(!$dockerStopped){exit 1}

# SIG # Begin signature block
# MIIFggYJKoZIhvcNAQcCoIIFczCCBW8CAQExCzAJBgUrDgMCGgUAMGkGCisGAQQB
# gjcCAQSgWzBZMDQGCisGAQQBgjcCAR4wJgIDAQAABBAfzDtgWUsITrck0sYpfvNR
# AgEAAgEAAgEAAgEAAgEAMCEwCQYFKw4DAhoFAAQUFcj+PqcjgTM0DoaEvgQ8+4mx
# XIegggMWMIIDEjCCAfqgAwIBAgIQHMcFXO2KFp1HcmXs+nRW/DANBgkqhkiG9w0B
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
# BgkqhkiG9w0BCQQxFgQUHtX8+jb/7tezHOFa+IBLbAYsR2YwDQYJKoZIhvcNAQEB
# BQAEggEAK6AhTDrbYWkHSwlL8kj8/WbVrO41kfYKr+7yaJjbM0aLSC0LaFFPEb/Q
# BrOxodceEJfq9SDoUnLU6razDqjRnBeBTBthjLg5k5veShWzPJXIxKUY0kYA0ZMh
# +UmaEsbitZ74kgdT9jKEhwNnA6P9a9fzKN7dlTDcoYd3/+vRfLRqqtCrJ0uzdLkJ
# q37PVfh+43p5V5uDtKvSIqYC6BNmfeS1UBp5WYQukn42VbFKhYJknCj+JO5aaEqr
# MsIn1RyWi3oQv0EEJsWmaJLtlE+7VaeglK6TR63iAOPKTFxeIiwplFl61Dz+wd+w
# PQcn3A0pOsCQXAmcRxoqyIGiO6QBfw==
# SIG # End signature block
