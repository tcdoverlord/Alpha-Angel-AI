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
$ErrorActionPreference='Continue'
Get-CimInstance Win32_VideoController | Select-Object Name,DriverVersion,Status | Format-Table -AutoSize
try { $p=Invoke-RestMethod 'http://127.0.0.1:11435/api/ps' -TimeoutSec 5; $p.models | Select-Object name,size,size_vram,context_length,expires_at | Format-Table -AutoSize } catch {Write-Warning 'Native AMD server unavailable.'}
$root=if($env:ANGEL_HOST_DATA){$env:ANGEL_HOST_DATA}else{"$env:USERPROFILE/Angel_AI_Standalone"}
$log=Join-Path $root 'native-ollama-logs/stderr.log'
if(Test-Path $log){Get-Content $log -Tail 100}

# SIG # Begin signature block
# MIIFggYJKoZIhvcNAQcCoIIFczCCBW8CAQExCzAJBgUrDgMCGgUAMGkGCisGAQQB
# gjcCAQSgWzBZMDQGCisGAQQBgjcCAR4wJgIDAQAABBAfzDtgWUsITrck0sYpfvNR
# AgEAAgEAAgEAAgEAAgEAMCEwCQYFKw4DAhoFAAQUojMDu0nYuPlAkUdS9Xq73m1l
# RRSgggMWMIIDEjCCAfqgAwIBAgIQHMcFXO2KFp1HcmXs+nRW/DANBgkqhkiG9w0B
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
# BgkqhkiG9w0BCQQxFgQUT7fjCsPfW3HhnKV3u5AZLHTVYEcwDQYJKoZIhvcNAQEB
# BQAEggEAH8O/+Sr362fMgQNdUw3v3ntEPVBYpPwolcxql3qpb5Vpn8rOt94PPpuq
# I2hY4P12Kn4FCftPwRZJCVryB4izwMG4hu878YTOk0gCETlJGn6/DNcNVoWo7aiJ
# ldFq8wDpkLX7htX162fw5d/JNMOApQVuk9Y07tX+jVXIhj4rxSbAjB97UTSLyHiK
# 5GIf26SQjgsHAXTN5cY19QH0yhN9RTvB1lERf/DX2SP3SWZo6HcmR7QMf9nug7Er
# 37O/LvYxVkvx5Rjmh7/Ki7EZ/mPhEIEMSfMZtBMaOvXDp1RCm4tWjWhiip0BeiqB
# CdifYYSdSPp6127UEDLzjbAj8GEd7g==
# SIG # End signature block
