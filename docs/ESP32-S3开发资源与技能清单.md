# ESP32-S3 开发技能与资源清单

- 用途：以后做这块板子（ESP32-S3-Touch-AMOLED-2.16）的硬件与软件开发时，先看这一页决定"用哪个技能、查哪份官方资料"。
- 生成日期：2026-11-12
- 关联文档：`产品规格-音乐播放控制器-v1.0.md`、`固件架构与实施计划-v1.md`

---

## 一、已装技能（可直接用）

| 技能 | 覆盖什么 | 什么时候用 | 边界（不要用） |
|---|---|---|---|
| **embedded-firmware-development**（已装） | 三种模式：`firmware-architecture-driver`（架构/驱动/通信/RTOS/低功耗）、`firmware-debug-verification`（HardFault/复位/死锁/时序/内存破坏，产出 unified diff 补丁）、`firmware-release-update`（OTA/安全启动/A-B 回滚/量产升级） | 写驱动、排复位、设计 OTA、做并发审计 | Linux 内核驱动、Android HAL、FPGA、PC/前端/服务端 |

配套硬规则（写代码时必须遵守）：证据分级（`[实测]/[GDB]/[Core Dump]/[代码推算]/[数据手册 §章节]/[待确认]`）、位域必须引手册章节、ISR 只入队、共享状态走一次性快照、保护决策必须给出"无共享/已序列化/天然原子"之一、故障注入只能用软件可控路径。

---

## 二、技能市场里找到的候选（按契合度排序）

| 名称 | 契合度 | 能补什么 | 建议 |
|---|---|---|---|
| **embedded-iot-mentor** | 高 | 选型（MCU/开发板/工具链）、数据落到手机/PC/看板/告警的架构选择、时间与成本估算、从面包板 MVP 到量产 PCB 的阶段计划；描述里明确覆盖 ESP32 / PlatformIO / MQTT / Home Assistant / ESPHome | **建议装**：补的是"项目级规划与选型"，与已装技能（固件实现层）不重叠 |
| **GitHub 插件** | 高 | 仓库/Issue/PR/代码搜索管理 | **建议装**：拉 Waveshare 官方示例、xiaozhi-esp32、music-assistant/server 时比手搓 `git`+网页更快，也便于查 issue 里的硬件坑 |
| jlcpcb | 低 | PCB 打样/BOM/CPL | 暂不装：当前没有制板计划 |
| spec-flow | 低 | 规格驱动开发流程（proposal/requirements/design/tasks 目录） | 暂不装：规格与任务拆解已用手写文档完成，重复 |
| embedded-firmware-development | — | 已装（见上表） | 无需重复安装 |

---

## 三、官方资源（做这块板子必查）

| 资源 | 地址 | 用途 | 状态 |
|---|---|---|---|
| 产品主页（硬件参数唯一来源） | https://docs.waveshare.net/ESP32-S3-Touch-AMOLED-2.16/ | 器件型号、引脚、外设速查、板载资源 | 【已查证】 |
| **ESP-IDF 开发专页** | https://docs.waveshare.net/ESP32-S3-Touch-AMOLED-2.16/ESP-IDF/ | 环境搭建、示例说明、逐例程排查表 | 【已查证】 |
| ESP-IDF 示例工程 | GitHub `https://github.com/waveshareteam/ESP32-S3-Touch-AMOLED-2.16`；Gitee 镜像 `https://gitee.com/waveshare/ESP32-S3-Touch-AMOLED-2.16` | 显示/触摸/PMU/IMU/音频的**实际初始化序列**；含原理图 PDF 与出厂恢复镜像 | 【已确认】本地已克隆 `D:\控制Music Assistant\refs\waveshare-examples`，main@`225a62bf` |
| 板级组件（托管） | `waveshare/esp32_s3_touch_amoled_2_16` `^2.0.1` | 屏/触摸/音频/IMU 的 BSP 封装；首次构建联网拉取 | 【已确认】见各示例 `main/idf_component.yml` |
| AI 小智固件适配 | 本板已适配，固件 **v2.4.0**，仅 Waveshare GitHub 提供 | 语音入口参考 | 【已确认】但**只有"整机换固件"路径**，见学习笔记第五节 |
| ESP 组件注册表 | https://components.espressif.com/ | 找 `esp_lcd_*` 面板驱动、`esp_lvgl_port` 等官方组件 | 可用 |
| Music Assistant 服务端 | https://github.com/music-assistant/server | 控制协议、状态订阅 | 基线 |
| Roon | https://roon.app/en/ | Zone 控制与 Roon API | 基线 |
| AI 小智 | https://github.com/78/xiaozhi-esp32 | 语音助手参考实现 | 基线（接入方式待确认） |

### 3.1 从官方 ESP-IDF 页面已拿到的确定事实

