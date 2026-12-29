import { CcPlayer, PlayerState } from '@seagazer/ccplayer';
import { common, wantAgent } from '@kit.AbilityKit';
import {
    createAssetsSource,
    playerStateLabel,
    SampleMedia,
    timeToString,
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

const TAG = '[VideoSample]'
const SPEEDS: number[] = [1.0, 1.5, 2.0]

/**
 * 视频播放示例：演示 CcPlayer + XComponent 的基础链路，
 * 包含视频源切换、进度拖动、倍速、视频缩略图与画中画。
 */
@Component
export struct VideoSample {
    private player = new CcPlayer(this.getUIContext().getHostContext()!)
    @State playerState: PlayerState = PlayerState.STATE_NOT_INIT
    @State isLoading: boolean = false
    @State currentPosition: number = 0
    @State totalDuration: number = 0
    @State isSeeking: boolean = false
    @State seekPosition: number = 0
    @State sourceIndex: number = -1
    @State speed: number = 1.0
    @State pipActive: boolean = false
    @State snapshot: PixelMap | undefined = undefined
    private controller: XComponentController = new XComponentController()

    private preparedListener = () => {
        this.totalDuration = this.player.getDuration()
        this.player.setPlaySpeed(this.speed)
        Logger.d(TAG, 'prepared= ' + this.totalDuration)
    }
    private stateChangedListener = (state: PlayerState) => {
        this.playerState = state
        Logger.d(TAG, 'new state= ' + state)
    }
    private errorListener = (code: number, message: string) => {
        Logger.e(TAG, 'play error= ' + code + ', ' + message)
        this.isLoading = false
        toast(this.getUIContext(), '播放失败：' + message)
    }
    private firstFrameListener = () => {
        Logger.d(TAG, 'render first frame')
        this.isLoading = false
    }
    private progressChangedListener = (position: number) => {
        if (!this.isSeeking) {
            this.currentPosition = position
        }
    }
    private seekListener = (position: number) => {
        this.isSeeking = false
        this.currentPosition = position
    }
    private pipStateChangedListener = (state: number, reason: string) => {
        Logger.d(TAG, 'pip state= ' + state + ', reason= ' + reason)
        this.pipActive = state === PIP_STATE_ABOUT_TO_START || state === PIP_STATE_STARTED ||
            state === PIP_STATE_ABOUT_TO_STOP
        if (state === PIP_STATE_STOPPED) {
            this.player.stopPip()
        }
    }

    aboutToAppear(): void {
        const context = this.getUIContext().getHostContext()! as common.UIAbilityContext
        this.player.bindAvSession(this.getUIContext().getHostContext()!, 'VideoSample', 'video', {
            wants: [{
                bundleName: context.abilityInfo.bundleName,
                abilityName: context.abilityInfo.name
            }],
            requestCode: 0x111,
            actionType: wantAgent.OperationType.START_ABILITIES,
            wantAgentFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG]
        }).then(() => {
            this.player.setBackgroundPlayEnable(true).catch((e: Error) => {
                Logger.e(TAG, 'set background play error= ' + JSON.stringify(e))
            })
        }).catch((e: Error) => {
            Logger.e(TAG, 'bind av session error= ' + JSON.stringify(e))
        })
        this.player.addOnPipStateChangedListener(this.pipStateChangedListener)
        this.player
            .addOnPreparedListener(this.preparedListener)
            .addOnStateChangedListener(this.stateChangedListener)
            .addOnRenderFirstFrameListener(this.firstFrameListener)
            .addOnErrorListener(this.errorListener)
            .addOnProgressChangedListener(this.progressChangedListener)
            .addOnSeekChangedListener(this.seekListener)
        // 提前生成一张缩略图作为占位预览
        this.captureSnapshot(false)
    }

    aboutToDisappear(): void {
        this.player
            .removeOnPreparedListener(this.preparedListener)
            .removeOnStateChangedListener(this.stateChangedListener)
            .removeOnRenderFirstFrameListener(this.firstFrameListener)
            .removeOnErrorListener(this.errorListener)
            .removeOnProgressChangedListener(this.progressChangedListener)
            .removeOnSeekChangedListener(this.seekListener)
        this.player.removeOnPipStateChangedListener(this.pipStateChangedListener)
        // 释放并等待画中画、后台任务、播控中心清理完成
        this.player.releaseAsync().catch((e: Error) => {
            Logger.e(TAG, 'release error= ' + JSON.stringify(e))
        })
    }

    private isPlayingState(): boolean {
        return this.playerState === PlayerState.STATE_STARTED || this.playerState === PlayerState.STATE_BUFFER_START
    }

    private selectSource(index: number): void {
        this.sourceIndex = index
        this.isLoading = true
        this.isSeeking = false
        this.currentPosition = 0
        this.seekPosition = 0
        this.totalDuration = 0
        this.player.setMediaSource(createAssetsSource(VIDEO_SOURCES[index]), () => {
            this.player.start()
        })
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
            this.selectSource(this.sourceIndex >= 0 ? this.sourceIndex : 0)
        }
    }

    private setSpeed(speed: number): void {
        this.speed = speed
        this.player.setPlaySpeed(speed)
    }

    private togglePip(): void {
        if (!this.player.canUsePip()) {
            toast(this.getUIContext(), '当前设备不支持画中画')
            return
        }
        if (this.pipActive) {
            this.player.stopPip().catch((e: Error) => {
                Logger.e(TAG, 'stop pip error= ' + JSON.stringify(e))
            })
        } else {
            this.player.startPip().catch((e: Error) => {
                Logger.e(TAG, 'start pip error= ' + JSON.stringify(e))
            })
        }
    }

    private captureSnapshot(feedback: boolean): void {
        // 注意：播放过程中不能和播放器同时操作同一个媒体文件，建议在开始播放前截取
        this.player.getSnapshotFromAssets('video1.mp4', 320, 180, 1500).then((result) => {
            if (result) {
                this.snapshot = result
                if (feedback) {
                    toast(this.getUIContext(), '缩略图已更新')
                }
            }
        }).catch((e: Error) => {
            Logger.e(TAG, 'snapshot error= ' + JSON.stringify(e))
            if (feedback) {
                toast(this.getUIContext(), '截取失败，请先暂停或停止播放')
            }
        })
    }

    private sliderValue(): number {
        return this.isSeeking ? this.seekPosition : this.currentPosition
    }

    private sliderMax(): number {
        return this.totalDuration > 0 ? this.totalDuration : 1
    }

    build() {
        NavDestination() {
            Scroll() {
                Column({ space: 16 }) {
                    // 视频画面
                    Stack() {
                        XComponent({
                            id: 'video',
                            type: XComponentType.SURFACE,
                            controller: this.controller
                        })
                            .width('100%')
                            .height('100%')
                            .onLoad(() => {
                                this.player.setSurface(this.controller.getXComponentSurfaceId())
                                // 绑定 XComponentController 以支持画中画
                                this.player.setXComponentController(this.controller)
                                this.player.enablePip('').catch((e: Error) => {
                                    Logger.e(TAG, 'enable pip error= ' + JSON.stringify(e))
                                })
                            })

                        if (this.sourceIndex < 0 && !this.isLoading) {
                            Column({ space: 8 }) {
                                SymbolGlyph($r('sys.symbol.film'))
                                    .fontSize(32)
                                    .fontColor([AppColor.onStageTertiary])
                                Text('选择视频源开始播放')
                                    .fontSize(AppFont.caption + 1)
                                    .fontColor(AppColor.onStageSecondary)
                            }
                        }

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
                        }
                    }
                    .width('100%')
                    .aspectRatio(16 / 9)
                    .borderRadius(AppRadius.card)
                    .clip(true)
                    .backgroundColor(AppColor.stage)

                    SectionCard({
                        title: '播放控制',
                        subtitle: 'CcPlayer + XComponent 基础链路',
                        badge: playerStateLabel(this.playerState)
                    }) {
                        Column({ space: 12 }) {
                            Slider({
                                value: this.sliderValue(),
                                min: 0,
                                max: this.sliderMax(),
                                step: 100,
                                style: SliderStyle.OutSet
                            })
                                .width('100%')
                                .trackColor(AppColor.surfaceAlt)
                                .selectedColor(AppColor.accent)
                                .blockColor(AppColor.surface)
                                .blockBorderColor(AppColor.accent)
                                .blockBorderWidth(2)
                                .trackThickness(4)
                                .blockSize({ width: 16, height: 16 })
                                .enabled(this.totalDuration > 0)
                                .onChange((value: number, mode: SliderChangeMode) => {
                                    if (this.totalDuration <= 0) {
                                        return
                                    }
                                    if (mode === SliderChangeMode.Begin || mode === SliderChangeMode.Moving) {
                                        this.isSeeking = true
                                        this.seekPosition = value
                                    } else if (mode === SliderChangeMode.End || mode === SliderChangeMode.Click) {
                                        const target = Math.min(Math.max(Math.ceil(value), 0), this.totalDuration)
                                        this.isSeeking = false
                                        this.currentPosition = target
                                        this.player.seekTo(target)
                                    }
                                })

                            Row() {
                                Text(timeToString(this.sliderValue()))
                                    .fontSize(AppFont.caption)
                                    .fontColor(AppColor.textSecondary)
                                Blank()
                                Text(timeToString(this.totalDuration))
                                    .fontSize(AppFont.caption)
                                    .fontColor(AppColor.textSecondary)
                            }
                            .width('100%')
                            .padding({ left: 4, right: 4 })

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
                                Blank()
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

                            Row() {
                                Text('倍速')
                                    .fontSize(AppFont.label)
                                    .fontColor(AppColor.textSecondary)
                                    .width(68)
                                Row({ space: 8 }) {
                                    ForEach(SPEEDS, (speed: number) => {
                                        ChoiceChip({
                                            label: speed.toFixed(1) + 'x',
                                            selected: this.speed === speed,
                                            onTap: () => {
                                                this.setSpeed(speed)
                                            }
                                        })
                                    }, (speed: number) => speed.toString())
                                }
                            }
                            .width('100%')
                        }
                        .width('100%')
                        .alignItems(HorizontalAlign.Start)
                    }

                    SectionCard({ title: '视频源', subtitle: 'setMediaSource + start，切换后自动播放' }) {
                        Row({ space: 10 }) {
                            ForEach(VIDEO_SOURCES, (media: SampleMedia, index: number) => {
                                ChoiceChip({
                                    label: media.title,
                                    selected: this.sourceIndex === index,
                                    onTap: () => {
                                        this.selectSource(index)
                                    }
                                })
                            }, (media: SampleMedia) => media.asset)
                        }
                    }

                    SectionCard({ title: '视频缩略图', subtitle: 'getSnapshotFromAssets · 1.5s 处帧' }) {
                        Row({ space: 14 }) {
                            Stack() {
                                if (this.snapshot) {
                                    Image(this.snapshot)
                                        .width('100%')
                                        .height('100%')
                                        .objectFit(ImageFit.Cover)
                                } else {
                                    SymbolGlyph($r('sys.symbol.picture'))
                                        .fontSize(24)
                                        .fontColor([AppColor.textTertiary])
                                }
                            }
                            .width(116)
                            .height(66)
                            .borderRadius(AppRadius.tile)
                            .backgroundColor(AppColor.surfaceAlt)
                            .clip(true)

                            Column({ space: 8 }) {
                                Text(this.snapshot ? '已获取视频帧' : '尚未截取')
                                    .fontSize(AppFont.label)
                                    .fontWeight(FontWeight.Medium)
                                    .fontColor(AppColor.textPrimary)
                                SampleButton({
                                    label: '截取缩略图',
                                    icon: $r('sys.symbol.camera'),
                                    showIcon: true,
                                    variant: ButtonVariant.TONAL,
                                    onTap: () => {
                                        this.captureSnapshot(true)
                                    }
                                })
                            }
                            .alignItems(HorizontalAlign.Start)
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
        .title({ main: '视频播放', sub: 'VideoSample' }, { backgroundColor: AppColor.background })
        .backgroundColor(AppColor.background)
    }
}
