# ESP32 音乐控制器（Music Assistant / Roon）

基于 **Waveshare ESP32-S3-Touch-AMOLED-2.16**（480×480 AMOLED）的桌面音乐控制器固件与资料。

- 框架：ESP-IDF + LVGL 9
- 控制对象：Music Assistant（HTTP API，端口 8095）、Roon（Core WebSocket，端口 9330）
- 当前固件：`firmware/music_ctrl_esp32s3.bin`（2026-11-22 构建，约 7.7 MB）

## 目录

| 路径 | 内容 |
|---|---|
| `firmware/` | 固件产物与烧录所需文件（bootloader、分区表、ESP-SR 模型） |
| `docs/使用说明-ESP32音乐控制器.md` | 使用说明（Markdown，含功能、手势、面板、系统行为） |
| `docs/ESP32音乐控制器-使用说明.pdf` | 使用说明（PDF） |
| `docs/ESP32音乐控制器-产品说明.pdf` | 产品说明（PDF） |
| `docs/产品规格-音乐播放控制器-v1.0.md` | 可执行产品规格 |
| `docs/固件架构与实施计划-v1.md` | 固件架构与实施计划 |
| `docs/UI设计定稿-2026-11-17.md` | UI 设计定稿 |
| `docs/规格落位表-2026-11-14.md` | 规格落位表 |
| `docs/开发环境说明.md` | 开发环境说明 |
| `docs/官方文档学习笔记-ESP32-S3-Touch-AMOLED-2.16.md` | 开发板官方资料学习笔记 |
| `docs/ESP32-S3开发资源与技能清单.md` | 开发资源与技能清单 |
| `docs/T-11-ROON接入前置取证-2026-11-14.md` | Roon 接入取证记录 |
| `docs/实现提示词-ESP32音乐控制器-接入小智控MA.md` | 小智语音接入 Music Assistant 的实现提示词 |
| `docs/进度存档/` | 阶段进度存档（2026-11-13 / 11-15 / 11-16） |
| `docs/重建Obsidian链接.ps1` | 文档库链接重建脚本 |
| `assets/esp32-ui/` | UI 效果图与流程图 |
| `assets/ckui/` | UI 参考截图 |

## 固件烧录

固件按 **16 MB Flash** 布局构建，四个文件写入偏移如下：

| 文件 | 偏移 | 说明 |
|---|---|---|
| `firmware/bootloader.bin` | `0x0` | 引导程序 |
| `firmware/partition-table.bin` | `0x8000` | 分区表 |
| `firmware/music_ctrl_esp32s3.bin` | `0x10000` | 应用固件 |
| `firmware/srmodels.bin` | `0xA10000` | ESP-SR 唤醒词模型 |

烧录参数与 `firmware/partitions.csv` 一致（flash mode `dio`、size `16MB`、freq `80m`）。以 ESP-IDF 环境里的 esptool 为例：

```bash
esptool.py --chip esp32s3 -p COM9 -b 460800 write_flash \
  --flash_mode dio --flash_size 16MB --flash_freq 80m \
  0x0 firmware/bootloader.bin \
  0x8000 firmware/partition-table.bin \
  0x10000 firmware/music_ctrl_esp32s3.bin \
  0xA10000 firmware/srmodels.bin
```

> 串口号按实际连接修改（原开发机为 COM9）。分区表里 nvs 段位于 `0x9000`，只刷写上面四个文件不会清掉设备已保存的 Wi-Fi 与 MA/Roon 配置。

## 首次使用

1. 上电后设备无 Wi-Fi 凭据时自动进入配网模式：热点名 `MusicCtrl-XXXX`（XXXX 为 MAC 后两字节），密码 `musicctrl`。
2. 手机连接热点，访问 `http://192.168.4.1/`（或扫屏幕二维码），选择 Wi-Fi 并填写密码，保存后设备自动重启联网。
3. 其余参数（MA 地址、Roon Core 地址等）在设备设置页或配网页填写。详细操作、手势、面板说明见 `docs/使用说明-ESP32音乐控制器.md`。

## 说明

- 本仓库包含固件产物、文档与 UI 素材，不包含固件源码工程。
- Wi-Fi、Music Assistant、Roon 等凭据不写入固件，通过设备配网页写入设备 NVS。
- 公开前已对文档中的 Wi-Fi 密码与 Roon token 做脱敏处理；文档里的局域网 IP 为原开发环境地址，仅供参考。
- 使用说明文档最后更新于 2026-11-16，固件构建于 2026-11-22，细节以固件实际行为为准。