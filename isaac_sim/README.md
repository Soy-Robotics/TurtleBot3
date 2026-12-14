# TurtleBot3 NVIDIA Isaac Sim 仿真

本目录使用 NVIDIA Isaac Sim 4.5 官方 TurtleBot3 示例场景：

```text
Isaac/Samples/ROS2/Scenario/turtlebot_tutorial.usd
```

场景包含 TurtleBot3 Burger、简单房间，以及 Isaac Sim 官方教程配套的 ROS 2 Action Graph（时钟、`/cmd_vel`、TF、里程计、激光雷达和相机）。

> 注意：Isaac Sim 官方资产库提供的是 **TurtleBot3 Burger**；Gazebo 仿真使用 Waffle Pi。两者的轮距、轮径和最大速度不同。

## 文件

```text
isaac_sim/
├── run_isaac_sim.sh    # 启动 Isaac Sim 容器并打开示例场景
├── run_teleop.sh       # 在另一个容器中启动键盘遥控
├── tb3_isaac_sim.py    # 打开官方示例、设置 ROS 域并自动 Play
└── README.md
```

## 环境要求

- NVIDIA RTX GPU
- NVIDIA 驱动 535 或更高
- Docker + NVIDIA Container Toolkit
- 图形桌面（X11）
- 约 20 GB 可用磁盘空间（镜像 + 资产缓存）
- 首次运行需要联网下载 Isaac Sim 官方场景资产

本项目在 Ubuntu 20.04 主机、RTX 3060 Ti、驱动 535.261.03 上验证。

## 启动

在项目根目录执行：

```bash
./isaac_sim/run_isaac_sim.sh
```

首次运行会：

1. 检查并拉取 `nvcr.io/nvidia/isaac-sim:4.5.0`（约 7 GB）
2. 启动带 GPU 和 X11 的容器
3. 打开官方 TurtleBot3 场景
4. 自动开始仿真

如果窗口打开后没有自动播放，按一次 **Play**。

## 键盘遥控

另开终端：

```bash
./isaac_sim/run_teleop.sh
```

| 按键 | 动作 |
| --- | --- |
| `w` / `x` | 提高 / 降低线速度 |
| `a` / `d` | 增加向左 / 向右的角速度 |
| 空格或 `s` | 立即停车 |
| `Ctrl+C` | 退出遥控 |

`run_teleop.sh` 使用 Gazebo 仿真已经构建好的 `tb3-humble-gazebo` 镜像作为 ROS 2 客户端。如果该镜像不存在，先在项目根目录执行一次 `./run_gazebo.sh` 构建镜像，然后 `Ctrl+C` 退出 Gazebo。

也可以直接用 ROS 2 命令测试：

```bash
docker run --rm -it --network host \
  -e ROS_DOMAIN_ID=30 \
  -e RMW_IMPLEMENTATION=rmw_fastrtps_cpp \
  tb3-humble-gazebo:latest \
  bash -lc 'source /opt/ros/humble/setup.bash; ros2 topic pub /cmd_vel geometry_msgs/msg/Twist "{linear: {x: 0.1}, angular: {z: 0.0}}"'
```

## ROS 2 通信

Isaac Sim、Gazebo 和遥控容器使用相同配置：

- `ROS_DOMAIN_ID=30`
- `RMW_IMPLEMENTATION=rmw_fastrtps_cpp`

`tb3_isaac_sim.py` 会在打开场景后，把场景内所有 ROS 2 Context 节点切换到该 Domain。

常用话题：

| 话题 | 说明 |
| --- | --- |
| `/clock` | 仿真时间 |
| `/cmd_vel` | 速度控制 |
| `/odom` | 里程计 |
| `/scan` | 激光雷达 |
| `/tf` | 坐标变换 |
| 相机话题 | `camera_1`、`camera_2` 的 RGB/深度 |

官方场景会注册上述话题。本机实测 `/cmd_vel` 可以驱动机器人；其他话题的实际发布状态以 `ros2 topic list` 和 `ros2 topic echo` 为准。

检查话题：

```bash
docker run --rm --network host \
  -e ROS_DOMAIN_ID=30 \
  -e RMW_IMPLEMENTATION=rmw_fastrtps_cpp \
  tb3-humble-gazebo:latest \
  bash -lc 'source /opt/ros/humble/setup.bash; ros2 topic list'
```

## 缓存

Isaac Sim 缓存默认放在：

```text
~/.cache/isaac-sim/
```

可以通过 `ISAAC_CACHE_DIR` 指定其他目录：

```bash
ISAAC_CACHE_DIR=/data/isaac-cache ./isaac_sim/run_isaac_sim.sh
```

## 停止

在 `run_isaac_sim.sh` 所在终端按 `Ctrl+C`。容器使用 `--rm`，退出后自动删除。

如果终端已经关闭，可以手动停止：

```bash
docker rm -f tb3-isaac-sim
```

## 已知兼容性

- **NVIDIA 驱动大于 535.255**：Isaac Sim 4.5 会通过 Vulkan 误读驱动版本。`tb3_isaac_sim.py` 已加入 `--/rtx/verifyDriverVersion/enabled=false`。
- **文件描述符限制**：Isaac Sim 需要至少 2450 个文件描述符，`run_isaac_sim.sh` 使用 `--ulimit nofile=65536:65536`。
- **ROS 2 Bridge**：容器内需要 `ROS_DISTRO=humble`，并把 `/isaac-sim/exts/isaacsim.ros2.bridge/humble/lib` 加入 `LD_LIBRARY_PATH`；启动脚本已处理。
- **ROS 2 Context Domain**：`tb3_isaac_sim.py` 会把场景中的 Context 切换到 `ROS_DOMAIN_ID=30`。

## 故障排查

### `could not select device driver "" with capabilities: [[gpu]]`

NVIDIA Container Toolkit 未配置：

```bash
sudo nvidia-ctk runtime configure --runtime=docker
sudo systemctl restart docker
```

### `Cannot open display` / `Failed to create GL context`

请从图形桌面终端运行，并确认：

```bash
echo "$DISPLAY"
echo "$XAUTHORITY"
```

### 首次启动很慢

首次需要下载 Isaac Sim 官方场景、材质和缓存资产，之后会明显加快。

### 画面卡顿

确认容器内使用 NVIDIA 渲染：

```bash
docker exec tb3-isaac-sim nvidia-smi
```

Isaac Sim 对显存和驱动要求较高。RTX 3060 Ti 8 GB 可以运行官方 TurtleBot3 示例，但不要同时叠加过多相机或大场景。

### `Address already in use`

已有 Isaac Sim 容器在运行：

```bash
docker rm -f tb3-isaac-sim
```

## 与 Gazebo 仿真的区别

| 项目 | Gazebo Classic | Isaac Sim |
| --- | --- | --- |
| 机器人 | TurtleBot3 Waffle Pi | 官方 TurtleBot3 Burger |
| 渲染 | Gazebo/OGRE | NVIDIA RTX |
| ROS 2 桥接 | gazebo_ros | Isaac Sim ROS 2 Bridge |
| 启动 | `./run_gazebo.sh` | `./isaac_sim/run_isaac_sim.sh` |

Isaac Sim 更适合验证 RTX 传感器、高质量渲染和 NVIDIA 生态；日常底盘逻辑和 Nav2 调试仍可使用 Gazebo。
