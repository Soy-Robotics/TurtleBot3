#!/usr/bin/env bash
set -euo pipefail

if ! docker ps --format '{{.Names}}' | grep -qx tb3-gazebo; then
    echo "Gazebo 容器未运行，请先在当前目录执行 ./run_gazebo.sh" >&2
    exit 1
fi

exec docker exec -it tb3-gazebo bash -lc \
    'source /opt/ros/humble/setup.bash; exec ros2 run turtlebot3_teleop teleop_keyboard'
