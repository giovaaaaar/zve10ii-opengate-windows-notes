# ZV-E10 II Unlock - GUI launcher (RAM-only, reversible with a cold boot)
# Applies the community USB patches via the existing kits. Nothing is flashed.
# Each patch is routed to whichever configured kit provides it (auto-detected).

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

# ---------- paths / config ----------
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ConfigPath = Join-Path $ScriptDir 'zve10ii-unlock-kits.txt'   # one kit "windows" folder per line
$RelApply = 'tools\camera_tests\CT6_memory_read_check\zve10m2_apply.py'
$ZadigUrl = 'https://github.com/pbatard/libwdi/releases/download/v1.5.1/zadig-2.9.exe'
$DrvFlag  = Join-Path $ScriptDir 'zve10ii-unlock-drivers.txt'  # created once drivers are set up

function Get-ApplyPath([string]$kitWin) { Join-Path $kitWin $RelApply }
function Test-Kit([string]$kitWin) { Test-Path (Get-ApplyPath $kitWin) }

function Load-Kits {
    $kits = @()
    if (Test-Path $ConfigPath) {
        $kits = Get-Content $ConfigPath | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne '' -and (Test-Kit $_) }
    }
    if (-not $kits -or $kits.Count -eq 0) {
        # auto-detect: sibling kit-*\windows under the FirmwareSony folder (two levels up from this script)
        $base = Split-Path -Parent (Split-Path -Parent $ScriptDir)
        if ($base -and (Test-Path $base)) {
            $found = Get-ChildItem -Path $base -Directory -Filter 'kit-*' -ErrorAction SilentlyContinue |
                ForEach-Object { Join-Path $_.FullName 'windows' } | Where-Object { Test-Kit $_ }
            if ($found) { $kits = @($found); $kits | Set-Content -Path $ConfigPath -Encoding UTF8 }
        }
    }
    return ,@($kits)
}

function Find-KitFor([string]$step, [array]$kits, [string]$needFlag='') {
    foreach ($k in $kits) {
        $ap = Get-ApplyPath $k
        if (Select-String -Path $ap -Pattern ('"' + [regex]::Escape($step) + '"\s*:') -Quiet) {
            if ($needFlag -eq '' -or (Select-String -Path $ap -Pattern ([regex]::Escape($needFlag)) -Quiet)) {
                return $k
            }
        }
    }
    return $null
}

$Kits = Load-Kits

# ---------- theme ----------
$cBg    = [System.Drawing.Color]::FromArgb(28,28,30)
$cPanel = [System.Drawing.Color]::FromArgb(38,38,42)
$cText  = [System.Drawing.Color]::FromArgb(235,235,235)
$cMuted = [System.Drawing.Color]::FromArgb(150,150,155)
$cAccent= [System.Drawing.Color]::FromArgb(45,212,191)
$cWarn  = [System.Drawing.Color]::FromArgb(245,180,90)
$fTitle = New-Object System.Drawing.Font('Segoe UI',15,[System.Drawing.FontStyle]::Bold)
$fHead  = New-Object System.Drawing.Font('Segoe UI',10,[System.Drawing.FontStyle]::Bold)
$fBody  = New-Object System.Drawing.Font('Segoe UI',10)
$fMono  = New-Object System.Drawing.Font('Consolas',9)

$form = New-Object System.Windows.Forms.Form
$form.Text = 'ZV-E10 II  -  Unlock'
$form.Size = New-Object System.Drawing.Size(600,720)
$form.StartPosition = 'CenterScreen'
$form.BackColor = $cBg
$form.ForeColor = $cText
$form.Font = $fBody
$form.FormBorderStyle = 'FixedSingle'
$form.MaximizeBox = $false

$title = New-Object System.Windows.Forms.Label
$title.Text = 'ZV-E10 II  -  Unlock'
$title.Font = $fTitle; $title.ForeColor = $cAccent
$title.AutoSize = $true; $title.Location = New-Object System.Drawing.Point(20,16)
$form.Controls.Add($title)

$sub = New-Object System.Windows.Forms.Label
$sub.Text = 'Solo RAM - reversible apagando en frio (bateria ~10 s)'
$sub.ForeColor = $cMuted; $sub.AutoSize = $true
$sub.Location = New-Object System.Drawing.Point(22,48)
$form.Controls.Add($sub)

