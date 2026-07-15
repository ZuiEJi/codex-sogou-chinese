# Codex / Claude Code 输入框自动中文 3.0

## 项目背景

我在使用 VS Code 编写代码时，经常会借助 Codex 或 Claude Code 辅助开发。敲代码时大部分时间使用英文输入法，而与 AI 助手沟通时基本使用中文，这就导致每次开始使用 AI 输入框都需要手动将输入法切换到中文。

因此，我开发了这个插件：当开始使用 Codex 或 Claude Code 输入框时，插件会自动尝试将输入法切换为中文状态，减少重复的手动操作，让代码编写和 AI 对话之间的切换更加顺畅。

`Codex / Claude Code 输入框自动中文` 是一个 Windows 专用的 VS Code 扩展。它支持 OpenAI Codex 与 Anthropic Claude Code 的编辑器标签页和侧边栏输入界面。

3.0 版本在原有“输入会话”机制上新增 Claude Code 支持。Codex 与 Claude Code 分别维护输入会话；从一个助手切换到另一个助手时，会开始新的输入会话。

扩展清单版本号为 `0.3.0`，对应安装包：

```text
codex-sogou-chinese-0.3.0.vsix
```

## 一、适用场景

这个扩展适合以下使用习惯：

1. 在代码编辑器中主要使用英文输入。
2. 切换到 Codex 或 Claude Code 输入框时通常需要输入中文。
3. 希望第一次点击 AI 输入框时自动切换中文。
4. 输入过程中可能临时切换回英文，但不希望插件再次强制切换。

例如：

1. 用户正在代码编辑器中使用英文输入法。
2. 用户第一次点击 Codex 或 Claude Code 输入框。
3. 插件发送一次 `Ctrl + 空格`，切换成中文。
4. 用户输入一段中文后，手动切换成英文输入代码或变量名。
5. 用户再次点击仍处于当前会话中的 AI 输入框。
6. 插件不执行任何切换，保留用户手动选择的英文状态。
7. 用户点击代码编辑器，当前 AI 输入会话结束。
8. 用户之后重新点击 Codex 或 Claude Code 输入框，插件才开始下一次判断。

## 二、功能特点

- 识别 VS Code 中的 OpenAI Codex Webview。
- 识别官方 Anthropic Claude Code 的编辑器标签页和侧边栏 Webview。
- 检测两个助手面板底部输入区域的鼠标点击。
- 第一次进入输入框时检查输入法状态。
- 英文状态下通过 `Ctrl + 空格`切换输入法。
- 中文状态下不发送组合键。
- 每个输入会话最多执行一次切换。
- 同一会话内尊重用户手动选择的中英文状态。
- 输入框失去焦点后，允许下一次会话重新处理。
- 提供详细的调试日志。
- 不读取输入内容，也不联网。

## 三、运行要求

- Windows 10 或 Windows 11。
- VS Code 1.96.0 或更高版本。
- 已安装 OpenAI Codex 或 Anthropic Claude Code VS Code 扩展；也可以同时安装两者。
- 已安装搜狗输入法。
- 搜狗输入法已将 `Ctrl + 空格`配置为中英文切换快捷键。

本扩展依赖 Windows UI Automation、IMM32 和 `SendInput`，因此不支持 macOS 或 Linux。

## 四、安装方法

### 4.1 安装 VSIX

1. 找到文件：

   ```text
   codex-sogou-chinese-0.3.0.vsix
   ```

2. 打开 VS Code。
3. 按 `Ctrl + Shift + P`打开命令面板。
4. 输入并运行：

   ```text
   扩展: 从 VSIX 安装...
   ```

   英文界面对应命令为：

   ```text
   Extensions: Install from VSIX...
   ```

5. 选择 `codex-sogou-chinese-0.3.0.vsix`。
6. 安装完成后，运行“开发人员: 重新加载窗口”，或者点击 VS Code 的“重新加载”提示。

### 4.2 从旧版本升级

直接安装 3.0 版 VSIX 即可覆盖旧版本。升级完成后必须重新加载 VS Code 窗口，因为旧版本启动的 PowerShell 监听器只有在窗口重新加载后才会退出。

