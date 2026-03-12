# mini-desktop（VNC/noVNC + XFCE + Chromium + CDP）

这个项目用于在 **Docker 容器**里启动一个“最小可用”的 Linux 桌面环境（XFCE），并提供：

- **noVNC 网页入口**：用浏览器直接访问容器内桌面
- **Chromium 自动启动**：桌面启动后自动打开 Chromium
- **CDP 远程调试端口**：通过 Chrome DevTools Protocol 连接并自动化控制容器内 Chromium
- **ZeroOmega 扩展自动导入**：可从挂载的备份文件自动准备导入配置（用于代理/规则管理场景）

适合用于：浏览器自动化调试、远程可视化操作、在隔离环境里跑带 GUI 的浏览器任务等。

## 安全提示
- 该项目仅用于内部网络开发、调试用途，切勿暴露于公共网络环境当中
- noVNC 与 CDP 端口一旦对外网开放，等同于把“桌面操作/浏览器控制权”暴露出去。建议仅在可信网络中使用，并在宿主机侧限制监听地址或通过防火墙/反向代理进行访问控制。

## 组成与端口

- `6080`：noVNC Web（在宿主机通过 `http://127.0.0.1:6080/` 访问桌面）
- `9222`：对外提供的 CDP 端口（宿主机连接 `http://127.0.0.1:9222/`）

容器内部 Chromium 实际监听 `9223`，由 `socat` 转发到 `9222` 对外暴露。

## 快速启动

### 使用 docker compose

```bash
docker compose up -d --build
```

然后：

- 打开 noVNC：`http://127.0.0.1:6080/`
- noVNC 登录密码默认是：`vncpass`（可通过环境变量 `VNC_PASSWORD` 修改）
- 验证 CDP：

```bash
curl -s http://127.0.0.1:9222/json/version
```

## MCP 配置建议
- 修改：`~/.codex/config.toml`
  - `[mcp_servers.chrome-devtools]`
  - `args = [ "-y", "chrome-devtools-mcp@latest", "--browser-url=http://127.0.0.1:9222" ]`

## 关键文件说明

- `Dockerfile`：安装 XFCE、TigerVNC、noVNC/websockify、Chromium、中文字体、`socat` 等依赖
- `docker-compose.yml`：定义端口映射、环境变量和数据卷挂载
- `start.sh`：容器启动脚本（设置 VNC 密码、启动桌面、配置 Chromium 自启动、启动端口转发与 noVNC）
- `zeroomega-3.4.5/`：打包好的 ZeroOmega 扩展目录（容器内以 `--load-extension` 方式加载）
- `omega-backup/`：ZeroOmega 配置备份挂载目录（可放置 `*.bak` 供自动准备导入）
- `chromium-data/`：Chromium 用户数据目录挂载（用于持久化 profile）

## 主要环境变量

这些变量可在 `docker-compose.yml` 里配置，也可在运行时覆盖：

- `VNC_PASSWORD`：noVNC/VNC 登录密码（默认 `vncpass`）
- `VNC_GEOMETRY`：桌面分辨率（默认 `1600x900`）
- `VNC_DEPTH`：色深（默认 `24`）
- `WEB_PORT`：noVNC 端口（默认 `6080`）
- `CDP_PORT`：对外暴露的 CDP 端口（默认 `9222`）
- `CHROMIUM_CDP_PORT`：容器内部 Chromium 调试端口（默认 `9223`）
- `CHROMIUM_START_URL`：Chromium 启动后打开的 URL（默认 `about:blank`）
- `CHROMIUM_USER_DATA_DIR`：Chromium 用户数据目录（默认 `/home/app/chromium`，通常挂载到 `./chromium-data`）
- `CHROMIUM_WINDOW_SIZE`：Chromium 窗口大小（例如 `1600,900`）
- `CHROMIUM_WINDOW_POSITION`：Chromium 窗口位置（例如 `0,0`）
- `CHROMIUM_DEVICE_SCALE_FACTOR`：UI 缩放（默认 `1`）

## 数据卷（Volumes）

`docker-compose.yml` 默认挂载：

- `./chromium-data:/home/app/chromium`：持久化 Chromium profile、缓存、Cookies 等
- `./omega-backup:/home/app/omega-backup`：放置 ZeroOmega 的 `*.bak` 备份文件
- `./downloads:/home/app/Downloads`：容器内下载目录

## ZeroOmega 自动导入（可选）

启动脚本会尝试从 `/home/app/omega-backup` 中找到备份文件：

- 若存在 `ZeroOmega.bak`，优先使用该文件
- 否则在目录内选择**最新修改时间**的 `*.bak`

若找到备份，会在容器内准备：

- `/opt/zeroomega-3.4.5/auto-import.bak`
- `/opt/zeroomega-3.4.5/auto-import.mjs`（作为模块导入使用）

未找到备份时会输出提示日志并跳过该步骤。