# ---------- Driver banner (shown only if drivers not configured) ----------
$pnlDrv = New-Object System.Windows.Forms.Panel
$pnlDrv.Size = New-Object System.Drawing.Size(545,46)
$pnlDrv.BackColor = [System.Drawing.Color]::FromArgb(58,46,30)
$form.Controls.Add($pnlDrv)
$lblDrv = New-Object System.Windows.Forms.Label
$lblDrv.Text = 'Drivers USB sin configurar (necesario para conectar)'
$lblDrv.ForeColor = $cWarn; $lblDrv.Font = $fBody; $lblDrv.AutoSize = $true
$lblDrv.Location = New-Object System.Drawing.Point(12,13)
$pnlDrv.Controls.Add($lblDrv)
$btnDrv = New-Object System.Windows.Forms.Button
$btnDrv.Text = 'Configurar drivers'; $btnDrv.Font = $fBody
$btnDrv.BackColor = $cWarn; $btnDrv.ForeColor = [System.Drawing.Color]::Black
$btnDrv.FlatStyle = 'Flat'; $btnDrv.FlatAppearance.BorderSize = 0
$btnDrv.Location = New-Object System.Drawing.Point(380,7); $btnDrv.Size = New-Object System.Drawing.Size(155,32)
$pnlDrv.Controls.Add($btnDrv)

# ---------- Estado USB (reader) ----------
$grpSt = New-Object System.Windows.Forms.GroupBox
$grpSt.Text = 'Estado USB'; $grpSt.ForeColor = $cText; $grpSt.Font = $fHead
$grpSt.Location = New-Object System.Drawing.Point(20,76)
$grpSt.Size = New-Object System.Drawing.Size(545,104)
$grpSt.BackColor = $cPanel
$form.Controls.Add($grpSt)

$lblMsc = New-Object System.Windows.Forms.Label
$lblMsc.Font = $fBody; $lblMsc.ForeColor = $cMuted; $lblMsc.AutoSize = $true
$lblMsc.Location = New-Object System.Drawing.Point(16,26); $lblMsc.Text = 'Camara (MSC): ...'
$grpSt.Controls.Add($lblMsc)

$lblSvc = New-Object System.Windows.Forms.Label
$lblSvc.Font = $fBody; $lblSvc.ForeColor = $cMuted; $lblSvc.AutoSize = $true
$lblSvc.Location = New-Object System.Drawing.Point(16,50); $lblSvc.Text = 'Modo servicio: ...'
$grpSt.Controls.Add($lblSvc)

$lblVerd = New-Object System.Windows.Forms.Label
$lblVerd.Font = $fBody; $lblVerd.ForeColor = $cText; $lblVerd.AutoSize = $false
$lblVerd.Location = New-Object System.Drawing.Point(16,74); $lblVerd.Size = New-Object System.Drawing.Size(400,22); $lblVerd.Text = '...'
$grpSt.Controls.Add($lblVerd)

$btnRefresh = New-Object System.Windows.Forms.Button
$btnRefresh.Text = 'Actualizar'; $btnRefresh.Font = $fBody
$btnRefresh.BackColor = $cPanel; $btnRefresh.ForeColor = $cText
$btnRefresh.FlatStyle = 'Flat'; $btnRefresh.FlatAppearance.BorderColor = $cMuted
$btnRefresh.Location = New-Object System.Drawing.Point(430,24); $btnRefresh.Size = New-Object System.Drawing.Size(100,34)
$grpSt.Controls.Add($btnRefresh)

$btnHelpSt = New-Object System.Windows.Forms.Button
$btnHelpSt.Text = '?'; $btnHelpSt.Font = $fHead
$btnHelpSt.BackColor = $cPanel; $btnHelpSt.ForeColor = $cAccent
$btnHelpSt.FlatStyle = 'Flat'; $btnHelpSt.FlatAppearance.BorderColor = $cMuted
$btnHelpSt.Location = New-Object System.Drawing.Point(506,64); $btnHelpSt.Size = New-Object System.Drawing.Size(28,26)
$grpSt.Controls.Add($btnHelpSt)

# ---------- Open Gate group ----------
$grpOG = New-Object System.Windows.Forms.GroupBox
$grpOG.Text = 'Open Gate (3:2)'; $grpOG.ForeColor = $cText; $grpOG.Font = $fHead
$grpOG.Location = New-Object System.Drawing.Point(20,80)
$grpOG.Size = New-Object System.Drawing.Size(545,150)
$grpOG.BackColor = $cPanel
$form.Controls.Add($grpOG)