### 4.3 确认版本

1. 打开 VS Code 扩展面板。
2. 找到“Codex / Claude Code 输入框自动中文”。
3. 确认版本号为 `0.3.0`。

## 五、基本使用

1. 启动 VS Code。
2. 打开 Codex 或 Claude Code 面板。
3. 单击对应面板底部的输入区域。
4. 插件开始一次新的输入会话，并最多处理一次输入法切换。
5. 在当前输入会话中继续输入。
6. 如果临时需要英文，可手动按 `Ctrl + 空格`切换；插件不会因为再次点击输入框而改回中文。
7. 点击代码编辑器、输出面板、AI 对话区域或其他输入区，结束当前输入会话。
8. 下一次重新点击 Codex 或 Claude Code 输入框时，插件开始新的输入会话。

## 六、3.0 的输入会话逻辑

### 6.1 会话开始

当鼠标点击位置满足以下条件时，插件认为一次 AI 输入会话开始：

- 点击元素属于 `Codex`、`Claude`、`Claude Code` 或 `Claude Code for VS Code` Webview；
- 点击纵坐标位于对应 Webview 下方 45% 的输入候选区域；
- 当前助手没有已经激活的输入会话。

会话开始后，插件立即把内部状态标记为“会话活跃”，然后执行一次输入法判断。即使判断或按键发送失败，也不会在同一会话中重复尝试，从而避免用户输入过程中被突然切换。

### 6.2 会话保持

输入会话活跃期间，再次点击同一助手的输入区域时，插件直接跳过输入法判断和按键发送。

日志示例：

```text
Claude Code composer is still in the same input session; no IME action was taken.
```

此时用户可以自由地：

- 继续使用中文；
- 手动切换到英文；
- 再次点击输入框；
- 在输入框内移动光标或选择文字。

插件不会在本次会话中再次改变输入法状态。

### 6.3 会话结束

出现以下情况时，插件会结束当前输入会话：

- 鼠标点击当前助手 Webview 之外；
- 鼠标点击当前助手 Webview 中不属于底部输入候选区域的位置；
- Windows UI Automation 检测到焦点进入当前助手之外的编辑控件或窗口。

调试日志可能显示：

```text
Click: left Codex; ended the input session.
```

或者：

```text
Focus: Claude Code composer lost focus; ended the input session.
```

会话结束后，下一次点击 Codex 或 Claude Code 输入区域会重新执行一次输入法处理。从 Codex 直接切换到 Claude Code（或反向切换）也会开启新会话。

### 6.4 状态流程

```text
未进入输入会话
       │
       │ 第一次点击 Codex 或 Claude Code 输入区域
       ▼
判断输入法状态并最多切换一次
       │
       ▼
输入会话保持
       │
       ├─ 再次点击输入框 ──> 不切换
       ├─ 手动切换中英文 ──> 不干预
       └─ 输入框失去焦点
                       │
                       ▼
                 结束输入会话
```

## 七、输入法判断方式

插件首先尝试通过 Windows IMM32 查询当前输入法状态。

### 7.1 传统 IMM 上下文

插件优先调用：

- `ImmGetContext`
- `ImmGetOpenStatus`
- `ImmGetConversionStatus`

转换模式包含 `IME_CMODE_NATIVE` 时，插件将其视为中文状态。

### 7.2 Chromium/TSF 后备查询

Codex 运行在 Chromium Webview 中。Chromium 经常使用 TSF，不一定向外部进程提供传统 HIMC 上下文。因此插件还会：

1. 调用 `ImmGetDefaultIMEWnd`查找默认输入法窗口；
2. 发送 `WM_IME_CONTROL`；
3. 查询 `IMC_GETOPENSTATUS` 和 `IMC_GETCONVERSIONMODE`。

### 7.3 判断结果

日志中的状态值含义如下：

```text
IME mode result: 1
```

- `1`：检测为中文状态；
- `0`：检测为英文状态或输入法关闭；
- `-1`：无法读取状态。

部分搜狗版本在 Chromium/TSF 环境中可能始终返回 `0`。插件使用输入会话机制限制每次进入输入框最多处理一次，避免因为错误状态值在输入过程中反复切换。

