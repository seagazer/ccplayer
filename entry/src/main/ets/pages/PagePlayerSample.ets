import { AspectRatio, CcPlayer, CcPlayerPool, CcPlayerView, MediaSourceFactory, PlayerState } from '@seagazer/ccplayer';
import { timeToString } from '../Extensions';
import { Logger } from '../Logger';
import { AppColor, AppFont, AppMotion, AppRadius } from '../common/Theme';

const TAG = '[PagePlayerSample]'
const PAGE_VIDEOS: string[] = ['video1.mp4', 'video2.mp4', 'video3.mp4', 'video4.mp4', 'video5.mp4']

/**
 * 列表预加载示例：纵向 Swiper + CcPlayerPool，滑动切换页面时复用播放器实例，
 * 当前页自动播放、离开的页面自动暂停。
 */
@Component
export struct PagePlayerSample {
    private dataList: DataProvider = new DataProvider()
    @State curIndex: number = 0
    private playerPool: CcPlayerPool = CcPlayerPool.getInstance()

    aboutToAppear(): void {
        this.playerPool.init(this.getUIContext().getHostContext()!, 4)
        this.dataList.uriList = PAGE_VIDEOS.slice(0)
    }

    aboutToDisappear(): void {
        this.playerPool.destroy().catch((e: Error) => {
            Logger.e(TAG, 'destroy pool error= ' + JSON.stringify(e))
        })
    }

    build() {
        NavDestination() {
            Swiper() {
                LazyForEach(this.dataList, (uri: string, index: number) => {
                    ItemPage({
                        uri: uri,
                        pageIndex: index,
                        curPageIndex: this.curIndex
                    })
                }, (uri: string) => uri)
            }
            .width('100%')
            .height('100%')
            .vertical(true)
            .loop(true)
            .cachedCount(1)
            .duration(300)
            .indicator(false)
            .backgroundColor(AppColor.stage)
            .onAnimationStart((_, targetIndex: number) => {
                this.curIndex = targetIndex
            })
        }
        .width('100%')
        .height('100%')
        .title({ main: '列表预加载', sub: 'PagePlayerSample' }, { backgroundColor: AppColor.background })
        .backgroundColor(AppColor.stage)
    }
}

class DataProvider implements IDataSource {
    uriList: string[] = []

    totalCount(): number {
        return this.uriList.length
    }

    getData(index: number): string {
        return this.uriList[index]
    }

    registerDataChangeListener(listener: DataChangeListener): void {
    }

    unregisterDataChangeListener(listener: DataChangeListener): void {
    }
}

@Component
struct ItemPage {
    private player: CcPlayer = CcPlayerPool.getInstance().get()
    pageIndex: number = 0
    uri: string = ''
    @Watch('onPageChanged') @Prop curPageIndex: number = 0
    @State ratio: AspectRatio = AspectRatio.AUTO
    @State customAspectRatioValue: number = 1.78
    @State playerState: PlayerState = PlayerState.STATE_NOT_INIT
    @State currentPosition: number = 0
    @State totalDuration: number = 0

    private preparedListener = () => {
        this.totalDuration = this.player.getDuration()
        Logger.d(TAG, 'page ' + this.pageIndex + ' is prepared= ' + this.totalDuration)
    }
    private progressChangedListener = (position: number) => {
        this.currentPosition = position
    }
    private stateChangedListener = (state: PlayerState) => {
        this.playerState = state
    }
    private errorListener = (code: number, message: string) => {
        Logger.e(TAG, 'page ' + this.pageIndex + ' play error= ' + code + ', ' + message)
    }

    onPageChanged(): void {
        if (this.curPageIndex === this.pageIndex) {
            Logger.d(TAG, 'onPageChanged: page ' + this.pageIndex + ' play')
            this.player.start()
        } else if (this.player.isPlaying()) {
            Logger.d(TAG, 'onPageChanged: page ' + this.pageIndex + ' pause')
            this.player.pause()
        }
    }

    aboutToAppear(): void {
        this.player
            .addOnPreparedListener(this.preparedListener)
            .addOnProgressChangedListener(this.progressChangedListener)
            .addOnStateChangedListener(this.stateChangedListener)
            .addOnErrorListener(this.errorListener)
    }

    aboutToDisappear(): void {
        this.player
            .removeOnPreparedListener(this.preparedListener)
            .removeOnProgressChangedListener(this.progressChangedListener)
            .removeOnStateChangedListener(this.stateChangedListener)
            .removeOnErrorListener(this.errorListener)
        CcPlayerPool.getInstance().recycle(this.player).catch((e: Error) => {
            Logger.e(TAG, 'page ' + this.pageIndex + ' recycle error= ' + JSON.stringify(e))
        })
        Logger.w(TAG, 'page ' + this.pageIndex + ' is destroyed')
    }

