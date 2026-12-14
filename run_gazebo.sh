#!/usr/bin/env bash
set -euo pipefail

HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
IMAGE="${TB3_IMAGE:-tb3-humble-gazebo:latest}"

: "${DISPLAY:?DISPLAY 未设置，请在图形桌面终端中运行}"

XAUTH="${XAUTHORITY:-$HOME/.Xauthority}"
if [ ! -r "$XAUTH" ]; then
    echo "无法读取 Xauthority: $XAUTH" >&2
    echo "请在图形桌面终端中运行，或先 export XAUTHORITY=..." >&2
    exit 1
fi

if ! docker image inspect "$IMAGE" >/dev/null 2>&1; then
    echo "首次运行：构建镜像 $IMAGE ..."
    docker build -t "$IMAGE" "$HERE"
fi

DOCKER_TTY=(-i)
if [ -t 0 ] && [ -t 1 ]; then
    DOCKER_TTY+=(-t)
fi

exec docker run --rm "${DOCKER_TTY[@]}" \
    --gpus all \
    --network host \
    --ipc host \
    -e DISPLAY \
    -e XAUTHORITY=/root/.Xauthority \
    -e TURTLEBOT3_MODEL="${TURTLEBOT3_MODEL:-waffle_pi}" \
    -e ROS_DOMAIN_ID="${ROS_DOMAIN_ID:-30}" \
    -e NVIDIA_DRIVER_CAPABILITIES=graphics,utility,compute \
    -e LIBGL_ALWAYS_SOFTWARE= \
    -e QT_X11_NO_MITSHM=1 \
    -e GAZEBO_MODEL_DATABASE_URI= \
    -v /tmp/.X11-unix:/tmp/.X11-unix:rw \
    -v "$XAUTH:/root/.Xauthority:ro" \
    -v "$HERE:/workspace" \
    -w /workspace \
    "$IMAGE" \
    ros2 launch /workspace/tb3_gazebo.launch.py "$@"