$btnHelpOG = New-Object System.Windows.Forms.Button
$btnHelpOG.Text = '?'; $btnHelpOG.Font = $fHead
$btnHelpOG.BackColor = $cPanel; $btnHelpOG.ForeColor = $cAccent
$btnHelpOG.FlatStyle = 'Flat'; $btnHelpOG.FlatAppearance.BorderColor = $cMuted
$btnHelpOG.Location = New-Object System.Drawing.Point(506,0); $btnHelpOG.Size = New-Object System.Drawing.Size(28,22)
$grpOG.Controls.Add($btnHelpOG)

$rbNone = New-Object System.Windows.Forms.RadioButton
$rbNone.Text = 'Ninguno (dejar como esta)'; $rbNone.Font = $fBody; $rbNone.ForeColor = $cText
$rbNone.Location = New-Object System.Drawing.Point(18,28); $rbNone.AutoSize = $true; $rbNone.Checked = $true
$grpOG.Controls.Add($rbNone)

$rb4k = New-Object System.Windows.Forms.RadioButton
$rb4k.Text = '4K Open Gate  -  3:2 real de sensor (3840x2560)'; $rb4k.Font = $fBody; $rb4k.ForeColor = $cText
$rb4k.Location = New-Object System.Drawing.Point(18,54); $rb4k.AutoSize = $true
$grpOG.Controls.Add($rb4k)

$rb57 = New-Object System.Windows.Forms.RadioButton
$rb57.Text = '5.7K Open Gate  -  reescalado (no nativo)'; $rb57.Font = $fBody; $rb57.ForeColor = $cText
$rb57.Location = New-Object System.Drawing.Point(18,80); $rb57.AutoSize = $true
$grpOG.Controls.Add($rb57)

$cbDsq = New-Object System.Windows.Forms.CheckBox
$cbDsq.Text = '+ Menu De-Squeeze (para lentes anamorficos)'; $cbDsq.Font = $fBody; $cbDsq.ForeColor = $cMuted
$cbDsq.Location = New-Object System.Drawing.Point(36,112); $cbDsq.AutoSize = $true; $cbDsq.Enabled = $false
$grpOG.Controls.Add($cbDsq)

# ---------- Extras group ----------
$grpEx = New-Object System.Windows.Forms.GroupBox
$grpEx.Text = 'Extras (se pueden combinar)'; $grpEx.ForeColor = $cText; $grpEx.Font = $fHead
$grpEx.Location = New-Object System.Drawing.Point(20,242)
$grpEx.Size = New-Object System.Drawing.Size(545,110)
$grpEx.BackColor = $cPanel
$form.Controls.Add($grpEx)

$btnHelpEx = New-Object System.Windows.Forms.Button
$btnHelpEx.Text = '?'; $btnHelpEx.Font = $fHead
$btnHelpEx.BackColor = $cPanel; $btnHelpEx.ForeColor = $cAccent
$btnHelpEx.FlatStyle = 'Flat'; $btnHelpEx.FlatAppearance.BorderColor = $cMuted
$btnHelpEx.Location = New-Object System.Drawing.Point(506,0); $btnHelpEx.Size = New-Object System.Drawing.Size(28,22)
$grpEx.Controls.Add($btnHelpEx)

$cbCard = New-Object System.Windows.Forms.CheckBox
$cbCard.Text = 'Card-speed 400  -  quita el limite de duracion en 5.7K'; $cbCard.Font = $fBody; $cbCard.ForeColor = $cText
$cbCard.Location = New-Object System.Drawing.Point(18,30); $cbCard.AutoSize = $true
$grpEx.Controls.Add($cbCard)

$cbNr = New-Object System.Windows.Forms.CheckBox
$cbNr.Text = 'NR Off  -  sin reduccion de ruido (grano crudo)'; $cbNr.Font = $fBody; $cbNr.ForeColor = $cText
$cbNr.Location = New-Object System.Drawing.Point(18,62); $cbNr.AutoSize = $true
$grpEx.Controls.Add($cbNr)

# ---------- status + log ----------
$lblStatus = New-Object System.Windows.Forms.Label
$lblStatus.Text = 'Listo.'; $lblStatus.ForeColor = $cMuted; $lblStatus.AutoSize = $true
$lblStatus.Location = New-Object System.Drawing.Point(22,364)
$form.Controls.Add($lblStatus)

$log = New-Object System.Windows.Forms.RichTextBox
$log.ReadOnly = $true; $log.WordWrap = $false
$log.Font = $fMono; $log.BackColor = [System.Drawing.Color]::FromArgb(18,18,20); $log.ForeColor = $cText
$log.Location = New-Object System.Drawing.Point(20,388)
$log.Size = New-Object System.Drawing.Size(545,210)
$form.Controls.Add($log)

