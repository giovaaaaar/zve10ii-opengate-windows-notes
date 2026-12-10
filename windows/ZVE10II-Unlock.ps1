# ZV-E10 II Unlock - GUI launcher (RAM-only, reversible with a cold boot)
# Applies the community USB patches via the existing kits. Nothing is flashed.
# Each patch is routed to whichever configured kit provides it (auto-detected).

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

# ---------- paths / config ----------
# Works both as a .ps1 and as a ps2exe-compiled .exe.
$ScriptDir = $null
if ($MyInvocation.MyCommand.Path) { $ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path }
if (-not $ScriptDir) {
    try { $ScriptDir = Split-Path -Parent ([System.Diagnostics.Process]::GetCurrentProcess().MainModule.FileName) } catch {}
}
if (-not $ScriptDir -or -not (Test-Path $ScriptDir)) { $ScriptDir = (Get-Location).Path }
$ConfigPath = Join-Path $ScriptDir 'zve10ii-unlock-kits.txt'   # one kit "windows" folder per line
$RelApply = 'tools\camera_tests\CT6_memory_read_check\zve10m2_apply.py'
$ZadigUrl = 'https://github.com/pbatard/libwdi/releases/download/v1.5.1/zadig-2.9.exe'
$DrvFlag  = Join-Path $ScriptDir 'zve10ii-unlock-drivers.txt'  # created once drivers are set up
$LangFlag = Join-Path $ScriptDir 'zve10ii-unlock-lang.txt'     # remembers chosen language

function Get-ApplyPath([string]$kitWin) { Join-Path $kitWin $RelApply }
function Test-Kit([string]$kitWin) { Test-Path (Get-ApplyPath $kitWin) }

function Load-Kits {
    $kits = @()
    if (Test-Path $ConfigPath) {
        $kits = Get-Content $ConfigPath | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne '' -and (Test-Kit $_) }
    }
    if (-not $kits -or $kits.Count -eq 0) {
        $base = Split-Path -Parent (Split-Path -Parent $ScriptDir)
        if ($base -and (Test-Path $base)) {
            $found = Get-ChildItem -Path $base -Directory -Filter 'kit-*' -ErrorAction SilentlyContinue |
                ForEach-Object { Join-Path $_.FullName 'windows' } | Where-Object { Test-Kit $_ }
            if ($found) { $kits = @($found); $kits | Set-Content -Path $ConfigPath -Encoding UTF8 }
        }
    }
    return ,@($kits)
}

function Find-KitFor([string]$step, [array]$kits, [string[]]$needFlags=@()) {
    foreach ($k in $kits) {
        $ap = Get-ApplyPath $k
        if (Select-String -Path $ap -Pattern ('"' + [regex]::Escape($step) + '"\s*:') -Quiet) {
            $okFlags = $true
            foreach ($f in $needFlags) {
                if ($f -ne '' -and -not (Select-String -Path $ap -Pattern ([regex]::Escape($f)) -Quiet)) { $okFlags = $false; break }
            }
            if ($okFlags) { return $k }
        }
    }
    return $null
}

$Kits = Load-Kits

# ---------- language ----------
$nl = "`r`n"
$script:Lang = 'en'   # default language (English); user can switch and it is remembered
if (Test-Path $LangFlag) { $v = (Get-Content $LangFlag -Raw).Trim(); if ($v -eq 'en' -or $v -eq 'es') { $script:Lang = $v } }

$S = @{
 es = @{
  title='ZV-E10 II  -  Unlock'
  subtitle='Solo RAM - reversible apagando en frio (sacar bateria ~10 s)'
  lang='Idioma / Language:'
  drv_banner='Primera vez? Toca aqui: antes de nada hay que preparar los drivers del PC.'
  drv_btn='Configurar drivers'
  st_group='Estado USB (conexion de la camara)'
  refresh='Actualizar'
  og_group='Como quieres grabar (Open Gate 3:2)'
  og_none='Dejar la camara como esta (no tocar)'
  og_4k='4K Open Gate  -  3:2 real del sensor (3840x2560). Recomendado.'
  og_57='5.7K Open Gate  -  reescalado (no es nativo)'
  dsq='+ Menu De-Squeeze (solo si usas lente anamorfico)'
  dsq_info='En la camara se activa en: MENU > maleta (Config) > Visor/Monitor > "Visualiz. desque."' + $nl + 'Sirve para ver bien la imagen con lentes anamorficos. Des-estira 2:1, 2.25:1, 2.39:1, 2.55:1 y vertical 1.33x/1.5x/1.6x/1.7x (video y fotos).'
  hdmi='+ Monitor HDMI 3:2 (saca el open gate completo por HDMI)'
  hdmi_info='Conecta el monitor HDMI DESPUES de aplicar el parche (no antes), para que el monitor reconozca el 3:2 y la camara no crashee.'
  ex_group='Extras opcionales (puedes marcar varios)'
  card='Card-speed 400  -  quita el corte de ~12 s al grabar en 5.7K'
  nr='NR Off  -  sin reduccion de ruido (grano/ruido crudo, mas detalle)'
  steps_group='Guia paso a paso'
  steps_body=@'
Para alguien que solo usa la camara de
forma basica. Sigue el orden:

1) Apaga la camara y SACA la bateria
   unos 10 segundos. Vuelve a ponerla.
   (Asi la dejas "en limpio").

2) Configura el USB una sola vez para que
   no pregunte y no de errores al aplicar:
   MENU > maleta (Config) > USB >
   "Conexion USB" > "Almacen. masivo
   (MSC)".
   Luego pon el dial de arriba en VIDEO
   (icono de camara de cine) y conecta el
   cable USB al PC.

3) Solo la PRIMERA vez en este PC:
   pulsa "Configurar drivers" y sigue
   los pasos. Cambia un driver del PC
   (no la camara) y se puede deshacer.

4) En este programa pulsa "Actualizar".
   Las dos lineas de "Estado USB" deben
   ponerse VERDES. Si no, revisa el
   cable y que el dial este en VIDEO.

5) Elige como grabar: marca
   "4K Open Gate" (lo mas recomendado).
   Si usas lente anamorfico marca
   tambien De-Squeeze. Abajo puedes
   anadir los Extras que quieras.

6) Pulsa el boton grande "APLICAR".
   IMPORTANTE: mira el texto de abajo.
   Cuando lo pida, DESCONECTA y vuelve
   a CONECTAR el cable USB. NO apagues
   la camara en ese momento.

7) Cuando la barra se llene y diga
   "PARCHE COMPLETO", listo. Usa la
   camara en VIDEO con normalidad.

Para volver a la normalidad: apaga la
camara y saca la bateria ~10 s. No se
graba nada permanente; todo es RAM.
'@
  apply='APLICAR'
  foot='Antes de aplicar: saca la bateria ~10 s, dial en VIDEO, conecta el USB (MSC) y pulsa Actualizar.'
  ready='Listo.'
  done_badge='PARCHE COMPLETO'
  err_badge='ERROR'
  help_title_st='Estado USB'
  help_title_og='Como grabar (Open Gate)'
  help_title_ex='Extras'
  help_st=@'
