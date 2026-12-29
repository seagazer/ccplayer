import { CcPlayer, MediaSourceFactory, PlayerState } from '@seagazer/ccplayer';
import { IjkPlayer } from '@seagazer/ccplayer-ijk';
import { FeatureItem, playerStateLabel, queryFeatures, timeToString, toast } from '../Extensions';
import { Logger } from '../Logger';
import { AppColor, AppFont, AppRadius, AppSpace } from '../common/Theme';
import { SectionCard } from '../components/SectionCard';
import { ButtonVariant, IconButton, SampleButton } from '../components/SampleButton';

const TAG = '[IjkSample]'

interface OnlineSource {
    title: string
    url: string
}

const ONLINE_SOURCES: OnlineSource[] = [
    {
        title: 'Ijk 在线视频 1',
        url: 'https://sf1-cdn-tos.huoshanstatic.com/obj/media-fe/xgplayer_doc_video/mp4/xgplayer-demo-360p.mp4'
    },
    {
        title: 'Ijk 在线视频 2',
        url: 'http://vjs.zencdn.net/v/oceans.mp4'
    }
]

/**
 * Ijk 内核示例：通过 @seagazer/ccplayer-ijk 插件替换播放内核播放网络视频，
 * 对比 AVPlayer 可以看到 IjkPlayer 的能力查询统一返回不支持。
 */
@Component
export struct IjkSample {
    private player = new CcPlayer(this.getUIContext().getHostContext()!)
    private ijkPlayer = new IjkPlayer()
    private controller = new XComponentController()
    @State playerState: PlayerState = PlayerState.STATE_NOT_INIT
    @State isLoading: boolean = true
    @State currentPosition: number = 0
    @State totalDuration: number = 0
    @State isSeeking: boolean = false
    @State seekPosition: number = 0
    @State sourceIndex: number = 0
    @State features: FeatureItem[] = []

    private preparedListener = () => {
        this.totalDuration = this.player.getDuration()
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
    private completedListener = () => {
        // 播放完成后从头重播
        this.player.startTo(0)
    }

    aboutToAppear(): void {
        this.ijkPlayer.setXComponentId('ijk_sample')
        this.player.setPlayer(this.ijkPlayer)
        // IjkPlayer 不提供字幕/多轨/超分等扩展能力，能力查询统一返回不支持
        this.features = queryFeatures(this.player)
        this.player
            .addOnPreparedListener(this.preparedListener)
            .addOnStateChangedListener(this.stateChangedListener)
            .addOnRenderFirstFrameListener(this.firstFrameListener)
            .addOnErrorListener(this.errorListener)
            .addOnProgressChangedListener(this.progressChangedListener)
            .addOnSeekChangedListener(this.seekListener)
            .addOnCompletionListener(this.completedListener)
    }

    aboutToDisappear(): void {
        this.player
            .removeOnPreparedListener(this.preparedListener)
            .removeOnStateChangedListener(this.stateChangedListener)
            .removeOnRenderFirstFrameListener(this.firstFrameListener)
            .removeOnErrorListener(this.errorListener)
            .removeOnProgressChangedListener(this.progressChangedListener)
            .removeOnSeekChangedListener(this.seekListener)
            .removeOnCompletionListener(this.completedListener)
    }

    private loadSource(index: number): void {
        this.sourceIndex = index
        this.isLoading = true
        this.isSeeking = false
        this.currentPosition = 0
        this.seekPosition = 0
        this.totalDuration = 0
        const source = ONLINE_SOURCES[index]
        this.player.setMediaSource(MediaSourceFactory.createUrl(source.title, source.url), () => {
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
            this.loadSource(this.sourceIndex)
        }
    }

    private playNext(): void {
        this.loadSource((this.sourceIndex + 1) % ONLINE_SOURCES.length)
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
                    // IjkPlayer 使用 XComponent + NAPI 渲染，需要绑定 id 与 libraryname
                    Stack() {
                        XComponent({
                            controller: this.controller,
                            type: XComponentType.SURFACE,
                            id: this.ijkPlayer.getXComponentId(),
                            libraryname: IjkPlayer.getLibrary()
                        })
                            .width('100%')
                            .height('100%')
                            .onLoad((context) => {
                                Logger.d(TAG, 'onLoad= ' + context)
                                if (context) {
                                    this.player.bindXComponent(this.controller, context)
                                    this.loadSource(this.sourceIndex)
                                }
                            })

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
                        subtitle: 'IjkPlayer 插件 · 仅支持网络媒体',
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
                                    label: '切换视频',
                                    icon: $r('sys.symbol.forward_end_fill'),
                                    showIcon: true,
                                    variant: ButtonVariant.TONAL,
                                    onTap: () => {
                                        this.playNext()
                                    }
                                })
                            }
                            .width('100%')
                            .alignItems(VerticalAlign.Center)
                        }
                        .width('100%')
                        .alignItems(HorizontalAlign.Start)
                    }

                    SectionCard({ title: '内核能力', subtitle: 'IjkPlayer 不支持字幕、多轨等扩展能力' }) {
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
        .title({ main: 'Ijk 内核', sub: 'IjkSample' }, { backgroundColor: AppColor.background })
        .backgroundColor(AppColor.background)
        .onWillDisappear(() => {
            // 注意：导航组件需要在 onWillDisappear 中释放
            this.player.releaseAsync().catch((e: Error) => {
                Logger.e(TAG, 'release error= ' + JSON.stringify(e))
            })
        })
    }
}
