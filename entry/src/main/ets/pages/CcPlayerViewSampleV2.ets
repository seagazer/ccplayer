import {
    AspectRatio,
    CcControllerOverlay,
    CcGestureOverlay,
    CcLoadingOverlay,
    CcPlayer,
    CcPlayerViewV2,
    CcTitleBarOverlay,
    MediaSourceFactory,
    PlayerState
} from '@seagazer/ccplayer';
import { common, wantAgent } from '@kit.AbilityKit';
import {
    PIP_STATE_ABOUT_TO_START,
    PIP_STATE_ABOUT_TO_STOP,
    PIP_STATE_STARTED,
    PIP_STATE_STOPPED,
    playerStateLabel,
    toast
} from '../Extensions';
import { Logger } from '../Logger';
import { AppColor, AppFont, AppRadius, AppSpace } from '../common/Theme';

const TAG = '[CcPlayerViewSampleV2]'
const LOADING_DELAY = 800
const CONTROLLER_HIDE_DELAY = 2500

interface OnlineSource {
    title: string
    url: string
}

const ONLINE_SOURCES: OnlineSource[] = [
    {
        title: '在线 MP4',
        url: 'https://sf1-cdn-tos.huoshanstatic.com/obj/media-fe/xgplayer_doc_video/mp4/xgplayer-demo-360p.mp4'
    },
    {
        title: 'HLS 流',
        url: 'https://sf1-cdn-tos.huoshanstatic.com/obj/media-fe/xgplayer_doc_video/hls/xgplayer-demo.m3u8'
    }
]

interface RatioOption {
    label: string
    ratio: AspectRatio
    customValue: number
}

const RATIO_OPTIONS: RatioOption[] = [
    { label: 'AUTO', ratio: AspectRatio.AUTO, customValue: 1 },
    { label: '21:9', ratio: AspectRatio.W_21_9, customValue: 1 },
    { label: '16:9', ratio: AspectRatio.W_16_9, customValue: 1 },
    { label: '4:3', ratio: AspectRatio.W_4_3, customValue: 1 },
    { label: 'FILL', ratio: AspectRatio.FILL, customValue: 1 },
    { label: 'STRETCH', ratio: AspectRatio.STRETCH, customValue: 1 },
    { label: '1:1', ratio: AspectRatio.CUSTOM, customValue: 1 }
]

/**
 * 视频组件 V2 示例：使用状态管理 V2（@ComponentV2 / @Local / @Param）驱动 CcPlayerViewV2，
 * 播放网络 MP4 与 HLS 流，流程与 V1 版本一致。
 */
@ComponentV2
export struct CcPlayerViewSampleV2 {
    private player = new CcPlayer(this.getUIContext().getHostContext()!)
    @Local ratio: AspectRatio = AspectRatio.AUTO
    @Local customRatioValue: number = 1
    @Local state: PlayerState = PlayerState.STATE_NOT_INIT
    @Local pipActive: boolean = false
    @Local controlsVisible: boolean = false
    @Param navigationId: string = ''
    private sourceIndex: number = 0
    private ijkXComponentId: string = 'ccplayer_view2_sample'
    private preparedListener = () => {
        Logger.d(TAG, 'prepared= ' + this.player.getDuration())
    }
    private stateChangedListener = (state: PlayerState) => {
        this.state = state
        Logger.d(TAG, 'new state= ' + state)
    }
    private errorListener = (code: number, message: string) => {
        Logger.e(TAG, 'play error= ' + code + ', ' + message)
        toast(this.getUIContext(), '播放失败：' + message)
    }
    private pipStateChangedListener = (state: number, reason: string) => {
        Logger.d(TAG, 'pip state= ' + state + ', reason= ' + reason)
        this.pipActive = state === PIP_STATE_ABOUT_TO_START || state === PIP_STATE_STARTED ||
            state === PIP_STATE_ABOUT_TO_STOP
        if (state === PIP_STATE_STOPPED) {
            this.player.stopPip()
        }
    }
    private loadingOverlay: CcLoadingOverlay = new CcLoadingOverlay(this.player)
    private gestureOverlay: CcGestureOverlay = new CcGestureOverlay(this.player)
    private controllerOverlay: CcControllerOverlay = new CcControllerOverlay(this.player)
    private titleOverlay: CcTitleBarOverlay = new CcTitleBarOverlay(this.player)
    private controllerHideTimer: number = -1
    private loadingTimer: number = -1
    private active: boolean = true

