# runpod-blender-optix

极简无头 **Blender 5.3.1 + CUDA/OptiX + RunPod SSH** 渲染镜像（约 650 MB 压缩体积），彻底省去每次开卡 `apt-get` + 下载解压 Blender 的 ~42 秒等待。

## 内置组件
- 基础镜像：`nvidia/cuda:12.8.1-base-ubuntu24.04`（兼容 RTX 3090 / 4090 / 5090 Blackwell，由 RunPod 宿主机自动挂载 `libcuda` 与 `libnvoptix.so.1`）
- 官方 **Blender 5.3.1**（与本地 Windows 9070 XT 版本严格对齐）
- `openssh-server` + `/start.sh`（自动注入 RunPod `PUBLIC_KEY`，并向非交互 SSH 会话传递 `RUNPOD_POD_ID` / `RUNPOD_API_KEY`）
- `ffmpeg` + `rsync` + `runpodctl v3.2.0`（支持 Pod 内置 TTL 自毁看门狗）

## 3 步上线到免费 GHCR（无需本地装 Docker）

### 第 1 步：在 GitHub 新建一个仓库
到 https://github.com/new 创建一个空仓库（例如 `runpod-blender-optix`，Public 或 Private 均可，不要勾选自动生成 README）。

### 第 2 步：把本目录推上去（自动触发云端编译）
```powershell
cd C:\Users\Administrator\.gemini\antigravity\scratch\runpod-blender-optix
git remote add origin https://github.com/<你的GitHub用户名>/runpod-blender-optix.git
git push -u origin main
```
推送后进入仓库的 **Actions** 页，等待约 2–3 分钟自动构建并推送到 `ghcr.io/<你的小写用户名>/runpod-blender-optix:5.3.1`。

### 第 3 步：设为 Public 并在 `hostman` 一键切换默认镜像
1. 构建完成后，在仓库右侧 **Packages → `runpod-blender-optix` → Package settings → Change visibility → Public**（只需做这一次，之后 RunPod 拉取免配仓库鉴权）。
2. 在 `hostman` 执行一行切换默认镜像：
```fish
~/.local/bin/runpod-render set-image ghcr.io/<你的小写用户名>/runpod-blender-optix:5.3.1
```

以后升级 Blender 版本（如 `5.3.2` 或 `5.4.0`），只需在 GitHub **Actions → Run workflow** 里填新版本号即可一键重新打包。
