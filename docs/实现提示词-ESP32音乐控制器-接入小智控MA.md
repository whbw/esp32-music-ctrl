# 实现提示词 · ESP32 音乐控制器接入小智语音并操控 Music Assistant

> 用法：整段复制给编码 AI。它是执行规格，不是背景介绍。
> 证据标记：`[实测]` 本机/本设备验证过；`[代码]` 从现有工程源码确认；`[待确认]` 有建议默认值可先做；`[无法确认]` 硬件参数无来源，冻结，禁止填猜测值。

---

## 0. 角色与硬约束

你在一台 **Waveshare ESP32-S3-Touch-AMOLED-2.16** 上实现一个音乐播放控制器固件：屏幕看封面/歌词、触摸与实体键控歌、摇一摇切歌、屏幕朝下暂停，并通过 **AI 小智语音**直接操控 **Music Assistant**。

硬约束，逐条生效：

1. 框架只能是 **ESP-IDF**。本机当前基线 `release/v6.1`（`C:\Espressif\frameworks\esp-idf-6.1`），官方 xiaozhi 固件要求 `idf >= 6.0.1`，5.x 不支持。不得引入 Arduino。
2. 不新增硬件、不新增按键、不自造唤醒词、不臆造云端接口。
3. 硬件参数必须有来源。`[无法确认]` 项对应代码写 `TODO(来源:...)` 留白，不得写死寄存器值、量程、ODR、亮度、增益。
4. 任何失败都要"可感知 + 有回退"。静默失败、黑屏兜底、卡死一律不许。
5. 交付必须 `idf.py build` 通过，且给出刷机命令与回滚命令。

---

## 1. 产品目标

| ID | 目标 |
|---|---|
| G1 | 设备是一台"看得见的遥控器"：480×480 屏幕显示封面、曲名、进度，暂停时出全屏时钟 |
| G2 | 五个控制入口：实体键（GPIO18）、触摸、摇一摇、屏幕朝下、AI 小智语音 |
| G3 | AI 小智能听懂"暂停""下一首""放周杰伦的稻香""音量调到 40"，并真正落到 MA 上生效 |
| G4 | 本地接入与云接入可切换，本地服务不可达时降级到云，且屏幕上有明确提示 |
| G5 | 断网、服务离线、封面 404、歌词缺失都不影响按键与触摸的基本可用性 |

非目标：不做通用播放器、不做音箱、不做智能家居中控。AI 语音只是控制入口的补充，产品形态不变。

---

## 2. 软硬件基线

### 2.1 硬件（唯一来源：https://docs.waveshare.net/ESP32-S3-Touch-AMOLED-2.16/）

| 项 | 值 | 状态 |
|---|---|---|
| 主控 | ESP32-S3R8，240 MHz，8 MB PSRAM | `[来源:官方文档]` |
| Flash | 16 MB NOR，分区表实测：`nvs 0x9000 16K` / `otadata 0xd000 8K` / `phy_init 0xf000 4K` / `ota_0 0x20000 4032K` / `ota_1 0x410000 4032K` / `assets 0x800000 8M` | `[实测]` |
| 屏 | 2.16" AMOLED 480×480，CO5300，QSPI；SIO0-3=GPIO4/5/6/7，SCL=38，CS=12，RST=39 | `[来源:官方文档]` |
| 触摸 | CST9217，I2C，INT=GPIO11，RST=GPIO40 | `[来源:官方文档]` |
| PMU | AXP2101，I2C，电池/USB 检测 | `[来源:官方文档]` |
| IMU | QMI8658（6 轴），INT1=GPIO17，INT2=GPIO21 | `[来源:官方文档]` |
| RTC | PCF85063ATL，INT=GPIO13 | `[来源:官方文档]` |
| 音频 | ES8311 输出，PA_CTRL=GPIO46；ES7210 + 双麦 + AEC 输入 | `[来源:官方文档]` |
| I2C | 共享总线，SCL=GPIO14，SDA=GPIO15 | `[来源:官方文档]` |
| SD | CMD=1，CLK=2，D0=3，SDCS=41 | `[来源:官方文档]` |
| 按键 | **GPIO18（Key3）** 上拉按下接地，唯一可编程键；PWR=PWRON(AXP2101)；BOOT=GPIO0/CHIP_PU | `[来源:官方文档]` |
| 振动马达 | 官方资源清单未列出 → **视为不存在，不用振动反馈** | `[无法确认]` |

