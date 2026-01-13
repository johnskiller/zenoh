#!/bin/bash

# 提取linkstate信息并生成DOT文件
echo "提取topology2的linkstate信息..."

# 从输出文件中提取所有linkstate/routers信息
grep "linkstate/routers" linkstate_output.txt > linkstate_graphs.txt

# 选择第一个路由器的图形作为基础（例如a6）
sed -n '21,42p' linkstate_output.txt | sed "s/.*'graph {//graph {/" | sed "s/'}'//" > topology2_graph.dot

echo "拓扑图已保存到topology2_graph.dot"
echo "生成PNG图像..."

# 使用dot命令生成PNG图像
dot -Tpng topology2_graph.dot -o topology2_graph.png

echo "拓扑图已生成: topology2_graph.png"