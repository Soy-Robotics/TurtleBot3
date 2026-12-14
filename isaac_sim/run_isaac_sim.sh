#!/usr/bin/env bash
set -euo pipefail

HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "$HERE/.." && pwd)"
IMAGE="${TB3_ISAAC_IMAGE:-nvcr.io/nvidia/isaac-sim:4.5.0}"
CACHE_ROOT="${ISAAC_CACHE_DIR:-$HOME/.cache/isaac-sim}"

: "${DISPLAY:?DISPLAY 未设置，请在图形桌面终端中运行}"

XAUTH="${XAUTHORITY:-$HOME/.Xauthority}"
if [ ! -r "$XAUTH" ]; then
    echo "无法读取 Xauthority: $XAUTH" >&2
    echo "请在图形桌面终端中运行，或先 export XAUTHORITY=..." >&2
    exit 1
fi

if ! docker image inspect "$IMAGE" >/dev/null 2>&1; then
    echo "镜像不存在，正在拉取 $IMAGE（约 7 GB）..."
    docker pull "$IMAGE"
fi

for dir in kit ov pip glcache computecache logs data documents; do
    mkdir -p "$CACHE_ROOT/$dir"
done

DOCKER_TTY=(-i)
if [ -t 0 ] && [ -t 1 ]; then
    DOCKER_TTY+=(-t)
fi

exec docker run --rm "${DOCKER_TTY[@]}" \
    --name tb3-isaac-sim \
    --gpus all \
    --network host \
    --ipc host \
    --ulimit nofile=65536:65536 \
    -e ACCEPT_EULA=Y \
    -e PRIVACY_CONSENT=Y \
    -e DISPLAY \
    -e XAUTHORITY=/root/.Xauthority \
    -e PYTHONUNBUFFERED=1 \
    -e ROS_DISTRO=humble \
    -e ROS_DOMAIN_ID="${ROS_DOMAIN_ID:-30}" \
    -e RMW_IMPLEMENTATION="${RMW_IMPLEMENTATION:-rmw_fastrtps_cpp}" \
    -e NVIDIA_DRIVER_CAPABILITIES=all \
    -e QT_X11_NO_MITSHM=1 \
    -v /tmp/.X11-unix:/tmp/.X11-unix:rw \
    -v "$XAUTH:/root/.Xauthority:ro" \
    -v "$REPO_ROOT:/workspace" \
    -v "$CACHE_ROOT/kit:/isaac-sim/kit/cache:rw" \
    -v "$CACHE_ROOT/ov:/root/.cache/ov:rw" \
    -v "$CACHE_ROOT/pip:/root/.cache/pip:rw" \
    -v "$CACHE_ROOT/glcache:/root/.cache/nvidia/GLCache:rw" \
    -v "$CACHE_ROOT/computecache:/root/.nv/ComputeCache:rw" \
    -v "$CACHE_ROOT/logs:/root/.nvidia-omniverse/logs:rw" \
    -v "$CACHE_ROOT/data:/root/.local/share/ov/data:rw" \
    -v "$CACHE_ROOT/documents:/root/Documents:rw" \
    --entrypoint bash \
    "$IMAGE" \
    -lc 'export LD_LIBRARY_PATH=/isaac-sim/exts/isaacsim.ros2.bridge/humble/lib:$LD_LIBRARY_PATH; cd /isaac-sim && exec ./python.sh /workspace/isaac_sim/tb3_isaac_sim.py'