# ---------- buttons ----------
$btnApply = New-Object System.Windows.Forms.Button
$btnApply.Text = 'APLICAR'; $btnApply.Font = $fHead
$btnApply.BackColor = $cAccent; $btnApply.ForeColor = [System.Drawing.Color]::FromArgb(10,10,10)
$btnApply.FlatStyle = 'Flat'; $btnApply.FlatAppearance.BorderSize = 0
$btnApply.Location = New-Object System.Drawing.Point(20,612); $btnApply.Size = New-Object System.Drawing.Size(360,46)
$form.Controls.Add($btnApply)

$btnKits = New-Object System.Windows.Forms.Button
$btnKits.Text = 'Rutas de kits...'; $btnKits.Font = $fBody
$btnKits.BackColor = $cPanel; $btnKits.ForeColor = $cText
$btnKits.FlatStyle = 'Flat'; $btnKits.FlatAppearance.BorderColor = $cMuted
$btnKits.Location = New-Object System.Drawing.Point(390,612); $btnKits.Size = New-Object System.Drawing.Size(175,46)
$form.Controls.Add($btnKits)

$lblFoot = New-Object System.Windows.Forms.Label
$lblFoot.Text = 'Antes de aplicar: arranque en frio, dial en VIDEO, USB = Almacen. masivo (MSC).'
$lblFoot.ForeColor = $cMuted; $lblFoot.AutoSize = $true
$lblFoot.Location = New-Object System.Drawing.Point(22,666)
$form.Controls.Add($lblFoot)

# ---------- helpers ----------
function Append-Log([string]$s, $color=$null) {
    if (-not $color) { $color = $cText }
    $log.SelectionStart = $log.TextLength; $log.SelectionLength = 0
    $log.SelectionColor = $color
    $log.AppendText($s + "`r`n")
    $log.SelectionStart = $log.TextLength; $log.ScrollToCaret()
    [System.Windows.Forms.Application]::DoEvents()
}
function Set-Status([string]$s, $color=$cMuted) { $lblStatus.Text = $s; $lblStatus.ForeColor = $color; [System.Windows.Forms.Application]::DoEvents() }

function Wait-Camera([int]$timeoutSec=40) {
    Set-Status 'Esperando camara (USB = MSC)...' $cWarn
    for ($i=0; $i -lt $timeoutSec; $i++) {
        $d = Get-PnpDevice -InstanceId 'USB\VID_054C&PID_0EE6*' -ErrorAction SilentlyContinue
        if ($d -and ($d | Select-Object -First 1).Status -eq 'OK') { return $true }
        Start-Sleep -Milliseconds 900; [System.Windows.Forms.Application]::DoEvents()
    }
    return $false
}

function Run-Patch([string]$kitWin, [string[]]$patchArgs, [string]$label) {
    $py = Join-Path $kitWin '.venv\Scripts\python.exe'
    if (-not (Test-Path $py)) { Append-Log "  [ERROR] falta .venv en: $kitWin  (corre setup.cmd del kit)" $cWarn; return $false }
    $ap = Get-ApplyPath $kitWin
    $argLine = '-I -B "' + $ap + '" ' + ($patchArgs -join ' ')
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $py; $psi.Arguments = $argLine; $psi.WorkingDirectory = $kitWin
    $psi.RedirectStandardInput = $true; $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true
    $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true
    Append-Log ">> $label"
    try {
        $p = [System.Diagnostics.Process]::Start($psi)
        $p.StandardInput.WriteLine('1.02'); $p.StandardInput.WriteLine('YES'); $p.StandardInput.Close()
        $out = $p.StandardOutput.ReadToEnd(); $err = $p.StandardError.ReadToEnd()
        $p.WaitForExit()
    } catch { Append-Log "  [ERROR] $($_.Exception.Message)" $cWarn; return $false }
    $all = ($out + "`n" + $err)
    foreach ($ln in ($all -split "`r?`n")) {
        if ($ln -match 'passed|DONE|NOTHING|READY|STOPPED|ERROR|Traceback|refus') { Append-Log "   $ln" }
    }
    if ($all -match 'steps passed') { Append-Log "   [OK] $label" $cAccent; return $true }
    Append-Log "   [FALLO] $label - revisa el detalle arriba." $cWarn; return $false
}

