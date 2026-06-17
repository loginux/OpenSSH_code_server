# OpenSSH-Win64 便携版

开箱即用的 Windows OpenSSH Server 便携包，**无需管理员权限**，无需安装，任意目录运行。

## 特性

- ✅ 无需管理员权限，普通用户即可运行
- ✅ 整个文件夹随意移动，即拷即用
- ✅ 支持 VS Code Remote-SSH 远程开发
- ✅ 支持 SFTP 文件传输（scp / sftp）
- ⚠️ 远程连入时会弹出 `cmd.exe` 窗口（非服务模式的已知限制，关闭窗口会导致会话中断，隐藏需管理员权限）

## 启动方式

```powershell
.\run.ps1
```

SSH 服务将在 **6622** 端口监听。`run.ps1` 每次启动时会自动根据当前目录生成带绝对路径的 `sshd_config`（相对路径在 sshd 内部 monitor 进程中无法正确解析，会导致密钥认证失败），因此整个文件夹移动到任意位置都无需手动修改配置。

> **提示**：如果 PowerShell 禁止执行脚本，先运行：
> ```powershell
> Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
> ```
> 或直接右键 `run.ps1` → **使用 PowerShell 运行**。

## VS Code 远程开发配置

### 配置 SSH Config

编辑 VS Code 使用的 SSH 配置文件，通常位于：

| 系统 | 路径 |
|------|------|
| Windows | `C:\Users\<用户名>\.ssh\config` |
| Linux / macOS | `~/.ssh/config` |

添加如下内容：

```
Host my-win-pc
    HostName <你的IP或主机名>
    Port 6622
    User <你的Windows用户名>
    IdentityFile <你的私钥路径>
```

**字段说明：**

| 字段 | 说明 | 示例 |
|------|------|------|
| `Host` | 别名，VS Code 中显示的名称 | `my-win-pc` |
| `HostName` | 服务端的 IP 或域名 | `192.168.1.144` |
| `User` | Windows 登录用户名 | `103326`（域用户）或 `admin`（本地用户） |
| `Port` | SSH 端口，与 `sshd_config` 一致 | `6622` |
| `IdentityFile` | 私钥路径，**正斜杠**分隔 | `C:/Users/admin/.ssh/id_rsa` |

> **注意**：Windows 下 `IdentityFile` 路径必须使用正斜杠 `/`，不能用反斜杠 `\`。

### VS Code 连接

1. 安装扩展 **Remote - SSH**（`ms-vscode-remote.remote-ssh`）
2. 按 `F1` → 输入 `Remote-SSH: Connect to Host...`
3. 选择配置中的 Host 别名（如 `my-win-pc`）
4. 首次连接会提示确认主机指纹，点击 **Continue**

之后在 VS Code 左下角远程指示器中可随时切换、重连。

### 示例：连接局域网 Windows

```ssh_config
Host 192.168.1.144
    HostName 192.168.1.144
    User 103326
    Port 6622
    IdentityFile C:/Users/admin/.ssh/id_rsa
```

> 配置完成后，`Remote-SSH: Connect to Host...` 列表中会出现 `192.168.1.144`，选中即可连接。

---

## 本地生成密钥

### 1. 生成主机密钥（首次运行前必须执行）

SSH 服务端需要主机密钥来标识自身身份，首次使用前先生成**（服务端）**：

```powershell
# 创建 key 目录
mkdir key -Force

# 生成 RSA 主机密钥（提示输入密码时直接回车，设为无密码）
.\ssh-keygen.exe -t rsa -b 4096 -f key\ssh_host_rsa_key

