#!/bin/bash
# 查看路由器日志

if [ $# -eq 0 ]; then
    echo "查看所有路由器日志 (Ctrl+C 退出)"
    tail -f logs/*.log
elif [ "$1" == "list" ]; then
    echo "可用的日志文件:"
    ls -la logs/*.log
else
    echo "查看路由器 $1 的日志 (Ctrl+C 退出)"
    tail -f "logs/$1.log"
fi
