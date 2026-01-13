#!/bin/bash
# 查看路由器日志
# 用法: ./view_logs.sh [topology_name] [router_name]

TOPOLOGY_NAME=${1:-"topology1"}
ROUTER_NAME=${2:-""}
LOG_DIR="$TOPOLOGY_NAME/logs"

if [ ! -d "$LOG_DIR" ]; then
    echo "错误: 日志目录不存在: $LOG_DIR"
    exit 1
fi

if [ -z "$ROUTER_NAME" ]; then
    echo "查看拓扑 $TOPOLOGY_NAME 的所有路由器日志 (Ctrl+C 退出)"
    tail -f $LOG_DIR/*.log
elif [ "$ROUTER_NAME" == "list" ]; then
    echo "拓扑 $TOPOLOGY_NAME 可用的日志文件:"
    ls -la $LOG_DIR/*.log
else
    LOG_FILE="$LOG_DIR/$ROUTER_NAME.log"
    if [ -f "$LOG_FILE" ]; then
        echo "查看拓扑 $TOPOLOGY_NAME 路由器 $ROUTER_NAME 的日志 (Ctrl+C 退出)"
        tail -f "$LOG_FILE"
    else
        echo "错误: 日志文件不存在: $LOG_FILE"
        echo "可用的日志文件:"
        ls -la $LOG_DIR/*.log
    fi
fi
