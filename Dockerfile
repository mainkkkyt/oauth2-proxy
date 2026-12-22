FROM quay.io/oauth2-proxy/oauth2-proxy:latest-alpine

# 邮箱白名单在运行时由 ALLOWED_EMAILS 环境变量注入(见 entrypoint.sh),
# 镜像里不再内置任何名单。加/删人只改 Railway 变量,无需改代码。
COPY entrypoint.sh /entrypoint.sh

ENTRYPOINT ["/bin/sh", "/entrypoint.sh"]