    private isPlayingState(): boolean {
        return this.playerState === PlayerState.STATE_STARTED || this.playerState === PlayerState.STATE_BUFFER_START
    }

    private togglePlay(): void {
        const state = this.player.getPlayerState()
        if (state === PlayerState.STATE_STARTED || state === PlayerState.STATE_BUFFER_START) {
            this.player.pause()
        } else if (state === PlayerState.STATE_COMPLETED) {
            this.player.startTo(0)
        } else if (state === PlayerState.STATE_PREPARED || state === PlayerState.STATE_PAUSED) {
            this.player.start()
        }
    }

    private progressPercent(): string {
        if (this.totalDuration <= 0) {
            return '0%'
        }
        const progress = Math.min(Math.max(this.currentPosition / this.totalDuration, 0), 1) * 100
        return progress.toFixed(2) + '%'
    }

    private pageLabel(): string {
        const current = this.pageIndex + 1
        return (current < 10 ? '0' + current : '' + current) + ' / ' +
        (PAGE_VIDEOS.length < 10 ? '0' + PAGE_VIDEOS.length : '' + PAGE_VIDEOS.length)
    }

    build() {
        Stack() {
            CcPlayerView({
                player: this.player,
                asRatio: this.ratio,
                renderType: XComponentType.SURFACE,
                isSupportGesture: false,
                customAspectRatioValue: this.customAspectRatioValue,
                onSurfaceCreated: () => {
                    Logger.d(TAG, 'page ' + this.pageIndex + ' is surface ready')
                    const src = MediaSourceFactory.createAssets('视频 ' + (this.pageIndex + 1), this.uri)
                    this.player.setMediaSource(src, () => {
                        if (this.curPageIndex === this.pageIndex) {
                            this.player.start()
                        }
                    })
                }
            })
                .width('100%')
                .height('100%')

            // 暂停时显示的播放提示
            if (!this.isPlayingState()) {
                Stack() {
                    SymbolGlyph($r('sys.symbol.play_fill'))
                        .fontSize(32)
                        .fontColor([AppColor.onStage])
                }
                .width(64)
                .height(64)
                .borderRadius(32)
                .backgroundColor('#66000000')
                .animation({ duration: AppMotion.fast, curve: Curve.EaseOut })
            }

            // 底部信息与进度
            Stack({ alignContent: Alignment.Bottom }) {
                Column({ space: 10 }) {
                    Row() {
                        Column({ space: 2 }) {
                            Text('视频 ' + (this.pageIndex + 1))
                                .fontSize(AppFont.title)
                                .fontWeight(FontWeight.Bold)
                                .fontColor(AppColor.onStage)
                            Text(timeToString(this.currentPosition) + ' / ' + timeToString(this.totalDuration))
                                .fontSize(AppFont.caption)
                                .fontColor(AppColor.onStageSecondary)
                        }
                        .alignItems(HorizontalAlign.Start)

                        Blank()

                        Text(this.pageLabel())
                            .fontSize(AppFont.caption)
                            .fontWeight(FontWeight.Medium)
                            .fontColor(AppColor.onStage)
                            .padding({ left: 10, right: 10, top: 5, bottom: 5 })
                            .backgroundColor('#33FFFFFF')
                            .borderRadius(AppRadius.chip)
                    }
                    .width('100%')

                    Stack({ alignContent: Alignment.Start }) {
                        Row()
                            .width('100%')
                            .height(3)
                            .borderRadius(2)
                            .backgroundColor('#4DFFFFFF')
                        Row()
                            .width(this.progressPercent())
                            .height(3)
                            .borderRadius(2)
                            .backgroundColor(AppColor.accentOnStage)
                    }
                    .width('100%')
                    .height(3)
                }
                .width('100%')
                .padding({ left: 20, right: 20, top: 72, bottom: 28 })
                .linearGradient({
                    angle: 180,
                    colors: [[AppColor.scrimTransparent, 0], ['#99000000', 0.5], ['#CC000000', 1]]
                })
            }
            .width('100%')
            .height('100%')
            .hitTestBehavior(HitTestMode.None)
        }
        .width('100%')
        .height('100%')
        .backgroundColor(AppColor.stage)
        .onClick(() => {
            if (this.curPageIndex === this.pageIndex) {
                this.togglePlay()
            }
        })
    }
}
