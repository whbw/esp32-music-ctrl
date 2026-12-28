# 官方文档学习笔记：ESP32-S3-Touch-AMOLED-2.16

- 目的：把微雪官方的硬件与开发基线转成可直接引用的知识，供音乐播放控制器固件开发使用。
- 学习时间：2026-11-12
- 硬件参数一律标注来源；找不到来源的一律写「无法确认」，不填猜测值。

---

## 一、这次读了哪些页面（含完成状态）

| 页面 | 地址 | 状态 |
|---|---|---|
| 产品主页 | https://docs.waveshare.net/ESP32-S3-Touch-AMOLED-2.16/ | **完整读完**（SKU、板载资源、外设速查、GPIO 全表、分项引脚表、注意事项、尺寸、开发方式） |
| ESP-IDF 专页 | https://docs.waveshare.net/ESP32-S3-Touch-AMOLED-2.16/ESP-IDF/ | **完整读完**（环境搭建、示例清单、目录结构、VS Code/命令行运行步骤、逐例程说明与排查表） |
| 相关资料 | https://docs.waveshare.net/ESP32-S3-Touch-AMOLED-2.16/Resources-And-Documents/ | 读完主体（示例仓库、原理图、手册清单）；页尾社区项目展示只略读 |
| 产品 FAQ | https://docs.waveshare.net/ESP32-S3-Touch-AMOLED-2.16/FAQ/ | **完整读完** |
| 小智 AI 参考教程 | https://docs.waveshare.net/XiaoZhi_AI | **完整读完** |
| 小智适配产品列表 | https://docs.waveshare.com/ESP32-S3-Touch-AMOLED-2.16/ESP32-AI-Tutorials | **完整读完**（含本板是否被适配的关键结论） |
| 官方示例仓库 | https://github.com/waveshareteam/ESP32-S3-Touch-AMOLED-2.16（Gitee 镜像 https://gitee.com/waveshare/ESP32-S3-Touch-AMOLED-2.16） | **已克隆到本地**：`D:\控制Music Assistant\refs\waveshare-examples`，`main` 分支 HEAD `225a62bff11b`（2026-08-21，「Harden firmware packaging and board defaults」） |

**没读的（明确说明，不假装读过）**
- Arduino 开发页、出厂固件使用页 —— 本项目锁死 ESP-IDF，暂不需要。
- ESP-IDF 入门教程 10 节 —— 官方注明「以 ESP32-S3-Zero 为教学示例」，与本站引脚不一致（ESP32-S3-Zero 与本板属不同引脚布局），对写本板固件价值低；需要时再按需查。
- ESP-IDF 安装器界面逐步截图 —— 本机 v5.5.5 已装好并验证过，无需按图重装。
- 原理图 PDF（`refs\waveshare-examples\schematic\ESP32-S3-Touch-AMOLED-2.16-Schematic.pdf`）—— 已下载但**未逐页读**，引脚结论仍以官网文字页为准。

---

## 二、产品身份

| 项 | 值 | 来源 |
|---|---|---|
| SKU | **33969** = ESP32-S3-Touch-AMOLED-2.16；**33970** = ESP32-S3-Touch-AMOLED-2.16-**EN** | 主页 |
| 定位 | 微雪自研高集成微控制器开发板，2.16 寸电容 AMOLED + PMU + 六轴 IMU + RTC + 低功耗音频 Codec + 回声消除 | 主页 |
| 官方框架 | Arduino IDE 与 ESP-IDF 双框架；**ESP-IDF 推荐 VS Code + Espressif IDF 插件** | 主页「开发方式」 |
| FAQ 立场 | 「本产品定位于开发板，并不是成品产品」，不协助改代码 | FAQ |

---

## 三、硬件事实（全部来自主页，标注到分项表）

### 3.1 板载资源（主页「板载资源」14 项）

