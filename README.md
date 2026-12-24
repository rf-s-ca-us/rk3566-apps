# rk3566-apps

RK3566（LubanCat1-BTB）自研用户态应用与树外内核驱动源码仓。与系统打包仓 `yocto-rk3566` 解耦：

- **容器应用**（如 `apps/vision-station/`）独立构建 OCI 镜像并经板上 Podman Quadlet 运行期启停，不进入 Yocto 镜像；
- **原生应用与驱动**（`apps/meetup-demo/`、`drivers/gimbal-pwm/`）由 `yocto-rk3566` 配方通过 `git://` + 固定 `SRCREV` 拉取编译。

本仓为**公开仓**，严禁提交密钥、`.env`、第三方原理图/引脚表或模型二进制产物。

## 目录与许可

| 路径 | 内容 | 许可 |
|---|---|---|
| `apps/vision-station/` | RK3566 NPU 视觉小站（Python 服务、`Containerfile`、Quadlet 样例与模型转换脚本） | MIT |
| `apps/meetup-demo/` | 7 寸 MIPI 屏直刷 `/dev/fb0` HUD（`meetup-display`）与真实 RAUC 升级 CLI（`meetup-ota`） | MIT & Apache-2.0（见目录内 `LICENSE`） |
| `drivers/gimbal-pwm/` | J35 PWM12/PWM13 二轴云台字符设备驱动源码（`/dev/gimbal`） | GPL-2.0-only（见 `LICENSES/GPL-2.0-only.txt`） |

## Host 自测

```sh
# 1. meetup-demo
make -C apps/meetup-demo check && make -C apps/meetup-demo clean
sh apps/meetup-demo/tests/test-meetup-ota.sh

# 2. vision-station
python3 apps/vision-station/tests/test_events.py
python3 apps/vision-station/tests/smoke_server.py
python3 apps/vision-station/tests/test_postprocess.py   # 需要 numpy
```

## 变更同步约定

修改 `apps/meetup-demo/` 或 `drivers/gimbal-pwm/` 并推送后，在 `yocto-rk3566` 中更新对应配方的 `SRCREV` 即可触发 CI 构建与 OTA 打包；`apps/vision-station/` 独立打包容器镜像并部署到板上 `/etc/containers/systemd/`。