## 八、组合键发送方式

检测为英文时，扩展通过 Windows `SendInput`发送以下按键序列：

1. 按下 `Ctrl`；
2. 按下空格；
3. 松开空格；
4. 松开 `Ctrl`。

当前版本使用适配 64 位 Windows 的完整 `INPUT` 联合体定义。键盘成员和鼠标成员都包含在联合体中，结构体大小符合 Windows API 要求，不会出现旧版本中的错误 87。

## 九、扩展设置

在 VS Code 设置中搜索“Codex / Claude Code 中文输入”。

### 9.1 `codexChinese.enabled`

- 类型：布尔值
- 默认值：`true`
- 用途：启用或停用插件。

修改后监听器会自动重启。

### 9.2 `codexChinese.debug`

- 类型：布尔值
- 默认值：`false`
- 用途：记录焦点、点击位置、会话变化、输入法状态和 Windows 错误码。

排查问题时建议启用。

### 9.3 `codexChinese.matchPattern`

- 类型：字符串
- 默认值：`Codex|Claude Code|Ask Codex|Ask Claude|Message Codex|询问 Codex|询问 Claude`
- 用途：保留用于兼容早期焦点名称匹配方式。

3.0 的鼠标后备检测查找名称精确为 `Codex`、`Claude`、`Claude Code` 或 `Claude Code for VS Code` 的 Webview 根元素，避免把插件详情页或输出面板误认为助手输入框。

设置示例：

```json
{
  "codexChinese.enabled": true,
  "codexChinese.debug": true
}
```

## 十、扩展命令

按 `Ctrl + Shift + P`打开命令面板，可以运行：

- `AI 中文输入：显示日志`
- `AI 中文输入：重启焦点监听器`

修改设置或排查问题后，可以运行“重启焦点监听器”使监听器重新初始化。重启监听器也会清除当前输入会话状态。

## 十一、日志说明

### 11.1 正常启动

```text
焦点监听器已启动。
Windows UI Automation polling watcher is ready.
```

### 11.2 第一次点击输入框并切换成功

```text
Click: Codex input area at 1712,1154
IME mode result: 0
Sogou was in English mode; sent Ctrl+Space.
```

### 11.3 当前已经是中文

```text
Click: Codex input area at 1712,1154
IME mode result: 1
Sogou is already in Chinese mode; no key was sent.
```

### 11.4 同一输入会话再次点击

```text
Click: Codex input area at 1712,1154
Codex composer is still in the same input session; no IME action was taken.
```

该日志表示输入会话保护正在正常工作；Claude Code 的日志会把开头名称替换为 `Claude Code`。

### 11.5 离开输入框

```text
Click: left Codex; ended the input session.
```

### 11.6 状态不可读

```text
IME mode result: -1
Could not read the IME mode; Ctrl+Space was not sent.
```

即使状态不可读，本次输入会话也已经开始，因此后续点击不会突然重试并影响正在进行的输入。离开输入框再重新进入后，插件才会进行下一次尝试。

### 11.7 按键发送失败

```text
Sogou was in English mode, but SendInput failed (Windows error 5).
```

错误码可能与 Windows 权限隔离或安全软件有关。

## 十二、常见问题

### 12.1 第一次点击没有切换

1. 确认安装版本为 `0.3.0`。
2. 确认重新加载过 VS Code。
3. 打开 `codexChinese.debug`。
4. 运行“AI 中文输入：重启焦点监听器”。
5. 检查是否出现 `Click: Codex input area` 或 `Click: Claude Code input area`。
6. 检查后续的 `IME mode result` 和按键发送日志。

### 12.2 再次点击输入框没有切换

如果日志显示：

```text
Codex composer is still in the same input session; no IME action was taken.
```

这是当前版本的预期行为。只有输入框失去焦点后，下一次进入才会重新处理。

### 12.3 手动切换成英文后，插件没有改回中文

这是当前版本的预期行为。插件只在输入会话刚开始时处理一次，随后尊重用户的手动选择。

