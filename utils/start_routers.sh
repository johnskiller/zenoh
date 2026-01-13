#!/bin/bash

# 启动10个Zenoh路由器的脚本 - 后台运行模式
# 每个router独立运行，日志输出到对应文件
# 用法: ./start_routers.sh [topology_name]
# 默认使用topology1

# Zenohd可执行文件路径
ZENOHD_EXECUTABLE="./target/debug/zenohd"

# 检查zenohd可执行文件是否存在
if [ ! -f "$ZENOHD_EXECUTABLE" ]; then
    echo "错误: 找不到zenohd可执行文件: $ZENOHD_EXECUTABLE"
    echo "请先编译项目: cargo build --manifest-path zenohd/Cargo.toml"
    exit 1
fi

# 获取拓扑名称参数
TOPOLOGY_NAME=${1:-"topology2"}

# 检查拓扑目录是否存在
if [ ! -d "$TOPOLOGY_NAME" ]; then
    echo "错误: 拓扑目录不存在: $TOPOLOGY_NAME"
    echo "可用的拓扑目录:"
    for dir in topology*/; do
        if [ -d "$dir" ]; then
            echo "  - $dir"
        fi
    done
    exit 1
fi

# 配置文件列表
CONFIGS=("r1.json5" "r2.json5" "r3.json5" "r4.json5" "r5.json5" "r6.json5" "r7.json5" "r8.json5" "r9.json5" "r10.json5")

# 日志文件目录
LOG_DIR="$TOPOLOGY_NAME/logs"

# 创建日志目录
mkdir -p "$LOG_DIR"

echo "启动10个Zenoh路由器..."
echo "使用拓扑: $TOPOLOGY_NAME"
echo "使用可执行文件: $ZENOHD_EXECUTABLE"
echo "日志文件将保存在: $LOG_DIR/"
echo ""

# 清理之前运行的进程
echo "清理之前的进程..."
for i in {1..10}; do
    pkill -f "zenohd -c.*r$i.json5" 2>/dev/null || true
done

# 等待进程完全停止
sleep 2

# 启动每个路由器
export RUST_LOG=debug
for i in {0..9}; do
    CONFIG="${CONFIGS[$i]}"
    CONFIG_PATH="$TOPOLOGY_NAME/$CONFIG"
    LOG_FILE="$LOG_DIR/${CONFIG%.json5}.log"
    PID_FILE="$LOG_DIR/${CONFIG%.json5}.pid"
    
    # 检查配置文件是否存在
    if [ ! -f "$CONFIG_PATH" ]; then
        echo "✗ 配置文件不存在: $CONFIG_PATH"
        continue
    fi
    
    echo "启动路由器: $CONFIG (端口: $((7447 + i)))"
    echo "配置文件: $CONFIG_PATH"
    echo "日志文件: $LOG_FILE"
    echo "进程ID文件: $PID_FILE"
    
    # 后台启动路由器，输出日志和错误到文件，保存PID
    nohup "$ZENOHD_EXECUTABLE" -c "$CONFIG_PATH" > "$LOG_FILE" 2>&1 &
    echo $! > "$PID_FILE"
    
    # 等待一小段时间确保进程启动
    sleep 1
    
    # 检查进程是否成功启动
    if [ -f "$PID_FILE" ]; then
        PID=$(cat "$PID_FILE")
        if ps -p $PID > /dev/null 2>&1; then
            echo "✓ 路由器 $CONFIG 启动成功 (PID: $PID)"
        else
            echo "✗ 路由器 $CONFIG 启动失败"
        fi
    else
        echo "✗ 路由器 $CONFIG 启动失败"
    fi
    echo ""
done

echo "所有路由器启动完成！"
echo ""
echo "实用命令："
echo "查看所有日志: tail -f $LOG_DIR/*.log"
echo "查看特定路由器日志: tail -f $LOG_DIR/r1.log"
echo "查看所有进程状态: ps aux | grep zenohd"
echo ""
echo "停止脚本示例: ./stop_routers.sh $TOPOLOGY_NAME"

# 创建对应的停止脚本
cat > stop_routers.sh << EOF
#!/bin/bash
# 停止所有Zenoh路由器
# 用法: ./stop_routers.sh [topology_name]

TOPOLOGY_NAME=\${1:-"topology1"}
LOG_DIR="\$TOPOLOGY_NAME/logs"

echo "停止拓扑 \$TOPOLOGY_NAME 的所有Zenoh路由器..."

# 通过PID文件停止进程
for pid_file in \$LOG_DIR/*.pid; do
    if [ -f "\$pid_file" ]; then
        pid=\$(cat "\$pid_file")
        router_name=\$(basename "\$pid_file" .pid)
        echo "停止路由器: \$router_name (PID: \$pid)"
        kill \$pid 2>/dev/null || true
        rm -f "\$pid_file"
    fi
done

# 额外确保所有zenohd进程停止
pkill -f "target/debug/zenohd -c.*r*.json5" 2>/dev/null || true

echo "拓扑 \$TOPOLOGY_NAME 的所有路由器已停止"
EOF

chmod +x stop_routers.sh

# 创建查看日志的脚本
cat > view_logs.sh << EOF
#!/bin/bash
# 查看路由器日志
# 用法: ./view_logs.sh [topology_name] [router_name]

TOPOLOGY_NAME=\${1:-"topology1"}
ROUTER_NAME=\${2:-""}
LOG_DIR="\$TOPOLOGY_NAME/logs"

if [ ! -d "\$LOG_DIR" ]; then
    echo "错误: 日志目录不存在: \$LOG_DIR"
    exit 1
fi

if [ -z "\$ROUTER_NAME" ]; then
    echo "查看拓扑 \$TOPOLOGY_NAME 的所有路由器日志 (Ctrl+C 退出)"
    tail -f \$LOG_DIR/*.log
elif [ "\$ROUTER_NAME" == "list" ]; then
    echo "拓扑 \$TOPOLOGY_NAME 可用的日志文件:"
    ls -la \$LOG_DIR/*.log
else
    LOG_FILE="\$LOG_DIR/\$ROUTER_NAME.log"
    if [ -f "\$LOG_FILE" ]; then
        echo "查看拓扑 \$TOPOLOGY_NAME 路由器 \$ROUTER_NAME 的日志 (Ctrl+C 退出)"
        tail -f "\$LOG_FILE"
    else
        echo "错误: 日志文件不存在: \$LOG_FILE"
        echo "可用的日志文件:"
        ls -la \$LOG_DIR/*.log
    fi
fi
EOF

chmod +x view_logs.sh

echo "已创建辅助脚本:"
echo "  - stop_routers.sh: 停止所有路由器"
echo "  - view_logs.sh: 查看日志文件"
echo ""
echo "快速开始:"
echo "  查看所有日志: ./view_logs.sh $TOPOLOGY_NAME"
echo "  查看特定路由器日志: ./view_logs.sh $TOPOLOGY_NAME r1"
echo "  停止所有路由器: ./stop_routers.sh $TOPOLOGY_NAME"
echo ""
echo "拓扑信息:"
if [ -f "$TOPOLOGY_NAME/zenoh_router_topology.png" ]; then
    echo "  拓扑图: $TOPOLOGY_NAME/zenoh_router_topology.png"
fi
if [ -f "$TOPOLOGY_NAME/zenoh_router_topology.svg" ]; then
    echo "  拓扑图(SVG): $TOPOLOGY_NAME/zenoh_router_topology.svg"
fi