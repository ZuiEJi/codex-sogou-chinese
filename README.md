# Codex 输入框自动中文

一个面向 Windows 的 VS Code 扩展。当用户点击 OpenAI Codex 输入框时，扩展会先判断搜狗输入法当前处于中文还是英文状态；只有处于英文状态时，才自动发送一次 `Ctrl + 空格`，避免把已经处于中文状态的输入法反向切换成英文。

当前版本：`2.1`（扩展清单版本号为 `0.2.1`）。

## 功能特点

- 自动识别 VS Code 中的 Codex 面板。
- 点击 Codex 底部输入区域时自动检查输入法状态。
- 搜狗处于英文状态时发送 `Ctrl + 空格`。
- 搜狗已经处于中文状态时不执行任何按键操作。
- 无法可靠读取输入法状态时不会盲目切换。
- 提供调试日志、监听器重启命令和可配置的匹配规则。
- 不读取输入内容、不保存输入内容，也不访问网络。

## 运行要求

- Windows 10 或 Windows 11。
- VS Code 1.96.0 或更高版本。
- 已安装 OpenAI Codex VS Code 扩展。
- 已安装搜狗输入法。
- 搜狗输入法已将 `Ctrl + 空格` 设置为中英文切换快捷键。

本扩展使用 Windows 专用接口，因此不支持 macOS 和 Linux。

## 安装

### 从 VSIX 安装

1. 获取文件 `codex-sogou-chinese-0.2.1.vsix`。
2. 打开 VS Code。
3. 按 `Ctrl + Shift + P` 打开命令面板。
4. 输入并运行“扩展: 从 VSIX 安装...”。英文界面中的命令名称是 `Extensions: Install from VSIX...`。
5. 选择 `codex-sogou-chinese-0.2.1.vsix`。
6. 安装完成后，运行“开发人员: 重新加载窗口”，或点击 VS Code 提示中的“重新加载”。

也可以在扩展面板右上角选择 `…` →“从 VSIX 安装...”。

### 更新旧版本

直接按照上述步骤安装新版 VSIX 即可。安装后必须重新加载 VS Code 窗口，确保旧的 PowerShell 监听进程退出并启动 2.1 版监听器。

## 使用方法

1. 在 Windows 中启用搜狗输入法。
2. 打开 VS Code 的 Codex 面板。
3. 单击 Codex 面板底部的消息输入区域。
4. 扩展判断当前输入法状态：
   - 如果是中文，不发送按键；
   - 如果是英文，发送一次 `Ctrl + 空格`；
   - 如果状态不可读，不发送按键，避免误切换。
5. 直接输入中文内容。

一次输入会话中只执行一次上述判断。即使随后手动切换成英文，再次点击仍处于焦点中的 Codex 输入框时，扩展也不会干预。只有点击 Codex 输入区之外，或焦点进入其他编辑控件，当前输入会话才结束；下一次进入 Codex 输入框时才会重新判断。

扩展读取 `GetAsyncKeyState` 的点击历史位，因此即使一次快速点击完整发生在两次轮询之间也能被检测到。轮询间隔为 75ms。

## 工作原理

Codex 输入框位于 OpenAI 扩展自己的 Chromium Webview 中。VS Code 没有向其他扩展公开监听该 Webview 内部输入框焦点的 API，而且部分 Codex 版本也不会把输入框焦点作为独立的 Windows UI Automation 元素暴露出来。

1.8 版使用两条检测路径：

1. **焦点检测**：通过 Windows UI Automation 定时读取当前焦点元素。如果元素位于名称为 `Codex` 的无障碍元素树中，则认为用户进入了 Codex 输入区域。
2. **鼠标后备检测**：定时检查鼠标左键状态，并使用 `AutomationElement.FromPoint` 获取点击位置对应的无障碍元素。如果该元素位于 Codex Webview 内，并处于面板下方 45% 的输入区域，则触发输入法检查。

识别 Codex 后，扩展通过 Windows `IMM32` 查询输入法状态：

- 优先使用 `ImmGetContext`、`ImmGetOpenStatus` 和 `ImmGetConversionStatus`。
- Chromium 使用 TSF、无法提供传统 HIMC 上下文时，改为通过 `ImmGetDefaultIMEWnd` 获取默认输入法窗口，并发送 `WM_IME_CONTROL` 查询打开状态和转换模式。
- 转换模式包含 `IME_CMODE_NATIVE` 时视为中文，否则视为英文。

