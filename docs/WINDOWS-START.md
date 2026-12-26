# Sofatap Windows 接收端

本说明对应 **0.7.3 beta.1 Windows x64 接收器**。下载 [SofaTap-Windows-x64.zip](https://github.com/chekusu/sofatap/releases/download/v0.7.3-beta.1/SofaTap-Windows-x64.zip) 和 [SHA256 校验文件](https://github.com/chekusu/sofatap/releases/download/v0.7.3-beta.1/SofaTap-Windows-x64.zip.sha256)；校验值对应 ZIP，而非解压后单个 EXE。本版自启行为及测试范围见[版本验证记录](verification/receiver-autostart-2026-10-16.md)。

**请先将 iPhone 更新至 1.0（15）或更新版本。** 新二维码包含电脑类型和名称，早期手机版无法读取；暂时无法更新手机时，请保留 [0.7.0 beta.1 接收器](https://github.com/chekusu/sofatap/releases/tag/v0.7.0-beta.1)。Build 15 也兼容旧二维码；当前公开和内部 TestFlight 均为 1.0（18），见 [TestFlight 记录](verification/testflight-1.0-18.md)。

当前接收器已包含实时编辑：支持的原生 Edit/RichEdit 字段会把全文及选区导入手机，自动同步打字、删除和听写修正。不支持的字段（包括许多浏览器和自绘控件）仍需检查草稿后发送。焦点检测与实时编辑的支持范围不同，自动弹出键盘不代表该字段可以实时编辑，详见[数据处理与限制](TEXT-FOCUS.md)。

1. 将整个 `SofaTap-Windows-x64.zip` 文件夹内容解压到固定位置，例如 `C:\Users\你的用户名\Apps\SofaTap`。
2. 双击 `Start-SofaTap.cmd` 或 `SofaTap.exe`。此版本包含 .NET 运行时，不需要另装 Python、Node 或 .NET。
3. 如果 Windows 防火墙询问是否允许连接，只允许后台 `SofaTapHost.exe` 在你信任的家庭“专用网络”使用 TCP 53319。`SofaTap.exe` 是原生窗口，本身不监听网络。不用关闭防火墙，也不用给路由器设置公网端口转发。
4. 程序打开原生 Windows 配对窗口，不会启动浏览器。电脑可接网线，iPhone 连接同一个家庭局域网。访客 Wi-Fi 的设备隔离可能阻止连接。
5. 在 iPhone App 左上角点设备名称，进入“我的设备”，再点“添加设备”下的“扫描二维码”。上半部分直接显示摄像头；无需先选 Windows。扫描电脑二维码，允许本地网络访问，连接成功后保存建议名称或输入新名称。如果电脑有多个网卡，先在接收器选择手机可以到达的家庭局域网地址。
6. 配对后在电脑打开一个普通文本输入框并点进正文。在手机触控板上滑动、轻点，再输入一句“你好 Windows 👋”。支持实时编辑的字段会自动同步；其他字段需点击输入框内的发送按钮。发送不会额外追加回车，但草稿中的换行会作为 Enter 输入，目标软件可能因此提交表单或发送消息。

手机触控区域下方的麦克风按钮使用 Sofatap 的设备端语音识别，需要麦克风和语音识别权限；不支持的语言或设备可改用键盘，不会自动转为云端识别。音频不发送给电脑；实时模式会同步识别文字，草稿模式需要确认后发送。手机文本框也可调用 iOS 系统听写和 Typeless 等第三方键盘，它们有各自的数据处理方式和兼容性边界。

左上角“我的设备”可切换、重命名、断开或移除配对。名称只在当前 iPhone 保存，移除配对不会撤销其他手机的权限。右上角问号打开独立使用指南。iPhone 界面和权限说明支持[十二种语言](APP-LANGUAGES.md)；这不代表十二种语言都能在每台 iPhone 上进行设备端语音识别。

关闭电脑端原生窗口（×）会隐藏到 Windows 通知区域，手机仍能控制电脑。双击通知区域的 Sofatap 图标或重新打开程序，可恢复窗口；点击窗口或托盘菜单中的“退出”才会停止接收并释放由程序按住的鼠标键。演练模式关闭窗口仍会停止演练。手机进入后台会停止移动、结束拖动并断开连接；返回时保留草稿，重连不会自动重发文字。

二维码包含控制凭据，只用你自己的手机扫描，不要发布截图。连接使用 TLS，iPhone 只接受二维码中记录的电脑证书指纹。更换证书或撤销凭据后需重新配对。

## 从历史旧名称版本升级

本节仅针对早期使用 Tiltro 名称的版本，不表示每次 Sofatap 升级都要删除配对。历史 0.3.0 安装包提供原生窗口但没有当前实时编辑能力；请勿用它代替本页顶部的当前下载。

升级前先关闭旧接收端。如果早期版本设置过登录后自动启动，在旧安装目录运行其 `Disable-Autostart.ps1`，或打开 `shell:startup` 并删除旧的 `Tiltro.lnk` 快捷方式；之后再启动新版本。新版本的关闭自动启动脚本只管理 Sofatap 自己的启动项（`SofaTap` 登录项和旧的 `SofaTap.lnk`），不能替你移除旧名称的快捷方式。

Sofatap 使用 `%LOCALAPPDATA%\SofaTap` 配对目录、`sofatap://` 配对链接和 `com.chekusu.sofatap` iPhone bundle ID。早期旧名称版本的配对凭据与手机草稿不会自动迁移；如需保留旧草稿，请先手动复制，然后安装两端的新版本并重新扫描新二维码。不要复用旧名称的配对链接。

升级至原生窗口不代表所有设备都已通过实机联合验收；下列限制仍适用。

## 登录后自动启动

首次正常打开新版接收器，会默认启用窗口内的原生“登录后启动”选项，之后登录 Windows 时在通知区域后台启动，不抢占当前窗口。取消选项可关闭，后续重启或升级会保留关闭选择；`--dry-run` 演练和 UI 测试不会注册自动启动。此功能使用当前用户的登录项（注册表 `HKCU\Software\Microsoft\Windows\CurrentVersion\Run` 下名为 `SofaTap` 的值），无需管理员权限，也不安装登录服务。早期版本使用 `shell:startup/SofaTap.lnk`；Windows 登录时会逐个启动“启动”文件夹里的快捷方式，排在前面的其他程序卡住时，后面的 Sofatap 就不会启动，因此改用更早、单独处理的登录项。它在用户登录之后运行，不负责解锁、从关机状态唤醒电脑或切换电视 HDMI 输入。

Windows 的“设置 → 应用 → 启动”或任务管理器仍可禁止 Sofatap 自启；应用不会绕过系统禁用设置。应用中的勾选表示已配置启动项，系统是否允许运行请以 Windows 启动设置为准。手动删除该登录项后，重新打开应用也不会擅自创建；需要再次勾选。

从旧版升级时请先从“退出”停止旧接收器，再打开新版。已启用的旧 `SofaTap.lnk` 会在新版首次运行时改为 `SofaTap` 登录项并删除快捷方式，不会启动两次；若旧快捷方式已在 Windows 启动设置中被禁用，新版保持原样，不另行注册。请将完整安装目录放在固定位置；移动后需手动打开一次新版，让登录项更新路径。登录项偏好单独保存在 `%LOCALAPPDATA%\SofaTap\desktop-startup.json`，不会覆盖配对或证书。

安装包保留 `Enable-Autostart.ps1` 和 `Disable-Autostart.ps1`，二者与原生开关使用相同登录项和偏好。若系统禁止运行脚本，直接使用原生开关，无需修改执行策略。

接收器不会因显示屏切换而主动退出。接收器运行时，即使配对窗口隐藏，手机仍可重连；显式退出、注销或关机会结束当前接收进程。重新打开窗口时会把已不在任何显示屏工作区域内的窗口移回可见位置，不改变显示器布局。真正的 HDMI 切换和重启登录验收仍需在实际 Windows 设备上进行。

实现依据：[Microsoft 的 Windows 启动应用说明](https://support.microsoft.com/en-gb/windows/experience/startup-boot/configure-startup-applications-in-windows)。

## 提示“网络端口 53319 被占用”

接收器固定使用 TCP 53319，已配对的手机也记住了这个端口。提示出现时，可能有其他程序正在使用它；安装了 Hyper-V、WSL 或 Docker 的电脑，也可能在开机时随机保留了包含 53319 的一段端口。后一种情况通常重启电脑即可恢复，但以后仍可能再次出现。

运行 `netsh int ipv4 show excludedportrange protocol=tcp` 可查看保留范围。如果 53319 落在没有 `*` 标记的范围内，可用管理员身份打开 PowerShell，依次运行以下命令，把它固定留给 Sofatap，然后重新打开接收器。WSL 和 Docker 的网络会短暂中断。

```powershell
net stop winnat
netsh int ipv4 add excludedportrange protocol=tcp startport=53319 numberofports=1
netsh int ipv6 add excludedportrange protocol=tcp startport=53319 numberofports=1
net start winnat
```

## 当前限制

- 历史 [0.7.1 验收](verification/receiver-0.7.1.md)验证了 Windows 安装包摘要、版本及现有配对配置保留；本版登录自启、真实 HDMI 切换及手机联合验收仍待实际设备测试。[0.7.0 输入记录](verification/realtime-input-0.7.0.md)仅验证了指定 RichEdit 测试窗口的实时编辑，不代表所有 Windows 软件都支持。
- 需要 Windows 登录后的交互桌面；系统权限确认窗口、锁屏/登录界面、部分游戏及阻止模拟输入的程序不保证可用。
- 手机显示“已发送”表示 Windows 接受了输入事件，不代表某个软件已经保存、搜索或提交文字。
- 传输超时可能表示结果未知。请先查看电脑中的文字，再决定是否重新发送，避免重复输入。
- 第一版使用家庭局域网；蓝牙传输还未实现。
- 此构建没有商业代码签名证书，Windows 可能显示未知发布者。校验附带的 SHA256，并仅运行你信任来源的构建。