### 2.2 冻结参数（禁止写死）

AXP2101 短按/长按时序与断电寄存器序列、CO5300 熄屏命令与亮度寄存器、CST9217 支持点数与硬件手势、QMI8658 量程/ODR/噪声、扬声器功率与增益档位、IMU 安装姿态矩阵。以上任一项落地前只能写行为级实现（如"整屏画黑 + 停止刷新"代替熄屏）。

### 2.3 软件基线

| 项 | 值 |
|---|---|
| 固件工程 | `D:\xiaozhi-esp32`（官方 xiaozhi-esp32，HEAD `92d400d`） |
| 板型路径 | `main/boards/waveshare/esp32-s3-touch-amoled-2.16` |
| 构建 | `python scripts/build.py "waveshare/esp32-s3-touch-amoled-2.16" --language zh-CN`（board 参数必须是带厂商前缀的全名） |
| 产物 | `build/xiaozhi.bin`（≈2.8 MB）/ `build/merged-binary.bin`（11,374,505 B） |
| 串口 | COM9，115200，MAC `44:bd:8d:77:b0:d4` |
| 组件缓存 | `IDF_COMPONENT_CACHE_PATH=D:\cc`（Windows 260 字符路径限制，必须设） |
| 1.0 参考工程 | `D:\控制Music Assistant\firmware`（已验证可构建，MA 客户端与 UI 在其 `main/`） |
| 1.0 整片备份 | `D:\控制Music Assistant\MA音乐遥控1.0 备份esp32\MA音乐遥控1.0.bin`（16 MB，SHA256 `a84d5c58…a8a4`） |

---

## 3. 参考项目地址（原样保留，不得替换）

| 用途 | 地址 |
|---|---|
| 硬件文档（唯一硬件来源） | https://docs.waveshare.net/ESP32-S3-Touch-AMOLED-2.16/ |
| AI 小智固件 | https://github.com/78/xiaozhi-esp32 |
| 小智服务端（本地 8000/8003 形态） | https://github.com/xinnan-tech/xiaozhi-esp32-server `[待确认:本机部署的是否即此仓库]` |
| Music Assistant 服务端 | https://github.com/music-assistant/server |
| MA API 文档 | https://www.music-assistant.io/api/ |
| MA 元数据/歌词 | https://www.music-assistant.io/metadata/ |
| Roon | https://roon.app/en/ |
| ESP-IDF | https://github.com/espressif/esp-idf |
| ESP-SR（WakeNet9） | https://github.com/espressif/esp-sr |
| 音频编解码组件 | https://components.espressif.com/components/espressif/esp_codec_dev |
| 屏幕/触摸组件 | https://components.espressif.com/components/espressif/esp_lcd_co5300 、https://components.espressif.com/components/espressif/esp_lcd_touch_cst9217 |

本机实测服务地址（写进默认配置，可用网页改）：

- MA：`http://192.168.50.247:8095/api`（JSON-RPC 单入口，`POST`）
- 小智 OTA：`http://192.168.50.247:8003/xiaozhi/ota/`
- 小智 WebSocket：`ws://192.168.50.247:8000/xiaozhi/v1/`（token 为空）
- 智控台 8002 与本任务无关

---

## 4. 控制对象

### 4.1 唯一活动服务

任一时刻只有一个"活动服务"，所有指令与显示数据发往它。