1. **ESP32-S3R8**：Wi-Fi + BT SoC，240 MHz，叠封 **8MB PSRAM**
2. **16MB NOR Flash**
3. **AXP2101** 电源管理芯片
4. 板载贴片天线：2.4GHz Wi-Fi（802.11 b/g/n）+ Bluetooth 5 (LE)
5. **Type-C**：ESP32-S3 原生 USB，用于烧录与日志打印
6. **MX1.25 2PIN** 锂电池接口：3.7V，支持充放电
7. 板载 **IPEX 1 代**天线座：通过切换电阻可选外接天线
8. **Micro SD** 卡槽
9. **双麦克风** + 回声消除电路
10. **GPIO18 按键**：支持自定义
11. **PWR 电源按键**：控制电源通断，支持自定义
12. **BOOT 按键**：启动与功能调试
13. **QMI8658** 六轴 IMU（3 轴陀螺 + 3 轴加速度）
14. 屏幕接口

### 3.2 GPIO 分配（主页「GPIO 引脚分配」全表，含分项表交叉核对）

| GPIO | 功能 | 备注 |
|---|---|---|
| 0 | BOOT / 下载模式 | 启动配置脚，谨慎复用 |
| 1 | SD MOSI/CMD | microSD |
| 2 | SD SCK/CLK | microSD |
| 3 | SD MISO/D0 | microSD |
| 4 | LCD QSPI_SIO0 | 数据 0 |
| 5 | LCD QSPI_SI1 | 数据 1 |
| 6 | LCD QSPI_SI2 | 数据 2 |
| 7 | LCD QSPI_SI3 | 数据 3 |
| 8 | I2S_DSDIN | S3→ES8311 播放数据 |
| 9 | I2S_SCLK/BCLK | ES8311、ES7210 共用 |
| 10 | I2S_ASDOUT | ES7210→S3 录音数据 |
| 11 | TP_INT | 触摸中断 |
| 12 | LCD_CS | AMOLED 片选 |
| 13 | RTC_INT | PCF85063ATL 中断 |
| 14 | TP_SCL / ESP32_SCL / RTC_SCL | **板载共享 I2C SCL** |
| 15 | TP_SDA / ESP32_SDA / RTC_SDA | **板载共享 I2C SDA** |
| 16 | SYS_OUT | 电源/系统输出相关信号 |
| 17 | QMI_INT1 | IMU 中断 1 |
| 18 | KEY3 | 用户键，`R18 10K` 上拉到 `VCC3V3`，按下接地 |
| 19 | USB_N | 原生 USB D- |
| 20 | USB_P | 原生 USB D+ |
| 21 | QMI_INT2 | IMU 中断 2 |
| 38 | LCD QSPI_SCL | AMOLED QSPI 时钟 |
| 39 | LCD_RESET | 屏幕复位 |
| 40 | TP_RESET | 触摸复位 |
| 41 | SDCS | microSD 片选 |
| 42 | I2S_MCLK | ES8311、ES7210 主时钟 |
| 43 | U0TXD | UART0 |
| 44 | U0RXD | UART0 |
| 45 | I2S_LRCK | 左右声道时钟 |
| 46 | PA_CTRL | 扬声器功放使能 |

### 3.3 器件与总线（主页「外设速查」+「I2C 设备汇总」）

| 外设 | 器件 | 接口 | 引脚 |
|---|---|---|---|
| 显示 | **CO5300** 驱动，2.16 寸 AMOLED **480×480** | QSPI 四线 | 4/5/6/7/38/12/39 |
| 触摸 | **CST9220** | I2C + INT + RST | 14/15/11/40 |
| 电源 | **AXP2101** | I2C | 14/15 |
| IMU | **QMI8658A / QMI8658C**（页面速查写「6/9 轴」，正文与板载资源写六轴，取**六轴**并记录该出入） | I2C + INT | 14/15/17/21 |
| RTC | **PCF85063ATL** | I2C + INT | 14/15/13 |
| microSD | 卡座 | SD SPI | CMD=1、CLK=2、D0=3、CS=41 |
| 音频 Codec | **ES8311**（扬声器播放） | I2C + I2S | 8/9/42/45/46 |
| 麦克风 ADC | **ES7210**（双麦阵列） | I2C + I2S | 9/10/42/45 |

