import { AspectRatio, CcPlayer, CcPlayerView, GestureType, PlayerState } from '@seagazer/ccplayer';
import { window } from '@kit.ArkUI';
import { createAssetsSource, playerStateLabel, timeToString, toast, VIDEO_SOURCES } from '../Extensions';
import { Logger } from '../Logger';
import { AppColor, AppFont, AppMotion, AppRadius, AppSpace } from '../common/Theme';
import { SectionCard, StatusBadge } from '../components/SectionCard';
import { ButtonVariant, IconButton, SampleButton } from '../components/SampleButton';
import { CustomControlOverlay } from './CustomControlOverlay';

const TAG = '[CustomOverlaySample]'

/**
 * 自定义面板示例：页面自行处理手势回调并展示自定义手势 UI，
 * 同时通过 CustomControlOverlay（继承 BaseOverlayController）组合自定义控制条。
 */
@Component
export struct CustomOverlaySample {
    private player = new CcPlayer(this.getUIContext().getHostContext()!)
    @State ratio: AspectRatio = AspectRatio.AUTO
    @State playerState: PlayerState = PlayerState.STATE_NOT_INIT
    @State isLoading: boolean = false
    @State gestureOverlayVisible: boolean = false
    @State gestureType: GestureType = GestureType.PROGRESS
    @State seekPercent: number = 0
    @State volumePercent: number = 0
    @State brightnessPercent: number = 0
    @State duration: number = 0
    private controlOverlay?: CustomControlOverlay = undefined
    private playerWindow?: window.Window = undefined
    private preparedListener = () => {
        this.duration = this.player.getDuration()
    }
    private stateChangedListener = (state: PlayerState) => {
        this.playerState = state
    }
    private errorListener = (code: number, message: string) => {
        Logger.e(TAG, 'play error= ' + code + ', ' + message)
        this.isLoading = false
        toast(this.getUIContext(), '播放失败：' + message)
    }
    private firstFrameListener = () => {
        this.isLoading = false
    }

    aboutToAppear(): void {
        this.initWindow()
        this.controlOverlay = new CustomControlOverlay(this.player)
        this.player
            .addOnPreparedListener(this.preparedListener)
            .addOnStateChangedListener(this.stateChangedListener)
            .addOnErrorListener(this.errorListener)
            .addOnRenderFirstFrameListener(this.firstFrameListener)
    }

    aboutToDisappear(): void {
        this.player
            .removeOnPreparedListener(this.preparedListener)
            .removeOnStateChangedListener(this.stateChangedListener)
            .removeOnErrorListener(this.errorListener)
            .removeOnRenderFirstFrameListener(this.firstFrameListener)
        // 释放并等待画中画、后台任务、播控中心清理完成
        this.player.releaseAsync().catch((e: Error) => {
            Logger.e(TAG, 'release error= ' + JSON.stringify(e))
        })
    }

    private initWindow(): void {
        try {
            this.playerWindow = window.findWindow(this.getUIContext().getWindowName())
        } catch (e) {
            Logger.w(TAG, 'find window error= ' + JSON.stringify(e))
        }
    }

    private loadSource(): void {
        this.isLoading = true
        this.player.setMediaSource(createAssetsSource(VIDEO_SOURCES[0]), () => {
            this.player.start()
        })
    }

    private isPlayingState(): boolean {
        return this.playerState === PlayerState.STATE_STARTED || this.playerState === PlayerState.STATE_BUFFER_START
    }

    private togglePlay(): void {
        const state = this.playerState
        if (state === PlayerState.STATE_STARTED || state === PlayerState.STATE_BUFFER_START) {
            this.player.pause()
        } else if (state === PlayerState.STATE_PREPARED || state === PlayerState.STATE_PAUSED) {
            this.player.start()
        } else if (state === PlayerState.STATE_COMPLETED) {
            this.player.startTo(0)
        } else {
            this.loadSource()
        }
    }

    // 用户自己手动处理手势事件
    private handleGesture = (type: GestureType, percent: number, isTouchUp: boolean) => {
        this.gestureType = type
        switch (type) {
            case GestureType.PROGRESS:
                this.seekPercent = percent
                if (isTouchUp && this.duration > 0) {
                    this.player.seekTo(this.duration * percent)
                }
                break
            case GestureType.BRIGHTNESS:
                this.brightnessPercent = percent
                this.applyBrightness(percent)
                break
            case GestureType.VOLUME:
                this.volumePercent = percent
                this.player.setVolume(percent)
                break
        }
    }

    private applyBrightness(percent: number): void {
        if (!this.playerWindow) {
            this.initWindow()
        }
        try {
            this.playerWindow?.setWindowBrightness(percent).catch((e: Error) => {
                Logger.w(TAG, 'set brightness error= ' + JSON.stringify(e))
            })
        } catch (e) {
            Logger.w(TAG, 'set brightness error= ' + JSON.stringify(e))
        }
    }

