#!/bin/bash
# 写入目标架构与定制选包，生成 defconfig
set -e
cd openwrt

cat >> .config <<'EOF'
CONFIG_TARGET_armvirt=y
CONFIG_TARGET_armvirt_64=y
CONFIG_TARGET_armvirt_64_DEVICE_generic=y
EOF

cat ../config/diy.config >> .config

make defconfig
echo "===== .config target / proxy packages ====="
grep -E 'TARGET_armvirt|passwall2|ssr-plus|openclash|sing-box|xray-core|geodata' .config || true