**I2C 地址**
- AXP2101 = **0x34**：来源为 ESP-IDF 示例 `01_AXP2101/main/main.cpp`（`dev_config.device_address = 0x34`）与专页文字，**不是**主页参数。
- QMI8658：示例用 `QMI8658_ADDRESS_HIGH`；仓库文档 `docs/components_ZH.md` 称「QMI8658 I2C 地址 0x6B，原理图第 1 页佐证」——**0x6B 有来源，但来源是仓库文档转述原理图，未亲自看 PDF**。
- CST9220 触摸 I2C 地址：仓库文档明确写「触摸地址、SD 和 USB 仍未独立验证」→ **无法确认**。

### 3.4 按键（主页「按键引脚」）

| 按键/信号 | 连接 | 说明 |
|---|---|---|
| **Key3** | GPIO18 | 用户键，默认上拉，按下接地 |
| **Key2** | GPIO0 / CHIP_PU | 按键区同时接 GPIO0 与 CHIP_PU，与启动/复位相关，**复用需谨慎** |
| **Key1** | PWRON | PMU 电源键输入（不是 GPIO，走 AXP2101） |
| SYS_OUT | GPIO16 | 系统输出/电源相关控制 |

### 3.5 主页「注意事项」（直接约束后续设计）

- GPIO14/15 是共享 I2C，已接多器件；外接 I2C 设备注意地址冲突与总线电平。
- GPIO19/20 是原生 USB，**不要**当普通 GPIO 用。
- GPIO43/44 是 UART0，用于下载与调试日志。
- GPIO0 与启动模式相关，不建议固定占用。
- GPIO18 已接 Key3，当普通 GPIO 用要考虑上拉/按下接地电平。

### 3.6 机械（主页「产品尺寸」，单位 mm）

机身 46.00×46.00×22.50；顶面 38.99 见方；屏盖 43.30；孔位 Φ5.30；三键间距 10.00+10.00；正面 Type-C 处 8.60；侧面 R5.80。

---

## 四、开发基线（ESP-IDF 专页 + 仓库）

| 项 | 结论 | 来源 |
|---|---|---|
| IDF 版本 | 示例**需要 v5.5 或更高**，仓库验证版本 **v5.5.5 / v6.0.2**；本机现为 **v5.5.5**（2026-11-12 升级） | 专页；本机 `git describe` |
| 仓库 CI | 5 个 ESP-IDF 示例用 **v5.5.5 与 v6.0.2** 测试；Arduino 用 3.3.11 | 仓库 README |
| 板级组件 | 托管组件 **`waveshare/esp32_s3_touch_amoled_2_16` `^2.0.1`**（首次构建需联网从组件仓库拉取） | 各示例 `main/idf_component.yml` |
| BSP 头与 API | `#include "bsp/esp-bsp.h"`、`"bsp/display.h"`；`bsp_display_start()` / `bsp_display_lock(-1)` / `bsp_display_unlock()`；`BSP_LCD_H_RES`、`BSP_LCD_V_RES` | `02_lvgl_demo_v9/main/main.c`、`04/main/main.c` |
| LVGL | **v9**（`lvgl/lvgl: "9.*"`）；`02` 默认跑 `lv_demo_benchmark()`，注释里预留 `lv_demo_music()`、`lv_demo_widgets()` | 专页 + 代码 |
| 依赖组件 | `05` 用 `espressif/esp-dsp`；`04` 用 `waveshare/qmi8658`；`01` 用本地 `XPowersLib`；`05` 另有本地 `bsp_extra`（板级胶水，非通用组件） | `idf_component.yml` |
| 工程结构 | 每个示例独立工程：`CMakeLists.txt` + `main/`（`idf_component.yml`、`main.c|cpp`）+ `components/` + `partitions.csv` + `sdkconfig.defaults` | 专页「目录结构」 |
| 命令行流程 | `idf.py set-target esp32s3` → `idf.py build` → `idf.py -p PORT flash monitor`；退出监视 `Ctrl + ]`；换版本/工程先 `idf.py fullclean` | 专页 |
| 找串口 | 插拔板子看新出现端口；找不到时**按住 BOOT 再插 USB 后松开**进下载模式 | 专页 |
| 烧录失败 | 串口被占用（关掉监视器重烧）；程序崩溃后需完全断电、按住 BOOT 上电进强下载模式，烧完还要再断电重启 | FAQ |
| PMU 异常特征 | 串口出现 `PMU READ FAILED!` / `PMU WRITE FAILED!` | 专页 → 与既有清单一致，**已用页面原文复核** |