优先级：**MA 优先，Roon 次之**。MA 不可达且 Roon 已授权时自动切 Roon 并提示；两者都不可用进入 `NO_SERVICE`，显示离线页 + 重试入口，按键与触摸仍可用。

Roon 现状：核心可达但未授权，`subscribe_zones` 返回 `MOO/1 COMPLETE Unauthorized`，需人工在 Roon Settings → Extensions 启用。**Roon 本期按可选能力实现，不得作为验收阻塞项。**

### 4.2 MA 协议（已实测，不得改写命令名）

- 传输：`POST http://<MA>:8095/api`，头 `Authorization: Bearer <long-lived token>`，体 `{"message_id":"...","command":"...","args":{...}}`
- 令牌：MA 界面 Settings → Profile 生成，必须含 `players.control` 权限

| 能力 | command | args | 实测备注 |
|---|---|---|---|
| 连通性/播放器列表 | `players/all` | 无 | 返回**裸数组**，字段 `player_id/name/provider/available/playback_state` |
| 播放暂停 | `players/cmd/play_pause` | `{player_id}` | 需 `players.control` |
| 下一首 / 上一首 | `players/cmd/next` / `players/cmd/previous` | `{player_id}` | 同上 |
| 跳转 | `players/cmd/seek` | `{player_id, position}` | position 单位秒；部分播放器静默忽略 |
| 音量 | `players/cmd/volume_set` | `{player_id, volume_level}` | 0–100，实测真生效 |
| 当前状态 | `players/get` | `{player_id}` | state/曲名/艺术家/时长 |
| 队列进度 | `player_queues/get` | `{queue_id}` | elapsed 只能取队列侧（电视端播放器不回 elapsed） |
| 队列条目 | `player_queues/items` | `{queue_id, limit, offset}` | 裸数组；一页最多 6 条（响应上限 32 KB） |
| 按序号播 | `player_queues/play_index` | `{queue_id, index}` | `queue_id` 与 `player_id` 同值 |
| 按 URI 播 | `player_queues/play_media` | `{queue_id, media}` | media 传 track 的 uri |
| 搜歌 | `music/search` | `{search_query, media_types:["track"], limit}` | 命中取 `tracks[0].uri` |
| 歌单/曲库 | `music/playlists/library_items` / `music/tracks/library_items` | 无 | 裸数组，带 name + uri + is_playable |
| 封面 | `imageproxy/<hash>?size=512&fmt=jpg` | — | **只认 size=512**，480/640 返回 400；不需要 token；本地 .ape 常 404 |

`[实测]` 播放模式在 MA 侧不可用：`player_queues/shuffle` 与 `player_queues/repeat` 均返回 500，且三个播放器的 `can_shuffle/can_repeat` 全为 false。模式按钮只做本地三态显示 + NVS 持久化，**不下发**，界面不承诺服务端生效。

### 4.3 目标播放器

从 NVS 读 `player_id`；未配置时 `players/all` 取第一个 `available=true`。屏上长按可切换播放器，切换后写 NVS，重启保持。

---

## 5. 显示规则

### 5.1 方向（必须照此，已实机确认）

480×480 竖屏：

```c
// config.h
#define DISPLAY_SWAP_XY   true
#define DISPLAY_MIRROR_X  false
#define DISPLAY_MIRROR_Y  true
// 触摸同步变换，否则坐标对不上
touch_cfg.flags.swap_xy  = 1;
touch_cfg.flags.mirror_x = 0;
touch_cfg.flags.mirror_y = 1;
```

`[实测]` 该组合下屏幕"竖着正了"，显示与触摸一致。换任何一轴都会回到横屏或触摸错位。

### 5.2 主界面：五带布局（封面铺满 + 压暗，无底板无边框）

