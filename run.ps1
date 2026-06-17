Set-StrictMode -Version 2.0

$BaseDir   =  $PSScriptRoot
$SshdExe   = "$BaseDir/sshd.exe"
$SshdConf  = "$BaseDir/sshd_config"
$Port      = 6622

# 检查端口占用
$checkPort = Get-NetTCPConnection -LocalPort $Port -ErrorAction SilentlyContinue | Where-Object { $_.State -eq "Listen" }
if ($checkPort) {
    Write-Host "[!] SSHD 已经在运行中 (PID: $($checkPort.OwningProcess))" -ForegroundColor Yellow
    exit
}

Write-Host "[+] 正在启动 SSHD 后台进程..." -ForegroundColor Green

# 动态生成 sshd_config，使用当前目录的绝对路径（相对路径在 monitor 进程中无法正确解析）
$BaseDirFwd = $BaseDir -replace '\\', '/'
@"
Port $Port
HostKey $BaseDirFwd/key/ssh_host_rsa_key
HostKey $BaseDirFwd/key/ssh_host_ed25519_key
StrictModes no
AuthorizedKeysFile $BaseDirFwd/key/authorized_keys
Subsystem sftp $BaseDirFwd/sftp-server.exe
"@ | Out-File -FilePath $SshdConf -Encoding ascii

Write-Host "[+] 配置已更新: $SshdConf" -ForegroundColor Gray

Start-Process -FilePath $SshdExe -ArgumentList "-f `"$SshdConf`" -e" -WindowStyle Hidden -WorkingDirectory $BaseDir

# 验证启动
Start-Sleep -Seconds 2
if (Get-NetTCPConnection -LocalPort $Port -ErrorAction SilentlyContinue) {
    Write-Host "[OK] SSHD 启动成功，端口: $Port" -ForegroundColor Green
} else {
    Write-Error "[-] 启动失败，请检查 $SshdConf 配置及 sshd.exe 是否可执行。"
}