Aqui ves si la camara esta bien conectada para recibir los cambios.

- "Camara (MSC)": debe decir Conectada y driver "libusb-win32 OK".
  Para eso: dial en VIDEO y, si la camara pregunta por el USB,
  elige "Almacen. masivo" (MSC).

- "Modo servicio": el programa pasa la camara a este modo durante
  el proceso. Su driver es "libusbK". Puede decir "no visto aun"
  hasta la primera vez que uses "Configurar drivers".

Pulsa "Actualizar" cada vez que conectes o cambies algo.
Consejo: antes de conectar, saca la bateria ~10 s (arranque limpio).

Importante: deja el USB en MSC por defecto para que no pregunte y
no falle al aplicar. En la camara: MENU > maleta (Config) > USB >
"Conexion USB" > "Almacen. masivo (MSC)".
'@
  help_og=@'
Open Gate graba usando TODO el sensor, en formato 3:2 (mas alto).

- 4K Open Gate: es el 3:2 REAL del sensor (3840x2560). Recomendado.
- 5.7K Open Gate: la imagen se REESCALA (no es 5.7K de verdad).

Solo puedes elegir uno. Para cambiar de uno a otro, o volver a
"dejar como esta", primero apaga en frio (bateria ~10 s).

Graba siempre con el dial en VIDEO.
De-Squeeze solo sirve si grabas con lentes anamorficos.

Monitor HDMI 3:2: saca el open gate completo por HDMI y el monitor
lo detecta en 3:2 automaticamente. IMPORTANTE: conecta el monitor
DESPUES de aplicar. Ademas, con el monitor conectado el open gate
aguanta los cambios de modo (Foto/Video) sin corromperse.
'@
  help_ex=@'
Extras. Se pueden combinar con Open Gate y entre si.

- Card-speed 400: quita el corte de ~12 segundos al grabar en 5.7K.
  Activa tambien "Proxy OFF" en la camara para mejor resultado.

- NR Off: apaga la reduccion de ruido. La imagen tiene mas detalle
  pero tambien mas grano. Se ve mejor a ISO baja/media.
'@
  intro_title='Preparar los drivers del PC (solo la primera vez)'
  intro_body=@'
Si es la primera vez que haces esto, primero hay que preparar los
drivers USB en esta computadora. Es un paso unico por PC.

Que va a pasar:
  1) Conectas la camara al PC (dial en VIDEO, USB = Almacenamiento
     masivo / MSC).
  2) Se cambia el DRIVER de la COMPUTADORA para que pueda leer la
     camara cuando entra en "modo servicio" durante el proceso.

Tranquilo:
  - NO se toca la camara ni su firmware. Solo cambia un driver del PC.
  - No afecta en nada mas y es REVERSIBLE: puedes volver al driver
    original cuando quieras desde el Administrador de dispositivos.
  - Solo cambia el driver de la computadora, nada de la camara.

Pulsa Continuar para abrir Zadig y asignar los drivers.
'@
  intro_go='Continuar'
  intro_no='Cancelar'
  zadig_title='Configurar drivers con Zadig'
  zadig_body=@'
Zadig ya esta abierto (como administrador).

1) Menu  Options  ->  List All Devices  (ya viene activado).
2) En el desplegable de arriba elige el dispositivo de la camara
   y asigna el driver con las flechas, luego pulsa Install/Replace:

      054C:0EE6   ->   libusb-win32     (modo Almacen. masivo / MSC)
      054C:0336   ->   libusbK          (modo servicio; aparece en el proceso)

   Son DOS drivers distintos. El 0336 solo aparece cuando la camara
   pasa a modo servicio; si no lo ves aun, deja Zadig abierto.

3) Cuando ambos esten asignados, vuelve aqui y pulsa 'Ya termine'.
'@
  zadig_done='Ya termine'
  zadig_later='Mas tarde'
  # dynamic
  msc_pre='Camara (MSC 0EE6): '
  connected='Conectada'
  notdet='No detectada'
  drvsep='   |   driver: '
  msc_ok='libusb-win32 OK'
  drv_other='otro (falta)'
  dash='-'
  svc_pre='Modo servicio (0336): '
  svc_now='Detectado ahora'
  svc_conf='configurado'
  svc_never='no visto aun'
  svc_ok='libusbK OK'
  verd_connect='Conecta la camara (dial VIDEO, USB=MSC) y pulsa Actualizar.'
  verd_msc='Falta el driver del modo MSC: pulsa "Configurar drivers".'
  verd_svc='Falta el driver del modo servicio (libusbK): "Configurar drivers".'
  verd_ready='Todo listo para aplicar.'
  kits_found='Kits detectados: '
  no_kits='No se detectaron kits junto a este programa.'
  sel_one='Marca al menos una opcion para aplicar.'
  no_kit_og='No se encontro un kit para Open Gate.'
  plan_pre='Plan: '
  note57='Nota: 5.7K sin Card-speed 400 puede cortar el clip a ~12 s.'
  hdmi_note='HDMI 3:2: conecta el monitor DESPUES de aplicar (si no, no se vera el open gate).'
  cam_wait='Esperando camara (USB = MSC)...'
  cam_notdet='[ERROR] Camara no detectada. Saca bateria ~10 s, dial VIDEO, USB = MSC.'
  cam_notdet_st='Camara no detectada.'
  cam_ok='Camara conectada (0EE6 OK).'
  stack_note='Para un stack limpio: la camara debe venir recien arrancada en frio.'
  applying='Aplicando...'
  clearhint='   (preparado para limpiar el resultado del parche anterior)'
  done_line='=====  PARCHE COMPLETO  ====='
  revert_line='Para revertir todo: apaga en frio (saca bateria ~10 s).'
  done_st='PARCHE COMPLETO.'
  err_stopped='Se detuvo en el parche con error. Arranca en frio y reintenta el stack completo.'
  err_st='Termino con errores (revisa el detalle).'
  venv_err='  [ERROR] falta .venv en el kit (corre setup.cmd del kit)'
  ok_tag='  [OK] '
  fail_tag='  [FALLO] '
  fail_tail=' - revisa el detalle arriba.'
  lbl_og4k='Open Gate 4K (3:2 real)'
  lbl_og57='Open Gate 5.7K (reescalado)'
  lbl_dsq=' + De-Squeeze'
  lbl_hdmi=' + HDMI 3:2'
  lbl_card='Card-speed 400'
  lbl_nr='NR Off'
  zadig_dl='Descargando Zadig (oficial, 5 MB)...'
  zadig_dl_ok='Zadig descargado.'
  zadig_dl_err='  [ERROR] no se pudo descargar Zadig: '
  zadig_follow='Sigue las instrucciones de Zadig...'
  drv_saved='Drivers marcados como configurados.'
 }
 en = @{
  title='ZV-E10 II  -  Unlock'
  subtitle='RAM only - reversible with a cold boot (remove battery ~10 s)'
  lang='Idioma / Language:'
  drv_banner='First time? Click here: you must set up the PC drivers before anything else.'
  drv_btn='Set up drivers'
  st_group='USB status (camera connection)'
  refresh='Refresh'
  og_group='How you want to record (Open Gate 3:2)'
  og_none='Leave the camera as it is (do nothing)'
  og_4k='4K Open Gate  -  true 3:2 sensor (3840x2560). Recommended.'
  og_57='5.7K Open Gate  -  rescaled (not native)'
  dsq='+ De-Squeeze menu (only if you use an anamorphic lens)'
  dsq_info='On the camera it lives in: MENU > suitcase (Setup) > Finder/Monitor > "De-Squeeze Disp."' + $nl + 'It helps you frame anamorphic footage. De-squeeze 2:1, 2.25:1, 2.39:1, 2.55:1 and vertical 1.33x/1.5x/1.6x/1.7x (video and stills).'
  hdmi='+ HDMI 3:2 monitor (full open gate over HDMI)'
  hdmi_info='Connect the HDMI monitor AFTER applying the patch (not before), so the monitor recognizes the 3:2 and the camera does not crash.'
  ex_group='Optional extras (you can tick several)'
  card='Card-speed 400  -  removes the ~12 s cut when recording 5.7K'
  nr='NR Off  -  no noise reduction (raw grain/noise, more detail)'
  steps_group='Step-by-step guide'
  steps_body=@'
Written for someone who only uses the
camera in a basic way. Follow the order:

1) Turn the camera off and TAKE OUT the
   battery for about 10 seconds. Put it
   back. (This gives a "clean" start).

