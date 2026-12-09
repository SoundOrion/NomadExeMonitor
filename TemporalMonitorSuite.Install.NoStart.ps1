#Requires -RunAsAdministrator
$ErrorActionPreference='Stop'
$name='TemporalMonitorSuite'
$src=Join-Path $PSScriptRoot 'publish'
$bin=Join-Path $env:ProgramFiles 'TemporalMonitorSuite'
$data=Join-Path $env:ProgramData 'TemporalMonitorSuite'
function Native([string]$exe,[string[]]$argv){& $exe @argv; if($LASTEXITCODE -ne 0){throw "$exe failed: $LASTEXITCODE"}}
function SafeDir([string]$path){if(Test-Path $path){if((Get-Item -LiteralPath $path -Force).Attributes -band [IO.FileAttributes]::ReparsePoint){throw "Reparse point: $path"}}else{New-Item -ItemType Directory -Path $path | Out-Null}}
# Explicit ACL; no inherited broad permissions. SIDs work on non-English Windows.
function SecureDir([string]$path,[string]$serviceRights,[string]$userRights){
    SafeDir $path
    $acl=New-Object System.Security.AccessControl.DirectorySecurity
    $acl.SetAccessRuleProtection($true,$false)
    $admin=[System.Security.Principal.SecurityIdentifier]::new('S-1-5-32-544')
    $acl.SetOwner($admin)
    foreach($pair in @(@('S-1-5-18','FullControl'),@('S-1-5-32-544','FullControl'),@('S-1-5-19',$serviceRights),@('S-1-5-32-545',$userRights))){
        if($pair[1] -ne ''){
            $sid=[System.Security.Principal.SecurityIdentifier]::new($pair[0]);$rule=[System.Security.AccessControl.FileSystemAccessRule]::new($sid,[System.Security.AccessControl.FileSystemRights]$pair[1],[System.Security.AccessControl.InheritanceFlags]'ContainerInherit,ObjectInherit',[System.Security.AccessControl.PropagationFlags]::None,[System.Security.AccessControl.AccessControlType]::Allow);$acl.AddAccessRule($rule)
        }
    }
    Set-Acl -LiteralPath $path -AclObject $acl
    # Existing children: reset inheritance; reject links rather than traverse them.
}
foreach($f in @('TemporalMonitor.Service.exe','TemporalMonitor.Tray.exe','settings.example.json')){if(!(Test-Path (Join-Path $src $f) -PathType Leaf)){throw 'Run Build.ps1 first.'}}
$svc=Get-Service $name -ErrorAction SilentlyContinue
if($svc){Stop-Service $name -Force; $svc.WaitForStatus('Stopped',[TimeSpan]::FromSeconds(60))}
# Use only a trusted, administrator-controlled installation source and directory.
SecureDir $bin 'ReadAndExecute' 'ReadAndExecute'
SecureDir $data 'ReadAndExecute' 'ReadAndExecute'
SecureDir (Join-Path $data 'config') 'ReadAndExecute' ''
SecureDir (Join-Path $data 'private') 'Modify' ''
SecureDir (Join-Path $data 'public') 'Modify' 'ReadAndExecute'
# Reset ACLs on existing files under these flat directories (configuration/state preserved).
foreach($dir in @($bin,(Join-Path $data 'config'),(Join-Path $data 'private'),(Join-Path $data 'public'))){
    foreach($item in Get-ChildItem -LiteralPath $dir -Force){
        if($item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)){throw "Unexpected directory or link: $($item.FullName)"}
        Native 'icacls.exe' @($item.FullName,'/reset')
    }
}
foreach($item in Get-ChildItem -LiteralPath $src -File){if($item.Name -ne 'settings.example.json'){Copy-Item -LiteralPath $item.FullName -Destination $bin -Force; Native 'icacls.exe' @((Join-Path $bin $item.Name),'/reset')}}
$config=Join-Path $data 'config/settings.json'
if(!(Test-Path $config)){Copy-Item (Join-Path $src 'settings.example.json') $config}
# Copy-Item may preserve source ACLs; reset installed files to protected parent ACLs.
foreach($file in @((Join-Path $bin 'TemporalMonitor.Service.exe'),(Join-Path $bin 'TemporalMonitor.Tray.exe'),$config)){Native 'icacls.exe' @($file,'/reset')}
$exe='"'+(Join-Path $bin 'TemporalMonitor.Service.exe')+'"'
# Use CIM/WMI Create or Change to preserve quoted binary path with spaces; LocalService has no admin rights.
if(!$svc){
    $r=Invoke-CimMethod -ClassName Win32_Service -MethodName Create -Arguments @{Name=$name;DisplayName='Temporal Monitor Suite';PathName=$exe;ServiceType=[uint32]16;ErrorControl=[uint32]1;StartMode='Automatic';DesktopInteract=$false;StartName='NT AUTHORITY\LocalService';StartPassword=''}
    if($r.ReturnValue -ne 0){throw "Service Create: $($r.ReturnValue)"}
}
else {
    $w=Get-CimInstance Win32_Service -Filter "Name='$name'"
    $r=Invoke-CimMethod -InputObject $w -MethodName Change -Arguments @{PathName=$exe;StartName='NT AUTHORITY\LocalService';StartPassword='';StartMode='Automatic'}
    if($r.ReturnValue -ne 0){throw "Service Change: $($r.ReturnValue)"}
}
Native 'sc.exe' @('failure',$name,'reset=','86400','actions=','restart/60000/restart/60000/restart/60000')
Native 'sc.exe' @('failureflag',$name,'1')
# Leave the service stopped after installation. Startup type remains Automatic.
Write-Host "Installed. Service is stopped. Open $bin\TemporalMonitor.Tray.exe and use Settings."
Write-Host "To start manually: Start-Service $name"