### 4.1 五个示例与官方推荐顺序

| 示例 | 作用 | 关键入口 |
|---|---|---|
| `01_AXP2101` | 验证 PMU + I2C；`pmu_init()`、`pmu_isr_handler()` 周期任务 | `main/main.cpp`（`app_main`、`i2c_init`、`pmu_register_read/write_byte`、`pmu_hander_task`） |
| `02_lvgl_demo_v9` | 验证屏 + 触摸 + LVGL v9 | `bsp_display_start` / `lock` / `unlock` |
| `03_esp-brookesia` | 手机风格 UI 系统（状态栏/导航栏/应用/手势） | `Phone`、`phone->begin()`、`LvLock::registerCallbacks()`、`bsp_display_backlight_on()` |
| `04_Immersive_block` | QMI8658 加速度驱动图形倾斜移动；**用 BOOT(GPIO0) 按键重新校准** | `perform_level_calibration()`（采 200 样本）、`shapes_update_task()`、`apply_calibration_and_deadzone()` |
| `05_Spec_Analyzer` | 双麦采样 → ESP-DSP FFT → 64 条频谱 | `audio_fft_task()`；`N_SAMPLES=1024`、`SAMPLE_RATE=16000`、`CHANNELS=2`、`STRIPE_COUNT=64` |

**首次上板顺序**：01 → 02 → 04 → 05 → 03（FAQ/专页给的原话顺序）。

### 4.2 仓库里还有的东西（对本项目有用）

- `schematic/ESP32-S3-Touch-AMOLED-2.16-Schematic.pdf` —— 原理图（引脚、上拉、电源域的唯一一级证据源，**尚未逐页读**）。
- `firmware/ESP32-S3-Touch-AMOLED-2.16-FactoryOnly-260318.bin` —— 出厂恢复镜像；仓库明确「镜像源码与构建说明不包含在本仓库」。
- `dimensions/` —— 机械尺寸资料。
- `docs/components_ZH.md` —— 明确哪些引脚已被原理图佐证、哪些仍未独立验证（见 3.3、六节）。

---

## 五、AI 小智（语音入口）官方事实

| 项 | 事实 | 来源 |
|---|---|---|
| 是否适配本板 | **已适配**：`ESP32-S3-Touch-AMOLED-2.16` / 固件 **v2.4.0** / 仅 **Waveshare GitHub**（上游 XiaoZhi GitHub 列表未列本板） | 适配产品列表页 |
| 工程形态 | 小智是**独立工程**（`XiaoZhi AI Chatbot` 仓库），在 ESP-IDF 里 `idf.py menuconfig` → `Xiaozhi Assistant` → `Board Type` 选板型后整体编译烧录 | 小智教程 |
| 与示例程序关系 | 教程 FAQ 明确：**刷入小智后原程序不能同时用、不能一键切换，只能重新烧录** | 小智教程 FAQ |
| 配网 | 设备开热点 `Xiaozhi-xxxxxx` → 浏览器 `http://192.168.4.1` → 选 **2.4G** Wi-Fi（连 iPhone 热点需开「最大兼容性」） | 小智教程 |
| 激活 | 设备播报 **6 位验证码** → 小智 AI 控制面板输入 → 绑定设备 | 小智教程 |
| 唤醒词 | **「你好，小智」** | 小智教程 |
| 联网 | **不能离线**，必须联网；可接自建服务端但需自行改配置 | 小智教程 FAQ |
| 硬件前提 | 需麦克风 + 扬声器才能语音对话（本板双麦 + ES8311 功放，具备） | 小智教程 FAQ |
| 其他 AI | 可接 DeepSeek/ChatGPT 等，但需自行开发 | 小智教程 FAQ |
| 按键示例 | 教程里 1.8 板的 BOOT 唤醒、PWR 长按 6 秒关机 —— **这是 1.8 板的说明，不能套到 2.16**（2.16 的 PWR 行为见 3.4，仍是 PWRON 接 PMU） | 小智教程（注意适用范围） |

