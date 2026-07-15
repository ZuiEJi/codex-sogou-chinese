const vscode = require('vscode');
const path = require('path');
const { spawn } = require('child_process');

let watcher;
let output;

function stopWatcher() {
  if (watcher && !watcher.killed) watcher.kill();
  watcher = undefined;
}


function startWatcher(context) {
  stopWatcher();
  const config = vscode.workspace.getConfiguration('codexChinese');
  if (!config.get('enabled', true)) {
    output.appendLine('监听器已禁用。');
    return;
  }
  if (process.platform !== 'win32') {
    output.appendLine('此扩展仅支持 Windows。');
    return;
  }

  const script = path.join(context.extensionPath, 'scripts', 'watch-focus.ps1');
  const args = [
    '-NoLogo', '-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass',
    '-File', script,
    '-ParentPid', String(process.pid),
    '-MatchPattern', String(config.get('matchPattern'))
  ];
  if (config.get('debug', false)) args.push('-DebugLogging');

  watcher = spawn('powershell.exe', args, { windowsHide: true, stdio: ['ignore', 'pipe', 'pipe'] });
  watcher.stdout.on('data', data => output.append(data.toString()));
  watcher.stderr.on('data', data => output.append(`[错误] ${data}`));
  watcher.on('exit', (code) => {
    output.appendLine(`焦点监听器已退出（代码 ${code ?? '未知'}）。`);
    watcher = undefined;
  });
  output.appendLine('焦点监听器已启动。');
}

function activate(context) {
  output = vscode.window.createOutputChannel('Codex 中文输入');
  context.subscriptions.push(output);
  context.subscriptions.push(vscode.commands.registerCommand('codexChinese.restart', () => startWatcher(context)));
  context.subscriptions.push(vscode.commands.registerCommand('codexChinese.showLog', () => output.show()));
  context.subscriptions.push(vscode.workspace.onDidChangeConfiguration(event => {
    if (event.affectsConfiguration('codexChinese')) startWatcher(context);
  }));
  startWatcher(context);
}

function deactivate() {
  stopWatcher();
}

module.exports = { activate, deactivate };