| 带 | 内容 | 坐标/规格 `[代码]` |
|---|---|---|
| 1 | 状态字（"正在播放"/"已暂停"） | x=16, y=10，16 px，浅灰 |
| 2 | 曲名 / 艺术家 / 格式行 | 曲名居中 y≈138，22 px 粗白；艺术家 16 px 浅灰；格式行 14 px 更暗灰 |
| 3 | 上一首 · 播放圆环 · 下一首 | 圆环直径 106（屏宽 22%），中心 y≈268；左右按钮中心 x≈104 / 376 |
| 4 | 进度条 + 两端时间 | 条 y=356，高 3；已播段青色，剩余半透明白；时间 y=330，x=24 / 456 |
| 5 | 模式图标 · 音量图标 | 中心 y≈428，x=48 / 432，直径 44 |

坐标来自 1.0 固件常量（`HDR_Y 10 / TITLE_Y 138 / SEEK_Y 356 / TIME_Y 330`），与设计稿有 ±10 px 偏差，以实机为准微调。

### 5.3 封面规则

| 场景 | 表现 |
|---|---|
| 正常 | 当前曲目封面铺满 480×480，整体压暗，文字直接叠在上面 |
| 加载中 | 保留上一张（降亮）+ 角标 |
| 无封面 / 404 | 占位图（默认专辑图标 + 曲名首字），不黑屏 |
| 服务离线 | 保留最后一张 + "离线"角标，不清空 |

封面走 PSRAM 缓冲（≥160 KB），下载成功再切图，避免撕裂。

### 5.4 待机与时钟

- 无操作 10 s 隐去控件（`ui_idle_s`），进全屏封面
- 暂停 60 s 亮出全屏时钟（`clock_pause_s`）
- 无操作 30 min 熄屏（`off_min`）
- 封面样式两态：满屏封面 / 黑胶唱盘（`cover_mode`，默认黑胶）

### 5.5 歌词

封面区下方 3–5 行，当前行高亮，上下渐隐。以活动服务播放进度为唯一时钟，偏差 >1.5 s 重对齐。无歌词显示"该曲目暂无歌词"，获取失败给一次性 3 s 提示 + 重试入口。歌词区渲染失败收起到占位，不得整屏崩溃。

`[实测]` MA 队列条目的 `media_item.metadata` 里带整段歌词，单条约 2.4 KB，随 `player_queues/items` 一起返回，不必单独拉。

### 5.6 其他页面

- 歌曲列表：深墨蓝灰底，无缩略图，行高 54–64 px，当前行淡青底 + 左侧 3 px 青竖线，滚动加载
- 音量浮层：贴顶通栏，高 67 px，仅底边圆角 20，左喇叭图标 + 可拖条 + 数值；3 s 无操作自动收起；**浮层存在期间吞掉所有垂直手势**
- 离线：顶部横幅 + 服务名，不清屏

---

## 6. 实体按键

| 键 | 行为 | 依据 |
|---|---|---|
| **GPIO18（Key3）** | 短按 = 播放/暂停；长按 ≥3.0 s = 电源菜单（关机/重启/设置入口） | `[代码]` `BTN_LONG_MS 3000`，25 ms 去抖，按住期间轮询到 3.0 s 立即判长按，不等松手 |
| **BOOT（GPIO0）** | 长按 1.5 s = 接入方式面板（本地/网络接入） | `[实测]` 面板已弹出并成功切换 |
| **PWR（PWRON）** | 不参与任何播放控制，保留原生电源用途 | 硬件时序 `[无法确认]` |

规则：

1. 达到长按阈值即进菜单，**不再触发**一次播放/暂停。
2. 未达阈值按短按处理。
3. 未定义的长按、双击、组合键一律不实现。
4. 电源菜单是模态，10 s 无操作自动取消；出现后 1 s 内触摸不计入选择。
5. 关机走 AXP2101 断电，寄存器序列 `[无法确认]` 前只允许"重启"真实可用，关机项置灰并注明原因。

---

## 7. 交互：触摸 / 摇一摇 / 语音 / AI 小智

### 7.1 触摸