# 生成 Ed25519 主机密钥
.\ssh-keygen.exe -t ed25519 -f key\ssh_host_ed25519_key
```

> **注意**：生成时提示 `Enter passphrase` 直接按回车跳过，**不要输入密码**。
> 若使用 `-N` 参数，PowerShell 下需注意引号陷阱：`-N '""'` 实际会设密码为两个双引号字符，导致 sshd 无法启动。

### 2. 生成用户密钥对（客户端使用）

在**你的本地客户端机器**上生成用于登录的密钥对：

```powershell
ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519_openssh
```

> 提示输入密码时直接回车跳过即可。

也可以在本目录下直接用自带的 `ssh-keygen.exe` 生成：

```powershell
.\ssh-keygen.exe -t ed25519 -f my_key
```

> 提示 `Enter passphrase` 时直接回车，设为无密码。

生成后得到两个文件：
- `my_key` — **私钥**（自己保管，用于客户端连接）
- `my_key.pub` — **公钥**（放到服务端授权,多用户时追加到`key\authorized_keys`末尾）

> Ed25519 的密钥非常短是正常的：公钥只有约 68 个字符，私钥约 48 行。相比 RSA 4096（公钥 ~736 字符），Ed25519 更短小但安全性相当、加解密更快。

### 3. 使用 PuTTY 生成密钥（可选）

如果你习惯使用 PuTTY 系列工具，也可以用 PuTTYgen 生成密钥：

1. 打开 **PuTTYgen**（`puttygen.exe`）
2. 选择密钥类型 **Ed25519**（或 RSA），点击 **Generate**，按提示晃动鼠标
3. 生成完成后：
   - 顶部文本框中的内容 → 复制到 `key\authorized_keys`（这就是公钥）
   - 点击 **Save private key** → 保存为 `.ppk` 文件（私钥，用于 PuTTY/WinSCP 连接）
4. 如需标准 OpenSSH 格式私钥（供 VS Code / ssh 命令使用）：
   - 菜单栏 **Conversions → Export OpenSSH key**，保存即可

> **注意**：PuTTYgen 默认显示的公钥是 PuTTY 格式（多行），`authorized_keys` 需要的是单行 OpenSSH 格式。可以直接复制 Key 区域顶部 `Public key for pasting into OpenSSH authorized_keys file:` 下方的内容。

---

## 添加用户授权

将客户端公钥添加到 `key\authorized_keys` 中，一行一个公钥：

```powershell
# 方式一：直接追加公钥内容
Get-Content my_key.pub | Out-File -Append -Encoding ascii key\authorized_keys

# 方式二：手动编辑 authorized_keys，把 .pub 文件内容粘贴进去
notepad key\authorized_keys
```

> **注意**：`authorized_keys` 编码必须为 ASCII/UTF-8（无 BOM），权限不要过于宽松。sshd_config 中已配置 `StrictModes no`，因此不会因权限问题拒绝连接。

配置完成后重新运行 `.\run.ps1` 即可生效。

客户端连接时指定私钥：

```powershell
ssh -i my_key -p 6622 <用户名>@<主机IP>
```

---

## 文件清单

| 文件 | 功能 |
|------|------|
| `run.ps1` | 一键启动脚本，以后台进程方式拉起 sshd |
| `sshd_config` | SSH 服务端配置文件（端口、密钥、认证等） |
| `sshd.exe` | SSH 服务端主进程 |
| `sshd-session.exe` | 会话处理子进程，sshd 内部调用 |
| `sshd-auth.exe` | 认证处理子进程 |
| `ssh.exe` | SSH 客户端 |
| `scp.exe` | 基于 SSH 的文件传输工具 |
| `sftp.exe` | SSH 文件传输协议客户端 |
| `sftp-server.exe` | SFTP 服务端子进程 |
| `ssh-keygen.exe` | 生成 SSH 密钥对 |
| `ssh-agent.exe` | SSH 密钥代理，管理私钥 |
| `ssh-add.exe` | 向 ssh-agent 添加私钥 |
| `ssh-keyscan.exe` | 收集远程主机公钥 |
| `ssh-shellhost.exe` | Windows SSH Shell 宿主组件 |
| `ssh-pkcs11-helper.exe` | PKCS#11 智能卡辅助程序 |
| `ssh-sk-helper.exe` | FIDO/U2F 安全密钥辅助程序 |
| `libcrypto.dll` | OpenSSL 加密库，所有 exe 共用 |
| `moduli` | Diffie-Hellman 密钥交换预生成模数 |

---

## 目录结构

```
OpenSSH-Win64/
├── run.ps1              ← 双击或用 PowerShell 运行
├── sshd_config          ← 服务端配置
├── sshd.exe             ← 核心进程
├── sshd-session.exe
├── sshd-auth.exe
├── ssh.exe / scp.exe / sftp.exe  ← 客户端工具
├── sftp-server.exe
├── ssh-keygen.exe
├── ssh-agent.exe / ssh-add.exe
├── ssh-keyscan.exe
├── ssh-shellhost.exe
├── ssh-pkcs11-helper.exe
├── ssh-sk-helper.exe
├── libcrypto.dll
├── moduli
└── key/                 ← 自行创建，存放密钥
    ├── ssh_host_rsa_key
    ├── ssh_host_ed25519_key
    └── authorized_keys
```
