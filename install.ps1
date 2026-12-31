# Installs blood-disk on Windows, and adds it to your user PATH.
#   $env:INSTALL_DIR  where to put it (default: %LOCALAPPDATA%\Programs\blood-disk)
#   $env:VERSION      a release such as v0.1.0 (default: the latest)
& {
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $repo = 'iraosandeep/blood-disk'
    $dir = if ($env:INSTALL_DIR) { $env:INSTALL_DIR } else { Join-Path $env:LOCALAPPDATA 'Programs\blood-disk' }
    $base = if ($env:VERSION) { "https://github.com/$repo/releases/download/$env:VERSION" } else { "https://github.com/$repo/releases/latest/download" }
    $file = 'blood-disk-windows-x64.zip'
    $tmp = Join-Path ([IO.Path]::GetTempPath()) ([Guid]::NewGuid())
    New-Item -ItemType Directory $tmp | Out-Null
    try {
        Write-Host "Downloading $file..."
        foreach ($get in @(@($file, $file), @('SHA256SUMS.txt', 'sums.txt'))) {
            for ($try = 1; ; $try++) {
                try { Invoke-WebRequest -UseBasicParsing -TimeoutSec 60 "$base/$($get[0])" -OutFile "$tmp\$($get[1])"; break }
                catch { if ($try -ge 3) { throw }; Write-Host 'The connection failed. Trying again...'; Start-Sleep 2 }
            }
        }
        $line = Get-Content "$tmp\sums.txt" | Where-Object { ($_ -split '\s+')[1] -eq $file }
        $got = (Get-FileHash "$tmp\$file" -Algorithm SHA256).Hash
        if (-not $line -or ($line -split '\s+')[0] -ne $got) { throw 'The download does not match its checksum.' }
        Expand-Archive "$tmp\$file" "$tmp\out"
        New-Item -ItemType Directory -Force $dir | Out-Null
        # Windows can't overwrite a program that is running, but it can rename one.
        $exe = Join-Path $dir 'blood-disk.exe'
        Remove-Item "$exe.old" -Force -ErrorAction SilentlyContinue
        if (Test-Path $exe) { Move-Item $exe "$exe.old" -Force }
        try { Copy-Item "$tmp\out\blood-disk.exe" $exe -Force }
        catch { if (Test-Path "$exe.old") { Move-Item "$exe.old" $exe -Force }; throw }
        Remove-Item "$exe.old" -Force -ErrorAction SilentlyContinue
    } finally {
        Remove-Item -Recurse -Force $tmp
    }
    # Read and write the raw value, so entries such as %USERPROFILE%\bin stay as they are.
    $key = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey('Environment')
    $path = [string]$key.GetValue('Path', '', 'DoNotExpandEnvironmentNames')
    if (($path -split ';') -notcontains $dir) {
        $key.SetValue('Path', (@($path.TrimEnd(';'), $dir) | Where-Object { $_ }) -join ';', 'ExpandString')
        # Setting any variable this way tells running apps that the environment changed.
        [Environment]::SetEnvironmentVariable('BLOOD_DISK_REFRESH', $null, 'User')
        Write-Host "Added $dir to your PATH. Open a new terminal to use it."
    }
    $key.Dispose()
    Write-Host "Installed blood-disk in $dir"
}
