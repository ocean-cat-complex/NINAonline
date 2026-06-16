# 星枢 · NINA Online macOS 状态边车

本项目是远程天文台主站旁路运行的 NINA 状态同步服务。它在 macOS 上作为独立
FastAPI 边车进程运行，通过 NINA Advanced API 获取设备、拍摄、序列、导星、
当前图像和事件状态，再向主站或本机监控页面提供统一的 `/api/*` 接口。

默认部署目标是“只读状态同步”，不让主站或展示页面直接下发连接设备、拍摄、
赤道仪移动、序列启动等写操作。需要演示前端时可切换到内置模拟引擎；需要在
现场临时测试相机拍摄/制冷/预览时，可显式用 `NINAWEB_WRITABLE_DOMAINS=camera`
只解禁相机域，其它设备仍保持只读。

## 架构

```text
Remote Observatory Flask site
        |
        | HTTP read-only status
        v
NINAonline sidecar on macOS
  - FastAPI /api/*
  - WebSocket /api/socket
  - static monitor pages
        |
        | provider=live
        v
NINA Advanced API at http://127.0.0.1:1888
```

`NinaGateway` 是后端与设备世界之间的抽象边界:

- `LiveGateway` 对接 NINA Advanced API 的 `/v2/api` 和 `/v2/socket`。
- `SimGateway` 提供本机演示用模拟设备。
- `NINAWEB_READONLY=true` 时，写动作默认在 API 路由层被拒绝。
- `NINAWEB_WRITABLE_DOMAINS` 可在只读模式下按域解禁，例如只允许相机控制。

## 目录

```text
backend/
  app.py                    FastAPI 入口、WebSocket、静态页面路由
  config.py                 环境变量驱动的运行配置
  control.py                主控/监控协作锁
  events.py                 事件总线与历史缓冲
  run.py                    服务启动入口
  api/__init__.py           /api/* 契约与只读保护
  gateway/
    base.py                 gateway 抽象
    live.py                 NINA Advanced API 适配器
    models.py               前端/API 状态模型
    sim/                    本机模拟引擎
frontend/
  nina-*.html               静态监控页面
  nina-theme.js             页面通用脚本与 API 客户端
  nina-theme.css            页面通用样式
scripts/
  doctor.sh                 macOS 基础检查
  start-readonly.sh         真实 NINA 只读状态同步
  start-web.sh              本机模拟/调试服务
  smoke-readonly.py         只读 API 冒烟检查
state/
  .gitkeep                  本地运行状态目录占位
```

## macOS 快速启动

本机推荐 Homebrew Python 3.13:

```bash
cd integrations/nina/NINAonline
PYTHON=/opt/homebrew/bin/python3.13 ./scripts/doctor.sh
```

运行脚本默认把虚拟环境放在仓库外部的 `~/.venvs/ninaonline-macos`。如需指定其它位置:

```bash
NINAWEB_VENV=/path/to/venv ./scripts/start-readonly.sh
```

接入真实 NINA，只读同步:

```bash
cd integrations/nina/NINAonline
./scripts/start-readonly.sh
```

默认服务地址:

```text
NINAonline: http://127.0.0.1:8788
NINA API:   http://127.0.0.1:1888
```

如果 NINA Advanced API 不在本机默认地址:

```bash
NINAWEB_NINA_URL=http://<nina-host>:1888 ./scripts/start-readonly.sh
```

本机模拟演示:

```bash
./scripts/start-web.sh
```

## 环境变量

| 变量 | 只读入口默认值 | 说明 |
|---|---|---|
| `NINAWEB_PROVIDER` | `live` | `live` 对接真实 NINA，`sim` 使用模拟引擎 |
| `NINAWEB_READONLY` | `true` | 拒绝所有写动作 |
| `NINAWEB_HOST` | `127.0.0.1` | 默认只允许本机或本机反代访问 |
| `NINAWEB_PORT` | `8788` | NINAonline 服务端口 |
| `NINAWEB_NINA_URL` | `http://127.0.0.1:1888` | NINA Advanced API 地址 |
| `NINAWEB_WRITABLE_DOMAINS` | 空 | 只读模式下仍允许写入的域，逗号分隔；例如 `camera` |
| `NINAWEB_VENV` | `~/.venvs/ninaonline-macos` | Python 虚拟环境位置 |
| `NINAWEB_LAT` / `NINAWEB_LNG` | `41.0` / `113.1` | 观测站坐标 |
| `NINAWEB_ELEV` | `1400` | 观测站海拔，单位米 |

## API 速查

核心只读端点:

```text
GET /api/status
GET /api/devices
GET /api/equipment
GET /api/camera
GET /api/mount
GET /api/focuser
GET /api/filterwheel
GET /api/guider
GET /api/sequence
GET /api/camera/current-image
GET /api/camera/image
GET /api/camera/histogram
GET /api/events
WS  /api/socket
```

写端点仍保留在 API 契约中，供模拟演示或受控调试使用；在只读模式下会返回
`423 Locked`，响应体包含 `readonly: true`。如果设置
`NINAWEB_WRITABLE_DOMAINS=camera`，只有相机参数、曝光、制冷、预览和板解算会放行。

## 当前 macOS 同步内容

本分支已同步上游 `lijs24/NINAonline` 的近期前端和 live adapter 优化:

- 设备页改为 `/api/equipment` 聚合加载，减少首屏 11 次驱动列表请求。
- 相机页支持客户端直方图、MTF 拉伸、金色风格预览控制和视口内大图布局。
- 拍摄进度分为曝光与下载/处理两段，显示已传/总大小和剩余时间。
- 拍摄/循环时按钮硬禁用，避免重复点击；中止使用显式 abort 状态。
- live 预览只在 NINA 发出新图事件后刷新，减少“完成但仍空闲/旧图”的错觉。
- live adapter 增强相机参数、制冷、binning、readout、USB limit 等可控项映射。

## 验证

基础检查:

```bash
PYTHON=/opt/homebrew/bin/python3.13 ./scripts/doctor.sh
```

运行只读服务后做状态冒烟检查:

```bash
/opt/homebrew/bin/python3.13 scripts/smoke-readonly.py http://127.0.0.1:8788
```

## 安全约束

- 主站通过 HTTP 读取 NINAonline 状态，不直接连接 NINA Advanced API。
- 默认绑定 `127.0.0.1`；需要 tailnet 或局域网访问时再显式设置 `NINAWEB_HOST=0.0.0.0`。
- 状态同步部署保持 `NINAWEB_READONLY=true`。
- 不提交真实台址网络信息、凭据、日志或本地状态文件。
- 如需公网访问，必须先通过反代、鉴权和网络隔离处理。
