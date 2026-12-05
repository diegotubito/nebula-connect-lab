# Nebula Connect

## Primera PC de una sucursal

Abrí Windows PowerShell como administrador en una PC x64 de la red de los lectores. Ejecutá el comando permanente.

```powershell
iex (irm https://raw.githubusercontent.com/diegotubito/nebula-connect-lab/main/connect.ps1)
```

1. En Nebula elegí la sucursal de producción y el grupo de lectores que preparaste. Tocá **Vincular PC de la sucursal** y confirmá el código de seis dígitos que aparece en Windows. Es válido durante diez minutos.
2. La consola continúa automáticamente. Verificá las series del origen y los destinos. Ingresá las claves de los lectores en la PC. Si falta una dirección reciente, Connect te pregunta la IP local que muestra el lector.
3. Esperá el mensaje de contacto con Nebula. El servicio se inicia con Windows. Mantené la computadora encendida y despierta. Si se interrumpe el alta, repetí el comando en la misma PC.

El instalador verifica el SHA-256 de la versión `windows-branch.1`, prepara una PC nueva o reutiliza un servicio H2 pendiente de vinculación. El grupo conserva su etapa piloto hasta completar la calificación de los lectores. Revisá el estado de las copias en Nebula. Para trasladar un grupo activo a una PC nueva, elegí **Reemplazar computadora** en el grupo.

## Servicio de laboratorio H2

La versión explícita `0.3.0-rc.1` prepara el servicio de laboratorio para su configuración posterior. Corresponde a la publicación `h2-win-pilot.1`.

```powershell
& ([scriptblock]::Create((iwr -useb https://raw.githubusercontent.com/diegotubito/nebula-connect-lab/main/connect.ps1).Content)) 0.3.0-rc.1
```