2) Set USB once so it never asks and
   won't cause errors while applying:
   MENU > suitcase (Setup) > USB >
   "USB Connection" > "Mass Storage
   (MSC)".
   Then set the top dial to VIDEO
   (movie-camera icon) and plug the USB
   cable into the PC.

3) Only the FIRST time on this PC:
   press "Set up drivers" and follow
   the steps. It changes a PC driver
   (not the camera) and is reversible.

4) In this program press "Refresh".
   Both "USB status" lines must turn
   GREEN. If not, check the cable and
   that the dial is on VIDEO.

5) Choose how to record: tick
   "4K Open Gate" (most recommended).
   If you use an anamorphic lens, also
   tick De-Squeeze. Add any Extras
   below if you want.

6) Press the big "APPLY" button.
   IMPORTANT: watch the text below.
   When asked, UNPLUG and plug the USB
   cable back in. Do NOT turn the
   camera off at that moment.

7) When the bar fills and says
   "PATCH COMPLETE", you are done. Use
   the camera on VIDEO as usual.

To go back to normal: turn the camera
off and remove the battery ~10 s.
Nothing permanent is written; all RAM.
'@
  apply='APPLY'
  foot='Before applying: remove battery ~10 s, dial on VIDEO, plug USB (MSC) and press Refresh.'
  ready='Ready.'
  done_badge='PATCH COMPLETE'
  err_badge='ERROR'
  help_title_st='USB status'
  help_title_og='How to record (Open Gate)'
  help_title_ex='Extras'
  help_st=@'
This shows whether the camera is properly connected for the changes.

- "Camera (MSC)": must say Connected and driver "libusb-win32 OK".
  For that: dial on VIDEO and, if the camera asks about USB,
  choose "Mass Storage" (MSC).

- "Service mode": the program switches the camera to this mode
  during the process. Its driver is "libusbK". It may say "not seen
  yet" until the first time you use "Set up drivers".

Press "Refresh" every time you connect or change something.
Tip: before connecting, remove the battery ~10 s (clean start).

Important: leave USB as MSC by default so it never asks and won't
fail while applying. On the camera: MENU > suitcase (Setup) > USB >
"USB Connection" > "Mass Storage (MSC)".
'@
  help_og=@'
Open Gate records using the WHOLE sensor, in 3:2 (taller) format.

- 4K Open Gate: the REAL 3:2 of the sensor (3840x2560). Recommended.
- 5.7K Open Gate: the image is RESCALED (not true 5.7K).

You can only pick one. To switch between them, or go back to
"leave as it is", first do a cold boot (battery out ~10 s).

Always record with the dial on VIDEO.
De-Squeeze only matters if you record with anamorphic lenses.

HDMI 3:2 monitor: sends the full open gate over HDMI and the monitor
shows 3:2 automatically. IMPORTANT: connect the monitor AFTER you
apply. Also, with the monitor connected the open gate survives
drive-mode switches (Photo/Video) without corrupting.
'@
  help_ex=@'
Extras. They combine with Open Gate and with each other.

- Card-speed 400: removes the ~12 second cut when recording 5.7K.
  Also enable "Proxy OFF" on the camera for a better result.

- NR Off: turns off noise reduction. The image has more detail
  but also more grain. Looks best at low/medium ISO.
'@
  intro_title='Set up the PC drivers (first time only)'
  intro_body=@'
If this is your first time, you must first set up the USB drivers
on this computer. It is a one-time step per PC.

What will happen:
  1) You connect the camera to the PC (dial on VIDEO, USB = Mass
     Storage / MSC).
  2) A DRIVER on the COMPUTER is changed so it can read the camera
     when it enters "service mode" during the process.

Don't worry:
  - The camera and its firmware are NOT touched. Only a PC driver.
  - Nothing else is affected and it is REVERSIBLE: you can restore
    the original driver anytime from Device Manager.
  - It only changes the computer's driver, nothing on the camera.

Press Continue to open Zadig and assign the drivers.
'@
  intro_go='Continue'
  intro_no='Cancel'
  zadig_title='Set up drivers with Zadig'
  zadig_body=@'
Zadig is already open (as administrator).

1) Menu  Options  ->  List All Devices  (already enabled).
2) In the top dropdown pick the camera device and set the driver
   with the arrows, then press Install/Replace:

      054C:0EE6   ->   libusb-win32     (Mass Storage / MSC mode)
      054C:0336   ->   libusbK          (service mode; shows during the process)

   They are TWO different drivers. 0336 only appears when the camera
   switches to service mode; if you don't see it yet, leave Zadig open.

