# Native Windows control panel. Run under the existing PowerShell signing policy.
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
$form = New-Object Windows.Forms.Form
$form.Text = 'Alpha Angel AI - Docker Alpha 3'
$form.Size = New-Object Drawing.Size(540,620)
$form.StartPosition = 'CenterScreen'
$form.BackColor = [Drawing.Color]::FromArgb(23,27,35)
$form.ForeColor = [Drawing.Color]::WhiteSmoke
$form.Font = New-Object Drawing.Font('Segoe UI',11)
$title = New-Object Windows.Forms.Label
$title.Text = 'ALPHA ANGEL AI'
$title.Font = New-Object Drawing.Font('Segoe UI',22,[Drawing.FontStyle]::Bold)
$title.Location = New-Object Drawing.Point(20,14)
$title.Size = New-Object Drawing.Size(480,42)
$form.Controls.Add($title)
$sub = New-Object Windows.Forms.Label
$sub.Text = '5.0 Docker Alpha 3 | One assistant. One inference service.'
$sub.Location = New-Object Drawing.Point(22,62)
$sub.Size = New-Object Drawing.Size(475,35)
$form.Controls.Add($sub)
$script:activeProcess = $null
$buttons = @()
$actions = @(
    @('Install / Repair CPU','INSTALL_ANGEL.bat'),@('Start CPU','START_CPU.bat'),
    @('Start AMD Vulkan','START_AMD.bat'),@('Stop AMD session','STOP_AMD.bat'),
    @('Stop Angel','STOP_ANGEL.bat'),@('Restart Angel','RESTART_ANGEL.bat'),
    @('Update Ollama','UPDATE_OLLAMA.bat'),@('Model Manager','UPDATE_MODELS.bat'),
    @('Backup memory','BACKUP_ANGEL.bat'),@('AMD Diagnostics','DIAGNOSE_AMD.bat')
)
$status = New-Object Windows.Forms.Label
$status.Text = 'Start Docker Desktop before installing or starting Angel.'
$status.Location = New-Object Drawing.Point(22,430)
$status.Size = New-Object Drawing.Size(475,75)
$form.Controls.Add($status)
for ($i=0; $i -lt $actions.Count; $i++) {
    $b = New-Object Windows.Forms.Button
    $b.Text = $actions[$i][0]
    $b.Tag = $actions[$i][1]
    $b.Location = New-Object Drawing.Point((22+($i%2)*245),(108+[Math]::Floor($i/2)*59))
    $b.Size = New-Object Drawing.Size(230,48)
    $b.FlatStyle = 'Flat'
    $b.BackColor = [Drawing.Color]::FromArgb(38,53,76)
    $b.ForeColor = [Drawing.Color]::WhiteSmoke
    $b.Add_Click({param($sender,$eventArgs)
        try {
            $script:activeProcess = Start-Process -FilePath $env:ComSpec -ArgumentList "/d /c $($sender.Tag)" -WorkingDirectory $PSScriptRoot -PassThru
            foreach($button in $buttons) { $button.Enabled = $false }
            $status.Text = 'Operation launched. Review its console output and close any prompts.'
        } catch { $status.Text = $_.Exception.Message }
    })
    $form.Controls.Add($b)
    $buttons += $b
}
$timer = New-Object Windows.Forms.Timer
$timer.Interval = 500
$timer.Add_Tick({
    if ($null -ne $script:activeProcess -and $script:activeProcess.HasExited) {
        $status.Text = "Last operation exit code: $($script:activeProcess.ExitCode). Check console or Diagnostics for details."
        $script:activeProcess.Dispose()
        $script:activeProcess = $null
        foreach($button in $buttons) { $button.Enabled = $true }
    }
})
$form.Add_FormClosing({param($sender,$e) if($null -ne $script:activeProcess -and -not $script:activeProcess.HasExited){$e.Cancel=$true;$status.Text='Finish the active operation before closing this panel.'}})
$timer.Start()
[void]$form.ShowDialog()
$timer.Dispose()
$form.Dispose()


# SIG # Begin signature block
# MIIFggYJKoZIhvcNAQcCoIIFczCCBW8CAQExCzAJBgUrDgMCGgUAMGkGCisGAQQB
# gjcCAQSgWzBZMDQGCisGAQQBgjcCAR4wJgIDAQAABBAfzDtgWUsITrck0sYpfvNR
# AgEAAgEAAgEAAgEAAgEAMCEwCQYFKw4DAhoFAAQU8KFU3JGz71rOumMhW7LcqUZk
# rHugggMWMIIDEjCCAfqgAwIBAgIQHMcFXO2KFp1HcmXs+nRW/DANBgkqhkiG9w0B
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
# BgkqhkiG9w0BCQQxFgQUK35HIGO8HPFoh3P5dgCOHKJNCuowDQYJKoZIhvcNAQEB
# BQAEggEAX2mMxuOSo49F8gIvzPf1whWrqIWST3EUy02iFGNoriOL9ph9aa84SFzR
# 9J6brRmscBT51qYeng0DtacPZQDkHZLQNUP9bId2+X3erBWYxuvsNXqHtwnk0UK+
# 61OC+xOq7a2vBeVYK2PdF2Tz2bLIgac9bYu7J2ac9CaiUWVUM2CHwFVfrxmTAQkz
# YQCVjecyNpAsdA99ITt/+i87/xnvw7/w2/8XCrDcGaFnwSxjEC54BEE00Q/YqtgI
# uZSLEypL0SLXgKlRj4A2kYsM046cLiMtNSoDRatbOs2L0uJbyYvWxAlenLxwmN//
# 3yqT1BT9eoDmN6zPBshASalHMc4YWw==
# SIG # End signature block
