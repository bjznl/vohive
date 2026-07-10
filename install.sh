#!/bin/bash

set -e

ROOT_DIR="/opt/vohive"
INSTALL_DIR="${ROOT_DIR}/bin"
CONFIG_DIR="${ROOT_DIR}/config"
DATA_DIR="${ROOT_DIR}/data"
LOG_DIR="${ROOT_DIR}/logs"

BIN_PATH="${INSTALL_DIR}/vohive"

TMP_DIR=$(mktemp -d)

cleanup() {
    rm -rf "${TMP_DIR}"
}
trap cleanup EXIT


check_root() {
    if [ "$(id -u)" != "0" ]; then
        echo "请使用 root 或 sudo 执行"
        exit 1
    fi
}


detect_arch() {
    case "$(uname -m)" in
        x86_64|amd64)
            echo "amd64"
            ;;
        aarch64|arm64)
            echo "arm64"
            ;;
        armv7|armv7l)
            echo "armv7"
            ;;
        *)
            echo "不支持架构: $(uname -m)"
            exit 1
            ;;
    esac
}


download_binary() {

    ARCH=$(detect_arch)

    case "${ARCH}" in

        amd64)
            URL="https://github.com/user-attachments/files/29625802/vohive.zip"
            FILE="${TMP_DIR}/vohive.zip"

            echo "下载 x86_64 版本"

            curl -L "${URL}" -o "${FILE}"

            unzip -o "${FILE}" -d "${TMP_DIR}/extract"

            BINARY=$(find "${TMP_DIR}/extract" -type f -name "vohive" | head -n 1)

            if [ -z "${BINARY}" ]; then
                echo "zip 中未找到 vohive 文件"
                exit 1
            fi

            cp "${BINARY}" "${TMP_DIR}/vohive"

            ;;

        arm64)

            URL="https://github.com/bjznl/vohive/releases/download/v1.5.5/vohive_v1.5.4_linux_arm64"

            echo "下载 ARM64 版本"

            curl -L "${URL}" -o "${TMP_DIR}/vohive"

            ;;


        armv7)

            URL="https://github.com/bjznl/vohive/releases/download/v1.5.5/vohive_v1.5.5_linux_armv7"

            echo "下载 ARMv7 版本"

            curl -L "${URL}" -o "${TMP_DIR}/vohive"

            ;;

    esac
}


install_file() {

    mkdir -p \
        "${INSTALL_DIR}" \
        "${CONFIG_DIR}" \
        "${DATA_DIR}" \
        "${LOG_DIR}"


    if [ -f "${BIN_PATH}" ]; then
        echo "备份旧版本"

        cp -f \
        "${BIN_PATH}" \
        "${BIN_PATH}.bak"
    fi


    install -m 0755 \
        "${TMP_DIR}/vohive" \
        "${BIN_PATH}"

}


create_config() {

    if [ ! -f "${CONFIG_DIR}/config.yaml" ]; then

        cat > "${CONFIG_DIR}/config.yaml" <<EOF
server:
  port: ":7575"

web:
  username: "admin"
  password: "admin"
EOF

    fi

}


create_service() {

cat > /etc/systemd/system/vohive.service <<EOF
[Unit]
Description=VoHive Service
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=root
WorkingDirectory=${ROOT_DIR}
ExecStart=${BIN_PATH} -c ${CONFIG_DIR}/config.yaml
Restart=always
RestartSec=3
LimitNOFILE=1048576

[Install]
WantedBy=multi-user.target
EOF


systemctl daemon-reload
systemctl enable vohive
systemctl restart vohive

}


main(){

check_root

echo "创建目录"
mkdir -p "${ROOT_DIR}"

download_binary

install_file

create_config

create_service


echo
echo "安装完成"
echo "程序:"
echo "${BIN_PATH}"

echo
echo "状态:"
systemctl status vohive --no-pager

echo
echo "访问:"
echo "http://$(hostname -I | awk '{print $1}'):7575"

}


main
