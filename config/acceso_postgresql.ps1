# Limita el acceso remoto a PostgreSQL en la MV Win11-PostgreSQL: escucha, pg_hba.conf y firewall.
# Se ejecuta en PowerShell como administrador, dentro de la MV:
#   .\acceso_postgresql.ps1                 fase 3: solo la MV cliente
#   .\acceso_postgresql.ps1 -ConAnfitrion   fase 4: agrega el anfitrion (reenvio de puertos NAT)
#   .\acceso_postgresql.ps1 -Deshacer       vuelve a la configuracion original
param(
  [string]$Datos      = 'C:\Program Files\PostgreSQL\18\data',
  [string]$IpServidor = '192.168.50.13',
  [string]$IpCliente  = '192.168.50.12',
  [switch]$ConAnfitrion,
  [switch]$Deshacer,
  [switch]$SoloArchivos   # no toca el firewall ni el servicio; sirve para probar en una copia
)
$ErrorActionPreference = 'Stop'
$conf = Join-Path $Datos 'postgresql.conf'
$hba  = Join-Path $Datos 'pg_hba.conf'
$auto = Join-Path $Datos 'postgresql.auto.conf'
$reglaVieja = 'Red BD - motores'
$reglaLab   = 'S33 PostgreSQL 5432 laboratorio'
$reglaHost  = 'S33 PostgreSQL 5432 anfitrion'
$latin1 = [Text.Encoding]::GetEncoding(28591)   # conserva byte a byte lo que no se toca

if (-not $SoloArchivos) {
  $yo = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
  if (-not $yo.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { throw 'Abre PowerShell como administrador.' }
  $servicio = @(Get-Service 'postgresql*')
  if ($servicio.Count -ne 1) { throw "Se esperaba un servicio de PostgreSQL y hay $($servicio.Count)." }
}
foreach ($f in $conf, $hba) { if (-not (Test-Path -LiteralPath $f)) { throw "No existe $f. Indica la carpeta con -Datos." } }

function Restore-Original {
  foreach ($f in $conf, $hba) { Copy-Item -LiteralPath "$f.s33_original" -Destination $f -Force }
}

if ($Deshacer) {
  foreach ($f in $conf, $hba) { if (-not (Test-Path -LiteralPath "$f.s33_original")) { throw "No hay copia original de $f." } }
  Restore-Original
  if (-not $SoloArchivos) {
    Get-NetFirewallRule -DisplayName $reglaLab, $reglaHost -ErrorAction SilentlyContinue | Remove-NetFirewallRule
    Get-NetFirewallRule -DisplayName $reglaVieja -ErrorAction SilentlyContinue | Enable-NetFirewallRule
    Restart-Service $servicio[0].Name
  }
  'Configuracion original restaurada.'
  return
}

if ((Test-Path -LiteralPath $auto) -and (Select-String -LiteralPath $auto -Pattern '^\s*listen_addresses' -Quiet)) {
  throw 'listen_addresses esta fijado en postgresql.auto.conf. Como postgres, ejecuta: ALTER SYSTEM RESET listen_addresses;'
}

# 1. Copia de los archivos originales (solo la primera vez)
foreach ($f in $conf, $hba) {
  if (-not (Test-Path -LiteralPath "$f.s33_original")) { Copy-Item -LiteralPath $f -Destination "$f.s33_original" }
}

# 2. Escucha: se comentan las lineas activas y se agrega una
$escucha = "localhost,$IpServidor"
if ($ConAnfitrion) { $escucha += ',10.0.2.15' }
$t = [IO.File]::ReadAllText($conf, $latin1)
$t = $t -replace '(?m)^listen_addresses = .*# S33\r?\n?', ''
$t = $t -replace '(?m)^(\s*listen_addresses\s*=)', '#$1'
$t = $t.TrimEnd() + "`r`nlisten_addresses = '$escucha'   # S33`r`n"
[IO.File]::WriteAllText($conf, $t, $latin1)

# 3. pg_hba.conf: se comenta toda regla de red que no sea local y se agregan las de S33
$t = [IO.File]::ReadAllText($hba, $latin1)
$t = $t -replace '(?ms)^# S33 inicio.*?^# S33 fin\r?\n?', ''
$lineas = foreach ($l in ($t.TrimEnd() -split '\r?\n')) {
  if ($l -match '^\s*host\w*\s+\S+\s+\S+\s+(\S+)' -and $Matches[1] -notin '127.0.0.1/32', '127.0.0.1', '::1/128', '::1', 'localhost') { "# (S33) $l" } else { $l }
}
$bloque = @('# S33 inicio', "host    s33    s33_dba    $IpCliente/32    scram-sha-256")
if ($ConAnfitrion) { $bloque += 'host    s33    s33_dba    10.0.2.2/32    scram-sha-256' }
$bloque += '# S33 fin'
[IO.File]::WriteAllText($hba, ((@($lineas) + $bloque) -join "`r`n") + "`r`n", $latin1)

if ($SoloArchivos) { 'Archivos modificados.'; return }

# 4. Reinicio; si el servicio no arranca, vuelve a los archivos originales
try { Restart-Service $servicio[0].Name }
catch { Restore-Original; Start-Service $servicio[0].Name; throw "PostgreSQL no arranco y se restauraron los archivos: $_" }

# 5. Firewall: 5432 solo desde el laboratorio; se desactiva la regla que abria tres puertos
Get-NetFirewallRule -DisplayName $reglaLab, $reglaHost -ErrorAction SilentlyContinue | Remove-NetFirewallRule
New-NetFirewallRule -DisplayName $reglaLab -Direction Inbound -Protocol TCP -LocalPort 5432 -RemoteAddress '192.168.50.0/24' -Action Allow | Out-Null
if ($ConAnfitrion) {
  New-NetFirewallRule -DisplayName $reglaHost -Direction Inbound -Protocol TCP -LocalPort 5432 -RemoteAddress '10.0.2.2' -Action Allow | Out-Null
}
Get-NetFirewallRule -DisplayName $reglaVieja -ErrorAction SilentlyContinue | Disable-NetFirewallRule

# 6. Resumen para la captura E3
"`n== Escucha"; Select-String -LiteralPath $conf -Pattern '^listen_addresses' | ForEach-Object Line
"`n== pg_hba.conf (lineas activas)"; Get-Content -LiteralPath $hba | Where-Object { $_ -match '^\s*(host|local)' }
"`n== Puerto 5432"; Get-NetTCPConnection -LocalPort 5432 -State Listen | Format-Table LocalAddress, LocalPort, State -AutoSize
"== Firewall activo"; Get-NetFirewallProfile | Format-Table Name, Enabled -AutoSize
'== Reglas de entrada activas que abren el 5432'
Get-NetFirewallPortFilter -Protocol TCP | Where-Object { $_.LocalPort -contains '5432' } | Get-NetFirewallRule |
  Where-Object { $_.Enabled -eq 'True' -and $_.Direction -eq 'Inbound' } |
  ForEach-Object { '{0} | origen: {1}' -f $_.DisplayName, (($_ | Get-NetFirewallAddressFilter).RemoteAddress -join ', ') }
