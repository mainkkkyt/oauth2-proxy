# caddy 二进制取自官方镜像（仅用其静态二进制，不用它当基镜像）
FROM caddy:2-alpine AS caddy

FROM quay.io/oauth2-proxy/oauth2-proxy:latest-alpine

# 在同一镜像里内置 caddy，作为“按 Host 分流”的内部反代。
# 仅当运行时设置了 CADDYFILE 环境变量才会启用（见 entrypoint.sh）；
# 不设置时本镜像行为与纯 oauth2-proxy 完全一致。
COPY --from=caddy /usr/bin/caddy /usr/bin/caddy

# 自定义登录页模板。仅当服务设置 OAUTH2_PROXY_CUSTOM_TEMPLATES_DIR=/templates
# 且 OAUTH2_PROXY_SKIP_PROVIDER_BUTTON=false 时由 oauth2-proxy 加载（kolebox 网关用）；
# 未设该变量的服务（如 cardbox pt.cardbox.io）不受影响，此目录惰性存在。
COPY templates/ /templates/

# 邮箱白名单在运行时由 ALLOWED_EMAILS 环境变量注入（见 entrypoint.sh），
# 镜像里不再内置任何名单。加/删人只改环境变量，无需改代码。
COPY entrypoint.sh /entrypoint.sh

ENTRYPOINT ["/bin/sh", "/entrypoint.sh"]
