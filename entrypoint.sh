#!/bin/sh
set -e

echo "=========================================="
echo "CLIProxyAPI + CPA-Dashboard 启动中..."
echo "=========================================="

# 1. EXTERNAL_URL auto-detect
if [ -z "$EXTERNAL_URL" ]; then
    EXTERNAL_IP=$(hostname -I 2>/dev/null | awk '{print $1}')
    if [ -n "$EXTERNAL_IP" ]; then
        export EXTERNAL_URL="http://${EXTERNAL_IP}"
        echo "[自动配置] 检测到服务器 IP: ${EXTERNAL_IP}"
        echo "[自动配置] EXTERNAL_URL 设置为: ${EXTERNAL_URL}"
    else
        echo "[警告] 无法检测服务器 IP，EXTERNAL_URL 未设置（本地模式）"
    fi
else
    echo "[配置] EXTERNAL_URL: ${EXTERNAL_URL}"
fi

# 2. MANAGEMENT_KEY auto-generate and persist
AUTH_DIR="/root/.cli-proxy-api"
KEY_FILE="${AUTH_DIR}/.management_key"
mkdir -p "${AUTH_DIR}"

if [ -z "$CPA_MANAGEMENT_KEY" ]; then
    if [ -f "$KEY_FILE" ]; then
        export CPA_MANAGEMENT_KEY=$(cat "$KEY_FILE")
        echo "[配置] 从文件读取 MANAGEMENT_KEY"
    else
        CPA_MANAGEMENT_KEY=$(head -c 32 /dev/urandom | base64 | tr -d '/+=' | head -c 32)
        echo "$CPA_MANAGEMENT_KEY" > "$KEY_FILE"
        chmod 600 "$KEY_FILE"
        export CPA_MANAGEMENT_KEY
        echo "=========================================="
        echo "[首次配置] 已自动生成 MANAGEMENT_KEY:"
        echo "$CPA_MANAGEMENT_KEY"
        echo "请保存此密钥！后续启动会从此文件读取"
        echo "密钥文件: ${KEY_FILE}"
        echo "=========================================="
    fi
else
    echo "[配置] 使用环境变量中的 MANAGEMENT_KEY"
fi

# 3. Remote Management Key (reuses MANAGEMENT_KEY for simplicity)
REMOTE_MANAGEMENT_KEY="$CPA_MANAGEMENT_KEY"
echo "[配置] REMOTE_MANAGEMENT_KEY 与 MANAGEMENT_KEY 相同"

# 5. Update config.yaml if secret-key is empty
if grep -q 'secret-key: ""' /CLIProxyAPI/config.yaml 2>/dev/null; then
    content=$(cat /CLIProxyAPI/config.yaml)
    content=$(echo "$content" | sed -e 's/allow-remote: false/allow-remote: true/' -e 's/secret-key: ""/secret-key: "'"${REMOTE_MANAGEMENT_KEY}"'"/')
    printf '%s\n' "$content" > /CLIProxyAPI/config.yaml
    echo "[配置] 已更新 config.yaml"
fi

# 5. Start supervisord
echo "[启动] supervisord..."
exec /usr/bin/supervisord -c /etc/supervisor/conf.d/supervisord.conf