    aboutToAppear(): void {
        // 使用 ijk 扩展插件时，先设置自定义内核再创建 CcPlayerViewV2：
        // const ijkPlayer = new IjkPlayer()
        // ijkPlayer.setXComponentId(this.ijkXComponentId)
        // this.player.setPlayer(ijkPlayer)
        this.player.setKeepScreenOn(this.getUIContext(), true).catch((e: Error) => {
            Logger.w(TAG, 'set keep screen on error= ' + JSON.stringify(e))
        })
        this.player.addOnPipStateChangedListener(this.pipStateChangedListener)
        // 配置默认 Overlay 的样式
        this.gestureOverlay.setTextSize(16)
        this.gestureOverlay.setIconSize(18)
        this.gestureOverlay.setTextColor(AppColor.onStage)
        this.controllerOverlay.setTextSize(12)
        this.controllerOverlay.setTextColor(AppColor.onStage)
        this.controllerOverlay.setSliderTrackColor('#66FFFFFF')
        this.controllerOverlay.setSliderBlockColor(AppColor.onStage)
        this.controllerOverlay.setSliderSelectedColor(AppColor.accentOnStage)
        this.loadingOverlay.setLoadingText('加载中…')
        this.loadingOverlay.setTextSize(13)
        this.loadingOverlay.setLoadingSize(40)
        // 绑定播控中心（HarmonyOS），绑定成功后开启后台播放
        const context = this.getUIContext().getHostContext()! as common.UIAbilityContext
        this.player.bindAvSession(this.getUIContext().getHostContext()!, 'CcPlayerViewSampleV2', 'video', {
            wants: [{
                bundleName: context.abilityInfo.bundleName,
                abilityName: context.abilityInfo.name
            }],
            requestCode: 0x112,
            actionType: wantAgent.OperationType.START_ABILITIES,
            wantAgentFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG]
        }).then(() => {
            this.player.setBackgroundPlayEnable(true).catch((e: Error) => {
                Logger.e(TAG, 'set background play error= ' + JSON.stringify(e))
            })
        }).catch((e: Error) => {
            Logger.e(TAG, 'bind av session error= ' + JSON.stringify(e))
        })
        this.player
            .addOnPreparedListener(this.preparedListener)
            .addOnStateChangedListener(this.stateChangedListener)
            .addOnErrorListener(this.errorListener)
    }

    aboutToDisappear(): void {
        this.active = false
        this.player.setKeepScreenOn(this.getUIContext(), false).catch((e: Error) => {
            Logger.w(TAG, 'set keep screen on error= ' + JSON.stringify(e))
        })
        this.clearTimers()
        this.player
            .removeOnPreparedListener(this.preparedListener)
            .removeOnStateChangedListener(this.stateChangedListener)
            .removeOnErrorListener(this.errorListener)
        this.player.removeOnPipStateChangedListener(this.pipStateChangedListener)
    }

    private clearTimers(): void {
        if (this.controllerHideTimer >= 0) {
            clearTimeout(this.controllerHideTimer)
            this.controllerHideTimer = -1
        }
        if (this.loadingTimer >= 0) {
            clearTimeout(this.loadingTimer)
            this.loadingTimer = -1
        }
    }

    private loadSource(index: number): void {
        this.sourceIndex = index
        if (this.loadingTimer >= 0) {
            clearTimeout(this.loadingTimer)
            this.loadingTimer = -1
        }
        const source = ONLINE_SOURCES[index]
        this.player.setMediaSource(MediaSourceFactory.createUrl(source.title, source.url), () => {
            if (!this.active) {
                return
            }
            // 模拟短暂加载，用于展示 LoadingOverlay
            this.loadingTimer = setTimeout(() => {
                this.loadingTimer = -1
                this.player.start()
            }, LOADING_DELAY)
        })
    }

    private togglePlay(): void {
        if (this.state === PlayerState.STATE_STARTED || this.state === PlayerState.STATE_BUFFER_START) {
            this.player.pause()
        } else if (this.state === PlayerState.STATE_COMPLETED) {
            this.player.startTo(0)
        } else {
            this.player.start()
        }
    }

    private playNext(): void {
        this.loadSource((this.sourceIndex + 1) % ONLINE_SOURCES.length)
        this.showControls()
    }

    private selectRatio(option: RatioOption): void {
        if (option.ratio === AspectRatio.CUSTOM) {
            this.customRatioValue = option.customValue
        }
        this.ratio = option.ratio
    }

    private togglePip(): void {
        if (!this.player.canUsePip()) {
            toast(this.getUIContext(), '当前设备不支持画中画')
            return
        }
        this.runPipAction()
    }

    private async runPipAction(): Promise<void> {
        try {
            if (this.pipActive) {
                await this.player.stopPip()
            } else {
                await this.player.enablePip(this.navigationId)
                await this.player.startPip()
            }
        } catch (e) {
            Logger.e(TAG, 'pip action error= ' + JSON.stringify(e))
        }
    }

    private showControls(): void {
        if (this.controllerHideTimer >= 0) {
            clearTimeout(this.controllerHideTimer)
            this.controllerHideTimer = -1
        }
        this.controlsVisible = true
        this.titleOverlay.setVisible(true)
        this.controllerOverlay.setVisible(true)
    }

    private scheduleHideControls(): void {
        if (this.controllerHideTimer >= 0) {
            clearTimeout(this.controllerHideTimer)
        }
        this.controllerHideTimer = setTimeout(() => {
            this.controllerHideTimer = -1
            this.controlsVisible = false
            this.titleOverlay.setVisible(false)
            this.controllerOverlay.setVisible(false)
        }, CONTROLLER_HIDE_DELAY)
    }

    private isPlaying(): boolean {
        return this.state === PlayerState.STATE_STARTED || this.state === PlayerState.STATE_BUFFER_START
    }

    @Builder
    CardHeader(title: string, subtitle: string) {
        Column({ space: 2 }) {
            Text(title)
                .fontSize(AppFont.body)
                .fontWeight(FontWeight.Medium)
                .fontColor(AppColor.textPrimary)
            Text(subtitle)
                .fontSize(AppFont.caption)
                .fontColor(AppColor.textTertiary)
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
    }

    build() {
        NavDestination() {
            Scroll() {
                Column({ space: 16 }) {
                    // 视频画面 + 默认 Overlay
                    RelativeContainer() {
                        CcPlayerViewV2({
                            xComponentId: this.ijkXComponentId, // 使用 ijk 插件时必须设置
                            player: this.player,
                            asRatio: this.ratio,
                            renderType: XComponentType.SURFACE,
                            customAspectRatioValue: this.customRatioValue,
                            // 需要自定义手势处理时可监听该回调，参考下方注释：
                            // onGestureAction: (type: GestureType, percent: number, isTouchUp: boolean) => {
                            //     this.gestureOverlay.setGestureType(type)
                            //     this.gestureOverlay.setGesturePercent(percent)
                            // },
                            onSurfaceCreated: () => {
                                this.loadSource(0)
                            }
                        })
                        NodeContainer(this.gestureOverlay)
                            .alignRules({
                                center: { anchor: '__container__', align: VerticalAlign.Center },
                                middle: { anchor: '__container__', align: HorizontalAlign.Center }
                            })
                        if (this.controlsVisible) {
                            Row()
                                .width('100%')
                                .height(64)
                                .linearGradient({
                                    angle: 180,
                                    colors: [[AppColor.scrimTransparent, 0], ['#B3000000', 1]]
                                })
                                .alignRules({
                                    bottom: { anchor: '__container__', align: VerticalAlign.Bottom }
                                })
                                .hitTestBehavior(HitTestMode.None)
                        }
                        NodeContainer(this.controllerOverlay)
                            .alignRules({
                                bottom: { anchor: '__container__', align: VerticalAlign.Bottom }
                            })
                        NodeContainer(this.titleOverlay)
                            .alignRules({
                                top: { anchor: '__container__', align: VerticalAlign.Top }
                            })
                        NodeContainer(this.loadingOverlay)
                            .alignRules({
                                center: { anchor: '__container__', align: VerticalAlign.Center },
                                middle: { anchor: '__container__', align: HorizontalAlign.Center }
                            })
                    }
                    .width('100%')
                    // 舞台采用 3:2 非标比例，与 21:9 / 16:9 / 4:3 / 1:1 均不重合，便于看出每种比例模式与 FILL / STRETCH 的差异
                    .aspectRatio(3 / 2)
                    .borderRadius(AppRadius.card)
                    .clip(true)
                    .backgroundColor(AppColor.stage)
                    .onTouch((event: TouchEvent) => {
                        if (event.type === TouchType.Down) {
                            this.showControls()
                        } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
                            this.scheduleHideControls()
                        }
                    })

                    Column({ space: 2 }) {
                        Text('单击显示控制栏 · 双击暂停/播放 · 横向滑动调进度')
                            .fontSize(AppFont.caption)
                            .fontColor(AppColor.textTertiary)
                        Text('左半屏上下滑动调亮度 · 右半屏上下滑动调音量')
                            .fontSize(AppFont.caption)
                            .fontColor(AppColor.textTertiary)
                    }
                    .width('100%')
                    .alignItems(HorizontalAlign.Center)

                    Column({ space: 14 }) {
                        Row({ space: 12 }) {
                            Column({ space: 2 }) {
                                Text('播放控制')
                                    .fontSize(AppFont.body)
                                    .fontWeight(FontWeight.Medium)
                                    .fontColor(AppColor.textPrimary)
                                Text('状态管理 V2 · 网络地址与 HLS 流切换')
                                    .fontSize(AppFont.caption)
                                    .fontColor(AppColor.textTertiary)
                            }
                            .layoutWeight(1)
                            .alignItems(HorizontalAlign.Start)

                            Row({ space: 6 }) {
                                Column()
                                    .width(6)
                                    .height(6)
                                    .borderRadius(3)
                                    .backgroundColor(AppColor.accent)
                                Text(playerStateLabel(this.state))
                                    .fontSize(AppFont.caption)
                                    .fontWeight(FontWeight.Medium)
                                    .fontColor(AppColor.accent)
                                    .maxLines(1)
                            }
                            .padding({ left: 10, right: 10, top: 5, bottom: 5 })
                            .backgroundColor(AppColor.accentSoft)
                            .borderRadius(AppRadius.chip)
                        }
                        .width('100%')
                        .alignItems(VerticalAlign.Top)

                        Row({ space: 12 }) {
                            Button({ type: ButtonType.Circle, stateEffect: true }) {
                                SymbolGlyph(this.isPlaying() ? $r('sys.symbol.pause') : $r('sys.symbol.play_fill'))
                                    .fontSize(22)
                                    .fontColor([AppColor.onAccent])
                            }
                            .width(52)
                            .height(52)
                            .backgroundColor(AppColor.accent)
                            .onClick(() => {
                                this.togglePlay()
                            })

                            Blank()

                            Button({ type: ButtonType.Capsule, stateEffect: true }) {
                                Row({ space: 6 }) {
                                    SymbolGlyph($r('sys.symbol.forward_end_fill'))
                                        .fontSize(16)
                                        .fontColor([AppColor.textPrimary])
                                    Text('下一个')
                                        .fontSize(AppFont.label)
                                        .fontWeight(FontWeight.Medium)
                                        .fontColor(AppColor.textPrimary)
                                }
                            }
                            .height(40)
                            .padding({ left: 16, right: 16 })
                            .backgroundColor(AppColor.surfaceAlt)
                            .onClick(() => {
                                this.playNext()
                            })

                            Button({ type: ButtonType.Capsule, stateEffect: true }) {
                                Row({ space: 6 }) {
                                    SymbolGlyph($r('sys.symbol.rectangle_on_rectangle'))
                                        .fontSize(16)
                                        .fontColor([AppColor.textPrimary])
                                    Text(this.pipActive ? '退出画中画' : '画中画')
                                        .fontSize(AppFont.label)
                                        .fontWeight(FontWeight.Medium)
                                        .fontColor(AppColor.textPrimary)
                                }
                            }
                            .height(40)
                            .padding({ left: 16, right: 16 })
                            .backgroundColor(AppColor.surfaceAlt)
                            .onClick(() => {
                                this.togglePip()
                            })
                        }
                        .width('100%')
                        .alignItems(VerticalAlign.Center)
                    }
                    .width('100%')
                    .padding(AppSpace.card)
                    .backgroundColor(AppColor.surface)
                    .borderRadius(AppRadius.card)
                    .border({ width: 1, color: AppColor.stroke })
                    .alignItems(HorizontalAlign.Start)

                    Column({ space: 14 }) {
                        this.CardHeader('画面比例', 'AspectRatio · FILL 拉伸填充，STRETCH 保持比例裁切填充')
                        Flex({ wrap: FlexWrap.Wrap }) {
                            ForEach(RATIO_OPTIONS, (option: RatioOption) => {
                                Text(option.label)
                                    .fontSize(AppFont.caption + 1)
                                    .fontWeight(this.ratio === option.ratio ? FontWeight.Medium : FontWeight.Regular)
                                    .fontColor(this.ratio === option.ratio ? AppColor.accent : AppColor.textSecondary)
                                    .padding({ left: 14, right: 14, top: 8, bottom: 8 })
                                    .backgroundColor(this.ratio === option.ratio ? AppColor.accentSoft : AppColor.surfaceAlt)
                                    .borderRadius(AppRadius.chip)
                                    .border({ width: 1, color: this.ratio === option.ratio ? AppColor.accent : Color.Transparent })
                                    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.94 })
                                    .animation({ duration: 150, curve: Curve.EaseOut })
                                    .margin({ right: 8, bottom: 8 })
                                    .onClick(() => {
                                        this.selectRatio(option)
                                    })
                            }, (option: RatioOption) => option.label)
                        }
                        .width('100%')
                    }
                    .width('100%')
                    .padding(AppSpace.card)
                    .backgroundColor(AppColor.surface)
                    .borderRadius(AppRadius.card)
                    .border({ width: 1, color: AppColor.stroke })
                    .alignItems(HorizontalAlign.Start)
                }
                .width('100%')
                .padding({ left: AppSpace.page, right: AppSpace.page, top: 12, bottom: 32 })
            }
            .width('100%')
            .height('100%')
            .scrollBar(BarState.Off)
            .edgeEffect(EdgeEffect.Spring)
            .align(Alignment.Top)
        }
        .width('100%')
        .height('100%')
        .title({ main: '视频组件 V2', sub: 'CcPlayerViewSampleV2' }, { backgroundColor: AppColor.background })
        .backgroundColor(AppColor.background)
        .onWillDisappear(() => {
            // 注意：导航组件需要在 onWillDisappear 中释放
            this.player.releaseAsync().catch((e: Error) => {
                Logger.e(TAG, 'release error= ' + JSON.stringify(e))
            })
        })
    }
}
