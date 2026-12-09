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

# ---------- Open Gate group ----------
$grpOG = New-Object System.Windows.Forms.GroupBox
$grpOG.Text = 'Open Gate (3:2)'; $grpOG.ForeColor = $cText; $grpOG.Font = $fHead
$grpOG.Location = New-Object System.Drawing.Point(20,80)
$grpOG.Size = New-Object System.Drawing.Size(545,150)
$grpOG.BackColor = $cPanel
$form.Controls.Add($grpOG)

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

Refresh-Availability
Sync-Dsq
[void]$form.ShowDialog()