# ---------- enable/disable by detected kits ----------
function Refresh-Availability {
    $script:Kits = Load-Kits
    $kOG  = Find-KitFor 'apply'  $script:Kits
    $kOG57= Find-KitFor 'apply57' $script:Kits
    $kDsq = Find-KitFor 'apply'  $script:Kits '--dsq-menu'
    $kCard= Find-KitFor 'cardspeed400' $script:Kits
    $kNr  = Find-KitFor 'nr-off' $script:Kits
    $rb4k.Enabled = [bool]$kOG;   if (-not $kOG)   { $rb4k.ForeColor = $cMuted } else { $rb4k.ForeColor = $cText }
    $rb57.Enabled = [bool]$kOG57; if (-not $kOG57) { $rb57.ForeColor = $cMuted } else { $rb57.ForeColor = $cText }
    $cbCard.Enabled = [bool]$kCard; if (-not $kCard){ $cbCard.ForeColor = $cMuted } else { $cbCard.ForeColor = $cText }
    $cbNr.Enabled = [bool]$kNr;   if (-not $kNr)   { $cbNr.ForeColor = $cMuted } else { $cbNr.ForeColor = $cText }
    $script:KitDsqOK = [bool]$kDsq
    if ($script:Kits.Count -gt 0) { Set-Status ("Kits detectados: " + $script:Kits.Count) $cMuted }
    else { Set-Status "No se detectaron kits. Usa 'Rutas de kits...'." $cWarn }
}

function Sync-Dsq {
    $on = ($rb4k.Checked -or $rb57.Checked) -and $script:KitDsqOK
    $cbDsq.Enabled = $on
    if (-not $on) { $cbDsq.Checked = $false; $cbDsq.ForeColor = $cMuted } else { $cbDsq.ForeColor = $cText }
}
$rbNone.Add_CheckedChanged({ Sync-Dsq }); $rb4k.Add_CheckedChanged({ Sync-Dsq }); $rb57.Add_CheckedChanged({ Sync-Dsq })

# ---------- kits dialog ----------
$btnKits.Add_Click({
    $cur = ''
    if (Test-Path $ConfigPath) { $cur = (Get-Content $ConfigPath -Raw) }
    $dlg = New-Object System.Windows.Forms.Form
    $dlg.Text = 'Rutas de kits (una carpeta "windows" por linea)'; $dlg.Size = New-Object System.Drawing.Size(620,320)
    $dlg.StartPosition = 'CenterParent'; $dlg.BackColor = $cBg; $dlg.ForeColor = $cText
    $tb = New-Object System.Windows.Forms.TextBox; $tb.Multiline = $true; $tb.ScrollBars='Vertical'; $tb.Font=$fMono
    $tb.BackColor=[System.Drawing.Color]::FromArgb(18,18,20); $tb.ForeColor=$cText
    $tb.Location = New-Object System.Drawing.Point(12,12); $tb.Size = New-Object System.Drawing.Size(580,210); $tb.Text = $cur
    $dlg.Controls.Add($tb)
    $ok = New-Object System.Windows.Forms.Button; $ok.Text='Guardar'; $ok.DialogResult='OK'
    $ok.BackColor=$cAccent; $ok.ForeColor=[System.Drawing.Color]::Black; $ok.FlatStyle='Flat'
    $ok.Location = New-Object System.Drawing.Point(430,236); $ok.Size = New-Object System.Drawing.Size(160,36)
    $dlg.Controls.Add($ok); $dlg.AcceptButton = $ok
    if ($dlg.ShowDialog() -eq 'OK') {
        $tb.Text | Set-Content -Path $ConfigPath -Encoding UTF8
        Refresh-Availability; Sync-Dsq
        Append-Log 'Rutas de kits guardadas.'
    }
})

