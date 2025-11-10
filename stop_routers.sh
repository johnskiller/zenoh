#!/bin/bash
# 停止所有Zenoh路由器

echo "停止所有Zenoh路由器..."

# 通过PID文件停止进程
for pid_file in logs/*.pid; do
    if [ -f "$pid_file" ]; then
        pid=$(cat "$pid_file")
        router_name=$(basename "$pid_file" .pid)
        echo "停止路由器: $router_name (PID: $pid)"
        kill $pid 2>/dev/null || true
        rm -f "$pid_file"
    fi
done

# 额外确保所有zenohd进程停止
pkill -f "target/debug/zenohd -c r*.json5" 2>/dev/null || true
pkill -f "target/debug/zenohd -c j*.json5" 2>/dev/null || true

echo "所有路由器已停止"