> **对本项目的直接含义（重要）**：官方只提供「把小智整套固件烧进去」这条路，**没有**「在自有固件里叠加小智语音」的官方接入方式。所以需求里的「在现有固件基础上接入小智」属于**自研集成**（读 xiaozhi-esp32 源码取其语音链路，或走它支持的自建服务端协议），接入方式、唤醒词、指令集、授权与隐私规则在官方文档层面**没有可引用定义**，仍应标「待确认」。

---

## 六、与现有项目文档的对照

### 6.1 已被官方文档/仓库坐实、可以直接用的

| 事项 | 之前状态 | 现在 |
|---|---|---|
| 示例仓库地址 | 「示例程序下载入口」解析不出 URL，标待确认 | **已确认**：GitHub `waveshareteam/ESP32-S3-Touch-AMOLED-2.16`，Gitee 镜像 `gitee.com/waveshare/ESP32-S3-Touch-AMOLED-2.16`（`git ls-remote` exit=0），本地已克隆 main@`225a62bf` |
| 示例清单 01–05 + 推荐顺序 | 来自搜索摘要 | **已用页面原文 + 仓库目录复核一致** |
| AXP2101 = 0x34 | 来自搜索摘要 | **示例代码复核**（`main.cpp` 硬编码 0x34） |
| QMI8658 I2C 地址 0x6B | 未列 | **有来源**（仓库 `docs/components_ZH.md` 称原理图佐证；示例用 `QMI8658_ADDRESS_HIGH`），但未看 PDF 原件 |
| BSP API 名 | 来自搜索摘要 | **代码复核**（`bsp/esp-bsp.h`、`bsp_display_start/lock/unlock`） |
| PMU 失败串 | 搜索摘要 | **专页原文复核**：`PMU READ FAILED!` / `PMU WRITE FAILED!` |
| 官方 IDF 版本 | v5.5.5 / v6.0.2 | 专页 + 仓库 README 双重确认；本机 v5.5.5 正好对齐 |

### 6.2 硬件冲突 C-1（三键自由映射）—— 已由用户裁决关闭（2026-11-12）

主页按键表给出的硬事实：Key3=GPIO18（唯一可自由用的普通键）、Key2=GPIO0/CHIP_PU（启动/复位，复用谨慎）、Key1=PWRON（PMU 电源键，**不是 GPIO**）。→ 「三键自由映射上一首/播放暂停/下一首」在这个硬件上做不到。

**用户决定：取消该要求。** 规格已据此改为"单键 GPIO18 = 短按播放/暂停 + 长按关机/重启提示；上一首/下一首由触摸滑动、摇一摇、语音承担；PWR 与 BOOT 不参与播放控制"。AC-01 解除阻塞；AC-17 只剩"真正断电关机"待 AXP2101 资料。

### 6.3 仍然「无法确认」的（不要在这些点上写死参数）

- CST9220 触摸 I2C 从机地址（仓库文档自认未独立验证）。
- microSD 与 USB 的电气细节（同上未独立验证）。
- CO5300 初始化序列/时序参数（要读 BSP 组件源码或原理图+屏规格书，当前只有 BSP 封装后的 API）。
- AXP2101 的 PWRON 长按阈值与关机/重启寄存器流程（需 AXP2101 数据手册，本页只给了「PWR 按键可控制电源通断」）。
- 「按键长按阈值」类需求参数：官方文档未给任何数值。

### 6.4 待上板验证（不能靠文档下结论）

屏幕实际刷新率/撕裂表现、触摸报点精度、双麦录音电平与回声消除效果、扬声器功放（GPIO46）使能电平极性、IMU 静止噪声与摇一摇可用阈值、PSRAM 在 480×480 LVGL 双缓冲下的余量。

