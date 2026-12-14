FROM ros:humble-ros-base

ENV DEBIAN_FRONTEND=noninteractive \
    TURTLEBOT3_MODEL=waffle_pi

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ros-humble-gazebo-ros-pkgs \
        ros-humble-turtlebot3 \
        ros-humble-turtlebot3-gazebo \
        mesa-utils \
        libgl1-mesa-dri \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /workspace

CMD ["bash"]