3) When both are assigned, come back here and press 'I am done'.
'@
  zadig_done='I am done'
  zadig_later='Later'
  msc_pre='Camera (MSC 0EE6): '
  connected='Connected'
  notdet='Not detected'
  drvsep='   |   driver: '
  msc_ok='libusb-win32 OK'
  drv_other='other (missing)'
  dash='-'
  svc_pre='Service mode (0336): '
  svc_now='Detected now'
  svc_conf='configured'
  svc_never='not seen yet'
  svc_ok='libusbK OK'
  verd_connect='Connect the camera (dial VIDEO, USB=MSC) and press Refresh.'
  verd_msc='Missing the MSC-mode driver: press "Set up drivers".'
  verd_svc='Missing the service-mode driver (libusbK): "Set up drivers".'
  verd_ready='All set to apply.'
  kits_found='Kits detected: '
  no_kits='No kits were found next to this program.'
  sel_one='Tick at least one option to apply.'
  no_kit_og='No kit found for Open Gate.'
  plan_pre='Plan: '
  note57='Note: 5.7K without Card-speed 400 may cut the clip at ~12 s.'
  hdmi_note='HDMI 3:2: connect the monitor AFTER applying (otherwise the open gate will not show).'
  cam_wait='Waiting for camera (USB = MSC)...'
  cam_notdet='[ERROR] Camera not detected. Battery out ~10 s, dial VIDEO, USB = MSC.'
  cam_notdet_st='Camera not detected.'
  cam_ok='Camera connected (0EE6 OK).'
  stack_note='For a clean stack: the camera must be freshly cold-booted.'
  applying='Applying...'
  clearhint='   (ready to clear the previous patch result)'
  done_line='=====  PATCH COMPLETE  ====='
  revert_line='To revert everything: cold boot (battery out ~10 s).'
  done_st='PATCH COMPLETE.'
  err_stopped='Stopped at the failing patch. Cold boot and retry the full stack.'
  err_st='Finished with errors (check the detail).'
  venv_err='  [ERROR] missing .venv in the kit (run the kit setup.cmd)'
  ok_tag='  [OK] '
  fail_tag='  [FAIL] '
  fail_tail=' - check the detail above.'
  lbl_og4k='Open Gate 4K (true 3:2)'
  lbl_og57='Open Gate 5.7K (rescaled)'
  lbl_dsq=' + De-Squeeze'
  lbl_hdmi=' + HDMI 3:2'
  lbl_card='Card-speed 400'
  lbl_nr='NR Off'
  zadig_dl='Downloading Zadig (official, 5 MB)...'
  zadig_dl_ok='Zadig downloaded.'
  zadig_dl_err='  [ERROR] could not download Zadig: '
  zadig_follow='Follow the Zadig instructions...'
  drv_saved='Drivers marked as configured.'
 }
}
function T([string]$k) { return [string]$S[$script:Lang][$k] }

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
$fSmall = New-Object System.Drawing.Font('Segoe UI',8)
$fSteps = New-Object System.Drawing.Font('Segoe UI',8)
$fMono  = New-Object System.Drawing.Font('Consolas',9)

$form = New-Object System.Windows.Forms.Form
$form.Text = 'ZV-E10 II  -  Unlock'
$form.Size = New-Object System.Drawing.Size(916,800)
$form.StartPosition = 'CenterScreen'
$form.BackColor = $cBg
$form.ForeColor = $cText
$form.Font = $fBody
$form.FormBorderStyle = 'FixedSingle'
$form.MaximizeBox = $false

$title = New-Object System.Windows.Forms.Label
$title.Font = $fTitle; $title.ForeColor = $cAccent
$title.AutoSize = $true; $title.Location = New-Object System.Drawing.Point(20,16)
$form.Controls.Add($title)

$sub = New-Object System.Windows.Forms.Label
$sub.ForeColor = $cMuted; $sub.AutoSize = $true
$sub.Location = New-Object System.Drawing.Point(22,48)
$form.Controls.Add($sub)

# language selector (top right)
$lblLang = New-Object System.Windows.Forms.Label
$lblLang.ForeColor = $cMuted; $lblLang.AutoSize = $true; $lblLang.Font = $fBody
$lblLang.Location = New-Object System.Drawing.Point(600,22)
$form.Controls.Add($lblLang)
$cmbLang = New-Object System.Windows.Forms.ComboBox
$cmbLang.DropDownStyle = 'DropDownList'; $cmbLang.Font = $fBody
$cmbLang.BackColor = $cPanel; $cmbLang.ForeColor = $cText
$cmbLang.Location = New-Object System.Drawing.Point(735,18); $cmbLang.Size = New-Object System.Drawing.Size(150,26)
[void]$cmbLang.Items.Add('Espanol'); [void]$cmbLang.Items.Add('English')
$form.Controls.Add($cmbLang)

# ---------- Driver banner (shown only if drivers not configured) ----------
$pnlDrv = New-Object System.Windows.Forms.Panel
$pnlDrv.Size = New-Object System.Drawing.Size(545,46)
$pnlDrv.BackColor = [System.Drawing.Color]::FromArgb(58,46,30)
$form.Controls.Add($pnlDrv)
$lblDrv = New-Object System.Windows.Forms.Label
$lblDrv.ForeColor = $cWarn; $lblDrv.Font = $fBody; $lblDrv.AutoSize = $false
$lblDrv.Size = New-Object System.Drawing.Size(360,40)
$lblDrv.Location = New-Object System.Drawing.Point(12,4)
$lblDrv.Cursor = [System.Windows.Forms.Cursors]::Hand
$pnlDrv.Controls.Add($lblDrv)
$btnDrv = New-Object System.Windows.Forms.Button
$btnDrv.Font = $fBody
$btnDrv.BackColor = $cWarn; $btnDrv.ForeColor = [System.Drawing.Color]::Black
$btnDrv.FlatStyle = 'Flat'; $btnDrv.FlatAppearance.BorderSize = 0
$btnDrv.Location = New-Object System.Drawing.Point(380,7); $btnDrv.Size = New-Object System.Drawing.Size(155,32)
$pnlDrv.Controls.Add($btnDrv)

# ---------- Estado USB (reader) ----------
$grpSt = New-Object System.Windows.Forms.GroupBox
$grpSt.ForeColor = $cText; $grpSt.Font = $fHead
$grpSt.Location = New-Object System.Drawing.Point(20,76)
$grpSt.Size = New-Object System.Drawing.Size(545,104)
$grpSt.BackColor = $cPanel
$form.Controls.Add($grpSt)

$lblMsc = New-Object System.Windows.Forms.Label
$lblMsc.Font = $fBody; $lblMsc.ForeColor = $cMuted; $lblMsc.AutoSize = $true
$lblMsc.Location = New-Object System.Drawing.Point(16,26); $lblMsc.Text = '...'
$grpSt.Controls.Add($lblMsc)

$lblSvc = New-Object System.Windows.Forms.Label
$lblSvc.Font = $fBody; $lblSvc.ForeColor = $cMuted; $lblSvc.AutoSize = $true
$lblSvc.Location = New-Object System.Drawing.Point(16,50); $lblSvc.Text = '...'
$grpSt.Controls.Add($lblSvc)

$lblVerd = New-Object System.Windows.Forms.Label
$lblVerd.Font = $fBody; $lblVerd.ForeColor = $cText; $lblVerd.AutoSize = $false
$lblVerd.Location = New-Object System.Drawing.Point(16,74); $lblVerd.Size = New-Object System.Drawing.Size(400,22); $lblVerd.Text = '...'
$grpSt.Controls.Add($lblVerd)

$btnRefresh = New-Object System.Windows.Forms.Button
$btnRefresh.Font = $fBody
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
$grpOG.ForeColor = $cText; $grpOG.Font = $fHead
$grpOG.Location = New-Object System.Drawing.Point(20,188)
$grpOG.Size = New-Object System.Drawing.Size(545,240)
$grpOG.BackColor = $cPanel
$form.Controls.Add($grpOG)

