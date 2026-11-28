param([string]$Source = "$env:USERPROFILE\Angel_Platform", [string]$Destination = "$env:USERPROFILE\Angel_AI_Standalone")
$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath $Source -PathType Container)) { throw 'Source missing.' }
if (Test-Path -LiteralPath $Destination) { throw 'Destination already exists. Refusing to overwrite. Use a new destination or move the existing folder after stopping Angel.' }
if (([IO.Path]::GetFullPath($Destination)).StartsWith(([IO.Path]::GetFullPath($Source)).TrimEnd('\')+'\', [StringComparison]::OrdinalIgnoreCase)) { throw 'Destination must not be inside source.' }
Write-Host 'Stop all Angel instances before copying. Use a verified backup as source if possible.'
if ((Read-Host 'Type COPY to confirm all Angel instances are stopped') -cne 'COPY') { throw 'Cancelled.' }
robocopy $Source $Destination /E /XJ /R:1 /W:1 /XD modules secure module_library /XF modules.json removed_modules.json
if ($LASTEXITCODE -ge 8) { throw 'Copy failed. Destination may be incomplete; do not start Angel using it.' }
Write-Host "Copied data to $Destination. Original remains unchanged."

# SIG # Begin signature block
# MIIFggYJKoZIhvcNAQcCoIIFczCCBW8CAQExCzAJBgUrDgMCGgUAMGkGCisGAQQB
# gjcCAQSgWzBZMDQGCisGAQQBgjcCAR4wJgIDAQAABBAfzDtgWUsITrck0sYpfvNR
# AgEAAgEAAgEAAgEAAgEAMCEwCQYFKw4DAhoFAAQUK/6a9Cx/0nrzIbz7nk2PMFTV
# oaKgggMWMIIDEjCCAfqgAwIBAgIQHMcFXO2KFp1HcmXs+nRW/DANBgkqhkiG9w0B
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
# BgkqhkiG9w0BCQQxFgQUaiza3DopFe0tBQz8Slh7Al4G6X4wDQYJKoZIhvcNAQEB
# BQAEggEAmVnZHXjyxtVr06YS6D0SDNxY78l59Uv2b9nPdLwEs1E0XVqJE3P5p/BN
# s9E0M7UDtOxdfEaaRNi+ci3HPad0qFlQtd409mO4Ch0fe5DpSjO/Qe27zTs8lk5O
# 81R2S86brD+2S5VRPAoEpsBaOt+w7aKX7hlSVahAKiqwGpZdmnVKkSSqiwIeCMzo
# k+527S8kNMYIqNWB7qzctVGyZZY3L3QzvZW4NC9wv/QArmNSMnFEtkKBpde4Zczs
# 8wjeTBL3j/btcEF2Lr6ffFcI1FS50xn7GVCWdykl0V4HVY//PdiGKRSCgnqde++d
# z+ih45crh/v5rJeeMfl7KGq7ZmWmuQ==
# SIG # End signature block
