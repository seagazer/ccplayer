import {
    AspectRatio,
    CcControllerOverlay,
    CcGestureOverlay,
    CcLoadingOverlay,
    CcPlayer,
    CcPlayerView,
    CcTitleBarOverlay,
    PlayerState
} from '@seagazer/ccplayer';
import { common, wantAgent } from '@kit.AbilityKit';
import {
    createAssetsSource,
    FeatureItem,
    playerStateLabel,
    queryFeatures,
    toast,
    VIDEO_SOURCES,
    PIP_STATE_ABOUT_TO_START,
    PIP_STATE_ABOUT_TO_STOP,
    PIP_STATE_STARTED,
    PIP_STATE_STOPPED
} from '../Extensions';
import { Logger } from '../Logger';
import { AppColor, AppFont, AppRadius, AppSpace } from '../common/Theme';
import { ChoiceChip } from '../components/ChoiceChip';
import { SectionCard } from '../components/SectionCard';
import { ButtonVariant, IconButton, SampleButton } from '../components/SampleButton';

const TAG = '[CcPlayerViewSample]'
const LOADING_DELAY = 800
const CONTROLLER_HIDE_DELAY = 2500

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
 * 视频组件示例：演示 CcPlayerView 与默认手势/控制/标题/加载 Overlay 的组合方式，
 * 以及画面比例切换、画中画与内核能力查询。
 */
@Component
export struct CcPlayerViewSample {
    private player = new CcPlayer(this.getUIContext().getHostContext()!)
    @State ratio: AspectRatio = AspectRatio.AUTO
    @State customRatioValue: number = 1
    @State playerState: PlayerState = PlayerState.STATE_NOT_INIT
    @State pipActive: boolean = false
    @State controlsVisible: boolean = false
    @State features: FeatureItem[] = []
    @State navigationId: string = ''
    private sourceIndex: number = 0
    private preparedListener = () => {
        Logger.d(TAG, 'prepared= ' + this.player.getDuration())
    }
    private stateChangedListener = (state: PlayerState) => {
        this.playerState = state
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
        this.player.setKeepScreenOn(this.getUIContext(), true).catch((e: Error) => {
            Logger.w(TAG, 'set keep screen on error= ' + JSON.stringify(e))
        })
        this.player.addOnPipStateChangedListener(this.pipStateChangedListener)
        // 配置默认 Overlay 的样式，可按业务需要自由调整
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
        this.player.bindAvSession(this.getUIContext().getHostContext()!, 'CcPlayerViewSample', 'video', {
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
        // 查询当前内核支持的能力
        this.features = queryFeatures(this.player)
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
        // 释放并等待画中画、后台任务、播控中心清理完成
        this.player.releaseAsync().catch((e: Error) => {
            Logger.e(TAG, 'release error= ' + JSON.stringify(e))
        })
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
        this.player.setMediaSource(createAssetsSource(VIDEO_SOURCES[index]), () => {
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
        if (this.playerState === PlayerState.STATE_STARTED || this.playerState === PlayerState.STATE_BUFFER_START) {
            this.player.pause()
        } else if (this.playerState === PlayerState.STATE_COMPLETED) {
            this.player.startTo(0)
        } else {
            this.player.start()
        }
    }

    private playNext(): void {
        this.loadSource((this.sourceIndex + 1) % VIDEO_SOURCES.length)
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

    build() {
        NavDestination() {
            Scroll() {
                Column({ space: 16 }) {
                    // 视频画面 + 默认 Overlay（使用 RelativeContainer 作为层叠容器）
                    RelativeContainer() {
                        CcPlayerView({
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

                    SectionCard({
                        title: '播放控制',
                        subtitle: 'CcPlayerView + 默认 Overlay',
                        badge: playerStateLabel(this.playerState)
                    }) {
                        Row({ space: 12 }) {
                            IconButton({
                                icon: this.playerState === PlayerState.STATE_STARTED ||
                                this.playerState === PlayerState.STATE_BUFFER_START ?
                                    $r('sys.symbol.pause') : $r('sys.symbol.play_fill'),
                                diameter: 52,
                                iconSize: 22,
                                primary: true,
                                onTap: () => {
                                    this.togglePlay()
                                }
                            })
                            Blank()
                            SampleButton({
                                label: '下一个',
                                icon: $r('sys.symbol.forward_end_fill'),
                                showIcon: true,
                                onTap: () => {
                                    this.playNext()
                                }
                            })
                            SampleButton({
                                label: this.pipActive ? '退出画中画' : '画中画',
                                icon: $r('sys.symbol.rectangle_on_rectangle'),
                                showIcon: true,
                                variant: ButtonVariant.TONAL,
                                onTap: () => {
                                    this.togglePip()
                                }
                            })
                        }
                        .width('100%')
                        .alignItems(VerticalAlign.Center)
                    }

                    SectionCard({
                        title: '画面比例',
                        subtitle: 'AspectRatio · FILL 拉伸填充，STRETCH 保持比例裁切填充'
                    }) {
                        Flex({ wrap: FlexWrap.Wrap }) {
                            ForEach(RATIO_OPTIONS, (option: RatioOption) => {
                                Row() {
                                    ChoiceChip({
                                        label: option.label,
                                        selected: this.ratio === option.ratio,
                                        onTap: () => {
                                            this.selectRatio(option)
                                        }
                                    })
                                }
                                .margin({ right: 8, bottom: 8 })
                            }, (option: RatioOption) => option.label)
                        }
                        .width('100%')
                    }

                    SectionCard({ title: '内核能力', subtitle: 'isFeatureSupported 查询当前播放内核支持的能力' }) {
                        Flex({ wrap: FlexWrap.Wrap }) {
                            ForEach(this.features, (item: FeatureItem) => {
                                Row({ space: 4 }) {
                                    SymbolGlyph(item.supported ? $r('sys.symbol.checkmark_circle_fill') :
                                    $r('sys.symbol.xmark_circle_fill'))
                                        .fontSize(12)
                                        .fontColor([item.supported ? AppColor.accent : AppColor.textTertiary])
                                    Text(item.label)
                                        .fontSize(AppFont.caption + 1)
                                        .fontColor(item.supported ? AppColor.textPrimary : AppColor.textTertiary)
                                }
                                .padding({ left: 10, right: 10, top: 6, bottom: 6 })
                                .backgroundColor(item.supported ? AppColor.accentSoft : AppColor.surfaceAlt)
                                .borderRadius(AppRadius.chip)
                                .margin({ right: 8, bottom: 8 })
                            }, (item: FeatureItem) => item.label)
                        }
                        .width('100%')
                    }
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
        .title({ main: '视频组件', sub: 'CcPlayerViewSample' }, { backgroundColor: AppColor.background })
        .backgroundColor(AppColor.background)
    }
}
