# 分支说明

本仓库按平台拆分开发分支，所有开发分支的合并目标（PR base）都是 `main`。

| 分支 | 用途 | 目标分支 | 说明 |
| --- | --- | --- | --- |
| `main` | 主干 / 发布基线 | — | 只接受来自 `dev/*` 的合并，保持可发布状态 |
| `dev/mac` | macOS 端开发 | `main` | 负责 `mac/` 目录（`.app` 打包脚本、`Contents/MacOS/timer`）与 mac 版产物 |
| `dev/windows` | Windows 端开发 | `main` | 负责 `shutdown_timer.ps1`、`定时关机.exe/.vbs`、`build/`（Launcher.cs、build-exe.ps1） |

## 开发流程

1. 从 `main` 拉出或更新对应的 `dev/mac`、`dev/windows`。
2. 在对应分支提交平台相关改动。
3. 开发完成后向 `main` 提 PR，通过后合并；不要在 `dev/mac` 与 `dev/windows` 之间直接互相合并。
4. 平台无关的改动（例如本文件、`.gitignore`）直接提到 `main`，再由各 `dev/*` 分支合并 `main` 同步。
