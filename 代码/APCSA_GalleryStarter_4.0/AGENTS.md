# 弦馆 · Chord Museum V2.1

## 接手时先看

这是当前可运行的 Processing 4 Java 模式工程。主入口为 `APCSA_GalleryStarter.pde`，使用 P3D。先读 `DESIGN_SPEC.md`、`CHANGELOG.md` 和 `README_TEACHER_AND_STUDENT_GUIDE.md`。在本目录开发，主文件与草图文件夹必须同名。原来的 D 盘课堂工程可以独立运行。

## 工程约定

- 保留老师的 Painting、Statue、GalleryLight、Room1_Mythology、Room2_StudentTemplate、Doorway 接口，保留两组各四幅画和两座雕塑。V 键可切回原始双展厅，改输入或相机时要复测该模式的两个方向。
- 对班级作品的修改应从对应 Room 类开始。MuseumCollection 引用这些对象和原始元数据。不要把学生作品、AI 生成影像和原作局部混为同一来源。
- 楼板、展墙、门窗和楼梯在 MuseumArchitecture。家具、展柜、户外景观在 MuseumDetails。墙体与可碰撞物注册到 MuseumPlan，HUD 使用同一份边界。改几何时一起检查碰撞、灯光贴图、地图和 MuseumTour 的路线。
- 北为 -Z，上为 -Y，100 单位约 1 米。地面 Y=130，二楼 Y=-280。楼梯坡高与眼高分开，滑铲、惯性跳和上下楼均应连续。
- 先提交不透明结构和展品，再画玻璃，最后画 HUD。维护 P3D 的深度写入、着色器和矩阵状态配对。材质编号由 MuseumMesh 和 data/chord.frag 共用。
- 灯光、导览和展签动画按时间推进。保留玩家按 P 开合展签、离开时倒放、点按 C 滑铲、空格起跳和切换预设时的渐变。不要把导览速度绑定到刷新率。
- 资源只用 data/ 相对路径。不要引入 Three.js 运行时、外部资产服务器或依赖用户本机的路径。FFmpeg 仅用于导出项目外的演示视频。

## V2.1 维护

- 临时画作优先编辑 `data/exhibit_overrides.json`，加载顺序见 `MuseumCollection.applyReplacements()`。图片和展签一起回退。检查原图、竖图、横图和缺图。
- `ShanghaiSky` 用上海时区，后台只请求固定城市的天气数据。渲染线程负责采样及渐变。保持离线估算、跨日校验和 T 键回到同步模式。更换时间源要测夏冬、清晨及午夜。
- 每件作品通过 `ExhibitSpot` 共享灯头、光照贴图和展品着色参数。改灯轨坐标时检查二楼和展柜。光照分层贴图要关闭各向异性过滤，避免层边界出现横纹。新增纹理要在首次绑定前统一注册。
- 顺序为不透明结构、展品、室外降水、当前帧颜色与深度、玻璃、SSAO、摄影保存和 HUD。注意摄影后读缓冲可能指向上一帧。用 `MuseumScreen` 配对恢复 P3D 状态。
- `VisitorLook` 在窗口失焦时释放鼠标，Tab 切换。测试脚本用 `-Dchord.test=true` 禁止占用桌面光标。修改跳跃时测主梯侧跳、扶手限位和斜坡的连续高度。

## 验证

在项目根目录的 PowerShell 运行 `./checks/Run-GalleryChecks.ps1`。默认用 Program Files 下的 Processing，其他安装位置可用 `-ProcessingHome` 指定。加上 `-MeasureFps` 可顺序测试 0 到 4 号视角的帧率。需要可用的桌面与 OpenGL。检查源码在 checks/，构建、测试快照和临时数据在系统临时目录，脚本打印路径。

修改后复看入口、两翼展柜、二层专题厅及回廊、水庭与露台，检查不同时间的曝光、中文排版、展签内容和模型动画。用真实渲染帧测性能，避免把视频编码帧率当作现场帧率。变动同步到设计说明与日志。
