# 1.3.5
- 升级 `targetSdkVersion` 至 `26.0.0`（API 26 基线），`compatibleSdkVersion` 保持 `5.0.2(14)`，新能力均通过 `PlatformSupport` 运行时门禁与降级
- 新增 `CcPlayer.stopAsync()` / `resetAsync()`，`releaseAsync()` 等待底层播放器异步释放完成，清理步骤异常不中断后续流程且可重试
- 新增 `IPlayerAsync` 实现：`AvPlayerImpl` 真正等待 `stop`/`reset`/`release`，`IjkPlayer` 同步实现同一接口
- 修复 `CcPlayerPool.recycle()` / `destroy()` 未等待播放器清理完成的问题，避免池实例残留媒体源与状态
- 修复 `MediaSource` 生命周期不可复用：`createFile()` 记录路径并支持 `prepareForUse()` 重新打开 fd/rawfile；`release()` 幂等
- 修复 `AvPlayerImpl.setMediaSource()` 释放顺序：重置旧播放器 → 释放旧源（非同一对象）→ 打开新源 → 设置新源
- API 26+ 本地源优先使用 `createMediaSourceWithFd()` 构造 `media.MediaSource` 并传递 `PlaybackStrategy`
- 统一网络源走 `createMediaSourceWithUrl()` + `setMediaSource(source, strategy)`，无 header 网络源与本地源的 `PlaybackStrategy` 均生效
- 修复播放器尚未创建完成时设置网络源导致的空指针，统一排队到创建完成后再设置
- 修复错误回调双发，每次故障仅上报一次；修复 `setSurface()` / `bindXComponent()` 重绑 Surface 不生效的问题
- 修复缓冲进度只增不减：seek/切源/reset 时重置并按 duration 截断；移除 `getDuration()` 高频调试日志
- `setLooper()` 增加状态守卫与异常捕获，prepared/playing/paused/completed 状态自动应用
- 播控中心：seek 按真实播放状态上报；`setPlaySpeed()` / `setLooper()` / `setVolume()` 后刷新状态；注册 `setSpeed` / `setLoopMode` / `setTargetLoopMode` 命令；API 24+ 同步 `setBackgroundPlayMode()`；API 26 声明 `setMediaCenterControlType()`；`AVPlaybackState` 补齐 `volume` / `maxVolume` / `muted`
- 修复 `CcPlayer.bindAvSession()` 未等待内部绑定完成的问题
- 统一 AspectRatio 语义：`FILL` 保持比例铺满并裁切，`STRETCH` 拉伸铺满 view；`PlayerViewLogic` 在尺寸/视频尺寸变化时重算
- 新增 `CcPlayerView` / `CcPlayerViewV2` 播放器换绑处理（V2 通过 `@Monitor("player")` 自动重绑监听与 Surface；V1 在页面复用/尺寸变化时同步）与唯一 XComponent id
- `PipManager` 所有 `PiPWindow` 调用补充 `canIUse` 门禁；`startPip()` 失败时移除已添加监听并复位；新增 `isPipActive()`（API 23+）
- `CcPlayer.isFeatureSupported()` 支持委托自定义 `IPlayerCapability` 实现；`IjkPlayer` 明确返回不支持
- 新增 `CcPlayer.getVolume()`，`CcPlayerPool.destroy()` 返回 `Promise<void>` 串行等待释放
- 修复 `CcGestureOverlay` 设置窗口亮度未捕获异常导致的构建告警
- 新增 `StabilitySample` 示例页与 hypium 单元测试（AspectRatio 五组比例、ListenerRegistry、mock IPlayer 异步生命周期）
- 依赖 `@seagazer/ccplayer-base` 升级至 1.0.4

