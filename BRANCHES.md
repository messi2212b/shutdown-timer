# 分支说明

本仓库按平台拆分开发分支，构建产物不入库，所有开发分支的合并目标（PR base）都是 `main`。

## 分支与内容

| 分支 | 用途 | 目标分支 | 内容 |
| --- | --- | --- | --- |
| `main` | 主干 / 发布基线 | — | 两端源码合集 + 公共文档，只接受 `dev/*` 的合并 |
| `dev/mac` | macOS 端开发 | `main` | `mac/build-mac-zip.ps1`、`mac/定时关机.app/`（`Info.plist`、`Contents/MacOS/timer`） |
| `dev/windows` | Windows 端开发 | `main` | `shutdown_timer.ps1`、`定时关机.vbs`、`build/Launcher.cs`、`build/build-exe.ps1` |

平台分支只放本平台源码，切分支时 git 会自动同步工作区文件，不要跨平台混放。

## 构建产物

`定时关机.exe`（由 `build/build-exe.ps1` 生成）和 `定时关机-mac.zip`（由 `mac/build-mac-zip.ps1` 生成）不入库，已在 `.gitignore` 中忽略，分发时本地重新构建。

## 开发流程

1. 从 `main` 更新对应的 `dev/mac`、`dev/windows`。
2. 在对应分支提交平台相关改动。
3. 开发完成后向 `main` 提 PR，通过后合并；不要在 `dev/mac` 与 `dev/windows` 之间直接互相合并。
4. 平台无关的改动（本文件、`.gitignore`）直接提到 `main`，再由各 `dev/*` 分支合并 `main` 同步。

## 合并回 main 的注意事项

平台分支不含另一平台文件，直接合并会把另一平台的文件从 `main` 删掉。合并时先把另一平台内容找回再提交：

```
# 合并 dev/mac，保留 Windows 端文件
git checkout main
git merge --no-ff --no-commit dev/mac
git checkout HEAD -- shutdown_timer.ps1 定时关机.vbs build
git commit -m "merge: dev/mac -> main"

# 合并 dev/windows，保留 mac 端文件
git merge --no-ff --no-commit dev/windows
git checkout HEAD -- mac
git commit -m "merge: dev/windows -> main"
```