| 手势 | 行为 | 判定 |
|---|---|---|
| 点左 1/3 | 上一首 | `x < 160` |
| 点中 1/3 | 播放/暂停 | `160 ≤ x ≤ 320` |
| 点右 1/3 | 下一首 | `x > 320` |
| 点底部音量图标 | 开音量浮层 | 图标矩形内 |
| 点底部模式图标 | 切模式（本地三态） | 图标矩形内 |
| 顶部下滑 | 歌曲列表 | 起点 `y < 120`，`dy > 60` |
| 底部上滑 | 设备页（设置/配网/关于） | 起点 `y > 340` |
| 点进度条拖动 | seek | 松手后下发 |

按钮区（上一首/圆环/下一首/底部两图标）**只认点击，不认滑动**；区域内拖动不切歌、不触发暂停。触摸长按阈值设 1 s（默认 400 ms 太易误触）。

不实现左右滑动切歌：CST9217 硬件手势能力未核实，LVGL 侧也只有单点 pointer 事件。

### 7.2 摇一摇

| 项 | 值 | 来源 |
|---|---|---|
| 功能 | 下一首 | `[代码]` |
| 阈值 | 1800 mg（可调 800–4000） | `app_cfg/shake_mg` |
| 判定 | 连续 2 拍超阈值才认 | `SHAKE_HOLD_SAMPLES 2` |
| 冷却 | 1500 ms（可调 300–5000），冷却期内连摇忽略 | `app_cfg/shake_cd_ms` |
| 采样 | 50 ms（20 Hz） | `[代码]` |
| 生效条件 | 活动服务正在播放；熄屏/模态/配网态不响应 | 规定 |
| 反馈 | 切歌动效 + 轻提示音 | 规定 |
| 降级 | IMU 不可用时整项失效，其余控制照常 | `[代码]` |

另有"被拿起"回调，阈值 450 mg，只用于点亮屏幕，不参与切歌判定。

### 7.3 屏幕朝下

| 项 | 值 |
|---|---|
| 判定 | `|z| > 800 mg` 且 `x,y < 350 mg`，持续 1500 ms；Z 极性符号默认 -1，反了改 +1 |
| 动作 | 暂停 + 熄屏 |
| 翻回 | ≤15 min 自动续播；>15 min 不续播，显示"点按继续" |
| 朝下期间 | 摇一摇/点击分区不生效；任一实体键唤醒并退出朝下态 |
| 续播窗口 | 15 min（可调 1–60），存 `app_cfg/resume_min` |

### 7.4 语音链路（本地唤醒 + 云端对话）

- 唤醒：ESP-SR WakeNet9，模型 `wn9_nihaoxiaozhi_tts`，唤醒词 **「你好小智」**，`[实测]` 只认完整四字
- 上行：16 kHz Opus，960 样本切片；下行 Opus 解码到 ES8311
- 会话态：`idle → connecting → listening → speaking → idle`，屏幕要有对应状态字与动效
- 打断：唤醒词再命中或触摸"停止"即 `abort`
- 采样率 `[实测]` 服务端 16000 / 设备 24000 不一致，日志有 `resampling may cause distortion`，需在音频管线内做一次显式重采样，别靠默认路径

### 7.5 AI 小智操控 MA（本任务的增量核心）

**落点**：`main/mcp_server.cc` 的 `McpServer::AddCommonTools()`，沿用现网 11 个工具用过的 `AddTool(name, desc, PropertyList, lambda)` 形式与 `self.` 命名。工具由服务端 LLM 触发，设备侧执行。

必须新增的工具集（工具名、参数、行为写死，不得改名）：

