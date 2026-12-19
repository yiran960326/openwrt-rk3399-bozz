#!/bin/bash
# 把附加 feed 合并进 lede 源码并更新安装
set -e
cd openwrt
cat ../config/feeds-append.conf >> feeds.conf.default
./scripts/feeds update -a
./scripts/feeds install -a
echo "===== feeds installed ====="
./scripts/feeds list -r passwall2 || true