| 事实 | 值 | 出处 |
|---|---|---|
| 示例工程共 5 个 | `01_AXP2101`、`02_lvgl_demo_v9`、`03_esp-brookesia`、`04_Immersive_block`、`05_Spec_Analyzer` | ESP-IDF 专页 |
| 官方推荐首次上板顺序 | 01 → 02 → 04 → 05 → 03 | 同上 |
| **AXP2101 I2C 从机地址** | **0x34** | 同上（原 R-06 部分可解锁） |
| 显示/触摸/LVGL 入口 | `bsp_display_start()` / `bsp_display_lock()` / `bsp_display_unlock()`，LVGL **v9** | 同上 |
| 示例工程结构 | `main/`（含 `idf_component.yml`）+ `components/`（本地组件：XPowersLib、bsp_extra 等）+ `sdkconfig.defaults` + `partitions.csv`；**BSP 本体是托管组件**，不是本地目录 | ESP-IDF 专页 + 仓库目录实测 |
| 烧录/监视命令 | `idf.py set-target esp32s3 && idf.py build && idf.py -p PORT flash monitor`，退出监视 `Ctrl + ]` | 同上 |
| 官方验证的 IDF 版本 | **v5.5.5 与 v6.0.2**（"需要 v5.5 或更高"） | 同上 |
| PMU 异常排查特征 | 串口出现 `PMU READ FAILED!` / `PMU WRITE FAILED!` | 同上（2026-11-12 用页面原文复核） |
| 板级 BSP 组件 | `waveshare/esp32_s3_touch_amoled_2_16` `^2.0.1`；头文件 `bsp/esp-bsp.h`、`bsp/display.h` | 示例 `idf_component.yml` + `main.c` 源码 |
| QMI8658 I2C 地址 | **0x6B**（示例用 `QMI8658_ADDRESS_HIGH`；仓库文档称原理图佐证） | 仓库 `docs/components_ZH.md`（原理图 PDF 未逐页读） |
| 触摸/ SD / USB 细节 | 仓库文档明确「触摸地址、SD 和 USB 仍未独立验证」→ **无法确认** | 同上 |
| 示例仓库 commit | `225a62bf`（2026-08-21），本地 `refs\waveshare-examples` | `git log -1` 实测 |
| 小智接入形态 | 官方只有「menuconfig 选 Board Type → 整机编译烧录小智固件」；**不能与自有固件共存或一键切换** | 小智 AI 参考教程 FAQ |

### 3.1b 上板实测（2026-11-12，COM9 / 原生 USB-JTAG，证据 `C:\Espressif\t01_flash.log`）

| 事实 | 值 | 等级 |
|---|---|---|
| 芯片 | ESP32-S3 (QFN56)，2 核，**revision v0.2** | `[实测]` esptool 回显 + `esp_chip_info` |
| Flash | **16,777,216 字节 = 16MB** | `[实测]` |
| PSRAM | **8,388,608 字节 = 8MB**，八线、80MHz、内存测试 OK | `[实测]` |
| 堆余量 | internal 335,015B / psram 8,207,788B（空工程基线） | `[实测]` |
| 共享 I2C 应答 | **6 个地址：0x18 / 0x34 / 0x40 / 0x51 / 0x5A / 0x6B**，100kHz 下无 NACK | `[实测]` |
| 已坐实归属 | 0x34 = AXP2101、0x6B = QMI8658 | `[实测]` + 文档来源 |
| 未坐实归属 | 0x18（疑 ES8311）、0x40（疑 ES7210）、0x51（疑 PCF85063）、0x5A（疑触摸控制器） | 应答 `[实测]`，归属 **无法确认** |
| 下载/日志通道 | USB `VID_303A&PID_1001`（原生 USB Serial/JTAG），COM9 可烧可看日志 | `[实测]` |

### 3.1c 显示/触摸/按键上板实测（2026-11-12，证据 `C:\Espressif\t07_flash.log`、`t03_flash2.log`）

| 事实 | 值 | 等级 |
|---|---|---|
| 显示驱动 | CO5300 QSPI，日志 `co5300: version: 2.2.0`、`LCD panel create success` | `[实测]` |
| 面板分辨率 | **480×480**（与 `BSP_LCD_H_RES` / `BSP_LCD_V_RES` 一致） | `[实测]` |
| LVGL 通路 | `LVGL task started successfully`，加锁后 `lv_refr_now()` 刷屏成功 | `[实测]` |
| 触摸驱动 | **CST9217**（BSP 依赖 `waveshare__esp_lcd_touch_cst9217`） | `[实测]` |
| 触摸芯片自报 | `Chip Type: 0x9220`、`ProjectID: 0x542F`、`Resolution 480×480`、IRQ 模式 | `[实测]` |
| 触摸能力 | `LV_USE_GESTURE_RECOGNITION` 未启用 → **只有单点指针事件，无手势事件** | `[实测]` 日志警告 |
| 按键 GPIO18 | 长按实测 **held_ms=3000** 触发（误差≤10ms），短按松手后触发 | `[实测]` |
| 背光 | `BSP_LCD_BACKLIGHT = GPIO_NUM_NC` → **无普通背光 GPIO**，亮度路径待核 | 头文件 `:52` + `[待确认]` |
| 帧缓冲 | BSP 源码 `.c:517-520`：`buffer_height=50`、`use_psram=true`、`require_double_buffer=true` → 约 96KB×2 在 PSRAM | 源码 + `[实测]` 运行无内存报错 |
| 刷新率 | **FPS 恒 30**（24 秒 12 次采样无抖动），LVGL 默认刷新周期上限 | `[实测]` `esp_lv_adapter_get_fps` |
| 运行期堆余量 | 内部堆 **247,291 B**、PSRAM **7,765,396 B**（含 LVGL+BSP+动画） | `[实测]` |

