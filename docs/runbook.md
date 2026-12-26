# Runbook · PostgreSQL en Win11-PostgreSQL

PowerShell como administrador, dentro de la MV. Entre paréntesis, el equivalente en Linux que pide la guía.

## Iniciar, detener y reiniciar (`systemctl`)

    Get-Service postgresql*
    Start-Service postgresql*
    Stop-Service postgresql*
    Restart-Service postgresql*

## Ver los registros (`journalctl`)

    $log = "C:\Program Files\PostgreSQL\18\data\log"
    Get-ChildItem $log | Sort-Object LastWriteTime | Select-Object -Last 1 | Get-Content -Tail 40
    Get-WinEvent -FilterHashtable @{LogName='Application'; ProviderName='PostgreSQL'} -MaxEvents 20

## Ver si escucha (`ss`)

    Get-NetTCPConnection -LocalPort 5432 -State Listen

## Ver el firewall (`firewall-cmd`)

    Get-NetFirewallProfile | Format-Table Name, Enabled
    Get-NetFirewallRule -DisplayName 'S33*' | Format-Table DisplayName, Enabled, Action

## Problemas frecuentes

| Síntoma | Causa probable | Qué hacer |
|---|---|---|
| `no pg_hba.conf entry` | Usuario, base u origen sin regla | Es lo esperado para accesos no permitidos. Si debía entrar, revisar `pg_hba.conf` |
| `Connection refused` | Servicio detenido o no escucha en esa IP | Ver el servicio y el puerto. Si arrancó antes de que la red tuviera IP, reiniciarlo |
| Tiempo de espera agotado | Firewall o red | Ver la regla `S33` y que ambas MV estén en `red-bd` |
| `password authentication failed` | Contraseña incorrecta | Como `postgres`: `\password s33_dba` |
| El servicio no arranca | Error en la configuración | Ver el registro. `acceso_postgresql.ps1 -Deshacer` restaura los archivos |