### 12.4 已经离开输入框，但下次进入仍被视为同一会话

开启调试日志，确认离开时是否出现 `ended the input session`。由于 Codex 与 Claude Code Webview 不公开供其他扩展使用的输入框焦点 API，插件主要根据鼠标点击区域和 Windows UI Automation 焦点变化推断焦点状态。某些纯键盘导航操作可能无法被准确识别。

可以运行“AI 中文输入：重启焦点监听器”手动清除会话状态。

### 12.5 点击对话区域也被当成输入框

Codex 与 Claude Code 不一定向 Windows 暴露输入框的独立无障碍节点，因此扩展把对应 Webview 下方 45% 作为输入候选区域。在面板较矮时，部分对话内容也可能进入该范围。

### 12.6 日志显示发送成功，但搜狗没有切换

确认：

- 搜狗输入法将 `Ctrl + 空格`设为中英文切换；
- 该快捷键没有被 Windows 或其他软件占用；
- VS Code 和监听器处于相同权限级别；
- 安全软件没有阻止 PowerShell 或 `SendInput`。

## 十三、已知限制

- 仅支持 Windows。
- 当前针对搜狗输入法和 `Ctrl + 空格`快捷键设计。
- 搜狗内部中英文状态没有稳定的跨进程公共 API。
- Chromium/TSF 环境可能始终向 IMM32 返回英文状态。
- Codex 与 Claude Code Webview 不一定暴露真正的输入框焦点。
- 输入区判断使用对应助手面板下方 45% 的近似区域。
- 纯键盘导航、系统级焦点变化或某些 Webview 更新可能无法准确触发会话结束。
- Windows UIPI 权限隔离可能阻止低权限进程向高权限窗口发送按键。

## 十四、隐私与安全

扩展只在本机读取：

- UI Automation 元素名称、类型、边界和祖先信息；
- 鼠标坐标和鼠标左键状态；
- `Ctrl`与空格键的按下状态，用于区分手动切换和插件注入；
- 当前前台窗口的输入法打开状态和转换模式。

扩展不会：

- 读取或保存 Codex、Claude Code 输入内容；
- 记录普通键盘输入；
- 读取剪贴板；
- 访问网络；
- 上传日志；
- 修改 OpenAI Codex 或 Anthropic Claude Code 扩展文件。

## 十五、项目结构

```text
program-1/
├─ extension.js
├─ package.json
├─ README.md
├─ LICENSE
├─ .vscodeignore
└─ scripts/
   └─ watch-focus.ps1
```

- `extension.js`：负责扩展激活、命令注册、设置监听和 PowerShell 子进程管理。
- `scripts/watch-focus.ps1`：负责焦点与鼠标检测、输入会话管理、输入法判断和组合键发送。
- `package.json`：定义扩展版本、命令和设置。
- `.vscodeignore`：定义 VSIX 打包时排除的文件。

## 十六、从源码构建

安装 Node.js 和 npm 后，在项目目录运行：

```powershell
npm.cmd install
npm.cmd run package -- --allow-missing-repository
```

成功后生成：

```text
codex-sogou-chinese-0.3.0.vsix
```

安装生成的 VSIX，并重新加载 VS Code 即可测试。

## 十七、3.0 版本更新摘要

- 新增 Anthropic Claude Code 编辑器标签页和侧边栏支持。
- 同时识别 `Claude`、`Claude Code` 与 `Claude Code for VS Code` 无障碍根元素。
- 使用 `activeComposer` 分别管理 Codex 与 Claude Code 输入会话。
- 从一个 AI 助手切换到另一个助手时开启新的输入会话。
- 第一次进入 Codex 或 Claude Code 输入框时最多处理一次输入法切换。
- 同一输入会话中再次点击输入框时不再执行输入法逻辑。
- 用户手动切换为英文后，插件不会再次强制切回中文。
- 点击当前助手输入区域之外时结束当前输入会话。
- UI Automation 检测到焦点进入其他控件时结束当前输入会话。
- 输入法查询或按键发送失败后，同一会话也不会突然重复尝试。

## 十八、许可证

本项目使用 MIT License，详见 `LICENSE`。