# ---------- apply ----------
$btnApply.Add_Click({
    $plan = @()   # list of @{kit=;args=;label=}
    $ogSel = $null
    if ($rb4k.Checked) { $ogSel = @{ step='apply'; args=@('apply','--a6700-window'); label='Open Gate 4K (3:2 real)' } }
    elseif ($rb57.Checked) { $ogSel = @{ step='apply57'; args=@('apply57','--a6700-window'); label='Open Gate 5.7K (reescalado)' } }

    if ($ogSel) {
        $kit = Find-KitFor $ogSel.step $script:Kits ($(if ($cbDsq.Checked) {'--dsq-menu'} else {''}))
        if (-not $kit) { [System.Windows.Forms.MessageBox]::Show('No hay kit para Open Gate.'); return }
        $args = @($ogSel.args)
        if ($cbDsq.Checked) { $args += '--dsq-menu'; $ogSel.label += ' + De-Squeeze' }
        $plan += @{ kit=$kit; args=$args; label=$ogSel.label }
    }
    if ($cbCard.Checked) {
        $kit = Find-KitFor 'cardspeed400' $script:Kits
        if ($kit) { $plan += @{ kit=$kit; args=@('cardspeed400'); label='Card-speed 400' } }
    }
    if ($cbNr.Checked) {
        $kit = Find-KitFor 'nr-off' $script:Kits
        if ($kit) { $plan += @{ kit=$kit; args=@('nr-off'); label='NR Off' } }
    }

    if ($plan.Count -eq 0) { [System.Windows.Forms.MessageBox]::Show('Selecciona al menos una opcion.'); return }

    $btnApply.Enabled = $false; $btnKits.Enabled = $false
    $log.Clear()
    Append-Log ('Plan: ' + (($plan | ForEach-Object { $_.label }) -join '  |  '))
    if ($rb57.Checked -and -not $cbCard.Checked) { Append-Log 'Nota: 5.7K sin Card-speed 400 puede cortar el clip a ~12 s. Activa Proxy OFF.' $cWarn }

    if (-not (Wait-Camera 40)) {
        Append-Log '[ERROR] Camara no detectada. Arranque en frio, dial VIDEO, USB = MSC.' $cWarn
        Set-Status 'Camara no detectada.' $cWarn; $btnApply.Enabled=$true; $btnKits.Enabled=$true; return
    }
    Append-Log 'Camara conectada (0EE6 OK).' $cAccent
    Set-Status 'Aplicando...' $cWarn

    $okAll = $true
    foreach ($step in $plan) {
        if (-not (Run-Patch $step.kit $step.args $step.label)) { $okAll = $false }
    }
    if ($okAll) { Set-Status 'Listo. Todo aplicado.' $cAccent; Append-Log 'TERMINADO. Para revertir: apaga en frio (bateria ~10 s).' $cAccent }
    else { Set-Status 'Termino con errores (revisa el log).' $cWarn }
    $btnApply.Enabled = $true; $btnKits.Enabled = $true
})

# ---------- drivers ----------
function Test-DriverService([string]$pidHex, [string]$svc) {
    $d = Get-PnpDevice -InstanceId ("USB\VID_054C&PID_$pidHex*") -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $d) { return $false }
    $p = Get-PnpDeviceProperty -InstanceId $d.InstanceId -KeyName 'DEVPKEY_Device_Service' -ErrorAction SilentlyContinue
    return ($p -and $p.Data -eq $svc)
}
function Is-DriversConfigured {
    if (Test-Path $DrvFlag) { return $true }
    if (Test-DriverService '0EE6' 'libusb0') { Set-Content -Path $DrvFlag -Value 'OK' -Encoding ASCII; return $true }
    return $false
}
function Do-Layout([bool]$drv) {
    $off = 0; if ($drv) { $off = 52 }
    $pnlDrv.Visible = $drv
    $pnlDrv.Location    = New-Object System.Drawing.Point(20,78)
    $grpSt.Location     = New-Object System.Drawing.Point(20,(76+$off))
    $grpOG.Location     = New-Object System.Drawing.Point(20,(188+$off))
    $grpEx.Location     = New-Object System.Drawing.Point(20,(346+$off))
    $lblStatus.Location = New-Object System.Drawing.Point(22,(462+$off))
    $log.Location       = New-Object System.Drawing.Point(20,(484+$off))
    $log.Size           = New-Object System.Drawing.Size(545,140)
    $btnApply.Location  = New-Object System.Drawing.Point(20,(636+$off))
    $btnKits.Location   = New-Object System.Drawing.Point(390,(636+$off))
    $lblFoot.Location   = New-Object System.Drawing.Point(22,(690+$off))
    $form.ClientSize    = New-Object System.Drawing.Size(584,(718+$off))
}
function Show-Help([string]$title, [string]$body) {
    $h = New-Object System.Windows.Forms.Form
    $h.Text = $title; $h.Size = New-Object System.Drawing.Size(560,380)
    $h.StartPosition = 'CenterParent'; $h.BackColor = $cBg; $h.ForeColor = $cText; $h.TopMost = $true
    $tb = New-Object System.Windows.Forms.TextBox
    $tb.Multiline = $true; $tb.ReadOnly = $true; $tb.ScrollBars = 'Vertical'; $tb.BorderStyle = 'None'
    $tb.Font = $fBody; $tb.BackColor = $cBg; $tb.ForeColor = $cText
    $tb.Location = New-Object System.Drawing.Point(16,14); $tb.Size = New-Object System.Drawing.Size(520,280); $tb.Text = $body
    $h.Controls.Add($tb)
    $ok = New-Object System.Windows.Forms.Button; $ok.Text = 'Cerrar'; $ok.DialogResult = 'OK'
    $ok.BackColor = $cAccent; $ok.ForeColor = [System.Drawing.Color]::Black; $ok.FlatStyle = 'Flat'
    $ok.Location = New-Object System.Drawing.Point(410,302); $ok.Size = New-Object System.Drawing.Size(126,34)
    $h.Controls.Add($ok); $h.AcceptButton = $ok
    [void]$h.ShowDialog()
}
$HelpEstado = @"
Aqui ves si la camara esta lista para recibir los parches:

