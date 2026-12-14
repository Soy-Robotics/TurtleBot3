#!/usr/bin/env bash
set -euo pipefail

IMAGE="${TB3_ROS_IMAGE:-tb3-humble-gazebo:latest}"

if ! docker image inspect "$IMAGE" >/dev/null 2>&1; then
    echo "未找到 ROS 2 镜像 $IMAGE" >&2
    echo "请先在项目根目录执行 ./run_gazebo.sh 构建一次镜像，然后 Ctrl+C 退出 Gazebo。" >&2
    exit 1
fi

exec docker run --rm -it \
    --network host \
    -e ROS_DOMAIN_ID="${ROS_DOMAIN_ID:-30}" \
    -e RMW_IMPLEMENTATION="${RMW_IMPLEMENTATION:-rmw_fastrtps_cpp}" \
    -e TURTLEBOT3_MODEL=waffle_pi \
    "$IMAGE" \
    ros2 run turtlebot3_teleop teleop_keyboard