只有判断为英文时，扩展才使用 Windows `SendInput` 按以下顺序发送组合键：

1. 按下 `Ctrl`；
2. 按下空格；
3. 松开空格；
4. 松开 `Ctrl`。

1.7 版补齐了 64 位 Windows 中 `INPUT` 联合体的鼠标成员，使结构体尺寸符合系统要求，修复了 `SendInput` 返回 Windows 错误 87（参数错误）的问题。1.8 版还会在成功发送组合键后缓存本次监听会话已经切换为中文，解决部分搜狗版本始终向 Chromium 返回英文状态的问题。

## 命令

按 `Ctrl + Shift + P` 打开命令面板，可以运行：

- `Codex 中文输入：显示日志`：打开本扩展的输出频道。
- `Codex 中文输入：重启焦点监听器`：终止旧监听器并使用当前设置重新启动。

## 设置

在 VS Code 设置中搜索 `Codex 中文输入` 或对应设置键。

### `codexChinese.enabled`

- 类型：布尔值
- 默认值：`true`
- 作用：启用或停用自动检测。

修改该设置后，扩展会自动重启监听器。

### `codexChinese.matchPattern`

- 类型：字符串
- 默认值：`Codex|Ask Codex|Message Codex|询问 Codex|向 Codex 发送消息`
- 作用：为兼容旧版焦点识别逻辑保留的无障碍名称正则表达式。

鼠标后备检测会优先查找名称精确为 `Codex` 的 Webview 根元素，以免将“Codex 中文输入 - 输出”或扩展详情页误识别为真正的 Codex 面板。

### `codexChinese.debug`

- 类型：布尔值
- 默认值：`false`
- 作用：输出焦点名称、鼠标区域、输入法判断结果和错误码。

排查问题时建议临时开启；正常使用时可以关闭，减少日志内容。

也可以直接编辑 `settings.json`：

```json
{
  "codexChinese.enabled": true,
  "codexChinese.debug": true
}
```

## 查看日志

运行命令“Codex 中文输入：显示日志”，或者选择 VS Code 菜单“查看”→“输出”，再在输出频道下拉框中选择“Codex 中文输入”。

监听器正常启动时会显示：

```text
焦点监听器已启动。
Windows UI Automation polling watcher is ready.
```

点击区域被识别后会显示：

```text
Click: Codex input area at 1712,1154
```

输入法状态值含义：

```text
IME mode result: 1
```

- `1`：中文模式；
- `0`：英文模式或输入法关闭；
- `-1`：无法读取状态。

中文状态下：

```text
Sogou is already in Chinese mode; no key was sent.
```

英文状态且组合键发送成功：

```text
Sogou was in English mode; sent Ctrl+Space.
```

输入法状态不可读：

```text
Could not read the IME mode; Ctrl+Space was not sent.
```

按键发送失败时会附带 Windows 错误码：

```text
Sogou was in English mode, but SendInput failed (Windows error 87).
```

1.7 及更高版本已经修复已知的错误 87。如果新版仍出现该日志，请确认已经重新加载 VS Code，并确认日志来自当前版本监听器。

## 常见问题

### 点击 Codex 输入框没有任何日志

1. 确认 `codexChinese.enabled` 为 `true`。
2. 开启 `codexChinese.debug`。
3. 运行“Codex 中文输入：重启焦点监听器”。
4. 确认日志中出现 `polling watcher is ready`。
5. 单击 Codex 面板靠下方的消息输入区域，而不是对话历史、标题栏或输出面板。

### 出现 `Click: Codex input area`，但没有切换

查看后续的 `IME mode result`：

- `1` 表示扩展认为当前已经是中文，因此不会切换。
- `0` 表示应发送组合键，继续检查是否出现 `sent Ctrl+Space`。
- `-1` 表示当前搜狗版本或 Chromium 输入通道没有暴露可读取状态。

### 日志显示发送成功，但搜狗仍然是英文

打开搜狗输入法设置，确认 `Ctrl + 空格` 确实被设置为中英文切换快捷键。还应检查 Windows 或其他软件是否占用了该组合键。

### 点击 Codex 的其他位置也触发

鼠标后备检测把 Codex Webview 下方 45% 视为可能的输入区域。这是为了兼容不暴露输入框无障碍节点的 Codex 版本。如果面板高度较小，对话区下方内容也可能落入该范围。