$btnHelpOG = New-Object System.Windows.Forms.Button
$btnHelpOG.Text = '?'; $btnHelpOG.Font = $fHead
$btnHelpOG.BackColor = $cPanel; $btnHelpOG.ForeColor = $cAccent
$btnHelpOG.FlatStyle = 'Flat'; $btnHelpOG.FlatAppearance.BorderColor = $cMuted
$btnHelpOG.Location = New-Object System.Drawing.Point(506,0); $btnHelpOG.Size = New-Object System.Drawing.Size(28,22)
$grpOG.Controls.Add($btnHelpOG)

$rbNone = New-Object System.Windows.Forms.RadioButton
$rbNone.Font = $fBody; $rbNone.ForeColor = $cText
$rbNone.Location = New-Object System.Drawing.Point(18,28); $rbNone.AutoSize = $true; $rbNone.Checked = $true
$grpOG.Controls.Add($rbNone)

$rb4k = New-Object System.Windows.Forms.RadioButton
$rb4k.Font = $fBody; $rb4k.ForeColor = $cText
$rb4k.Location = New-Object System.Drawing.Point(18,54); $rb4k.AutoSize = $true
$grpOG.Controls.Add($rb4k)

$rb57 = New-Object System.Windows.Forms.RadioButton
$rb57.Font = $fBody; $rb57.ForeColor = $cText
$rb57.Location = New-Object System.Drawing.Point(18,80); $rb57.AutoSize = $true
$grpOG.Controls.Add($rb57)

$cbHdmi = New-Object System.Windows.Forms.CheckBox
$cbHdmi.Font = $fBody; $cbHdmi.ForeColor = $cMuted
$cbHdmi.Location = New-Object System.Drawing.Point(36,106); $cbHdmi.AutoSize = $true; $cbHdmi.Enabled = $false
$grpOG.Controls.Add($cbHdmi)

$lblHdmiInfo = New-Object System.Windows.Forms.Label
$lblHdmiInfo.Font = $fSmall; $lblHdmiInfo.ForeColor = $cMuted
$lblHdmiInfo.AutoSize = $false; $lblHdmiInfo.Location = New-Object System.Drawing.Point(54,130)
$lblHdmiInfo.Size = New-Object System.Drawing.Size(485,32)
$grpOG.Controls.Add($lblHdmiInfo)

$cbDsq = New-Object System.Windows.Forms.CheckBox
$cbDsq.Font = $fBody; $cbDsq.ForeColor = $cMuted
$cbDsq.Location = New-Object System.Drawing.Point(36,166); $cbDsq.AutoSize = $true; $cbDsq.Enabled = $false
$grpOG.Controls.Add($cbDsq)

$lblDsqInfo = New-Object System.Windows.Forms.Label
$lblDsqInfo.Font = $fSmall; $lblDsqInfo.ForeColor = $cMuted
$lblDsqInfo.AutoSize = $false; $lblDsqInfo.Location = New-Object System.Drawing.Point(54,192)
$lblDsqInfo.Size = New-Object System.Drawing.Size(485,44)
$grpOG.Controls.Add($lblDsqInfo)

# ---------- Extras group ----------
$grpEx = New-Object System.Windows.Forms.GroupBox
$grpEx.ForeColor = $cText; $grpEx.Font = $fHead
$grpEx.Location = New-Object System.Drawing.Point(20,378)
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
$cbCard.Font = $fBody; $cbCard.ForeColor = $cText
$cbCard.Location = New-Object System.Drawing.Point(18,30); $cbCard.AutoSize = $true
$grpEx.Controls.Add($cbCard)

$cbNr = New-Object System.Windows.Forms.CheckBox
$cbNr.Font = $fBody; $cbNr.ForeColor = $cText
$cbNr.Location = New-Object System.Drawing.Point(18,62); $cbNr.AutoSize = $true
$grpEx.Controls.Add($cbNr)

# ---------- status + log ----------
$lblStatus = New-Object System.Windows.Forms.Label
$lblStatus.ForeColor = $cMuted; $lblStatus.AutoSize = $true
$lblStatus.Location = New-Object System.Drawing.Point(22,494)
$form.Controls.Add($lblStatus)

$log = New-Object System.Windows.Forms.RichTextBox
$log.ReadOnly = $true; $log.WordWrap = $false
$log.Font = $fMono; $log.BackColor = [System.Drawing.Color]::FromArgb(18,18,20); $log.ForeColor = $cText
$log.Location = New-Object System.Drawing.Point(20,516)
$log.Size = New-Object System.Drawing.Size(545,118)
$form.Controls.Add($log)

$pb = New-Object System.Windows.Forms.ProgressBar
$pb.Style = 'Continuous'; $pb.Minimum = 0; $pb.Maximum = 100; $pb.Value = 0
$pb.Location = New-Object System.Drawing.Point(20,642); $pb.Size = New-Object System.Drawing.Size(545,16)
$form.Controls.Add($pb)

$lblDone = New-Object System.Windows.Forms.Label
$lblDone.Text = ''; $lblDone.Font = $fHead; $lblDone.ForeColor = $cAccent
$lblDone.TextAlign = 'MiddleRight'; $lblDone.AutoSize = $false
$lblDone.Location = New-Object System.Drawing.Point(360,494); $lblDone.Size = New-Object System.Drawing.Size(205,22)
$form.Controls.Add($lblDone)

# ---------- right column: steps ----------
$grpSteps = New-Object System.Windows.Forms.GroupBox
$grpSteps.ForeColor = $cText; $grpSteps.Font = $fHead
$grpSteps.Location = New-Object System.Drawing.Point(585,76)
$grpSteps.Size = New-Object System.Drawing.Size(300,656)
$grpSteps.BackColor = $cPanel
$form.Controls.Add($grpSteps)

$lblSteps = New-Object System.Windows.Forms.Label
$lblSteps.Font = $fSteps; $lblSteps.ForeColor = $cText
$lblSteps.AutoSize = $false; $lblSteps.Location = New-Object System.Drawing.Point(14,24)
$lblSteps.Size = New-Object System.Drawing.Size(274,640)
$grpSteps.Controls.Add($lblSteps)

# ---------- buttons ----------
$btnApply = New-Object System.Windows.Forms.Button
$btnApply.Font = $fHead
$btnApply.BackColor = $cAccent; $btnApply.ForeColor = [System.Drawing.Color]::FromArgb(10,10,10)
$btnApply.FlatStyle = 'Flat'; $btnApply.FlatAppearance.BorderSize = 0
$btnApply.Location = New-Object System.Drawing.Point(20,666); $btnApply.Size = New-Object System.Drawing.Size(545,48)
$form.Controls.Add($btnApply)

$btnKits = New-Object System.Windows.Forms.Button   # kept for the paths dialog, hidden from the UI
$btnKits.Visible = $false
$form.Controls.Add($btnKits)

