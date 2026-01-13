#!/bin/bash

# 使用z_get获取linkstate信息
echo "获取linkstate信息..."
# 尝试不同的选择器
cargo run --example z_get -- -e tcp/127.0.0.1:7447 -s "@/**/router/**" -t ALL > linkstate_output.txt 2>&1

# 检查是否成功获取数据
if [ $? -ne 0 ]; then
    echo "获取linkstate失败"
    exit 1
fi

echo "linkstate信息已保存到linkstate_output.txt"