> **命名差异（必记）**：官方文档写触摸是 **CST9220**，实际驱动是 **CST9217**、芯片自报 `0x9220`。
> 后续文档统一表述为「CST9217 驱动，芯片 ID 0x9220」，不要沿用 CST9220。
> 另：BSP v2.0.1 的 `bsp_display_lock()` 返回值语义**反转**（头文件说 true=拿到锁，实现返回 `esp_err_t` 成功=0=false），
> 直接用会导致"明明拿到锁却判失败"。本工程改为直接调 `esp_lv_adapter_lock(-1)` 判 `ESP_OK`。

### 3.2 与本机环境的版本对齐（已完成）

| 项 | 本机 | 官方示例要求 | 状态 |
|---|---|---|---|
| ESP-IDF | **v5.5.5**（2026-11-12 由 v5.5.4 升级） | 验证版本 v5.5.5 / v6.0.2，"v5.5 或更高" | **已对齐官方验证版本**，`hello_world` 重编译通过（bin 162,176 字节） |

原三档处理建议的最终选择与结果：
1. **已执行：把本机升到 v5.5.5**（同 5.5 分支补丁版，风险最低）。实际做法与踩坑记录见 `开发环境说明.md` 第六节（jihulab 镜像缺 v5.5.5，改从 gitee 取 tag；nimble / esp_wifi lib / openthread 三个子模块缺提交，用 GitHub 直连补）。
2. 未选：升到 v6.0.2（要重装工具链，代价大，第三方组件适配风险高）。
3. 已备选：若后续某个示例只在 v6.0.2 下验证通过，再单独评估。

---

## 四、这块板子开发时"必须回填来源"的项（继承架构计划 §5）

已解锁：AXP2101 地址 0x34。
仍待核（实现前不得填值）：

| 编号 | 内容 | 最可能的来源 |
|---|---|---|
| R-01 | CO5300 上电初始化序列（QSPI 命令/延迟） | `02_lvgl_demo_v9` 的 BSP 组件 |
| R-02 | 休眠/唤醒/亮度命令 | 同上 + CO5300 手册 |
| R-03 | QSPI 时钟上限与时序 | CO5300 手册 §AC |
| R-04 | CST9217 地址、上报周期、坐标方向 | `02_lvgl_demo_v9` 触摸代码 + `waveshare__esp_lcd_touch_cst9217` 源码（芯片已识别为 0x9220 `[实测]`，地址仍未打日志） |
| R-05 | 是否支持硬件手势 | CST9217 手册（当前 `LV_USE_GESTURE_RECOGNITION` 未启用 → 无手势事件 `[实测]`） |
| R-06 | AXP2101 按键中断寄存器 | `01_AXP2101` |
| R-07 | 电池/USB 供电检测寄存器 | 同上 |
| R-08 | 硬件关机寄存器序列 | AXP2101 手册 |
| R-09 | QMI8658 量程/ODR | `04_Immersive_block` |
| R-10 | IMU 安装姿态/坐标轴 | `04_Immersive_block` |
| R-11 | 音频采样/增益/AEC | `05_Spec_Analyzer` |
| R-12 | 共享 I2C 上拉值/最大时钟/地址冲突 | 原理图 |

---

## 五、下一步（按顺序）

1. 装 `embedded-iot-mentor` 与 GitHub 插件（卡片已给）。
2. 打开 ESP-IDF 专页的"示例程序下载入口"，固定仓库地址 + commit，落进 `docs/bsp-baseline.md`。
3. 决定是否把 IDF 升到 v5.5.5（见 3.2）。
4. 拿 `02_lvgl_demo_v9` 先跑通显示 + 触摸 —— 这是 R-01/R-04 的唯一可靠来源，也是后续 M1 的前置。

---

## 六、未执行声明

- 本节所有官方事实均来自上述两个文档页面的正文；**示例仓库未克隆**、**未编译任何 Waveshare 示例**、**未上板**。
- 技能市场搜索只覆盖到已列出的候选；市场内容与检索结果都会变化，"没搜到"不等于"不存在"。
