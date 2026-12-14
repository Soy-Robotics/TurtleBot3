# TurtleBot3 Waffle Pi Gazebo 仿真

基于 **ROS 2 Humble + Gazebo Classic 11 + Docker** 的 TurtleBot3 Waffle Pi 仿真环境。本机无需安装 ROS 2，所有依赖都封装在容器里，并支持 NVIDIA GPU 直通和 X11 图形显示。

## 功能

- TurtleBot3 Waffle Pi 模型与 `turtlebot3_world` 场景
- Gazebo Classic 11 图形界面
- 通过 NVIDIA Container Toolkit 使用 GPU 渲染
- 键盘遥控、里程计、IMU、激光雷达和相机数据
- 首次运行自动构建镜像
- 针对 Gazebo 世界加载较慢的情况，增加 spawn 超时时间
- 兼容无音频设备的容器环境（ALSA 警告可忽略）

## 目录结构

```text
.
├── Dockerfile                 # ROS 2 Humble + Gazebo + TurtleBot3 镜像
├── run_gazebo.sh              # 启动 Gazebo 仿真
├── run_teleop.sh              # 在新终端中启动键盘遥控
├── tb3_gazebo.launch.py       # 自定义 launch：模型路径和 spawn 超时
└── README.md
```

## 环境要求

- Linux 桌面环境（X11），本项目在 Ubuntu 20.04 上测试
- Docker Engine，当前用户有权限执行 `docker` 命令
- NVIDIA 驱动
- NVIDIA Container Toolkit（GPU 直通）
- 约 4 GB 磁盘空间用于镜像

可选：如果没有 NVIDIA GPU，删除 `run_gazebo.sh` 中的 `--gpus all` 和 `NVIDIA_DRIVER_CAPABILITIES`，容器会回退到软件渲染，但帧率会明显降低。

## 快速开始

```bash
git clone https://github.com/Soy-Robotics/TurtleBot3.git
cd TurtleBot3
./run_gazebo.sh
```

首次启动会自动构建镜像，随后打开 Gazebo 窗口并生成 TurtleBot3 Waffle Pi。脚本会保持前台运行，按 `Ctrl+C` 停止。

另开一个终端进行键盘遥控：

```bash
cd TurtleBot3
./run_teleop.sh
```

| 按键 | 动作 |
| --- | --- |
| `w` / `x` | 提高 / 降低线速度 |
| `a` / `d` | 增加向左 / 向右的角速度 |
| 空格或 `s` | 立即停车 |
| `Ctrl+C` | 退出遥控 |

> 松开方向键后，TurtleBot3 会继续执行上一次速度。停车请按空格，不要只关闭终端。

停止仿真：

```bash
docker rm -f tb3-gazebo
```

## GPU 配置

检查宿主机 GPU：

```bash
nvidia-smi
```

安装并配置 NVIDIA Container Toolkit：

```bash
sudo apt-get update
sudo apt-get install -y nvidia-container-toolkit
sudo nvidia-ctk runtime configure --runtime=docker
sudo systemctl restart docker
```

验证 Docker GPU 直通：

```bash
docker run --rm --gpus all \
  -e NVIDIA_DRIVER_CAPABILITIES=graphics,utility,compute \
  tb3-humble-gazebo:latest \
  nvidia-smi
```

在 Gazebo 容器内检查实际 OpenGL 渲染器：

```bash
docker exec tb3-gazebo bash -lc \
  'glxinfo -B | grep "OpenGL renderer"'
```

正常输出应类似：

```text
OpenGL renderer string: NVIDIA GeForce RTX 3060 Ti/PCIe/SSE2
```

如果显示 `llvmpipe`，说明仍在用软件渲染，请检查 NVIDIA runtime 和 `NVIDIA_DRIVER_CAPABILITIES`。

## 常用话题

