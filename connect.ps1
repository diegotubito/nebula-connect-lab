& {
    param([string]$Version = 'sucursal')
    if ($Version -cnotin @('sucursal','0.3.0-rc.1','cli','h3-lab')) { throw "Version del servicio no publicada: $Version. Disponible: sucursal." }
    $Action = 'install'
    $ErrorActionPreference = 'Stop'
    if ($env:OS -ne 'Windows_NT' -or $env:PROCESSOR_ARCHITECTURE -ne 'AMD64' -or ![Environment]::Is64BitProcess) { throw 'Se requiere Windows x64 y Windows PowerShell de 64 bits.' }
    $principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    if (!$principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { throw 'Abri Windows PowerShell como administrador.' }
    $folder = Join-Path ([Environment]::GetFolderPath('ProgramFiles')) ('NebulaH2Temp-' + [guid]::NewGuid())
    New-Item -ItemType Directory $folder | Out-Null
    try {
        $zip = Join-Path $folder 'pilot.zip'
        $kit = Join-Path $folder 'kit'
        if ($Version -eq 'sucursal') {
            $ProgressPreference = 'SilentlyContinue'
            Write-Host 'Descargando Connect para vincular esta PC a la sucursal...'
            $url = 'https://github.com/diegotubito/nebula-connect-lab/releases/download/windows-branch.1/windows.zip'
            Invoke-WebRequest -UseBasicParsing $url -OutFile $zip
            if ((Get-FileHash -LiteralPath $zip).Hash -ne '4a26dd00b7653a844f48c953cfd5bd63d3196688ec53fc56cd52dde44ee00acd') { throw 'El paquete no coincide con la version publicada.' }
            Unblock-File -LiteralPath $zip
            Expand-Archive -LiteralPath $zip -DestinationPath $kit
            & "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy RemoteSigned -File (Join-Path $kit 'initial.ps1')
            if ($LASTEXITCODE) { throw 'El alta de Connect esta pendiente. Revisa el mensaje anterior.' }
            return
        }
        if ($Version -in @('cli','h3-lab')) {
            $url = 'https://github.com/diegotubito/nebula-connect-lab/releases/download/connect-cli-rc.2/Nebula-Connect-configurar.zip'
            $expected = '462da4a560a71490258634b6af95178ee64506c69bdc108560f4a5efd003165d'
            if ($Version -eq 'h3-lab') {
                $url = 'https://github.com/diegotubito/nebula-connect-lab/releases/download/connect-h3-rc.1/Nebula-Connect-configurar.zip'
                $expected = '8e6821c42d746915989fd83b7758cdb57c8f8c057641c2c34d52a9ef5a3348bf'
            }
            Invoke-WebRequest -UseBasicParsing $url -OutFile $zip
            if ((Get-FileHash -LiteralPath $zip).Hash -ne $expected) { throw 'Kit de configuracion no reconocido.' }
            Unblock-File -LiteralPath $zip
            Expand-Archive -LiteralPath $zip -DestinationPath $kit
            & "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File (Join-Path $kit 'install-cli.ps1')
            if ($LASTEXITCODE) { throw 'No se pudo instalar nebula configure.' }
            return
        }
        $url = 'https://github.com/diegotubito/nebula-connect-lab/releases/download/h2-win-pilot.1/Nebula-Connect-H2-Windows-pilot.zip'
        Invoke-WebRequest -UseBasicParsing $url -OutFile $zip
        if ((Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash -ne '51854de6498a34b28e9102ff81fe5ffe23c0623a756ffe7d150b3f491dbf5627') { throw 'Hash incorrecto. Descarga rechazada.' }
        Unblock-File -LiteralPath $zip
        Expand-Archive -LiteralPath $zip -DestinationPath $kit
        $name = 'NebulaConnectServiceLab'
        $root = Join-Path ([Environment]::GetFolderPath('ProgramFiles')) $name
        $data = Join-Path ([Environment]::GetFolderPath('CommonApplicationData')) $name
        $existing = Get-CimInstance Win32_Service -Filter "Name='$name'"
        if ($existing) {
            $exe = "$name.exe"
            $expectedPath = '"' + (Join-Path $root $exe) + '"'
            if ($existing.StartName -ne "NT SERVICE\$name" -or $existing.PathName -ne $expectedPath) {
                throw 'Existe otro registro de servicio con ese nombre. Revisar cuenta y ruta.'
            }
            foreach ($dir in @($root, $data, (Join-Path $data 'state'), (Join-Path $root 'runtime'), (Join-Path $root 'runtime/connect-service'))) {
                $item = Get-Item -LiteralPath $dir -Force
                if (!$item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw "Directorio no reconocido: $dir" }
            }
            $payloads = @((Get-Item -LiteralPath (Join-Path $kit $exe))) + @(Get-ChildItem -LiteralPath (Join-Path $kit 'runtime') -File -Recurse)
            foreach ($payload in $payloads) {
                $relative = $payload.FullName.Substring($kit.Length + 1)
                $installed = Get-Item -LiteralPath (Join-Path $root $relative) -Force
                if ($installed.PSIsContainer -or ($installed.Attributes -band [IO.FileAttributes]::ReparsePoint) -or
                    (Get-FileHash -LiteralPath $installed.FullName).Hash -ne (Get-FileHash -LiteralPath $payload.FullName).Hash) {
                    throw "Archivo instalado distinto del paquete solicitado: $relative"
                }
            }
            Write-Output "Nebula Connect $Version ya esta instalado. Estado: $($existing.State)."
            $existing | Select-Object Name,State,StartMode,StartName,ProcessId
            return
        }
        if ((Test-Path -LiteralPath $root) -or (Test-Path -LiteralPath $data)) {
            throw 'Hay carpetas de Nebula Connect pero falta el registro del servicio. Se requiere inspeccion.'
        }
        $file = Join-Path $kit "$Action-service.ps1"
        & "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File $file
        if ($LASTEXITCODE -ne 0) { throw "Fallo la operacion $Action; revisa el error anterior." }
        if ($Action -eq 'install') {
            $service = Get-CimInstance Win32_Service -Filter "Name='NebulaConnectServiceLab'"
            if ($service.State -ne 'Running' -or $service.StartMode -ne 'Auto' -or $service.StartName -ne 'NT SERVICE\NebulaConnectServiceLab') { throw 'Estado o identidad inesperados.' }
            $service | Select-Object Name,State,StartMode,StartName,ProcessId
        }
    } finally { Remove-Item -LiteralPath $folder -Recurse -Force }
} @args
