# oauth2-proxy

单服务鉴权网关：**oauth2-proxy**（Google 登录 + 邮箱白名单）+ 可选的内置 **caddy** 内部反代（按 Host 分流），一个服务即可实现「鉴权 + 多域名反代」。

## 两种运行模式

由是否设置环境变量 `CADDYFILE` 决定：

### 1. 纯 oauth2-proxy（不设 `CADDYFILE`，向后兼容）

行为与历史版本完全一致：只做 Google 登录 + 白名单，放行后转发到调用方自己用
`OAUTH2_PROXY_UPSTREAMS` 指定的单一上游。`pt.cardbox.io` 当前即此模式。

### 2. 单服务多域名（设置 `CADDYFILE`）

容器内额外启动一个 caddy（默认监听 `:8080`）做**按 Host 分流**；oauth2-proxy
放行后默认把流量转发到本地 caddy 并透传原 `Host`，由 caddy 按域名反代到不同后端
或伺服静态页。等价于「oauth2-proxy + caddy 两个服务」，但合并成一个服务。

```
浏览器（多个域名）
  → oauth2-proxy（:4180，Google 登录 + 白名单；PASS_HOST_HEADER 透传原 Host）
  → 本地 caddy（127.0.0.1:8080）
      · Host=a.example.com → reverse_proxy 后端 A
      · Host=b.example.com → file_server 静态页 / reverse_proxy 后端 B
```

## 环境变量

| 变量 | 说明 |
|---|---|
| `ALLOWED_EMAILS` | **白名单真源**，逗号分隔的 Google 邮箱；entrypoint 启动时渲染进 `$OAUTH2_PROXY_AUTHENTICATED_EMAILS_FILE`。空名单会直接 `exit 1`（不静默放行）。 |
| `OAUTH2_PROXY_*` | 原生 oauth2-proxy 配置（provider / client / cookie / upstreams 等）。 |
| `CADDYFILE` | 设置后启用内部 caddy。值为完整 Caddyfile 文本（建议站点监听 `:8080` 明文，TLS 在边缘/oauth2-proxy 处终止）。 |
| `CADDY_PORT` | 内部 caddy 端口，默认 `8080`。 |
| `LANDING_HTML` | 可选，静态页内容；写入 `LANDING_HTML_PATH`（默认 `/tmp/landing/index.html`）供 Caddyfile 的 `file_server` 使用。 |

启用 caddy 时，若未显式设置 `OAUTH2_PROXY_UPSTREAMS` / `OAUTH2_PROXY_PASS_HOST_HEADER`，
entrypoint 会分别默认为 `http://127.0.0.1:<CADDY_PORT>` 和 `true`；已显式设置则尊重调用方的值。

**改白名单 = 改 `ALLOWED_EMAILS` 后重部署，无需改代码。**