| 话题 | 类型 | 说明 |
| --- | --- | --- |
| `/cmd_vel` | `geometry_msgs/msg/Twist` | 速度控制 |
| `/odom` | `nav_msgs/msg/Odometry` | 轮式里程计 |
| `/scan` | `sensor_msgs/msg/LaserScan` | 激光雷达 |
| `/imu` | `sensor_msgs/msg/Imu` | IMU |
| `/camera/image_raw` | `sensor_msgs/msg/Image` | 相机图像 |
| `/joint_states` | `sensor_msgs/msg/JointState` | 关节状态 |
| `/tf`, `/tf_static` | `tf2_msgs/msg/TFMessage` | 坐标变换 |

检查数据：

```bash
docker exec tb3-gazebo bash -lc \
  'source /opt/ros/humble/setup.bash; timeout 8 ros2 topic echo /scan sensor_msgs/msg/LaserScan --once --field header'
```

## 实现说明

### Docker

- 基础镜像：`ros:humble-ros-base`
- 安装：
  - `ros-humble-gazebo-ros-pkgs`
  - `ros-humble-turtlebot3`
  - `ros-humble-turtlebot3-gazebo`
  - `mesa-utils`、`libgl1-mesa-dri`
- 使用 `--network host` 方便 ROS 2 DDS 通信
- 使用 `--ipc host` 提供 Gazebo 所需的共享内存
- 使用 `--gpus all` 和 `NVIDIA_DRIVER_CAPABILITIES=graphics,utility,compute` 启用 GPU
- 挂载 `/tmp/.X11-unix` 和 `Xauthority`，把 Gazebo 窗口显示到宿主机桌面

### 自定义 launch

`tb3_gazebo.launch.py` 在上游 `turtlebot3_world.launch.py` 基础上做了两处调整：

1. 将 `spawn_entity.py` 的等待超时从 30 秒增加到 120 秒，避免世界加载完成后 spawn 进程已经退出。
2. 设置 `GAZEBO_MODEL_PATH`，同时包含 TurtleBot3 模型和 Gazebo 自带的 `ground_plane`、`sun` 模型。

`run_gazebo.sh` 还会设置 `GAZEBO_MODEL_DATABASE_URI=`，避免启动时访问在线模型数据库；本项目所需模型都已包含在容器中。

## 故障排查

### `Cannot open display`

请从图形桌面的终端运行，不要通过 cron、systemd 或没有 X11 转发的 SSH 会话启动。确认：

```bash
echo "$DISPLAY"
echo "$XAUTHORITY"
```

### `could not select device driver "" with capabilities: [[gpu]]`

NVIDIA Container Toolkit 未安装或 Docker 未重启：

```bash
sudo nvidia-ctk runtime configure --runtime=docker
sudo systemctl restart docker
```

### `Service /spawn_entity unavailable`

通常是因为 Gazebo 世界加载时间超过了 spawn 超时。本项目已使用 120 秒超时；如果仍然出现，请检查容器日志：

```bash
docker logs --tail 100 tb3-gazebo
```

### `Address already in use`

已有 Gazebo 实例在运行：

```bash
docker rm -f tb3-gazebo
```

### ALSA / 音频警告

容器内没有音频设备，Gazebo 会打印 ALSA 和 OpenAL 警告并自动禁用音频，不影响仿真。

## 测试环境

- 宿主机：Ubuntu 20.04.6 LTS，内核 5.15
- GPU：NVIDIA GeForce RTX 3060 Ti，驱动 535.261.03
- Docker + NVIDIA Container Toolkit 1.19
- 容器：ROS 2 Humble，Gazebo Classic 11.10.2，TurtleBot3 2.3.x

## 相关项目

- [ROBOTIS TurtleBot3](https://github.com/ROBOTIS-GIT/turtlebot3)
- [TurtleBot3 Simulations](https://github.com/ROBOTIS-GIT/turtlebot3_simulations)
- [gazebo_ros_pkgs](https://github.com/ros-simulation/gazebo_ros_pkgs)
- [NVIDIA Container Toolkit](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/)

TurtleBot3、ROS 2、Gazebo 等第三方组件遵循其各自的开源许可证。
