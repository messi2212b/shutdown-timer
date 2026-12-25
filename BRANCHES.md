# 分支说明

本仓库按平台拆分开发分支，构建产物不入库，所有开发分支的合并目标（PR base）都是 `main`。

## 目录结构

```
windows/   Windows 端：shutdown_timer.ps1（WinForms 界面脚本）
           定时关机.vbs（启动器）、Launcher.cs + build-exe.ps1（打包 exe）
mac/       macOS 端：定时关机.app/（Bundle 模板）
           build-mac-zip.ps1（打包 zip）
```

`main` 上是两端源码的合集；`dev/mac`、`dev/windows` 各自只保留本平台目录，切分支时 git 会自动同步工作区文件，不要跨平台混放。

## 分支与内容

| 分支 | 用途 | 目标分支 | 内容 |
| --- | --- | --- | --- |
| `main` | 主干 / 发布基线 | — | `windows/` + `mac/` + 公共文档，只接受 `dev/*` 的合并 |
| `dev/mac` | macOS 端开发 | `main` | `mac/build-mac-zip.ps1`、`mac/定时关机.app/`（`Info.plist`、`Contents/MacOS/timer`） |
| `dev/windows` | Windows 端开发 | `main` | `windows/shutdown_timer.ps1`、`windows/定时关机.vbs`、`windows/Launcher.cs`、`windows/build-exe.ps1` |

## 构建产物

- Windows：在仓库根执行 `powershell -ExecutionPolicy Bypass -File windows/build-exe.ps1`，生成根目录的 `定时关机.exe`
- macOS：执行 `powershell -ExecutionPolicy Bypass -File mac/build-mac-zip.ps1`，生成根目录的 `定时关机-mac.zip`

两者都已被 `.gitignore` 忽略，不入库，分发时本地重新构建。

## 开发流程

1. 从 `main` 更新对应的 `dev/mac`、`dev/windows`。
2. 在对应分支提交平台相关改动。
3. 开发完成后向 `main` 提 PR，通过后合并；不要在 `dev/mac` 与 `dev/windows` 之间直接互相合并。
4. 平台无关的改动（本文件、`.gitignore`）直接提到 `main`，再由各 `dev/*` 分支合并 `main` 同步。

## 合并回 main 的注意事项

平台分支不含另一平台目录，直接合并会把另一平台的文件从 `main` 删掉。合并时先把另一平台目录找回再提交：

```
# 合并 dev/mac，保留 Windows 端
git checkout main
git merge --no-ff --no-commit dev/mac
git checkout HEAD -- windows
git commit -m "merge: dev/mac -> main"

# 合并 dev/windows，保留 mac 端
git merge --no-ff --no-commit dev/windows
git checkout HEAD -- mac
git commit -m "merge: dev/windows -> main"
```
