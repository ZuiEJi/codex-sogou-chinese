param(
    [Parameter(Mandatory = $true)][int]$ParentPid,
    [Parameter(Mandatory = $true)][string]$MatchPattern,
    [switch]$DebugLogging
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes

Add-Type @'
using System;
using System.Runtime.InteropServices;

public static class InputLanguageSwitcher {
    const uint INPUT_KEYBOARD = 1;
    const uint KEYEVENTF_KEYUP = 0x0002;
    const ushort VK_CONTROL = 0x11;
    const ushort VK_SPACE = 0x20;
    const uint IME_CMODE_NATIVE = 0x0001;
    const uint WM_IME_CONTROL = 0x0283;
    const int IMC_GETCONVERSIONMODE = 0x0001;
    const int IMC_GETOPENSTATUS = 0x0005;
    const int VK_LBUTTON = 0x01;
    const int VK_CONTROL_KEY = 0x11;
    const int VK_SPACE_KEY = 0x20;

    [StructLayout(LayoutKind.Sequential)]
    struct GUITHREADINFO {
        public int cbSize;
        public uint flags;
        public IntPtr hwndActive;
        public IntPtr hwndFocus;
        public IntPtr hwndCapture;
        public IntPtr hwndMenuOwner;
        public IntPtr hwndMoveSize;
        public IntPtr hwndCaret;
        public RECT rcCaret;
    }

    [StructLayout(LayoutKind.Sequential)]
    struct RECT { public int left, top, right, bottom; }

    [StructLayout(LayoutKind.Sequential)]
    public struct POINT { public int x, y; }

    [StructLayout(LayoutKind.Sequential)]
    struct INPUT { public uint type; public INPUTUNION u; }

    [StructLayout(LayoutKind.Explicit)]
    struct INPUTUNION {
        [FieldOffset(0)] public KEYBDINPUT ki;
        [FieldOffset(0)] public MOUSEINPUT mi;
    }

    [StructLayout(LayoutKind.Sequential)]
    struct KEYBDINPUT {
        public ushort wVk;
        public ushort wScan;
        public uint dwFlags;
        public uint time;
        public UIntPtr dwExtraInfo;
    }

    [StructLayout(LayoutKind.Sequential)]
    struct MOUSEINPUT {
        public int dx;
        public int dy;
        public uint mouseData;
        public uint dwFlags;
        public uint time;
        public UIntPtr dwExtraInfo;
    }

    [DllImport("user32.dll", SetLastError = true)]
    static extern uint SendInput(uint nInputs, INPUT[] pInputs, int cbSize);

    [DllImport("user32.dll")]
    static extern IntPtr GetForegroundWindow();

    [DllImport("user32.dll")]
    static extern uint GetWindowThreadProcessId(IntPtr hWnd, IntPtr processId);

    [DllImport("user32.dll", SetLastError = true)]
    static extern bool GetGUIThreadInfo(uint idThread, ref GUITHREADINFO info);

    [DllImport("imm32.dll")]
    static extern IntPtr ImmGetContext(IntPtr hWnd);

    [DllImport("imm32.dll")]
    static extern bool ImmReleaseContext(IntPtr hWnd, IntPtr hIMC);

    [DllImport("imm32.dll")]
    static extern bool ImmGetOpenStatus(IntPtr hIMC);

    [DllImport("imm32.dll")]
    static extern bool ImmGetConversionStatus(IntPtr hIMC, out uint conversion, out uint sentence);

    [DllImport("imm32.dll")]
    static extern IntPtr ImmGetDefaultIMEWnd(IntPtr hWnd);

    [DllImport("user32.dll")]
    static extern IntPtr SendMessage(IntPtr hWnd, uint message, IntPtr wParam, IntPtr lParam);

    [DllImport("user32.dll")]
    static extern short GetAsyncKeyState(int virtualKey);

    [DllImport("user32.dll")]
    static extern bool GetCursorPos(out POINT point);

    public static int LeftButtonState() {
        return (int)(ushort)GetAsyncKeyState(VK_LBUTTON);
    }

    public static int ControlKeyState() {
        return (int)(ushort)GetAsyncKeyState(VK_CONTROL_KEY);
    }

    public static int SpaceKeyState() {
        return (int)(ushort)GetAsyncKeyState(VK_SPACE_KEY);
    }

    public static POINT CursorPosition() {
        POINT point;
        GetCursorPos(out point);
        return point;
    }

    static INPUT Key(ushort key, uint flags) {
        return new INPUT {
            type = INPUT_KEYBOARD,
            u = new INPUTUNION { ki = new KEYBDINPUT { wVk = key, dwFlags = flags } }
        };
    }

    // Returns 1 for Chinese, 0 for English/closed, and -1 if state is unavailable.
    public static int GetChineseMode() {
        IntPtr foreground = GetForegroundWindow();
        if (foreground == IntPtr.Zero) return -1;
        uint threadId = GetWindowThreadProcessId(foreground, IntPtr.Zero);
        GUITHREADINFO info = new GUITHREADINFO();
        info.cbSize = Marshal.SizeOf(typeof(GUITHREADINFO));
        if (threadId == 0 || !GetGUIThreadInfo(threadId, ref info)) return -1;
        IntPtr target = info.hwndFocus != IntPtr.Zero ? info.hwndFocus : foreground;
        IntPtr context = ImmGetContext(target);
        if (context != IntPtr.Zero) {
            try {
                if (!ImmGetOpenStatus(context)) return 0;
                uint conversion, sentence;
                if (ImmGetConversionStatus(context, out conversion, out sentence))
                    return (conversion & IME_CMODE_NATIVE) != 0 ? 1 : 0;
            } finally {
                ImmReleaseContext(target, context);
            }
        }

        // Chromium often uses TSF and does not expose an HIMC directly. Many IMEs,
        // including Sogou, still answer WM_IME_CONTROL on their default IME window.
        IntPtr imeWindow = ImmGetDefaultIMEWnd(target);
        if (imeWindow == IntPtr.Zero && target != foreground)
            imeWindow = ImmGetDefaultIMEWnd(foreground);
        if (imeWindow == IntPtr.Zero) return -1;
        long open = SendMessage(imeWindow, WM_IME_CONTROL,
            new IntPtr(IMC_GETOPENSTATUS), IntPtr.Zero).ToInt64();
        if (open == 0) return 0;
        uint mode = unchecked((uint)SendMessage(imeWindow, WM_IME_CONTROL,
            new IntPtr(IMC_GETCONVERSIONMODE), IntPtr.Zero).ToInt64());
        return (mode & IME_CMODE_NATIVE) != 0 ? 1 : 0;
    }

    public static bool ToggleChineseEnglish() {
        INPUT[] inputs = {
            Key(VK_CONTROL, 0),
            Key(VK_SPACE, 0),
            Key(VK_SPACE, KEYEVENTF_KEYUP),
            Key(VK_CONTROL, KEYEVENTF_KEYUP)
        };
        return SendInput((uint)inputs.Length, inputs, Marshal.SizeOf(typeof(INPUT))) == inputs.Length;
    }

    public static int LastError() { return Marshal.GetLastWin32Error(); }
}
'@

function Get-ElementText([System.Windows.Automation.AutomationElement]$Element) {
    $parts = [System.Collections.Generic.List[string]]::new()
    $current = $Element
    for ($i = 0; $i -lt 8 -and $null -ne $current; $i++) {
        foreach ($value in @(
            $current.Current.Name,
            $current.Current.AutomationId,
            $current.Current.ClassName,
            $current.Current.HelpText
        )) {
            if (-not [string]::IsNullOrWhiteSpace($value)) { $parts.Add($value) }
        }
        $current = [System.Windows.Automation.TreeWalker]::ControlViewWalker.GetParent($current)
    }
    return $parts -join ' | '
}

function Get-AssistantRoot([System.Windows.Automation.AutomationElement]$Element) {
    $current = $Element
    for ($i = 0; $i -lt 12 -and $null -ne $current; $i++) {
        if ($current.Current.Name -in @('Codex', 'Claude', 'Claude Code', 'Claude Code for VS Code')) {
            return $current
        }
        $current = [System.Windows.Automation.TreeWalker]::ControlViewWalker.GetParent($current)
    }
    return $null
}

function Get-AssistantName([System.Windows.Automation.AutomationElement]$Root) {
    if ($Root.Current.Name -match '^Claude') { return 'Claude Code' }
    return 'Codex'
}

function Invoke-ImeCheck {
    $mode = [InputLanguageSwitcher]::GetChineseMode()
    if ($DebugLogging) { Write-Output "IME mode result: $mode" }
    if ($mode -eq 1) {
        $script:assumedChinese = $true
        Write-Output "Sogou is already in Chinese mode; no key was sent."
    } elseif ($mode -eq 0) {
        if ($script:assumedChinese) {
            Write-Output "Sogou API still reports English, but this session already switched to Chinese; no key was sent."
        } elseif ([InputLanguageSwitcher]::ToggleChineseEnglish()) {
            $script:assumedChinese = $true
            $script:ignoreNextCtrlSpace = $true
            $script:ignoreCtrlSpaceUntil = [DateTime]::UtcNow.AddMilliseconds(750)
            Write-Output "Sogou was in English mode; sent Ctrl+Space."
        } else {
            $code = [InputLanguageSwitcher]::LastError()
            Write-Output "Sogou was in English mode, but SendInput failed (Windows error $code)."
        }
    } else {
        Write-Output "Could not read the IME mode; Ctrl+Space was not sent."
    }
}

function Test-FocusedElement {
    param([System.Windows.Automation.AutomationElement]$Element)
    try {
        $assistantRoot = Get-AssistantRoot $Element
        if ($null -eq $assistantRoot -and -not [string]::IsNullOrEmpty($script:activeComposer)) {
            $endedComposer = $script:activeComposer
            $script:activeComposer = ''
            $script:assumedChinese = $false
            if ($DebugLogging) { Write-Output "Focus: $endedComposer composer lost focus; ended the input session." }
        }

        $type = $Element.Current.ControlType
        if ($type -ne [System.Windows.Automation.ControlType]::Edit -and
            $type -ne [System.Windows.Automation.ControlType]::Document) { return }

        $text = Get-ElementText $Element
        if ($DebugLogging) { Write-Output "Focus: $text" }
        # AI extensions expose their whole Webview as a focused RootWebArea. That does not
        # mean the composer was selected, so focus changes are diagnostic only.
    } catch {
        if ($DebugLogging) { Write-Output "Focus event failed: $($_.Exception.Message)" }
    }
}

Write-Output 'Windows UI Automation polling watcher is ready.'
$lastRuntimeId = ''
$script:assumedChinese = $false
$script:activeComposer = ''
$script:ignoreNextCtrlSpace = $false
$script:ignoreCtrlSpaceUntil = [DateTime]::MinValue
while (Get-Process -Id $ParentPid -ErrorAction SilentlyContinue) {
    try {
        $ctrlState = [InputLanguageSwitcher]::ControlKeyState()
        $spaceState = [InputLanguageSwitcher]::SpaceKeyState()
        $ctrlPressed = (($ctrlState -band 0x0001) -ne 0) -or (($ctrlState -band 0x8000) -ne 0)
        $spacePressed = ($spaceState -band 0x0001) -ne 0
        if ($ctrlPressed -and $spacePressed) {
            if ($script:ignoreNextCtrlSpace -and [DateTime]::UtcNow -le $script:ignoreCtrlSpaceUntil) {
                $script:ignoreNextCtrlSpace = $false
                if ($DebugLogging) { Write-Output "Observed the injected Ctrl+Space; cached mode remains Chinese." }
            } else {
                $script:ignoreNextCtrlSpace = $false
                $script:assumedChinese = -not $script:assumedChinese
                Write-Output "Observed a manual Ctrl+Space; cached Chinese mode is now $($script:assumedChinese)."
            }
        } elseif ($script:ignoreNextCtrlSpace -and [DateTime]::UtcNow -gt $script:ignoreCtrlSpaceUntil) {
            $script:ignoreNextCtrlSpace = $false
        }
    } catch {
        if ($DebugLogging) { Write-Output "Keyboard state polling failed: $($_.Exception.Message)" }
    }

    try {
        $focused = [System.Windows.Automation.AutomationElement]::FocusedElement
        if ($null -ne $focused) {
            $runtimeId = ($focused.GetRuntimeId() -join '.')
            if ($runtimeId -ne $lastRuntimeId) {
                $lastRuntimeId = $runtimeId
                Test-FocusedElement $focused
            }
        }
    } catch {
        if ($DebugLogging) { Write-Output "Focus polling failed: $($_.Exception.Message)" }
    }

    try {
        $leftState = [InputLanguageSwitcher]::LeftButtonState()
        $clickedSinceLastPoll = ($leftState -band 0x0001) -ne 0
        if ($clickedSinceLastPoll) {
            $cursor = [InputLanguageSwitcher]::CursorPosition()
            $point = [System.Windows.Point]::new($cursor.x, $cursor.y)
            $clicked = [System.Windows.Automation.AutomationElement]::FromPoint($point)
            $assistantRoot = Get-AssistantRoot $clicked
            if ($null -ne $assistantRoot) {
                $assistantName = Get-AssistantName $assistantRoot
                $bounds = $assistantRoot.Current.BoundingRectangle
                $inputAreaTop = $bounds.Top + ($bounds.Height * 0.55)
                if ($cursor.y -ge $inputAreaTop) {
                    if ($DebugLogging) { Write-Output "Click: $assistantName input area at $($cursor.x),$($cursor.y)" }
                    if ($script:activeComposer -eq $assistantName) {
                        Write-Output "$assistantName composer is still in the same input session; no IME action was taken."
                    } else {
                        $script:activeComposer = $assistantName
                        $script:assumedChinese = $false
                        Start-Sleep -Milliseconds 80
                        Invoke-ImeCheck
                    }
                } else {
                    if ($DebugLogging) { Write-Output "Click: $assistantName view outside input area at $($cursor.x),$($cursor.y)" }
                    if ($script:activeComposer -eq $assistantName) {
                        $script:activeComposer = ''
                        $script:assumedChinese = $false
                        if ($DebugLogging) { Write-Output "Click: $assistantName composer lost focus; ended the input session." }
                    }
                }
            } else {
                if (-not [string]::IsNullOrEmpty($script:activeComposer) -or $script:assumedChinese) {
                    $endedComposer = $script:activeComposer
                    $script:activeComposer = ''
                    $script:assumedChinese = $false
                    if ($DebugLogging) { Write-Output "Click: left $endedComposer; ended the input session." }
                }
            }
        }
    } catch {
        if ($DebugLogging) { Write-Output "Click polling failed: $($_.Exception.Message)" }
    }
    Start-Sleep -Milliseconds 75
}