---

## 七、下一步建议（按优先级）

1. **跑通官方 01 → 02 两个示例**（验证 PMU/I2C 与屏+触摸+LVGL 基线），产出「板子能跑」的实测证据。
2. 读 BSP 组件源码（首次构建后落在 `managed_components/waveshare__esp32_s3_touch_amoled_2_16/`），把屏/触摸/音频的实际初始化参数落成表，替换掉「无法确认」项。
3. 之后才动 C-1 的按键方案与工程骨架；示例仓库本地路径已固定，可直接作为驱动参数唯一依据。

## 八、上板实测补充（2026-11-12，非文档来源）

自研空工程已烧进本板，拿到下列硬件实况（原始日志 `C:\Espressif\t01_flash.log`）：

| 项 | 实测值 |
|---|---|
| 芯片 | ESP32-S3 (QFN56)，2 核，revision **v0.2** |
| Flash | 16MB |
| PSRAM | 8MB，八线、80MHz、内存测试 OK |
| 共享 I2C（GPIO14/15）应答 | `0x18 / 0x34 / 0x40 / 0x51 / 0x5A / 0x6B` |

对照本笔记第三章的文档事实：

- 16MB Flash、8MB 八线 PSRAM 与官方文档一致，配置口径无偏差。
- I2C 应答 6 个地址，与"PMU / IMU / RTC / 触摸 / Codec / ADC 六个器件共总线"的文档描述在**数量上吻合**；但除 0x34（AXP2101）、0x6B（QMI8658）外，**0x18 / 0x40 / 0x51 / 0x5A 的器件归属仍无法确认**——扫描只能证明"有人在应答"，证明不了"是谁"。
- 因此本文第三章里「触摸地址无法确认」的结论**维持不变**，直到原理图逐网络核对或读器件 ID 寄存器为止。

## 九、显示与触摸上板实测（2026-11-12，BSP 线路）

T-03 按官方 BSP（`waveshare/esp32_s3_touch_amoled_2_16 ^2.0.1` + `lvgl/lvgl 9.*`）跑通后，文档与实测出现**一处必须修正的命名差异**：

| 项 | 文档写的 | 实测到的 | 结论 |
|---|---|---|---|
| 触摸器件 | CST9220 | BSP 依赖 `waveshare__esp_lcd_touch_cst9217`；运行日志 `CST9217: Chip Type: 0x9220, ProjectID: 0x542F` | **驱动是 CST9217，芯片自报 ID 0x9220**；"CST9220"这一型号名不再沿用 |
| 触摸分辨率 | 480×480 | 日志 `Resolution X: 480, Y: 480` | 一致 `[实测]` |
| 触摸接口 | I2C + INT + RST | `Touch input device registered successfully (IRQ mode: enabled)` | IRQ 模式确认 `[实测]` |
| 触摸手势 | 文档未提 | 日志警告 `LV_USE_GESTURE_RECOGNITION is disabled; only single-point pointer events` | **当前无手势事件**，只有单点指针 |
| 显示驱动 | CO5300 QSPI | `co5300: version: 2.2.0`、`LCD panel create success` | 一致 `[实测]` |

两条工程侧发现（与文档无关，但会影响照抄官方示例的人）：

1. **BSP v2.0.1 的 `bsp_display_lock()` 返回值反转**：头文件（`include/bsp/esp32_s3_touch_amoled_2_16.h:281`）声明 `bool`、注释 true=拿到锁；实现是 `return esp_lv_adapter_lock(timeout_ms)`（同组件 `.c:635`），而适配器成功返回 `ESP_OK == 0` → 转 bool 是 false。官方 `02_lvgl_demo_v9` 用 `bsp_display_lock(-1)` 且**不检查返回值**，所以问题被掩盖。正确做法：直接调 `esp_lv_adapter_lock(-1)` 按 `esp_err_t` 判。
2. **三条 `co5300_spi: ... will be overwritten by external initialization sequence` 是预期行为**：面板驱动的默认命令被 BSP 传入的厂商初始化序列覆盖，不是错误。

