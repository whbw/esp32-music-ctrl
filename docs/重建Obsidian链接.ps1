# 重建 Obsidian 硬链接
# 用途：Obsidian 库里的项目文档是指向源文件的硬链接（同一 inode，源改即同步）。
# 但如果源文件被"删除后重建"（某些编辑器/工具用 tmp+rename 的方式落盘），inode 会变，
# 库里的链接就变成一份孤立的旧副本。这时跑一次本脚本，重新指向即可。
# 日常不需要运行。

$root = 'D:\我的文件\Documents\Obsidian Vault\ESP32-音乐控制器'
$src  = 'D:\控制Music Assistant'

$map = @(
  @{ sub = '规格与计划'; f = '产品规格-音乐播放控制器-v1.0.md' },
  @{ sub = '规格与计划'; f = '固件架构与实施计划-v1.md' },
  @{ sub = '规格与计划'; f = '规格落位表-2026-11-14.md' },
  @{ sub = '规格与计划'; f = 'T-11-ROON接入前置取证-2026-11-14.md' },
  @{ sub = '进度存档';   f = '进度存档-2026-11-13.md' },
  @{ sub = '进度存档';   f = '进度存档-2026-11-15.md' },
  @{ sub = '进度存档';   f = '进度存档-2026-11-16.md' },
  @{ sub = '说明与手册'; f = '使用说明-ESP32音乐控制器.md' },
  @{ sub = '说明与手册'; f = '开发环境说明.md' },
  @{ sub = '说明与手册'; f = 'ESP32-S3开发资源与技能清单.md' },
  @{ sub = '说明与手册'; f = '官方文档学习笔记-ESP32-S3-Touch-AMOLED-2.16.md' }
)

foreach ($m in $map) {
    $d = Join-Path $root $m.sub
    if (-not (Test-Path -LiteralPath $d)) { New-Item -ItemType Directory -Path $d | Out-Null }
    $link   = Join-Path $d $m.f
    $target = Join-Path $src $m.f
    if (-not (Test-Path -LiteralPath $target)) {
        Write-Host "MISSING 源文件: $target" -ForegroundColor Yellow
        continue
    }
    if (Test-Path -LiteralPath $link) { Remove-Item -LiteralPath $link -Force }
    try {
        New-Item -ItemType HardLink -Path $link -Target $target -ErrorAction Stop | Out-Null
        Write-Host "OK   $($m.sub)\$($m.f)"
    } catch {
        Write-Host "FAIL $($m.sub)\$($m.f) : $($_.Exception.Message)" -ForegroundColor Red
    }
}

# 固件工程的 README 放在库根
$link0 = Join-Path $root 'README-固件工程.md'
$t0 = 'D:\esp32-music-ctrl\README.md'
if (Test-Path -LiteralPath $t0) {
    if (Test-Path -LiteralPath $link0) { Remove-Item -LiteralPath $link0 -Force }
    try {
        New-Item -ItemType HardLink -Path $link0 -Target $t0 -ErrorAction Stop | Out-Null
        Write-Host "OK   README-固件工程.md"
    } catch {
        Write-Host "FAIL README-固件工程.md : $($_.Exception.Message)" -ForegroundColor Red
    }
}

Write-Host "`n验证（应能同时列出源与库两个路径）：" -ForegroundColor Cyan
& 'C:\Windows\System32\fsutil.exe' hardlink list (Join-Path $src '进度存档-2026-11-16.md')
