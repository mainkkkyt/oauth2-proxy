# pt-oauth2-proxy

pt.cardbox.io 鉴权网关:oauth2-proxy(alpine)+ Google 邮箱白名单。

白名单由 Railway 环境变量 `ALLOWED_EMAILS`(逗号分隔)在容器启动时注入,
`entrypoint.sh` 将其写入 `$OAUTH2_PROXY_AUTHENTICATED_EMAILS_FILE`。
**加/删人只改 Railway 的 `ALLOWED_EMAILS` 变量后重部署,无需改代码。**
