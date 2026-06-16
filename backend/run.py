#!/opt/homebrew/bin/python3.13
"""启动入口:由 scripts/start-web.sh 或显式 arm64 Python 调用。

环境变量:
  NINAWEB_PROVIDER=sim|live      后端模式(默认 sim 模拟引擎)
  NINAWEB_READONLY=true|false    是否拒绝写动作
  NINAWEB_HOST=127.0.0.1         监听地址
  NINAWEB_PORT=8788              端口
  NINAWEB_NINA_URL=http://...    provider=live 时的 NINA Advanced API 地址
  NINAWEB_LAT / NINAWEB_LNG      观测站点
"""
import uvicorn

from config import settings

if __name__ == "__main__":
    print(f"星枢 · NINA Web · provider={settings.provider} · "
          f"http://{settings.host}:{settings.port}/")
    uvicorn.run("app:app", host=settings.host, port=settings.port, log_level="info")