$lblFoot = New-Object System.Windows.Forms.Label
$lblFoot.ForeColor = $cMuted; $lblFoot.AutoSize = $false
$lblFoot.Location = New-Object System.Drawing.Point(22,722); $lblFoot.Size = New-Object System.Drawing.Size(545,20)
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
    Set-Status (T 'cam_wait') $cWarn
    for ($i=0; $i -lt $timeoutSec; $i++) {
        $d = Get-PnpDevice -InstanceId 'USB\VID_054C&PID_0EE6*' -ErrorAction SilentlyContinue
        if ($d -and ($d | Select-Object -First 1).Status -eq 'OK') { return $true }
        Start-Sleep -Milliseconds 900; [System.Windows.Forms.Application]::DoEvents()
    }
    return $false
}

function Run-Patch([string]$kitWin, [string[]]$patchArgs, [string]$label) {
    $py = Join-Path $kitWin '.venv\Scripts\python.exe'
    if (-not (Test-Path $py)) { Append-Log (T 'venv_err') $cWarn; return $false }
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
    } catch { Append-Log ('  [ERROR] ' + $_.Exception.Message) $cWarn; return $false }
    $all = ($out + "`n" + $err)
    foreach ($ln in ($all -split "`r?`n")) {
        if ($ln -match 'passed|DONE|NOTHING|READY|STOPPED|ERROR|Traceback|refus') { Append-Log "   $ln" }
    }
    if ($all -match 'steps passed') { Append-Log ((T 'ok_tag') + $label) $cAccent; return $true }
    Append-Log ((T 'fail_tag') + $label + (T 'fail_tail')) $cWarn; return $false
}

# ---------- multi-kit result chaining ----------
function Get-ResultSha([string]$kitWin) {
    $cp = Join-Path $kitWin 'camera_private'
    if (-not (Test-Path $cp)) { return $null }
    $dirs = Get-ChildItem -Path $cp -Directory -Filter 'CT6_*' -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -notlike '*clearhint*' } | Sort-Object Name -Descending
    foreach ($d in $dirs) {
        $mf = Join-Path $d.FullName 'manifest.json'
        if (-not (Test-Path $mf)) { continue }
        try {
            $m = Get-Content $mf -Raw | ConvertFrom-Json
            $sha = $m.results.ct6.result.sha256
            if ($sha) { return [string]$sha }
        } catch { continue }
    }
    return $null
}
function Set-ClearHint([string]$kitWin, [string]$sha) {
    $cp = Join-Path $kitWin 'camera_private'
    if (-not (Test-Path $cp)) { New-Item -ItemType Directory -Path $cp | Out-Null }
    $dir = Join-Path $cp 'CT6_ZZZZZZZZTZZZZZZZ_clearhint'
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
    $json = '{"results":{"ct6":{"result":{"sha256":"' + $sha + '"}}}}'
    $json | Set-Content -Path (Join-Path $dir 'manifest.json') -Encoding ASCII
    return $dir
}
function Remove-ClearHints([array]$kits) {
    foreach ($k in $kits) {
        $cp = Join-Path $k 'camera_private'
        if (-not (Test-Path $cp)) { continue }
        Get-ChildItem -Path $cp -Directory -Filter '*clearhint*' -ErrorAction SilentlyContinue |
            ForEach-Object { Remove-Item -Path $_.FullName -Recurse -Force -ErrorAction SilentlyContinue }
    }
}

# ---------- enable/disable by detected kits ----------
function Refresh-Availability {
    $script:Kits = Load-Kits
    $kOG  = Find-KitFor 'apply'  $script:Kits
    $kOG57= Find-KitFor 'apply57' $script:Kits
    $kDsq = Find-KitFor 'apply'  $script:Kits '--dsq-menu'
    $kHdmi= Find-KitFor 'apply'  $script:Kits '--hdmi32'
    $kCard= Find-KitFor 'cardspeed400' $script:Kits
    $kNr  = Find-KitFor 'nr-off' $script:Kits
    $rb4k.Enabled = [bool]$kOG;   if (-not $kOG)   { $rb4k.ForeColor = $cMuted } else { $rb4k.ForeColor = $cText }
    $rb57.Enabled = [bool]$kOG57; if (-not $kOG57) { $rb57.ForeColor = $cMuted } else { $rb57.ForeColor = $cText }
    $cbCard.Enabled = [bool]$kCard; if (-not $kCard){ $cbCard.ForeColor = $cMuted } else { $cbCard.ForeColor = $cText }
    $cbNr.Enabled = [bool]$kNr;   if (-not $kNr)   { $cbNr.ForeColor = $cMuted } else { $cbNr.ForeColor = $cText }
    $script:KitDsqOK = [bool]$kDsq
    $script:KitHdmiOK = [bool]$kHdmi
    if ($script:Kits.Count -gt 0) { Set-Status ((T 'kits_found') + $script:Kits.Count) $cMuted }
    else { Set-Status (T 'no_kits') $cWarn }
}

function Sync-Dsq {
    $og = ($rb4k.Checked -or $rb57.Checked)
    $on = $og -and $script:KitDsqOK
    $cbDsq.Enabled = $on
    if (-not $on) { $cbDsq.Checked = $false; $cbDsq.ForeColor = $cMuted; $lblDsqInfo.ForeColor = $cMuted }
    else { $cbDsq.ForeColor = $cText; $lblDsqInfo.ForeColor = $cText }
    $onH = $og -and $script:KitHdmiOK
    $cbHdmi.Enabled = $onH
    if (-not $onH) { $cbHdmi.Checked = $false; $cbHdmi.ForeColor = $cMuted; $lblHdmiInfo.ForeColor = $cMuted } else { $cbHdmi.ForeColor = $cText; $lblHdmiInfo.ForeColor = $cText }
}
$rbNone.Add_CheckedChanged({ Sync-Dsq }); $rb4k.Add_CheckedChanged({ Sync-Dsq }); $rb57.Add_CheckedChanged({ Sync-Dsq })

# ---------- kits dialog (reachable only if ever needed) ----------
$btnKits.Add_Click({
    $cur = ''
    if (Test-Path $ConfigPath) { $cur = (Get-Content $ConfigPath -Raw) }
    $dlg = New-Object System.Windows.Forms.Form
    $dlg.Text = 'Kits'; $dlg.Size = New-Object System.Drawing.Size(620,320)
    $dlg.StartPosition = 'CenterParent'; $dlg.BackColor = $cBg; $dlg.ForeColor = $cText
    $tb = New-Object System.Windows.Forms.TextBox; $tb.Multiline = $true; $tb.ScrollBars='Vertical'; $tb.Font=$fMono
    $tb.BackColor=[System.Drawing.Color]::FromArgb(18,18,20); $tb.ForeColor=$cText
    $tb.Location = New-Object System.Drawing.Point(12,12); $tb.Size = New-Object System.Drawing.Size(580,210); $tb.Text = $cur
    $dlg.Controls.Add($tb)
    $ok = New-Object System.Windows.Forms.Button; $ok.Text='OK'; $ok.DialogResult='OK'
    $ok.BackColor=$cAccent; $ok.ForeColor=[System.Drawing.Color]::Black; $ok.FlatStyle='Flat'
    $ok.Location = New-Object System.Drawing.Point(430,236); $ok.Size = New-Object System.Drawing.Size(160,36)
    $dlg.Controls.Add($ok); $dlg.AcceptButton = $ok
    if ($dlg.ShowDialog() -eq 'OK') {
        $tb.Text | Set-Content -Path $ConfigPath -Encoding UTF8
        Refresh-Availability; Sync-Dsq
    }
})

