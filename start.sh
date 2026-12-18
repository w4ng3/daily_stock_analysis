#!/usr/bin/env bash
# =============================================================
# Daily Stock Analysis - 一键启动脚本
# 职责：创建/激活 .venv 虚拟环境，安装依赖，按模式运行项目
# 用法：
#   ./start.sh                 # 运行分析（python main.py）
#   ./start.sh --debug         # 透传参数给 main.py
#   ./start.sh --stocks 600519 # 指定股票运行分析
#   ./start.sh serve           # API 服务 + 执行分析
#   ./start.sh serve-only      # 仅启动 API 服务
#   ./start.sh webui           # Web 管理界面 + 执行分析
#   ./start.sh webui-only      # 仅启动 Web 服务（不自动分析）
#   ./start.sh api             # uvicorn 开发模式（热重载）
#   ./start.sh setup           # 仅创建 venv 并安装依赖
#   ./start.sh shell           # 进入已激活 venv 的交互 shell
#   ./start.sh help            # 查看帮助
# =============================================================
set -euo pipefail

# 解析到脚本所在目录（即项目根目录），避免从别的路径调用时跑错位置
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

VENV_DIR=".venv"
PYTHON="${PYTHON:-python3}"
REQ_FILE="requirements.txt"

# 已知子命令（命中则按脚本逻辑处理，否则整段透传给 main.py）
SUBCOMMANDS="setup|serve|serve-only|webui|webui-only|api|shell|help"

usage() {
  sed -n '3,15p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
}

# 创建虚拟环境（若不存在）
create_venv() {
  if [ ! -d "$VENV_DIR" ]; then
    echo "==> 未检测到 $VENV_DIR，正在创建虚拟环境 ($(command -v "$PYTHON"))..."
    "$PYTHON" -m venv "$VENV_DIR"
  fi
}

# 激活虚拟环境（必须在激活后调用后续 python/pip）
activate_venv() {
  create_venv
  # shellcheck disable=SC1091
  source "$VENV_DIR/bin/activate"
  echo "==> 已激活虚拟环境：$VIRTUAL_ENV"
}

# 安装/更新依赖（仅首次建环境时自动执行，可用 setup 强制重装）
install_deps() {
  activate_venv
  echo "==> 升级 pip 并安装依赖（依据 $REQ_FILE）..."
  pip install --upgrade pip >/dev/null
  pip install -r "$REQ_FILE"
  echo "==> 依赖安装完成。"
}

# 第一个参数若命中子命令则取出，否则视为 main.py 参数直接透传
FIRST="${1:-}"
if [[ "$FIRST" =~ ^($SUBCOMMANDS)$ ]]; then
  shift
else
  FIRST="run"
fi

case "$FIRST" in
  setup)
    install_deps
    ;;
  run)
    activate_venv
    echo "==> 运行分析：python main.py $*"
    exec python main.py "$@"
    ;;
  serve)
    activate_venv
    echo "==> 启动 API 服务 + 分析：python main.py --serve $*"
    exec python main.py --serve "$@"
    ;;
  serve-only)
    activate_venv
    echo "==> 仅启动 API 服务：python main.py --serve-only $*"
    exec python main.py --serve-only "$@"
    ;;
  webui)
    activate_venv
    echo "==> 启动 Web 管理界面 + 分析：python main.py --webui $*"
    exec python main.py --webui "$@"
    ;;
  webui-only)
    activate_venv
    echo "==> 仅启动 Web 服务（不自动分析）：python main.py --webui-only $*"
    exec python main.py --webui-only "$@"
    ;;
  api)
    activate_venv
    echo "==> 启动 uvicorn 开发服务（热重载，端口 8000）..."
    exec uvicorn server:app --reload --host 0.0.0.0 --port 8000
    ;;
  shell)
    activate_venv
    echo "==> 已进入 venv 交互 shell，退出请输入 exit。"
    exec "${SHELL:-/bin/bash}"
    ;;
  help|-h|--help)
    usage
    ;;
  *)
    echo "未知命令：$FIRST" >&2
    usage >&2
    exit 1
    ;;
esac
