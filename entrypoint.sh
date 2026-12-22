#!/bin/sh
set -eu

# ============================================================================
# 单服务鉴权网关：oauth2-proxy（Google 登录 + 邮箱白名单）
#   + 可选的内部 caddy 反代（按 Host 分流，实现一个服务服务多个域名）
#
# 两种模式（由是否设置 CADDYFILE 决定）：
#   1) 不设 CADDYFILE —— 纯 oauth2-proxy，行为与历史版本完全一致（向后兼容）。
#      上游由调用方自己的 OAUTH2_PROXY_UPSTREAMS 指定（单上游/按 path）。
#   2) 设置 CADDYFILE —— 启动内部 caddy（默认 :8080）按 Host 分流；
#      oauth2-proxy 默认把放行后的流量转发到本地 caddy 并透传原 Host，
#      从而“一个服务 = 鉴权 + 多域名反代”。
# ============================================================================

# --- 1) 邮箱白名单：从 ALLOWED_EMAILS 渲染成 oauth2-proxy 读取的文件 ---------
FILE="${OAUTH2_PROXY_AUTHENTICATED_EMAILS_FILE:-/tmp/authenticated-emails.txt}"

if [ -n "${ALLOWED_EMAILS:-}" ]; then
  printf '%s' "$ALLOWED_EMAILS" | tr ',' '\n' | tr -d ' \t\r' | sed '/^$/d' > "$FILE"
fi

# 空白名单会把所有人挡在外面，宁可崩溃报错也不要静默锁死。
if [ ! -s "$FILE" ]; then
  echo "FATAL: email allowlist '$FILE' is empty; set the ALLOWED_EMAILS variable" >&2
  exit 1
fi

echo "oauth2-proxy allowlist loaded: $(grep -c . "$FILE") email(s)" >&2

# --- 2) 可选：内部 caddy 反代（按 Host 分流多域名） -------------------------
# 仅当提供 CADDYFILE 时启用；Caddyfile 内容本身由环境变量注入（配置即代码之外）。
if [ -n "${CADDYFILE:-}" ]; then
  CADDY_PORT="${CADDY_PORT:-8080}"
  CADDYFILE_PATH="${CADDYFILE_PATH:-/tmp/Caddyfile}"
  # caddy 需要可写的 data/config 目录（即使只跑明文 HTTP 也会写 autosave）。
  export XDG_DATA_HOME="${XDG_DATA_HOME:-/tmp/caddy-data}"
  export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-/tmp/caddy-config}"
  mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME"

  # 落盘 Caddyfile；可选把静态页内容写入文件，供 Caddyfile 里的 file_server 使用。
  printf '%s' "$CADDYFILE" > "$CADDYFILE_PATH"
  if [ -n "${LANDING_HTML:-}" ]; then
    LANDING_HTML_PATH="${LANDING_HTML_PATH:-/tmp/landing/index.html}"
    mkdir -p "$(dirname "$LANDING_HTML_PATH")"
    printf '%s' "$LANDING_HTML" > "$LANDING_HTML_PATH"
  fi

  echo "starting internal caddy router on :${CADDY_PORT}" >&2
  caddy run --config "$CADDYFILE_PATH" --adapter caddyfile &
  CADDY_PID=$!
  # caddy 若挂掉，连带结束本容器，避免只剩鉴权层把流量打向死掉的上游。
  trap 'kill "$CADDY_PID" 2>/dev/null || true' INT TERM

  # 给 caddy 一点启动时间并确认它还活着；起不来就直接失败，别带病放行。
  sleep 1
  if ! kill -0 "$CADDY_PID" 2>/dev/null; then
    echo "FATAL: internal caddy router failed to start (check CADDYFILE)" >&2
    exit 1
  fi

  # 调用方未显式指定上游时，默认把 oauth2-proxy 指向本地 caddy 并透传原 Host；
  # 已显式设置这两个变量则尊重调用方的值，不覆盖。
  : "${OAUTH2_PROXY_UPSTREAMS:=http://127.0.0.1:${CADDY_PORT}}"
  : "${OAUTH2_PROXY_PASS_HOST_HEADER:=true}"
  export OAUTH2_PROXY_UPSTREAMS OAUTH2_PROXY_PASS_HOST_HEADER
fi

exec oauth2-proxy "$@"
