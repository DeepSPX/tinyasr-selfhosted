# TinyASR Self-Hosted

基于 [TinyASR](https://github.com/dkaraush/tinyasr)（Telegram 开源的 WebAssembly 语音识别引擎）官方 Live Demo 改造的**完全自托管、完全离线**的语音转文字 Web 应用。

- 纯浏览器内 WebAssembly 推理，**零云端 API**
- Docker Compose + Nginx 一键部署到任意 Linux / NAS
- 模型文件独立存放，网页镜像可随意升级

> ⚠️ 本项目为第三方自托管打包项目，**不代表 Telegram 官方产品**。识别引擎与模型版权归 Telegram Messenger LLP 所有（Apache 2.0）。

---

## 功能与隐私

| 功能 | 说明 |
|---|---|
| 实时识别 | 麦克风录音 + 流式识别（结束录音后自动二次识别） |
| 文件转写 | 上传本地音频/视频文件（mp3、wav、m4a、mp4、webm…），支持拖放 |
| 语言检测 | Auto Detect 自动语言识别，也可手动选择语言 |
| 结果操作 | 复制结果、清空、导出 TXT |
| 离线运行 | 断网后完全可用（首次加载后可离线使用） |
| 隐私 | 音频不离开浏览器/局域网，识别全部在本地 WASM 中完成 |

## 架构

```
浏览器 (index.html + tinyasr*.wasm)
   │  fetch models/xxx.tzf.gz  →  DecompressionStream("gzip")  →  内存解压
   ▼
Nginx (nginx:stable-alpine)
   ├── 静态网页  /web/
   └── /usr/share/nginx/html/models/  ← bind mount ./models (只读)
```

- 无后端、无数据库、无 GPU。
- 模型包（`.tzf.gz`）保持 gzip 原格式，由浏览器解压，Nginx 不做二次编码。
- 已安装模型由 `models/manifest.json` 描述，网页只列出 manifest 中的包。

## 截图

<!-- 在此处放置截图：桌面版 / 移动版 / 结果导出 -->
| 桌面版 | 移动版 |
|---|---|
| ![desktop](docs/screenshot-desktop.png) | ![mobile](docs/screenshot-mobile.png) |

---

## 快速开始

```bash
git clone https://github.com/deepspx/tinyasr-selfhosted.git
cd tinyasr-selfhosted
powershell -ExecutionPolicy Bypass -File scripts/download-models.ps1   # or download manually
docker compose up -d --build
# open http://localhost:8181/web/
```

---

## Windows (Docker Desktop) 部署教程

1. 安装 [Docker Desktop](https://www.docker.com/products/docker-desktop/)。
2. 克隆或下载本项目，进入项目目录。
3. 下载模型（任选其一）：
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts/download-models.ps1
   ```
   或从 https://huggingface.co/TelegramMessenger/TinyASR 手动下载 7 个 `.gz` 文件放入 `models/`。
4. 检查资源完整性：
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts/check-assets.ps1
   ```
5. 构建并启动：
   ```powershell
   docker compose up -d --build
   ```
6. 浏览器访问 `http://localhost:8181/web/`（localhost 是安全上下文，麦克风可直接使用）。

## Linux 服务器部署教程

```bash
git clone https://github.com/deepspx/tinyasr-selfhosted.git
cd tinyasr-selfhosted
cp .env.example .env          # 按需修改 BIND_ADDRESS / HOST_PORT
# 下载模型到 models/（见下方“模型下载教程”）
docker compose up -d --build
curl http://localhost:8181/healthz   # 应输出 ok
```

## QNAP NAS (Container Station) 部署教程

NAS 目录约定：`/share/CACHEDEV1_DATA/Container/tinyasr-selfhost`

1. 在 Windows Docker Desktop 上构建镜像并导出 tar（见“离线导出”）。
2. 将项目目录（含 `models/`、`docker-compose.yml`、`Dockerfile`、`docker/`）复制到 NAS：
   `/share/CACHEDEV1_DATA/Container/tinyasr-selfhost`
3. SSH 进入 NAS，导入镜像并启动：
   ```bash
   cd /share/CACHEDEV1_DATA/Container/tinyasr-selfhost
   docker load -i tinyasr-selfhosted.tar
   docker compose up -d
   ```
4. 或在 Container Station 中「应用程序 → 新增 → 使用 YAML」粘贴 `docker-compose.yml` 内容，先 `docker load` 镜像。
5. 访问 `http://NAS_IP:8181/web/`。
   - 局域网 IP 的 HTTP **不是安全上下文**，Chrome 可能禁用麦克风；
   - 解决方案：用 HTTPS 反向代理（见下方 Caddy 示例），或通过 `localhost`/`127.0.0.1` 访问。

### Caddy 反向代理示例（HTTPS + 麦克风）

将以下内容加入你的 Caddyfile（**不要**直接覆盖现有 Caddyfile）：

```caddyfile
# https://asr.example.com  →  本机 127.0.0.1:8181
asr.example.com {
    reverse_proxy 127.0.0.1:8181
}
```

Caddy 自动签发/续期 Let's Encrypt 证书（NAS 需 80/443 可达，或改用内部证书）。

## 模型下载教程

- 官方页面：https://huggingface.co/TelegramMessenger/TinyASR
- 需要文件（保持 `.gz` 后缀放入 `models/`）：
  - `zh.tzf.gz`、`en-ru-uk.tzf.gz`、`fr-de.tzf.gz`、`ja.tzf.gz`
  - `silero_vad.onnx.gz`、`tinylid.bin.gz`、`tinypar.tpar.gz`
- 一键脚本：`powershell -ExecutionPolicy Bypass -File scripts/download-models.ps1`
- 手动下载（Linux）：
  ```bash
  base=https://huggingface.co/TelegramMessenger/TinyASR/resolve/main/models
  for f in zh.tzf.gz en-ru-uk.tzf.gz fr-de.tzf.gz ja.tzf.gz silero_vad.onnx.gz tinylid.bin.gz tinypar.tpar.gz; do
    curl -L "$base/$f" -o "models/$f"
  done
  ```
- 网页请求 `models/xxx.tzf` 时会自动尝试 `xxx.tzf.gz` 并在浏览器解压，无需服务端解压。

## 如何增加更多语言

1. 从 Hugging Face 下载对应模型包（如 `en-es-it-pt.tzf.gz`）放入 `models/`。
2. 在 `models/manifest.json` 追加条目：
   ```json
   { "file": "en-es-it-pt.tzf", "name": "Spanish, Italian, Portuguese", "langs": ["es","it","pt"], "mb": 32.2 }
   ```
3. 刷新页面即可。**无需改 Dockerfile、无需重新构建镜像**（模型目录是挂载卷）。

## 如何完全离线运行

1. 在能上网的机器上执行 `scripts/download-models.ps1`（或手动下载模型）。
2. 将整个项目目录（含 `models/`）拷贝到离线主机。
3. 在离线主机上 `docker load -i tinyasr-selfhosted.tar` 导入镜像。
4. `docker compose up -d` 启动；浏览器首次打开页面后，Service Worker 会缓存网页资源，断网仍可用。

## HTTPS 与麦克风权限

- `http://localhost` / `http://127.0.0.1` 是安全上下文，麦克风可用。
- `http://192.168.x.x:8181` 不是安全上下文，Chrome 会拒绝麦克风（Firefox 部分版本可用）。
- 生产环境建议：前面放一个 HTTPS 反向代理（Caddy / Nginx / NPM），把 `/` 代理到本容器的 8181。

## 常见故障排除

| 现象 | 原因 / 解决 |
|---|---|
| 麦克风按钮无反应 / 提示无权限 | 非安全上下文（局域网 HTTP）。改用 localhost 或 HTTPS 代理 |
| 模型加载失败，提示某 `.tzf` 不可用 | `models/` 缺少该文件或 manifest 与文件不一致；运行 `check-assets.ps1` 检查 |
| manifest 读取失败回退内置列表 | `models/manifest.json` 缺失或损坏；确认挂载了 `./models` |
| 端口被占用 | 修改 `.env` 的 `HOST_PORT` 后 `docker compose up -d` |
| 容器健康检查失败 | `curl http://127.0.0.1:8181/healthz`；确认 `/web/` 可访问 |
| QNAP 上找不到镜像 | 先 `docker load -i tinyasr-selfhosted.tar` 再 `up -d` |
| 升级网页但保留模型 | 只重建镜像：`docker compose build && docker compose up -d`（`models/` 在挂载卷中不受影响） |

## 上游与许可

- 上游引擎与 Demo：https://github.com/dkaraush/tinyasr
- 官方模型：https://huggingface.co/TelegramMessenger/TinyASR
- 许可证：Apache 2.0（见 [LICENSE](LICENSE)），版权归 Telegram Messenger LLP。
- 本仓库的 Docker 化、manifest 机制、中文 UI 与脚本为自托管打包改造，同样以 Apache 2.0 发布。