# ---------- apply ----------
$btnApply.Add_Click({
    $plan = @()
    $ogSel = $null
    if ($rb4k.Checked) { $ogSel = @{ step='apply'; args=@('apply','--a6700-window'); label=(T 'lbl_og4k') } }
    elseif ($rb57.Checked) { $ogSel = @{ step='apply57'; args=@('apply57','--a6700-window'); label=(T 'lbl_og57') } }

    if ($ogSel) {
        $needFlags = @()
        if ($cbDsq.Checked)  { $needFlags += '--dsq-menu' }
        if ($cbHdmi.Checked) { $needFlags += '--hdmi32' }
        $kit = Find-KitFor $ogSel.step $script:Kits $needFlags
        if (-not $kit) { [System.Windows.Forms.MessageBox]::Show((T 'no_kit_og')); return }
        $args = @($ogSel.args)
        if ($cbDsq.Checked)  { $args += '--dsq-menu'; $ogSel.label += (T 'lbl_dsq') }
        if ($cbHdmi.Checked) { $args += '--hdmi32'; $args += '--hdmi32-pro'; $ogSel.label += (T 'lbl_hdmi') }
        $plan += @{ kit=$kit; args=$args; label=$ogSel.label }
    }
    if ($cbCard.Checked) {
        $kit = Find-KitFor 'cardspeed400' $script:Kits
        if ($kit) { $plan += @{ kit=$kit; args=@('cardspeed400'); label=(T 'lbl_card') } }
    }
    if ($cbNr.Checked) {
        $kit = Find-KitFor 'nr-off' $script:Kits
        if ($kit) { $plan += @{ kit=$kit; args=@('nr-off'); label=(T 'lbl_nr') } }
    }

    if ($plan.Count -eq 0) { [System.Windows.Forms.MessageBox]::Show((T 'sel_one')); return }

    $btnApply.Enabled = $false
    $log.Clear()
    $lblDone.Text = ''; $pb.Style = 'Continuous'; $pb.Value = 0
    Append-Log ((T 'plan_pre') + (($plan | ForEach-Object { $_.label }) -join '  |  '))
    if ($rb57.Checked -and -not $cbCard.Checked) { Append-Log (T 'note57') $cWarn }
    if ($cbHdmi.Checked) { Append-Log (T 'hdmi_note') $cWarn }

    if (-not (Wait-Camera 40)) {
        Append-Log (T 'cam_notdet') $cWarn
        Set-Status (T 'cam_notdet_st') $cWarn; $btnApply.Enabled=$true; return
    }
    Append-Log (T 'cam_ok') $cAccent
    if ($plan.Count -gt 1) { Append-Log (T 'stack_note') $cMuted }
    Set-Status (T 'applying') $cWarn
    $pb.Style = 'Marquee'; $pb.MarqueeAnimationSpeed = 30

    Remove-ClearHints $script:Kits
    $okAll = $true
    $prevSha = $null
    foreach ($step in $plan) {
        if ($prevSha) {
            [void](Set-ClearHint $step.kit $prevSha)
            Append-Log (T 'clearhint') $cMuted
        }
        if (-not (Run-Patch $step.kit $step.args $step.label)) { $okAll = $false; break }
        $sha = Get-ResultSha $step.kit
        if ($sha) { $prevSha = $sha }
    }
    Remove-ClearHints $script:Kits
    $pb.Style = 'Continuous'
    if ($okAll) {
        $pb.Value = $pb.Maximum
        $lblDone.Text = (T 'done_badge'); $lblDone.ForeColor = $cAccent
        Set-Status (T 'done_st') $cAccent
        Append-Log (T 'done_line') $cAccent
        Append-Log (T 'revert_line') $cMuted
    } else {
        $pb.Value = 0
        $lblDone.Text = (T 'err_badge'); $lblDone.ForeColor = $cWarn
        Set-Status (T 'err_st') $cWarn
        Append-Log (T 'err_stopped') $cWarn
    }
    $btnApply.Enabled = $true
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
    $grpEx.Location     = New-Object System.Drawing.Point(20,(436+$off))
    $lblStatus.Location = New-Object System.Drawing.Point(22,(552+$off))
    $lblDone.Location   = New-Object System.Drawing.Point(360,(552+$off))
    $log.Location       = New-Object System.Drawing.Point(20,(574+$off))
    $log.Size           = New-Object System.Drawing.Size(545,118)
    $pb.Location        = New-Object System.Drawing.Point(20,(700+$off))
    $pb.Size            = New-Object System.Drawing.Size(545,16)
    $btnApply.Location  = New-Object System.Drawing.Point(20,(724+$off))
    $btnApply.Size      = New-Object System.Drawing.Size(545,48)
    $lblFoot.Location   = New-Object System.Drawing.Point(22,(778+$off))
    $grpSteps.Location  = New-Object System.Drawing.Point(585,76)
    $grpSteps.Size      = New-Object System.Drawing.Size(300,(726+$off))
    $form.ClientSize    = New-Object System.Drawing.Size(900,(806+$off))
}
function Show-Msg([string]$title, [string]$body, [string]$goText, [string]$noText) {
    # A simple themed dialog. If $noText is '', only a single button is shown.
    $h = New-Object System.Windows.Forms.Form
    $h.Text = $title; $h.Size = New-Object System.Drawing.Size(580,430)
    $h.StartPosition = 'CenterParent'; $h.BackColor = $cBg; $h.ForeColor = $cText; $h.TopMost = $true
    $t = New-Object System.Windows.Forms.Label; $t.AutoSize = $false
    $t.Size = New-Object System.Drawing.Size(540,320); $t.Location = New-Object System.Drawing.Point(16,14); $t.Font = $fBody
    $t.Text = $body
    $h.Controls.Add($t)
    $go = New-Object System.Windows.Forms.Button; $go.Text = $goText; $go.DialogResult = 'OK'
    $go.BackColor = $cAccent; $go.ForeColor = [System.Drawing.Color]::Black; $go.FlatStyle = 'Flat'
    $go.Location = New-Object System.Drawing.Point(330,345); $go.Size = New-Object System.Drawing.Size(210,40)
    $h.Controls.Add($go); $h.AcceptButton = $go
    if ($noText -ne '') {
        $no = New-Object System.Windows.Forms.Button; $no.Text = $noText; $no.DialogResult = 'Cancel'
        $no.BackColor = $cPanel; $no.ForeColor = $cText; $no.FlatStyle = 'Flat'
        $no.Location = New-Object System.Drawing.Point(210,345); $no.Size = New-Object System.Drawing.Size(110,40)
        $h.Controls.Add($no)
    }
    return ($h.ShowDialog() -eq 'OK')
}

function Read-UsbStatus {
    $msc = Get-PnpDevice -InstanceId 'USB\VID_054C&PID_0EE6*' -ErrorAction SilentlyContinue | Select-Object -First 1
    $mscOk = ($msc -and $msc.Status -eq 'OK')
    $mscDrv = Test-DriverService '0EE6' 'libusb0'
    $svc = Get-PnpDevice -InstanceId 'USB\VID_054C&PID_0336*' -ErrorAction SilentlyContinue | Select-Object -First 1
    $svcPresent = ($svc -and $svc.Status -eq 'OK')
    $svcDrv = Test-DriverService '0336' 'libusbK'
    $lblMsc.Text = (T 'msc_pre') + $(if($mscOk){T 'connected'}else{T 'notdet'}) + (T 'drvsep') + $(if($mscDrv){T 'msc_ok'}elseif($msc){T 'drv_other'}else{T 'dash'})
    $lblMsc.ForeColor = $(if($mscOk -and $mscDrv){$cAccent}elseif($mscOk){$cWarn}else{$cMuted})
    $lblSvc.Text = (T 'svc_pre') + $(if($svcPresent){T 'svc_now'}elseif($svc){T 'svc_conf'}else{T 'svc_never'}) + (T 'drvsep') + $(if($svcDrv){T 'svc_ok'}elseif($svc){T 'drv_other'}else{T 'dash'})
    $lblSvc.ForeColor = $(if($svcDrv){$cAccent}elseif($svc){$cWarn}else{$cMuted})
    if (-not $mscOk) { $lblVerd.Text = (T 'verd_connect'); $lblVerd.ForeColor = $cWarn }
    elseif (-not $mscDrv) { $lblVerd.Text = (T 'verd_msc'); $lblVerd.ForeColor = $cWarn }
    elseif ($svc -and -not $svcDrv) { $lblVerd.Text = (T 'verd_svc'); $lblVerd.ForeColor = $cWarn }
    else { $lblVerd.Text = (T 'verd_ready'); $lblVerd.ForeColor = $cAccent }
    if ($mscDrv) {
        if (-not (Test-Path $DrvFlag)) { Set-Content -Path $DrvFlag -Value 'OK' -Encoding ASCII }
        if ($pnlDrv.Visible) { Do-Layout $false }
    }
    [System.Windows.Forms.Application]::DoEvents()
}
$btnRefresh.Add_Click({ Read-UsbStatus })

# help tooltips (balloons on hover over "?")
function New-Tip { $t = New-Object System.Windows.Forms.ToolTip; $t.IsBalloon = $true; $t.ToolTipIcon = 'Info'; $t.UseAnimation = $true; $t.UseFading = $true; $t.InitialDelay = 150; $t.ReshowDelay = 80; $t.AutoPopDelay = 32000; return $t }
$ttSt = New-Tip; $ttOG = New-Tip; $ttEx = New-Tip
function Refresh-Tips {
    $ttSt.ToolTipTitle = (T 'help_title_st'); $ttSt.SetToolTip($btnHelpSt, (T 'help_st'))
    $ttOG.ToolTipTitle = (T 'help_title_og'); $ttOG.SetToolTip($btnHelpOG, (T 'help_og'))
    $ttEx.ToolTipTitle = (T 'help_title_ex'); $ttEx.SetToolTip($btnHelpEx, (T 'help_ex'))
}

$lblDrv.Add_Click({ $btnDrv.PerformClick() })
$btnDrv.Add_Click({
    if (-not (Show-Msg (T 'intro_title') (T 'intro_body') (T 'intro_go') (T 'intro_no'))) { return }
    $tools = Join-Path $ScriptDir 'tools'
    if (-not (Test-Path $tools)) { New-Item -ItemType Directory -Path $tools | Out-Null }
    $zadig = Join-Path $tools 'zadig.exe'
    if (-not (Test-Path $zadig)) {
        Set-Status (T 'zadig_dl') $cWarn; Append-Log (T 'zadig_dl')
        try {
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
            Invoke-WebRequest -Uri $ZadigUrl -OutFile $zadig -UseBasicParsing
            Append-Log (T 'zadig_dl_ok') $cAccent
        } catch {
            Append-Log ((T 'zadig_dl_err') + $_.Exception.Message) $cWarn
            [System.Windows.Forms.MessageBox]::Show("No se pudo descargar Zadig.`nInstalalo manual o con:  winget install -e --id akeo.ie.Zadig")
            return
        }
    }
    "[general]`r`nadvanced_mode = true`r`n[device]`r`nlist_all = true" | Set-Content -Path (Join-Path $tools 'zadig.ini') -Encoding ASCII
    try { Start-Process -FilePath $zadig -WorkingDirectory $tools -Verb RunAs | Out-Null }
    catch { Append-Log ('  [ERROR] ' + $_.Exception.Message) $cWarn; return }
    Set-Status (T 'zadig_follow') $cWarn
    if (Show-Msg (T 'zadig_title') (T 'zadig_body') (T 'zadig_done') (T 'zadig_later')) {
        Set-Content -Path $DrvFlag -Value 'OK' -Encoding ASCII
        Append-Log (T 'drv_saved') $cAccent
        Do-Layout $false
    }
    Read-UsbStatus
})

# ---------- apply a language to every control ----------
function Set-Language([string]$lang) {
    $script:Lang = $lang
    Set-Content -Path $LangFlag -Value $lang -Encoding ASCII
    $title.Text = (T 'title'); $sub.Text = (T 'subtitle'); $lblLang.Text = (T 'lang')
    $lblDrv.Text = (T 'drv_banner'); $btnDrv.Text = (T 'drv_btn')
    $grpSt.Text = (T 'st_group'); $btnRefresh.Text = (T 'refresh')
    $grpOG.Text = (T 'og_group'); $rbNone.Text = (T 'og_none'); $rb4k.Text = (T 'og_4k'); $rb57.Text = (T 'og_57')
    $cbDsq.Text = (T 'dsq'); $lblDsqInfo.Text = (T 'dsq_info'); $cbHdmi.Text = (T 'hdmi'); $lblHdmiInfo.Text = (T 'hdmi_info')
    $grpEx.Text = (T 'ex_group'); $cbCard.Text = (T 'card'); $cbNr.Text = (T 'nr')
    $grpSteps.Text = (T 'steps_group'); $lblSteps.Text = (T 'steps_body')
    $btnApply.Text = (T 'apply'); $lblFoot.Text = (T 'foot')
    if ($lblStatus.Text -eq '' -or $lblStatus.Text -eq $S['es']['ready'] -or $lblStatus.Text -eq $S['en']['ready']) { $lblStatus.Text = (T 'ready') }
    Refresh-Tips
    Refresh-Availability
    Read-UsbStatus
    [System.Windows.Forms.Application]::DoEvents()
}
$cmbLang.Add_SelectedIndexChanged({ if ($cmbLang.SelectedIndex -eq 1) { Set-Language 'en' } else { Set-Language 'es' } })

# ---------- startup ----------
$lblStatus.Text = ''
$cmbLang.SelectedIndex = $(if ($script:Lang -eq 'en') { 1 } else { 0 })  # fires Set-Language
Sync-Dsq
Do-Layout (-not (Is-DriversConfigured))
Read-UsbStatus
[void]$form.ShowDialog()