### PowerShell 被安全软件阻止

扩展会在后台启动隐藏的 `powershell.exe`，并通过 `-ExecutionPolicy Bypass` 运行随扩展安装的本地监听脚本。它不会下载或执行网络脚本。如果企业策略或安全软件禁止 PowerShell，监听器可能无法启动；请查看输出频道中的错误信息。

## 已知限制

- 只支持 Windows。
- 当前针对搜狗输入法及其 `Ctrl + 空格` 中英文切换行为设计。
- 搜狗不同版本对 IMM32、TSF 和转换模式的实现可能不同。
- 鼠标检测使用 Codex 面板底部区域作为后备判断，无法像访问原生输入框那样做到像素级语义识别。
- `SendInput` 可能受到 Windows UIPI 权限隔离影响。例如，以管理员身份运行 VS Code、但监听进程权限不一致时可能发送失败。
- 扩展仅处理鼠标点击和可被 UI Automation 识别的焦点变化，不保证覆盖所有纯键盘导航方式。

## 隐私与安全

扩展只读取以下本地信息：

- 当前获得焦点的无障碍元素名称、类型和祖先信息；
- 鼠标指针坐标及左键按下状态；
- 当前前台窗口的输入法打开状态和转换模式。

扩展不会：

- 读取 Codex 输入框中的文字；
- 记录键盘输入内容；
- 读取剪贴板；
- 上传日志或发送网络请求；
- 修改 Codex 扩展文件。

## 从源码构建

需要安装 Node.js 和 npm。在项目目录执行：

```powershell
npm.cmd install
npm.cmd run package -- --allow-missing-repository
```

打包完成后会在项目根目录生成：

```text
codex-sogou-chinese-0.2.1.vsix
```

主要文件：

- `extension.js`：扩展激活、设置监听、命令注册和 PowerShell 子进程管理。
- `scripts/watch-focus.ps1`：UI Automation 检测、IMM32 状态判断和 `SendInput` 按键发送。
- `package.json`：扩展清单、命令和配置项定义。
- `.vscodeignore`：VSIX 打包排除规则。

## 版本 2.1 更新内容

- 新增 Codex 输入会话状态。
- 每次输入框刚获得焦点时最多执行一次输入法判断与切换。
- 同一输入会话中再次点击输入框不会重复切换。
- 用户在输入期间手动切换为英文后，插件保持该选择，不再自动干预。
- 点击 Codex 输入区之外或焦点进入其他编辑控件时结束会话。

## 版本 2.0 更新内容

- Codex 整个 Webview 获得焦点时不再触发输入法切换。
- 只有点击 Codex 面板底部输入区域时才执行切换逻辑。
- 点击 Codex 之外的区域时结束当前输入会话并清除会话缓存。
- 修复打开 Codex 或点击其标题区域时过早切换，导致真正点击输入框时被缓存跳过的问题。

## 版本 1.9 更新内容

- 监听用户手动按下的 `Ctrl + 空格`，同步更新会话内的中英文缓存。
- 区分用户手动组合键和插件通过 `SendInput` 注入的组合键。
- 修复手动切回英文后，插件仍因旧缓存判断为中文的问题。

## 版本 1.8 更新内容

- 将鼠标检测轮询间隔由 200ms 缩短到 75ms。
- 使用 `GetAsyncKeyState` 的点击历史位捕获两次轮询之间发生的快速点击。
- 成功发送 `Ctrl + 空格` 后，在当前监听会话中缓存“已切换为中文”。
- 当搜狗 API 仍错误地报告英文时，根据会话缓存避免重复发送组合键。

## 版本 1.7 更新内容

- 增加 Codex 面板底部鼠标点击后备检测。
- 查询搜狗中英文状态后再决定是否发送组合键。
- 增加 Chromium/TSF 环境下通过默认 IME 窗口查询状态的后备路径。
- 修复 PowerShell 中文日志乱码。
- 避免将扩展详情页或输出面板标题误识别成 Codex 输入框。
- 增加输入法状态值、点击坐标及 `SendInput` 错误码日志。
- 修复 64 位 Windows 下 `INPUT` 结构体尺寸错误导致的 Windows 错误 87。

## 许可证

本项目使用 MIT License，详见 `LICENSE`。