| 工具名 | 参数 | 行为 | 失败返回 |
|---|---|---|---|
| `self.ma.play_pause` | 无 | `players/cmd/play_pause` 打到目标播放器 | `"MA 未连接"` / `"未配置播放器"` |
| `self.ma.next` | 无 | `players/cmd/next` | 同上 |
| `self.ma.previous` | 无 | `players/cmd/previous` | 同上 |
| `self.ma.set_volume` | `volume:int 0–100` | `players/cmd/volume_set`，改的是**播放端音量** | `"服务端拒绝"` |
| `self.ma.play_search` | `query:string` | `music/search` → 取 `tracks[0].uri` → `player_queues/play_media` | `"没找到这首歌"` |
| `self.ma.play_index` | `index:int` | `player_queues/play_index` | `"队列没有这一项"` |
| `self.ma.now_playing` | 无 | `players/get` + `player_queues/get`，返回 `曲名/艺术家/状态/进度/队列位置` | `"读不到状态"` |
| `self.ma.list_players` | 无 | `players/all`，返回 `name/available` 列表 | 同上 |
| `self.ma.select_player` | `name:string` | 按 name 匹配后写 NVS 并回读确认 | `"没有这个播放器"` |
| `self.ha.call_service` | `domain,service,entity_id,data?` | 预留，调 HA REST `/api/services/<domain>/<service>` | `[待确认]` 是否本期启用 |

实现要求：

1. 回调里**不做 LVGL 操作**，只发命令 + 返回文本；UI 刷新走已有的状态回读链路。
2. 单次 HTTP 超时 3 s，重试 1 次；总耗时超过 6 s 直接返回失败文本，别让语音侧干等。
3. 每个工具的返回文本要是"人话"，能被 TTS 直接念出来（例如"已切到下一首"、"音量现在 40"）。
4. 命令下发后必须回读一次确认，避免"说了但没生效"。
5. `[实测]` 现有小智固件里 `AddTool` 的 lambda 捕获 `board`/`display`，新增 MA 工具需注入一个 MA 客户端单例，禁止在 lambda 里 new。

**从 1.0 工程平移的部分**（`D:\控制Music Assistant\firmware\main\`）：`ma_client.c/h` 的请求与解析逻辑、`app_params.c` 的参数表、`imu_ctrl.c` 的摇一摇与朝下、`wake_word.c` 的 AFE 喂帧。平移时保留其 `[实测]` 注释，别当噪声删掉。

### 7.6 音量语义（必须先定死，否则语音必错）

- 用户说"音量调到 40" → 改 **MA/播放端音量**（`players/cmd/volume_set`）
- 用户说"你自己小点声" / "屏幕太亮" → 改**设备本地**（`self.audio_speaker.set_volume` / `self.screen.set_brightness`）
- 两者不联动、不互相覆盖；`self.ma.now_playing` 返回里要能区分这两个值

---

## 8. 优先级与冲突规则

仲裁链，自上而下，高层压住低层：

1. **模态层**（配网页、接入方式面板、电源菜单、全屏错误页）：除"取消/关闭"外，所有输入屏蔽。
2. **语音会话层**：`listening`/`speaking` 期间，触摸与 GPIO18 仍可用；摇一摇改为"打断当前对话 + 切下一首"（一次性，不连击）。
3. **朝下态**：暂停 + 熄屏，摇一摇与点击分区不生效；实体键可唤醒退出。
4. **切歌类**：点击分区、摇一摇、语音选歌、`self.ma.next` 同属一类。300 ms 窗口内只执行**第一个**，其余丢弃并给轻提示，不排队、不叠加。
5. **切歌 vs 暂停**：同时到达时切歌优先，切完保持播放态。
6. **长按 vs 短按**：达阈值进电源菜单，且不补发播放/暂停。
7. **播放指令已在执行**：后续同类指令忽略并反馈，禁止出现"UI 显示播放但服务端已暂停"的不确定态。

任何仲裁结果都必须落到一个明确状态，并有一次可见/可听的反馈。

---

## 9. 网络与配网

### 9.1 凭据存储（NVS，不写进固件）

| 命名空间 | 键 | 用途 |
|---|---|---|
| `wifi` | `ssid` / `password`（第 0 组，可带 `channel`） | STA 连接，最多 10 组 |
| `wifi` | `access_mode`（i32：0=网络接入，1=本地接入） | 决定 OTA 地址 |
| `app_cfg` | `ui_idle_s` / `off_min` / `clock_pause_s` / `resume_min` / `shake_mg` / `shake_cd_ms` / `vol_step` / `cover_mode` | 屏上可调参数 |
| `cfg` | `ma_url` / `ma_token` / `ha_url` / `ha_token` / `xz_mode` / `xz_url` | 服务凭据，经设备网页填写 |

`[实测]` 整片 `merged-binary.bin` 从 `0x0` 写入会把 `0x9000–0xD000` 的 NVS 覆盖成 `0xFF`，WiFi 与令牌全丢。日常迭代只写 app 分区 `0x20000`。

### 9.2 配网流程

1. 无凭据 → 开 SoftAP（热点名 `Xiaozhi-B0D4`，`[实测]` softAP MAC 后缀 B0D5 时页面为 `http://192.168.4.1`），屏幕显示二维码
2. 手机扫码进网页：SSID/密码 + MA 地址/令牌 + HA 地址/令牌 + 接入方式 + OTA 地址
3. 保存 → 写 NVS → `esp_restart()`
4. 有凭据但连不上 → 60 s 内重试 3 次，失败退回二维码页并显示原因（密码错/超时/信号弱）

