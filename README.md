# Underground Drift | 夜岭追走

一条 4.178 km 的原创封闭山路。夜间从驾驶座追赶蓝色双门跑车，率先冲线获胜。漂移积分、贴近时间、碰撞数另外统计，不改变冲线顺序。

![刹车入弯，游戏实机截帧](docs/cockpit.jpg)

[16 秒有声预览](docs/preview.mp4) · [三分钟自动追走](docs/demo.mp4) · [左旧右新画面对照](docs/before-after.jpg) · [计划和测量说明](PLAN.md)

上面的截图与视频保留为原版基线。新版可看 [同机位座舱对照](docs/asset-comparison.jpg)（左默认，右 3D；上刹车，下过弯）、[3D 实机截图](docs/concept.jpg) 和 [资产来源及候选清单](docs/ASSETS.md)。

## 开始

在 Finder 双击 `Play.command`，或在 Godot 4.8 中导入 `project.godot`，按 F5。首次运行需要导入模型和纹理。默认引擎位置是 `~/Documents/games/Godot.app/Contents/MacOS/Godot`，可用 `GODOT_BIN` 环境变量覆盖。

默认使用带视差的二维左驾座舱。在项目目录运行以下命令可试用 **3D 概念车座舱**。去掉 `--demo` 可手动驾驶，去掉 `--concept` 可用默认座舱走同一条演示路线。

```zsh
./Play.command -- --concept --demo
```

试装车的方向盘原本在车身中央，不是最终左驾车型。转向和仪表随车况变化；两个版本都没有实时后视镜，前车模型相同。

先按 **V** 看一次自动追走。注意前车刹车时机、车灯扫过的路肩和弯道出口。按 **V** 回到标题，再按住 **W**，三秒倒数后起步。弯前先松油减速，入弯短按方向键和空格，松开手刹并回正。连续长按方向键容易撞护栏。

| 按键 | 功能 |
| --- | --- |
| Enter / W / ↑ | 从标题或结算页开始手动驾驶 |
| WASD / 方向键 | 油门、左右转向、脚刹，自动换挡 |
| 空格 | 手刹 |
| H | 右下角计时 → 详情 → 隐藏比赛叠层 |
| P / Esc | 暂停、继续。切出游戏后需要手动继续 |
| R / M | 重来 / 静音切换 |
| V | 进入自动追走，或退出演示回到标题 |

## 协作开发（克隆、开分支、改着玩）

仓库是公开的，任何人都可以克隆后运行和修改：

1. 安装 [Godot 4.8](https://godotengine.org/download/)（请用 4.8 稳定版；4.7 及更早版本可能无法直接打开，4.9+ 一般兼容但未完整测试）。
2. 克隆：`git clone https://github.com/JIAQI13/underground-drift.git`
3. 打开 Godot → Import → 选择项目里的 `project.godot`，等首次导入完成后按 F5。macOS 也可以直接双击 `Play.command`（脚本会自动找 Godot；找不到时用 `GODOT_BIN` 指定可执行文件路径）。
4. 开自己的分支随便改：`git checkout -b my-tweak`，改完 `git add` / `git commit` / `git push`。

没有主仓库写权限时，先在 GitHub 页面点 **Fork**，再从自己的 Fork 克隆、推送分支，最后发 Pull Request 回来。想直接在主仓库开分支，让 owner 在 **Settings → Collaborators** 邀请你的 GitHub 账号即可。

## 如何调画面

- `game/stage.gd`：相机位置、倾斜、预瞄、车灯、环境光与 Filmic 映射。曝光补偿由前车刹车强度、距离和转弯幅度平滑驱动，不是逐像素测光。
- `game/lens.gdshader`：座舱和外景共用镜头畸变、尾灯光晕、玻璃散射与动态颗粒。速度拖影主要放在挡风玻璃边缘，减少对道路中心的干扰。
- `world/asphalt.gdshader`：按米设置路面与林地纹理比例，叠加补缝、轮迹和磨损标线。`world/forest.gd` 分块布置林木与地被。
- `world/roadside.gd`：路肩岩石和蕨类的分布及可见距离。`art/low_beam.gd`：主灯投影的截止线和热点，非实测配光。
- `ui/cockpit.gd`：默认座舱。`art/concept.gd`：可选 3D 座舱的方向盘、仪表显示面和刹车灯反光。两者共用带转向辅助的简化驾驶模型，演示有独立的跟车控制，不是玩家成绩。

## 验证与录制

在项目目录运行：

```zsh
./Play.command -- --demo
./Play.command --headless --script res://tests/drive.gd
./Play.command --headless --script res://tests/smoke.gd
./Play.command --headless --script res://tests/smoke.gd -- --demo
./Play.command --headless --script res://tests/smoke.gd -- --demo --concept
./Play.command --write-movie /tmp/ud-run.avi --fixed-fps 30 --disable-vsync --script res://tests/movie.gd -- --demo
```

最后一条是离线录制，演示结束会保留约一秒结算画面。只有电影录制模式中的自动演示不受失焦暂停影响。录制固定帧率不代表实时游戏帧率。亮度分析另外需要 Python 3、NumPy、FFmpeg 和 ffprobe；运行游戏不需要这些工具。

## 素材和来源

- [Poly Haven: Asphalt 04](https://polyhaven.com/a/asphalt_04)，Sergej Majboroda 拍摄，Jenelle van Heerden 处理，铺设尺度约 4.04 m。
- [Poly Haven: Forest Floor](https://polyhaven.com/a/forest_floor)，eye-candy.xyz，铺设尺度约 2.14 m。
- 两套材质均使用 [CC0](https://polyhaven.com/license)，位于 `art/ground/`。每套含 1K 漫反射、OpenGL 法线、ARM（环境遮蔽、粗糙度、金属度）三张图。
- `art/scans/` 中的月夜 HDRI、苔岩与蕨类来自 Poly Haven（CC0）。作者和转换记录见 [资产清单](docs/ASSETS.md)。
- `art/concept_interior.glb` 改编自 [Car Concept](https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/CarConcept)，© 2024 Darmstadt Graphics Group GmbH，模型和纹理：Eric Chadwick，[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)。已裁剪车身、调整材质并替换仪表；原商标不在授权内。分发时请保留署名、来源、许可及改动说明。
- 前车、路线、林木、默认二维座舱和驾驶音效由项目代码生成。[夜间追走参考片](https://www.youtube.com/watch?v=UYH8KF5qwvg) 仅用于构图与节奏分析。两段 MP4 均为游戏内录制，不含原片的画面或声音。