# 1.3.4
- 新增 `CcPlayer.releaseAsync()`，按序等待画中画、后台任务、播控中心清理完成后再释放播放器；`release()` 保留为兼容入口
- 新增 `CcPlayer.setAudioFocusStrategy()` 与 `getAudioFocusStrategy()`，音频焦点默认策略与自定义监听解耦
- 新增 `CcPlayer.isFeatureSupported()`，用于查询当前播放内核支持的能力
- 新增 `CcPlayer.getPlaySpeed()` / `isLooper()` / `getVideoWidth()` / `getVideoHeight()`，用于同步播控中心状态
- 修复 `AvPlayerImpl` 释放时未释放当前媒体源，导致本地文件描述符泄漏的问题
- 修复 `AvPlayerImpl` 释放后仍持有已销毁 player 引用的问题，释放后置空并重置内部状态
- 修复 `AvSessionManager.release()` 未注销 `playNext`/`playPrevious`、未等待 `deactivate`/`destroy` 的问题
- 修复播控中心 `AVPlaybackState` 缺少 `speed`/`bufferedTime`/`videoWidth`/`videoHeight`/`loopMode` 的问题，进度条可显示缓冲区间
- 修复 `PipManager` 重复调用 `startPip()` 导致监听重复添加的问题，新增幂等保护；controller 重建前先注销旧事件
- 修复手势状态使用全局单例导致同页多播放器串扰的问题，`GestureLiveData` 支持按播放器实例分通道
- 修复双击监听只有单个槽位的问题，改为监听器集合
- 修复 seek 后手动置为 `STATE_STARTED` 早于系统回调的问题，播放状态统一由系统 `stateChange` 驱动
- 监听器由数组改为 `ListenerRegistry`（Set），重复添加不再触发重复回调
- 降低 `getPlayerState()` 日志级别，减少高频查询的日志噪声
- 依赖 `@seagazer/ccplayer-base` 升级至 1.0.3

# 1.3.3
- CcPlayerView的customAspectRatioValue改成可选字段
- 优化细节问题
- targetSdkVersion更新至6.1.0（API23）

# 1.3.2
- 移除3.1/3.2兼容性代码，降低库体积
- 优化重构，大面积完善和剥离历史代码
- 同步ijk插件，使用ijk插件时新增多路视频同时播放能力
- 画面比模式AspectRatio新增Custom自定义选项，用户可根据实际业务自定义画面宽高比

# 1.3.1
- 手势优化，双击暂停/播放事件归一至GestureOverlay，CcPlayerView默认不再提供双击事件功能
- CcPlayerView新增onDoubleClickAction接口，供用户自定义双击事件逻辑
- 细节优化

# 1.3.0
- 修复#29buffering状态时序导致播放器PlayState回调不准的问题
- 修复#37实时流setLoop异常问题，后续setLoop接口需要用户自己判断当前状态机，否则可能设置失败

# 1.2.9
- 修复prepare状态无法设置播放倍速，音量及seek问题
- 同步@seagazer/ccplayer-ijk修复部分问题

# 1.2.8
- 修复complete后重新播放会先触发buffer回调导致暂停问题
- 修复首播出现异常后还需要用户手动reset才可播放问题

# 1.2.7
- lib-base调整为远程依赖
- 同步ccplayer-ijk修复部分问题

# 1.2.6
- CcPlayerView组件优化
- CcPlayer新增bindXComponent接口，取替setSurface和setXComponentController接口（废弃）
- 支持IjkPlayer扩展插件，需配合@seagazer/ccplayer-ijk使用

# 1.2.5
- 降低兼容版本至5.0.2(14)

# 1.2.4
- 完善播放动作，新增状态机判定及执行失效告警提示
- 修复CcLoadingOverlay在Error状态下不隐藏的问题
- 开放MediaSourceType接口，用户可继承MediaSource实现自定义资源
- 优化各个Overlay样式设置接口

# 1.2.3

- 新增setSeekMode接口，seek默认模式由SEEK_PREV_SYNC变更为SEEK_CLOSEST(Api 12+)
- 修复CcControllerOverlay时长显示异常问题

# 1.2.2

- CcGestureOverlay组件优化，状态管理自动化，用户无需再关注CcPlayerView状态回调，专注设置自定义UI样式即可
- 增加缓冲相关接口:addOnBufferProgressChangedListener/removeOnBufferProgressChangedListener/getBufferPosition
- enablePip增加navigationId参数，退出页面保持pip状态

# 1.2.1

- 修复视频进入缓冲状态后无法执行seek操作问题
- 修复CcControllerOverlay视频时长为0仍然可以拖动进度条问题
- CcLoadingOverlay增加自动监听缓冲状态显隐，优化默认UI界面
- 优化内部状态机

# 1.2.0

- 当宽高为0时将抛出异常改为logE提示，解决部分用户需要从0开始动态刷新size的场景出现异常问题
- AvSessionManager优化，实现统一由CcPlayer代理

# 1.1.9

- 修复默认GestureOverlay会频繁获取媒体时长问题
- 优化媒体播放组件性能

