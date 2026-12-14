#!/usr/bin/env python3
"""Open the official Isaac Sim TurtleBot3 ROS 2 sample scene.

Tested with Isaac Sim 4.5.0. The sample contains a TurtleBot3 Burger,
a simple room, and the ROS 2 Action Graphs used by the Isaac Sim
TurtleBot tutorials (clock, cmd_vel, tf, odom, lidar and camera).
"""

from isaacsim import SimulationApp

simulation_app = SimulationApp({
    "headless": False,
    "width": 1600,
    "height": 900,
    # Isaac Sim 4.5 misreads Vulkan driver versions above 535.255.
    # The host driver (535.261.03) is otherwise supported.
    "extra_args": ["--/rtx/verifyDriverVersion/enabled=false"],
})

import omni.timeline
import omni.usd
from omni.isaac.core.utils.extensions import enable_extension
from omni.isaac.core.utils.nucleus import get_assets_root_path
from omni.isaac.core.utils.stage import is_stage_loading
from omni.isaac.core.utils.viewports import set_camera_view

ROS_DOMAIN_ID = 30
SAMPLE_PATH = "/Isaac/Samples/ROS2/Scenario/turtlebot_tutorial.usd"


def main():
    enable_extension("isaacsim.ros2.bridge")
    simulation_app.update()

    assets_root = get_assets_root_path()
    if not assets_root:
        raise RuntimeError("Unable to locate the Isaac Sim asset root")

    usd_path = assets_root + SAMPLE_PATH
    print(f"Opening Isaac Sim sample: {usd_path}")
    if not omni.usd.get_context().open_stage(usd_path):
        raise RuntimeError(f"Failed to open stage: {usd_path}")

    while is_stage_loading():
        simulation_app.update()

    # Keep the ROS 2 bridge on the same domain as the rest of the project.
    stage = omni.usd.get_context().get_stage()
    for prim in stage.Traverse():
        if prim.GetTypeName() != "OmniGraphNode":
            continue
        use_env = prim.GetAttribute("inputs:useDomainIDEnvVar")
        if use_env:
            use_env.Set(True)
        domain = prim.GetAttribute("inputs:domain_id")
        if domain:
            domain.Set(ROS_DOMAIN_ID)

    set_camera_view(eye=[3.0, 3.0, 2.5], target=[0.0, 0.0, 0.3])

    # Give the sample's Action Graphs time to initialize before starting playback.
    for _ in range(30):
        simulation_app.update()

    timeline = omni.timeline.get_timeline_interface()
    timeline.play()
    for _ in range(5):
        simulation_app.update()

    print(f"Timeline playing: {timeline.is_playing()}", flush=True)
    print("Isaac Sim TurtleBot3 ready. Press Ctrl+C here to stop.", flush=True)
    print(f"ROS_DOMAIN_ID={ROS_DOMAIN_ID}; topic /cmd_vel should be available.", flush=True)

    while simulation_app.is_running():
        if not timeline.is_playing():
            timeline.play()
        simulation_app.update()

    simulation_app.close()


if __name__ == "__main__":
    main()
