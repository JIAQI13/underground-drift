# Underground Drift：写实资产清单

[同机位对照](asset-comparison.jpg) · [3D 座舱单帧](concept.jpg) · [启动说明](../README.md)

对照图上排是 8.9 秒的刹车，下排是 125 秒的过弯。左列为默认二维座舱，右列为 `--concept` 试装。两列使用**同一版外景和车灯**，不代表更换环境资产前后的差异。

## 已导入工程

以下模型、纹理可在本地运行，不需要登录或联网。环境来自 [Poly Haven，CC0](https://polyhaven.com/license)，座舱另按 CC BY 4.0 署名。

| 来源与作者 | 文件 | 工程内处理 |
| --- | --- | --- |
| [Narrow Moonlit Road](https://polyhaven.com/a/narrow_moonlit_road)，Greg Zaal | `art/scans/narrow_moonlit_road_1k.hdr` | 1K 月夜全景只用于环境反射，不替换天空背景，不直接照亮树林。 |
| [Rock Moss Set 01](https://polyhaven.com/a/rock_moss_set_01)，Kless Gyzen | `art/scans/rock_moss_set_01.glb` | 6 个岩石网格，单个约 5,000 至 16,548 三角面，82 m 外裁剪。 |
| [Fern 02](https://polyhaven.com/a/fern_02)，Rob Tuytel 扫描、Rico Cilliers 建模 | `art/scans/fern_02.glb` | 4 个蕨类网格，单个 784 至 2,384 三角面，52 m 外裁剪。将单独的透明遮罩合入颜色贴图，避免叶片变成矩形。 |
| [Asphalt 04](https://polyhaven.com/a/asphalt_04) 与 [Forest Floor](https://polyhaven.com/a/forest_floor) | `art/ground/` | 沿用已有 1K 颜色、OpenGL 法线和 ARM 贴图，保留原来的米制尺度、磨损和车辙。 |
| [Car Concept](https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/CarConcept)，Eric Chadwick | `art/concept_interior.glb` | 可选 3D 座舱。保留转向轴和镜面，动态仪表由项目绘制。前车仍使用程序生成的双门跑车。 |

两个路肩 GLB 都由源 glTF 与 1K 贴图打包而成。Godot 导入时使用内嵌纹理并生成 LOD。[路肩脚本](../world/roadside.gd) 按固定种子选取网格，用包围盒半径让出行车道；它们是装饰物，不改变赛道碰撞。

### 3D 座舱署名与修改

**Car Concept**，© 2024 Darmstadt Graphics Group GmbH。模型和纹理：Eric Chadwick。[源项目](https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/CarConcept) · [完整 GLB](https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Assets/main/Models/CarConcept/glTF-Binary/CarConcept.glb) · [上游许可声明](https://github.com/KhronosGroup/glTF-Sample-Assets/blob/main/Models/CarConcept/LICENSE.md) · [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)。上游基于 Unity Fan 的 [CC0 概念车](https://sketchfab.com/3d-models/free-concept-car-004-public-domain-cc0-4cba124633eb494eadc3bb0c4660ad7e) 制作。

原作中的 Khronos 标志（© 2015 Khronos Group）与 3D Commerce 标志（© 2017 Khronos Group）适用[独立商标声明](https://github.com/KhronosGroup/glTF-Sample-Assets/blob/main/LICENSES/LicenseRef-LegalMark-Khronos.txt)，不包含在模型的 CC BY 授权中。导出游戏或再分发改编模型时，请把本节的署名、来源、许可及改动说明一并提供给接收者；不要假定 `docs/` 会进入导出包。

- 本次检查的原始 GLB 的 SHA-256 为 `c272098089d78c5cd9fd9f24ff50ee8acf8d932c55f2d55fc10adb6c8998966b`。原文件共 101 个节点、213,347 个三角面。四轮、转向轴 `InteriorSteeringCylinder` 和左右外后视镜可独立定位，镜片有独立 `Mirror` 材质。原始仪表是静态发光贴图，没有独立机械指针。
- 本地裁去轮组、发动机、大部分外部网格、车牌和方向盘徽标，移除材质变体与原发光贴图，内饰调整为炭灰色。保留 48 个节点、84,804 个三角面。仅 `--concept` 加载该 GLB。
- [试装脚本](../art/concept.gd) 驱动转向轴，将 768 × 288 的 `SubViewport` 贴到仪表显示面，实时更新车速、转速与挡位。前车制动时局部灯光模拟红光。原车是中置方向盘，移动整个座舱对齐相机不等于改成左驾；没有接入实时镜面。

## 完整车辆候选

仅核对商品页或公开预览，**未购买、未取得源文件、未在 Godot 验证**。优先索要驾驶员眼位的无后期截图和节点树截图，而不是车外渲染图。

| 优先级 | 资产与页面 | 取舍 |
| --- | --- | --- |
| 首选 | Kinetic Vehicles，Generic Sport Car with interior GameReady：[Fab](https://www.fab.com/listings/8e584a96-5fce-4b3a-bb8d-f69291e78c99) / [CGTrader](https://www.cgtrader.com/3d-models/car/sport-car/generic-sport-car-with-interior-gameready) | Fab 列出 GLB、FBX 和可动方向盘、车轮、车门、仪表指针。带内饰版 79 个对象，每车至多 20 万三角面、9 个材质。左驾、近景精度、两针独立轴心及镜片材质仍需确认。 |
| 备选 | 3D-Poly-Forge，[Sport Coupe](https://www.cgtrader.com/3d-models/car/sport-car/sport-coupe-car) | 页面列出 Blender、FBX、glTF，提及仪表指针与方向盘动画。需确认导出后仍保留拆件、镜片材质及无品牌版本。 |
| 不付费试验候选 | Kinetic Vehicles，[Generic Hatchback](https://sketchfab.com/3d-models/car-generic-hatchback-gameready-with-interior-9d21deaa0174412283965baf323133a1) | 约 24 万三角面，作者称方向盘、脚踏、挡把、车轮和雨刷可动。需登录下载；[Free Standard](https://sketchfab.com/licenses) 不是 CC0。 |
| 仅作前车候选 | MMC Works，[Generic Sport Coupé](https://sketchfab.com/3d-models/generic-sport-coupe-car-820a13c4831c41959ce75e6c2014e882) | CC BY 4.0，作者标明简化内饰，不优先用于第一人称驾驶。 |

**购前核验**：从左侧驾驶位检查 A 柱、挡风玻璃边缘、方向盘缝线和中控纹理；查看 GLB 中方向盘、速度针、转速针和四轮各自的节点、轴心与朝向；确认左右外镜和车内镜片可独立换材质。公开仓库不放未经许可的商城源文件。按具体商品及购买时的条款核对授权，参见 [Fab Standard License](https://www.fab.com/eula)。

## 环境候选

| 目标 | 页面与筛选结果 |
| --- | --- |
| 护栏与裂缝 | Quixel [Modular Metal Guardrail Kit](https://www.fab.com/listings/0b951efd-22b0-4c8c-a34b-420bad7e0977) 有 glTF / FBX，单段约 3.73 m；[Asphalt Crack](https://www.fab.com/listings/faf4ac0f-c456-44e1-9d72-895c67d3a860) 带透明遮罩。未领取，按单项许可判断，不预设全库免费。 |
| 沥青变化 | ambientCG [Asphalt033](https://ambientcg.com/a/Asphalt033) 偏暗粗粒，[Asphalt031](https://ambientcg.com/a/Asphalt031) 偏浅灰，[CC0 许可](https://docs.ambientcg.com/license/)。可先对同一弯道做路面明暗对比，不替换整条路。 |
| 林木 | Poly Haven [Pine Tree 01 文件清单](https://api.polyhaven.com/files/pine_tree_01) 与 [Fir Tree 01 文件清单](https://api.polyhaven.com/files/fir_tree_01) 的 1K glTF 仍分别引用约 905 MiB 和 456 MiB 的几何数据，未下载。备选 [Casuarina 10/16 m](https://www.fab.com/listings/ff78351e-8a1c-47b2-8c94-afa653913070) 有多级 LOD，但树种不像山松，暂留原林木。 |

## 近光灯与实测参考

**当前画面**：[主灯设置](../game/stage.gd) 保留广角铺光，在 72 m 主灯上使用 [256 × 256 原创灰度投影](../art/low_beam.gd)，模拟右侧通行时左低右高的截止线及热点。它不是实测 IES，也没有按以下报告标定。Godot 的 [light_projector](https://docs.godotengine.org/en/stable/classes/class_light3d.html#class-light3d-property-light-projector) 需要开启阴影并使用 Forward+ 或 Mobile。

| 参考来源 | 适合怎么用 |
| --- | --- |
| [NHTSA，2018 Toyota Camry LED，108-CAN-22-001，第 12 页](https://static.nhtsa.gov/odi/ctr/9999/TRTR-647670-2022-001.pdf#page=12) | 第 12、22 页分别有左、右灯近光测点。左灯样本 LH1 峰值 52,169 cd，位于右 0.2°、下 0.5°。两灯热点均偏右，不应简单左右翻转。 |
| [NHTSA，2018 Mazda 3 LED，108-CAN-19-001，第 10 页](https://static.nhtsa.gov/odi/ctr/9999/TRTR-645910-2019-001.pdf#page=10) | 左灯 LH1 峰值 38,782 cd；可比较同一俯角下道路左右两侧光强。两份报告都是离散测点，不是可直接导入的完整配光文件。 |
| [Beam Synth](https://github.com/jalibakthermk/beamSynth) / [在线工具](https://jalibakthermk.github.io/beamSynth/) | 可生成非对称合成近光 IES，软件使用 MIT 许可；生成结果并非实灯扫描。本次没有引入其代码或输出。 |
| [IES Library](https://ieslibrary.com/browse) / [授权说明](https://ieslibrary.com/help/licenses) | 未找到同时可核实量产车型、实测来源和源文件再分发权限的近光数据。没有将网站预览图或报告图表打包进工程。 |

下次校准时，按角度把光强投到主灯纹理，考虑灯轴俯角和光锥本身的衰减。不要直接使用路面照度照片，否则会把透视与距离衰减算两次。