# 1.1.8

- 状态机增加网络buffer请求状态通知

# 1.1.7

- 项目结构重构优化
- CcPlayer新增addOnPipStateChangedListener(/remove)监听pip状态接口
- UI组件性能优化

# 1.1.6

- 新增CcPlayerViewV2组件，提供给状态管理框架V2版本应用使用
- CcPlayerView和CcPlayerViewV2组件，新增修改默认手势亮度和音量值接口
- CcGestureOverlay组件新增handleGestureAction接口提供默认手势处理策略
- 优化部分Overlay组件接口的尺寸参数，由number类型扩展为Length类型
- CcPlayer新增setKeepScreenOn接口控制屏幕是否常亮
- 修复使用同个CcPlayer实例进行视频和音乐混播场景，pip接口报错问题
- 在MediaLogger关闭下，增加关键的告警和异常信息日志输出

# 1.1.5

- 新增获取本地文件视频缩略图接口
- 优化默认提供的Overlay组件

# 1.1.4

- 新增CcControllerOverlay，提供默认媒体控制操作UI组件
- 新增CcTitleBarOverlay，提供默认媒体标题显示UI组件
- CcLoadingOverlay更新为接口范式，新增loading文本设置接口
- 提供更多的overlay样式设置接口

# 1.1.3

- 适配5.0.1 Api 13
- 增加CcGestureOverlay，提供默认手势操作UI组件（接口范式，配合NodeContainer使用）
- 增加CcLoadingOverlay，提供默认视频加载UI组件（属性绑定范式）
- CcPlayer的addOnAudioFocusChangeListener修改为addOnAudioFocusChangedListener
- CcPlayer的addOnVolumeChangedListener回调接口中增加音量参数
- CcPlayerView优化手势判定，提供手势区域设置接口，增加手势滑动阻尼系数设置
- CcPlayerView初始默认亮度设置为0.5，回调中可通过window的开放接口设置亮度值
- CcPlayerView手势音量控制改为AvPlayer的开放接口，初始默认音量为1，回调中可通过CcPlayer的setVolume修改音量
- 修复部分接口文档描述错误

# 1.1.2

- 增加addOnAudioFocusChangeListener接口，提供音频焦点监听能力和默认的音频焦点处理策略
- 增加removeOnAudioFocusChangeListener接口，提供音频焦点监听能力和默认的音频焦点处理策略
- 清除框架内部冗余的非关键日志信息

# 1.1.1

- 增加CcPlayerPool接口，提供播放器实例缓存池管理能力
- 修复一些问题

# 1.1.0

- 增加setPlaySpeed播放倍速接口
- 性能优化
- 修复一些问题

# 1.0.9

- 增加开启PIP画中画接口
- 性能优化

# 1.0.8

- 修复竖屏视频场景宽高比测量异常问题

# 1.0.7

- 增加视频宽高比切换动效
- 增加切换媒体资源监听
- CcPlayerView组件的surface创建和销毁回调增加surfaceId参数
- 修复一些问题

# 1.0.6

- 适配OpenHarmony 5.0-Release和HarmonyOS Next
- 项目整体重构，适配Api12新特性
- CcPlayerView组件重构，删除fullSdk系统接口
- CcPlayer增加AvSession播控中心能力
- CcPlayer增加后台播放能力
- 不再兼容5.0以下版本

# 1.0.5

- 适配4.1
- CcPlayerView组件增加onSurfaceCreated接口
- 修复部分场景因为创建播放器实例接口执行太慢导致播放时序错乱问题
- 开放PlayerView供next版本使用

# 1.0.4

- 废弃3.2及以下接口
- 优化适配4.1版本
- 增加PlayerView适配next版本

# 1.0.3

- 修复部分问题

# 1.0.2

- 性能优化
- 对OpenHarmony原生接口异常问题进行容错处理

# 1.0.1

- 升级适配4.0release
- 组件性能优化
- 注意：本库引用了系统接口，需使用系统签名和fullSdk
- 如果在4.0以下系统上使用出现api兼容性问题，建议使用1.0.0版本

# 1.0.0

- 支持音频/视频播放
- 视频播放组件，支持视频宽高比设置，手势控制音量、亮度、播放进度
- OpenHarmony 3.1 和 3.2+ 自适应使用 AvPlayer 或 AudioPlayer 或 VideoPlayer
- 注意：本库引用了系统接口，需使用系统签名