- Camara (MSC 0EE6): debe estar CONECTADA con driver libusb-win32.
  Pon el dial en VIDEO y el USB en Almacenamiento masivo (MSC).

- Modo servicio (0336): el kit cambia la camara a este modo durante
  el proceso; su driver es libusbK. Puede decir "no visto aun" hasta
  que lo configures una vez con Zadig (boton Configurar drivers).

Pulsa "Actualizar" despues de conectar o cambiar algo.
Si falta un driver, usa "Configurar drivers".
Recuerda: antes de conectar, arranque en frio (bateria ~10 s).
"@
$HelpOG = @"
Open Gate graba usando todo el sensor en formato 3:2.

- 4K Open Gate: 3:2 REAL del sensor (3840x2560). Recomendado.
- 5.7K Open Gate: la imagen se REESCALA (no es 5.7K nativo).

Son excluyentes (uno u otro). Para cambiar de 4K a 5.7K, o volver a
Ninguno, apaga en frio (bateria ~10 s) antes de aplicar de nuevo.

Graba siempre con el dial en VIDEO.
"+ De-Squeeze" agrega el menu para lentes anamorficos (se activa al
elegir un Open Gate).
"@
$HelpEx = @"
Extras (se combinan con Open Gate o entre si):

- Card-speed 400: sube el tope de bitrate de la tarjeta. Quita el
  limite de ~12 s al grabar 5.7K. Usa tambien Proxy OFF en la camara.

- NR Off: desactiva la reduccion de ruido (grano/ruido crudo, mas
  detalle). Se ve mejor a ISO baja/media o reduciendo ruido en edicion.
"@
function Read-UsbStatus {
    $msc = Get-PnpDevice -InstanceId 'USB\VID_054C&PID_0EE6*' -ErrorAction SilentlyContinue | Select-Object -First 1
    $mscOk = ($msc -and $msc.Status -eq 'OK')
    $mscDrv = Test-DriverService '0EE6' 'libusb0'
    $svc = Get-PnpDevice -InstanceId 'USB\VID_054C&PID_0336*' -ErrorAction SilentlyContinue | Select-Object -First 1
    $svcPresent = ($svc -and $svc.Status -eq 'OK')
    $svcDrv = Test-DriverService '0336' 'libusbK'
    $lblMsc.Text = 'Camara (MSC 0EE6): ' + $(if($mscOk){'Conectada'}else{'No detectada'}) + '   |   driver: ' + $(if($mscDrv){'libusb-win32 OK'}elseif($msc){'otro (falta)'}else{'-'})
    $lblMsc.ForeColor = $(if($mscOk -and $mscDrv){$cAccent}elseif($mscOk){$cWarn}else{$cMuted})
    $lblSvc.Text = 'Modo servicio (0336): ' + $(if($svcPresent){'Detectado ahora'}elseif($svc){'configurado'}else{'no visto aun'}) + '   |   driver: ' + $(if($svcDrv){'libusbK OK'}elseif($svc){'otro (falta)'}else{'-'})
    $lblSvc.ForeColor = $(if($svcDrv){$cAccent}elseif($svc){$cWarn}else{$cMuted})
    if (-not $mscOk) { $lblVerd.Text = 'Conecta la camara (dial VIDEO, USB=MSC) y pulsa Actualizar.'; $lblVerd.ForeColor = $cWarn }
    elseif (-not $mscDrv) { $lblVerd.Text = 'Falta el driver del modo MSC: pulsa "Configurar drivers".'; $lblVerd.ForeColor = $cWarn }
    elseif ($svc -and -not $svcDrv) { $lblVerd.Text = 'Falta el driver del modo servicio (libusbK): "Configurar drivers".'; $lblVerd.ForeColor = $cWarn }
    else { $lblVerd.Text = 'Todo listo para aplicar.'; $lblVerd.ForeColor = $cAccent }
    [System.Windows.Forms.Application]::DoEvents()
}
$btnRefresh.Add_Click({ Read-UsbStatus })
$btnHelpSt.Add_Click({ Show-Help 'Estado USB' $HelpEstado })
$btnHelpOG.Add_Click({ Show-Help 'Open Gate' $HelpOG })
$btnHelpEx.Add_Click({ Show-Help 'Extras' $HelpEx })
function Show-DriverHelp {
    $h = New-Object System.Windows.Forms.Form
    $h.Text = 'Configurar drivers con Zadig'; $h.Size = New-Object System.Drawing.Size(560,360)
    $h.StartPosition = 'CenterParent'; $h.BackColor = $cBg; $h.ForeColor = $cText; $h.TopMost = $true
    $t = New-Object System.Windows.Forms.Label; $t.AutoSize = $false
    $t.Size = New-Object System.Drawing.Size(520,250); $t.Location = New-Object System.Drawing.Point(16,14); $t.Font = $fBody
    $t.Text = @"
Zadig ya esta abierto (como administrador).

1) Menu  Options  ->  List All Devices  (ya viene activado).
2) En el desplegable superior elige el dispositivo de la camara
   y asigna el driver con las flechas, luego pulsa Install/Replace:

      054C:0EE6   ->   libusb-win32     (modo Almacenamiento masivo / MSC)
      054C:0336   ->   libusbK          (modo servicio; aparece durante el proceso)

   Son DOS drivers distintos. El 0336 solo aparece cuando la camara
   pasa a modo servicio; si no lo ves aun, deja Zadig abierto.