### 9.3 接入方式切换（设备屏幕）

满屏浮层：标题"接入方式"，两个 340×92 按钮"本地接入 / 网络接入"，当前项带"（当前）"。

- 入口：首次开机 `access_mode` 缺失时自动弹；之后 **BOOT 长按 1.5 s** 重开
- 点选 → 写 NVS `access_mode` → `EraseKey("ota_url")` → 显示"已切到本地/网络接入，重启中…" → 1.2 s 后 `esp_restart()`
- 本地 = `http://192.168.50.247:8003/xiaozhi/ota/`；网络 = `https://api.tenclass.net/xiaozhi/ota/`（需在 xiaozhi.me 激活，6 位码）
- `[实测]` 面板标签**不得**显式 `lv_obj_set_style_text_font`。主题刷新会销毁 `LvglCBinFont` 对象，样式里留野指针 → `InstrFetchProhibited` 崩溃。字体一律继承。

### 9.4 重连

WiFi 与 MA 各自独立退避：1 s → 2 s → 5 s → 15 s → 30 s 封顶，界面持续显示"正在重连…"。

`[实测]` 信号 -70 ~ -80 dBm 时出现过连续 `auth/assoc` 失败（`reason: 15`，四次握手超时）。建议 RSSI < -75 时在状态字区提示"信号弱"，并优先使用已记住的 `channel` 直连，不做全信道扫描。

---

## 10. 异常处理矩阵

| 场景 | 提示 | 回退 | 禁止 |
|---|---|---|---|
| WiFi 连不上 | 原因 + 重试按钮 | 60 s×3 后退回二维码页 | 无限静默重试 |
| MA 离线/令牌失效 | 顶部"MA 离线"横幅 | 自动退避重连 + 手动重试；Roon 可用则接管并提示 | 静默失败 |
| MA 返回 500（shuffle/repeat） | 一次轻提示"该功能服务端不支持" | 保留本地三态显示 | 反复重试打服务端 |
| 目标播放器不在线 | "播放器不在线" | `players/all` 重选可用项 | 假装已播放 |
| 封面 404 | 占位图 | 不重试（本地 .ape 必 404） | 黑屏 |
| 歌词缺失/失败 | 占位或一次性提示 | 静态全文 / 重试入口 | 影响封面与控制 |
| 麦克风不可用 | "麦克风不可用"，语音入口置灰 | 按键/触摸照常 | 静默 |
| 小智不可达 | "语音助手不可用" | 本地搜歌 / 按键 | 静默 |
| 唤醒未命中 | "没听到，请再说一次" | 重试 | — |
| 语音识别失败 | "没听清" | 回退手动 | — |
| IMU 不可用 | 设置页标"传感器不可用" | 摇一摇/朝下整体失效，其余照常 | 静默 |
| OTA 404/校验失败 | "检查更新失败" | 用当前版本继续跑 | 卡在启动页 |
| NVS 被整片刷覆盖 | 开机自动弹接入方式面板 | 网页重填凭据 | 用编译期常量兜底 |
| 歌词/列表渲染异常 | 收起到占位 | 重启渲染管线 | 整屏崩溃 |

