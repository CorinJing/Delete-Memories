# 人生删除事务所 · 到站叫我

![雨夜末班车](art/last_stop.png)

第一章可玩版 v0.1.0，使用 Godot 4.7.2 制作。去世一周的报站员，昨夜在公交车上念出了刚启用的新站名。许照和沈砚必须查明声音的来源，再决定谁能留住它。

## 开始

在 Godot 项目管理器中导入本目录的 `project.godot`，按 F5。建议使用 macOS 和 16:9 窗口。已包含美术与音频，运行游戏无需网络、Python 或语音服务。

| 操作 | 功能 |
|---|---|
| 点击场景标记或车内站点 | 自动走近并调查 |
| WASD 或方向键 | 行走，车内左右键转向 |
| 鼠标拖动 | 第一人称转向 |
| E / Q / B | 调查附近物件 / 切换调查员 / 线索板 |
| 点击播放器波形 | 跳到指定时间 |
| Esc | 返回或暂停 |
| 空格或回车 | 继续单选对话 |

先核验委托和三件数字遗物，再询问家属。左上角会更新下一步提示。首次接案后开放角色切换，找到回收站里的时长差异后可以去旧居。可选遗物影响材料清单。所有处置均为游戏模拟，不会访问个人文件或向外发送消息。

调查进度自动保存在 macOS 的 `~/Library/Application Support/LastStopOffice/laststop.json`。回执簿保留七种方案各自的最近一次结果。通关后可以回到处置前尝试其他分支。重新开始会覆盖当前调查，不清除回执簿。

## 构建与验证

本机需安装 Godot 4.7.2、Xcode 命令行工具。构建脚本在应用内带上 Godot 通用二进制、引擎许可和 PCK，做本机临时签名，未做 Apple 公证。应用和缓存不进版本库。

```sh
export GODOT="/Applications/Godot.app/Contents/MacOS/Godot"
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . -- --verify
./production/build-macos.sh
"build/人生删除事务所.app/Contents/MacOS/LastStop" --headless -- --verify
```

测试用独立存档覆盖两条路线、错误选项、读档、七种处置和章末。正常运行不带 `--verify`。未安装到应用程序目录时将 GODOT 指向实际引擎文件即可。

## 资源

- 现实与数据空间由 `scripts/world.gd` 使用 Godot 网格构建，包含两位现场人物、场景和交互位置。
- [原画与图标生成记录](docs/image-prompts.md)使用内置 ImageGen。四张剧情图由 Godot 按图集读取。
- 关键报站、证词与私人录音采用本机系统合成语音临时配音。环境声、敲击、铃音和音乐由 `production/mix.py` 合成。若要面向公众发行，建议替换临时人声并复核素材许可。
- [原始剧情与关卡大纲](docs/chapter-01.md)包含剧透。实装的调查采用第三人称斜俯视与第一人称混合，拼接和线索配对用点选完成。

## 本机实机画面

| 许照 · 事务所 | 沈砚 · 数据车厢 |
|---|---|
| ![事务所](docs/preview/office.png) | ![数据车厢](docs/preview/bus.png) |
| ![林家旧居](docs/preview/home.png) | ![调查录音](docs/preview/review.png) |

快捷验证命令为 `./tests/verify.sh`。两条路线均应打印 `receipts: 7`，末行应为 `VERIFY failures=0`。
