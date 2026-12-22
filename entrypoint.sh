#!/bin/sh
set -eu

# 把 Google 邮箱白名单从 ALLOWED_EMAILS 环境变量(逗号或换行分隔)渲染成
# oauth2-proxy 读取的文件。改白名单 = 改 Railway 的 ALLOWED_EMAILS 变量后重部署,
# 不需要改代码 / 重建镜像内置文件。
FILE="${OAUTH2_PROXY_AUTHENTICATED_EMAILS_FILE:-/tmp/authenticated-emails.txt}"

if [ -n "${ALLOWED_EMAILS:-}" ]; then
  printf '%s' "$ALLOWED_EMAILS" | tr ',' '\n' | tr -d ' \t\r' | sed '/^$/d' > "$FILE"
fi

# 空白名单会把所有人挡在外面,宁可崩溃报错也不要静默锁死。
if [ ! -s "$FILE" ]; then
  echo "FATAL: email allowlist '$FILE' is empty; set the ALLOWED_EMAILS variable" >&2
  exit 1
fi

echo "oauth2-proxy allowlist loaded: $(grep -c . "$FILE") email(s)" >&2
exec oauth2-proxy "$@"