---

## 11. 验收标准

| ID | 操作 | 预期 | 状态 |
|---|---|---|---|
| AC-01 | 上电 | 竖屏 480×480，五带布局完整，无横屏、无触摸错位 | `[已通过]` |
| AC-02 | 喊"你好小智" | 命中唤醒，进入 listening，屏幕状态字变化 | `[已通过]` |
| AC-03 | 说"下一首" | MA 实际切歌，回读索引 +1，TTS 回"已切到下一首" | 待实现 |
| AC-04 | 说"暂停" | MA state 变 paused，界面同步 | 待实现 |
| AC-05 | 说"放稻香" | `music/search` 命中并 `play_media`，封面与曲名同步刷新 | 待实现 |
| AC-06 | 说"音量调到 40" | `volume_set` 后回读 40，播放端音量真变 | 待实现 |
| AC-07 | 说"你自己小声点" | 只改设备扬声器音量，MA 音量不变 | 待实现 |
| AC-08 | 说一句 MA 未覆盖的话（如"帮我订机票"） | 明确回"暂不支持"，不产生任何控制副作用 | 待实现 |
| AC-09 | 拔掉 MA 服务后说话 | "MA 未连接"，按键触摸仍可用，恢复后自动重连 | 待实现 |
| AC-10 | 长按 BOOT 1.5 s | 弹出接入方式面板，点"本地接入"后重启并 `Access mode: local` | `[已通过]` |
| AC-11 | 长按 GPIO18 3 s | 进电源菜单，松手不触发播放/暂停；10 s 无操作自动退出 | 待验证 |
| AC-12 | 摇一摇 | 切下一首；1.5 s 内连摇不重复切 | `[代码已实现]` |
| AC-13 | 屏幕朝下 10 min 后翻回 | 续播；朝下 16 min 翻回不续播，显示"点按继续" | 待验证 |
| AC-14 | 断开 WiFi 30 s 恢复 | 自动连回，中途有"正在重连"提示 | 待验证 |
| AC-15 | 断网状态下按键/触摸 | 全部仍可用，无卡死无黑屏 | 待验证 |
| AC-16 | 构建 | `idf.py build` 通过，工程内无 Arduino 依赖 | `[已通过]` |

---

## 12. 交付物

1. 代码改动清单（文件 + 函数），MCP 工具注册处给出行号级定位
2. 构建命令与产物 SHA256
3. 刷机命令：`python -m esptool --chip esp32s3 -p COM9 -b 921600 write-flash --flash-mode dio --flash-size 16MB --flash-freq 80m 0x0 merged-binary.bin`
4. 只刷 app 的命令（保 NVS）：同上，地址改 `0x20000`，文件改 `xiaozhi.bin`
5. 回滚命令：写回 `MA音乐遥控1.0.bin` 至 `0x0`，附 SHA256 校验
6. 串口验收日志：每条 AC 至少一行可观测证据

---

## 13. 不许做的事

- 不引入 Arduino，不换框架
- 不新增硬件按键、不改电源硬件能力
- 不写死任何 `[无法确认]` 的寄存器值
- 不在 MCP 回调里碰 LVGL，不在 LVGL 回调里做 HTTP
- 不用 `lv_obj_set_style_text_font` 持有主题字体裸指针
- 不静默失败，不用黑屏兜底
- 不把 WiFi 密码、MA 令牌写进源码或提交记录
- 不承诺 MA 侧播放模式生效（服务端 500 已实测）