3) Cuando ambos esten asignados, vuelve aqui y pulsa 'Ya termine'.
"@
    $h.Controls.Add($t)
    $done = New-Object System.Windows.Forms.Button; $done.Text = 'Ya termine'; $done.DialogResult = 'OK'
    $done.BackColor = $cAccent; $done.ForeColor = [System.Drawing.Color]::Black; $done.FlatStyle = 'Flat'
    $done.Location = New-Object System.Drawing.Point(330,275); $done.Size = New-Object System.Drawing.Size(200,40)
    $h.Controls.Add($done); $h.AcceptButton = $done
    $cancel = New-Object System.Windows.Forms.Button; $cancel.Text = 'Mas tarde'; $cancel.DialogResult = 'Cancel'
    $cancel.BackColor = $cPanel; $cancel.ForeColor = $cText; $cancel.FlatStyle = 'Flat'
    $cancel.Location = New-Object System.Drawing.Point(210,275); $cancel.Size = New-Object System.Drawing.Size(110,40)
    $h.Controls.Add($cancel)
    return ($h.ShowDialog() -eq 'OK')
}
$btnDrv.Add_Click({
    $tools = Join-Path $ScriptDir 'tools'
    if (-not (Test-Path $tools)) { New-Item -ItemType Directory -Path $tools | Out-Null }
    $zadig = Join-Path $tools 'zadig.exe'
    if (-not (Test-Path $zadig)) {
        Set-Status 'Descargando Zadig...' $cWarn; Append-Log 'Descargando Zadig (oficial, 5 MB)...'
        try {
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
            Invoke-WebRequest -Uri $ZadigUrl -OutFile $zadig -UseBasicParsing
            Append-Log 'Zadig descargado.' $cAccent
        } catch {
            Append-Log "  [ERROR] no se pudo descargar Zadig: $($_.Exception.Message)" $cWarn
            [System.Windows.Forms.MessageBox]::Show("No se pudo descargar Zadig.`nInstalalo manual o con:  winget install -e --id akeo.ie.Zadig")
            Set-Status 'Fallo la descarga de Zadig.' $cWarn; return
        }
    }
    "[general]`r`nadvanced_mode = true`r`n[device]`r`nlist_all = true" | Set-Content -Path (Join-Path $tools 'zadig.ini') -Encoding ASCII
    try { Start-Process -FilePath $zadig -WorkingDirectory $tools -Verb RunAs | Out-Null }
    catch { Append-Log "  [ERROR] no se pudo abrir Zadig: $($_.Exception.Message)" $cWarn; return }
    Set-Status 'Sigue las instrucciones de Zadig...' $cWarn
    if (Show-DriverHelp) {
        Set-Content -Path $DrvFlag -Value 'OK' -Encoding ASCII
        Append-Log 'Drivers marcados como configurados.' $cAccent
        Do-Layout $false
    }
    Read-UsbStatus
})

Refresh-Availability
Sync-Dsq
Do-Layout (Is-DriversConfigured)
Read-UsbStatus
[void]$form.ShowDialog()
