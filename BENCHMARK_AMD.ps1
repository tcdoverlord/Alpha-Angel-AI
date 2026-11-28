param([string]$Model='llama3.2:3b')
$ErrorActionPreference='Stop'
if($Model -notmatch '^[a-zA-Z0-9][a-zA-Z0-9._:/-]*$' -or $Model -match ':cloud'){throw 'Use an installed local model name.'}
$angel=Invoke-RestMethod 'http://127.0.0.1:8765/api/models' -TimeoutSec 25
if($angel.backend_mode -ne 'native-amd'){throw 'Start native AMD mode first.'}
if($angel.generation -or $angel.job.state -eq 'running'){throw 'Finish active chats or downloads first.'}
$tags=Invoke-RestMethod 'http://127.0.0.1:11435/api/tags' -TimeoutSec 10
if($tags.models.name -notcontains $Model){throw 'Model not present. No download was attempted.'}
Write-Host "Testing existing model $Model. This may require a cold load." -ForegroundColor Cyan
$body=@{model=$Model;messages=@(@{role='user';content='Explain in two short sentences why the sky appears blue.'});stream=$false;keep_alive='60m';options=@{num_ctx=4096;num_predict=128}} | ConvertTo-Json -Depth 5
$r=Invoke-RestMethod -Uri 'http://127.0.0.1:11435/api/chat' -Method Post -ContentType 'application/json' -Body $body -TimeoutSec 600
$p=Invoke-RestMethod 'http://127.0.0.1:11435/api/ps' -TimeoutSec 10
$loaded=$p.models | Where-Object {$_.name -eq $Model -or $_.model -eq $Model} | Select-Object -First 1
$rate=if($r.eval_duration -gt 0){[Math]::Round($r.eval_count*1e9/$r.eval_duration,2)}else{'Unknown'}
$gpu=if($null -ne $loaded.size_vram){[Math]::Round($loaded.size_vram/1GB,2)}else{'Unknown'}
[pscustomobject]@{Model=$Model;VisibleAnswer=[bool]$r.message.content;TokensPerSecond=$rate;LoadSeconds=[Math]::Round($r.load_duration/1e9,2);ReportedGpuGiB=$gpu;ReportedContext=$loaded.context_length} | Format-List
Write-Host $r.message.content
if($null -eq $loaded.size_vram){Write-Warning 'GPU allocation is unknown; inspect native logs.'}
elseif($loaded.size_vram -eq 0){Write-Warning 'Model reports CPU-only allocation. GPU acceleration was not verified.'}
else{Write-Host 'GPU memory is reported. Verify the discrete Radeon device in native logs or Task Manager.' -ForegroundColor Green}

# SIG # Begin signature block
# MIIFggYJKoZIhvcNAQcCoIIFczCCBW8CAQExCzAJBgUrDgMCGgUAMGkGCisGAQQB
# gjcCAQSgWzBZMDQGCisGAQQBgjcCAR4wJgIDAQAABBAfzDtgWUsITrck0sYpfvNR
# AgEAAgEAAgEAAgEAAgEAMCEwCQYFKw4DAhoFAAQUb1N+b6ztxi01C5QVAtfrJPsE
# a06gggMWMIIDEjCCAfqgAwIBAgIQHMcFXO2KFp1HcmXs+nRW/DANBgkqhkiG9w0B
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
# BgkqhkiG9w0BCQQxFgQU6L60QMxcO23OHJMUTXHDPcD56LMwDQYJKoZIhvcNAQEB
# BQAEggEAMRvnpywxRocIU9QDdhh8JqU4wy8+hZt6xDmqj4p1wpB9eSGEfd/PrY5Q
# M2mNkELpGffIYXUiKQNK1FLvHOtcwyaPwtdRCo8Zdooj7vIJY1J9W/7VUhG1GMsJ
# HSAFwy8Y0FY8Izy7D9U7GYOWqZGZuBVaAV0KACUVzh0svZX/2WsknsNU1EfGrCDk
# V13L7QdcfzEWIaQjW1PkKbJtzOzkfCCFQNkxbaTN6kF2pwmu30qrGY0rfCbAld6s
# WoDnRuebCaunaJ8Mkg0InESK1QTMwR8KiNA5r8x0ysybJR9BiygeTSeVThKSAc+y
# bxbqnHTDgmeNozW6U7k3QaQIU75RjA==
# SIG # End signature block