    private gestureIcon(): Resource {
        if (this.gestureType === GestureType.VOLUME) {
            return $r('sys.symbol.speaker_wave_2')
        }
        if (this.gestureType === GestureType.BRIGHTNESS) {
            return $r('sys.symbol.sun_max')
        }
        return $r('sys.symbol.fast_forward')
    }

    private gestureText(): string {
        if (this.gestureType === GestureType.VOLUME) {
            return '音量 ' + Math.round(this.volumePercent * 100) + '%'
        }
        if (this.gestureType === GestureType.BRIGHTNESS) {
            return '亮度 ' + Math.round(this.brightnessPercent * 100) + '%'
        }
        return timeToString(this.duration * this.seekPercent) + ' / ' + timeToString(this.duration)
    }

    @Builder
    GestureHint() {
        if (this.gestureOverlayVisible && !this.isLoading) {
            Row({ space: 8 }) {
                SymbolGlyph(this.gestureIcon())
                    .fontSize(18)
                    .fontColor([AppColor.onStage])
                Text(this.gestureText())
                    .fontSize(AppFont.label)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(AppColor.onStage)
            }
            .padding({ left: 20, right: 20, top: 12, bottom: 12 })
            .backgroundColor('#CC11151D')
            .borderRadius(AppRadius.chip)
            .animation({ duration: AppMotion.fast, curve: Curve.EaseOut })
        }
    }

    @Builder
    LoadingHint() {
        if (this.isLoading) {
            Column({ space: 10 }) {
                LoadingProgress()
                    .color(AppColor.onStage)
                    .width(40)
                    .height(40)
                Text('加载中…')
                    .fontSize(AppFont.caption + 1)
                    .fontColor(AppColor.onStageSecondary)
            }
            .padding({ left: 24, right: 24, top: 14, bottom: 14 })
            .backgroundColor('#99000000')
            .borderRadius(AppRadius.inner)
        }
    }

    build() {
        NavDestination() {
            Scroll() {
                Column({ space: 16 }) {
                    // 视频画面 + 自定义手势 UI + 自定义控制面板
                    Stack({ alignContent: Alignment.Bottom }) {
                        CcPlayerView({
                            player: this.player,
                            asRatio: this.ratio,
                            renderType: XComponentType.SURFACE,
                            customAspectRatioValue: 1,
                            onGestureAction: this.handleGesture,
                            onSurfaceCreated: () => {
                                this.loadSource()
                            },
                            onGestureUIListener: (visible: boolean) => {
                                this.gestureOverlayVisible = visible
                            }
                        })

                        Stack() {
                            this.GestureHint()
                            this.LoadingHint()
                        }
                        .width('100%')
                        .height('100%')
                        .hitTestBehavior(HitTestMode.None)

                        NodeContainer(this.controlOverlay)
                            .width('100%')
                            .height(64)
                    }
                    .width('100%')
                    .aspectRatio(16 / 9)
                    .borderRadius(AppRadius.card)
                    .clip(true)
                    .backgroundColor(AppColor.stage)

                    SectionCard({ title: '播放控制', subtitle: '左侧上下滑动调亮度 · 右侧上下滑动调音量 · 横向滑动调进度' }) {
                        Row({ space: 12 }) {
                            IconButton({
                                icon: this.isPlayingState() ? $r('sys.symbol.pause') : $r('sys.symbol.play_fill'),
                                diameter: 52,
                                iconSize: 22,
                                primary: true,
                                onTap: () => {
                                    this.togglePlay()
                                }
                            })
                            StatusBadge({ text: playerStateLabel(this.playerState) })
                            Blank()
                            SampleButton({
                                label: '重新播放',
                                icon: $r('sys.symbol.arrow_clockwise'),
                                showIcon: true,
                                variant: ButtonVariant.TONAL,
                                onTap: () => {
                                    this.loadSource()
                                }
                            })
                        }
                        .width('100%')
                        .alignItems(VerticalAlign.Center)
                    }

                    SectionCard({ title: '实现说明', subtitle: '自定义手势 UI 与自定义控制面板' }) {
                        Text('页面通过 onGestureAction / onGestureUIListener 自行处理亮度、音量与进度手势；' +
                            '控制条 CustomControlOverlay 继承 BaseOverlayController，内部使用自定义的 PlayingSlider 展示进度与缓冲。')
                            .fontSize(AppFont.caption + 1)
                            .fontColor(AppColor.textSecondary)
                            .lineHeight(20)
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
        .title({ main: '自定义面板', sub: 'CustomOverlaySample' }, { backgroundColor: AppColor.background })
        .backgroundColor(AppColor.background)
    }
}
