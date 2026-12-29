import {
    AudioFocusStrategy,
    AvSessionCallback,
    CcPlayer,
    MediaSource,
    PlayerState
} from '@seagazer/ccplayer';
import { common, wantAgent } from '@kit.AbilityKit';
import {
    createAssetsSource,
    MUSIC_SOURCES,
    playerStateLabel,
    SampleMedia,
    timeToString,
    toast
} from '../Extensions';
import { Logger } from '../Logger';
import { AppColor, AppFont, AppRadius, AppSpace } from '../common/Theme';
import { ChoiceChip } from '../components/ChoiceChip';
import { SectionCard } from '../components/SectionCard';
import { IconButton } from '../components/SampleButton';

const TAG = '[MusicSample]'
const SPEEDS: number[] = [1.0, 1.5, 2.0]

/**
 * 音乐播放示例：演示 CcPlayer 播放 rawfile 音频、播放列表切换、倍速/循环/音频焦点策略，
 * 以及绑定播控中心（AVSession）与后台播放。
 */
@Component
export struct MusicSample {
    private player = new CcPlayer(this.getUIContext().getHostContext()!)
    private playlist: MediaSource[] = MUSIC_SOURCES.map((media: SampleMedia) => createAssetsSource(media))
    @State playIndex: number = 0
    @State playSpeed: number = 1.0
    @State isLoop: boolean = false
    @State focusStrategy: string = 'AUTO'
    @State playerState: PlayerState = PlayerState.STATE_NOT_INIT
    @State currentPosition: number = 0
    @State totalDuration: number = 0
    @State isSeeking: boolean = false
    @State seekPosition: number = 0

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
        toast(this.getUIContext(), '播放失败：' + message)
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
    private avSessionCallback: AvSessionCallback = {
        onNext: () => {
            this.playNext()
        },
        onPrevious: () => {
            this.playPrevious()
        }
    }

    aboutToAppear(): void {
        const context = this.getUIContext().getHostContext()! as common.UIAbilityContext
        this.player.bindAvSession(this.getUIContext().getHostContext()!, 'MusicSample', 'audio', {
            wants: [{
                bundleName: context.abilityInfo.bundleName,
                abilityName: context.abilityInfo.name
            }],
            requestCode: 0x110,
            actionType: wantAgent.OperationType.START_ABILITIES,
            wantAgentFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG]
        }).then(() => {
            this.player.setBackgroundPlayEnable(true).catch((e: Error) => {
                Logger.e(TAG, 'set background play error= ' + JSON.stringify(e))
            })
        }).catch((e: Error) => {
            Logger.e(TAG, 'bind av session error= ' + JSON.stringify(e))
        })
        this.player.addAvSessionCallback(this.avSessionCallback)
        this.player
            .addOnPreparedListener(this.preparedListener)
            .addOnStateChangedListener(this.stateChangedListener)
            .addOnErrorListener(this.errorListener)
            .addOnProgressChangedListener(this.progressChangedListener)
            .addOnSeekChangedListener(this.seekListener)
    }

    aboutToDisappear(): void {
        this.player
            .removeOnPreparedListener(this.preparedListener)
            .removeOnStateChangedListener(this.stateChangedListener)
            .removeOnErrorListener(this.errorListener)
            .removeOnProgressChangedListener(this.progressChangedListener)
            .removeOnSeekChangedListener(this.seekListener)
        // 释放并等待画中画、后台任务、播控中心清理完成
        this.player.releaseAsync().catch((e: Error) => {
            Logger.e(TAG, 'release error= ' + JSON.stringify(e))
        })
    }

    private isPlayingState(): boolean {
        return this.playerState === PlayerState.STATE_STARTED || this.playerState === PlayerState.STATE_BUFFER_START
    }

    private loadTrack(index: number, autoPlay: boolean): void {
        this.playIndex = index
        this.isSeeking = false
        this.currentPosition = 0
        this.seekPosition = 0
        this.totalDuration = 0
        this.player.setMediaSource(this.playlist[index], () => {
            if (autoPlay) {
                this.player.start()
            }
        })
    }

    private togglePlay(): void {
        if (this.isPlayingState()) {
            this.player.pause()
            return
        }
        const state = this.player.getPlayerState()
        if (state === PlayerState.STATE_NOT_INIT || state === PlayerState.STATE_IDLE || state === PlayerState.STATE_ERROR) {
            this.loadTrack(this.playIndex, true)
        } else if (state === PlayerState.STATE_COMPLETED) {
            this.player.startTo(0)
        } else {
            this.player.start()
        }
    }

    private playNext(): void {
        this.loadTrack((this.playIndex + 1) % this.playlist.length, true)
    }

    private playPrevious(): void {
        this.loadTrack((this.playIndex - 1 + this.playlist.length) % this.playlist.length, true)
    }

    private setSpeed(speed: number): void {
        this.playSpeed = speed
        this.player.setPlaySpeed(speed)
    }

    private setLoop(isLoop: boolean): void {
        this.isLoop = isLoop
        this.player.setLooper(isLoop)
    }

    private setFocusStrategy(strategy: string): void {
        this.focusStrategy = strategy
        this.player.setAudioFocusStrategy(strategy === 'AUTO' ? AudioFocusStrategy.AUTO : AudioFocusStrategy.MANUAL)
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
                Column({ space: 18 }) {
                    // 封面区域：使用本地渐变绘制，不依赖网络图片
                    Stack({ alignContent: Alignment.TopStart }) {
                        Column() {
                            SymbolGlyph($r('sys.symbol.music_note_list'))
                                .fontSize(64)
                                .fontColor(['#B3FFFFFF'])
                        }
                        .width('100%')
                        .height('100%')
                        .justifyContent(FlexAlign.Center)
                        .alignItems(HorizontalAlign.Center)

                        Row() {
                            Text(`${this.playIndex + 1} / ${this.playlist.length}`)
                                .fontSize(AppFont.caption + 1)
                                .fontWeight(FontWeight.Medium)
                                .fontColor(AppColor.onStage)
                                .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                                .backgroundColor('#33FFFFFF')
                                .borderRadius(AppRadius.chip)
                            Blank()
                            Text(playerStateLabel(this.playerState))
                                .fontSize(AppFont.caption + 1)
                                .fontWeight(FontWeight.Medium)
                                .fontColor(AppColor.onStage)
                                .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                                .backgroundColor('#33FFFFFF')
                                .borderRadius(AppRadius.chip)
                        }
                        .width('100%')
                        .padding(16)
                    }
                    .width('100%')
                    .height(200)
                    .borderRadius(24)
                    .clip(true)
                    .linearGradient({
                        angle: 135,
                        colors: [['#4F8BFF', 0], [AppColor.accent, 0.55], ['#0A3BB5', 1]]
                    })

                    Column({ space: 4 }) {
                        Text(this.playlist[this.playIndex].title)
                            .fontSize(AppFont.title + 2)
                            .fontWeight(FontWeight.Bold)
                            .fontColor(AppColor.textPrimary)
                        Text(MUSIC_SOURCES[this.playIndex].asset + ' · 本地音频')
                            .fontSize(AppFont.caption + 1)
                            .fontColor(AppColor.textSecondary)
                    }
                    .width('100%')
                    .alignItems(HorizontalAlign.Center)

                    // 进度条：拖动时预览目标时间，松手后执行 seekTo
                    Column({ space: 2 }) {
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
                                } else if (mode === SliderChangeMode.End) {
                                    const target = Math.min(Math.max(Math.ceil(value), 0), this.totalDuration)
                                    this.isSeeking = false
                                    this.currentPosition = target
                                    this.player.seekTo(target)
                                } else if (mode === SliderChangeMode.Click) {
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
                    }
                    .width('100%')

                    Row({ space: 32 }) {
                        IconButton({
                            icon: $r('sys.symbol.backward_end_fill'),
                            diameter: 46,
                            iconSize: 20,
                            onTap: () => {
                                this.playPrevious()
                            }
                        })
                        IconButton({
                            icon: this.isPlayingState() ? $r('sys.symbol.pause') : $r('sys.symbol.play_fill'),
                            diameter: 64,
                            iconSize: 26,
                            primary: true,
                            onTap: () => {
                                this.togglePlay()
                            }
                        })
                        IconButton({
                            icon: $r('sys.symbol.forward_end_fill'),
                            diameter: 46,
                            iconSize: 20,
                            onTap: () => {
                                this.playNext()
                            }
                        })
                    }
                    .width('100%')
                    .justifyContent(FlexAlign.Center)

                    SectionCard({ title: '播放设置', subtitle: '倍速、循环与音频焦点策略会同步到播控中心' }) {
                        Column({ space: 16 }) {
                            Row() {
                                Text('倍速')
                                    .fontSize(AppFont.label)
                                    .fontColor(AppColor.textSecondary)
                                    .width(68)
                                Row({ space: 8 }) {
                                    ForEach(SPEEDS, (speed: number) => {
                                        ChoiceChip({
                                            label: speed.toFixed(1) + 'x',
                                            selected: this.playSpeed === speed,
                                            onTap: () => {
                                                this.setSpeed(speed)
                                            }
                                        })
                                    }, (speed: number) => speed.toString())
                                }
                            }
                            .width('100%')

                            Row() {
                                Text('单曲循环')
                                    .fontSize(AppFont.label)
                                    .fontColor(AppColor.textSecondary)
                                Blank()
                                Toggle({ type: ToggleType.Switch, isOn: this.isLoop })
                                    .selectedColor(AppColor.accent)
                                    .onChange((isOn: boolean) => {
                                        this.setLoop(isOn)
                                    })
                            }
                            .width('100%')

                            Row() {
                                Text('音频焦点')
                                    .fontSize(AppFont.label)
                                    .fontColor(AppColor.textSecondary)
                                    .width(68)
                                Row({ space: 8 }) {
                                    ChoiceChip({
                                        label: 'AUTO',
                                        selected: this.focusStrategy === 'AUTO',
                                        onTap: () => {
                                            this.setFocusStrategy('AUTO')
                                        }
                                    })
                                    ChoiceChip({
                                        label: 'MANUAL',
                                        selected: this.focusStrategy === 'MANUAL',
                                        onTap: () => {
                                            this.setFocusStrategy('MANUAL')
                                        }
                                    })
                                }
                            }
                            .width('100%')

                            Text('AUTO：失去焦点自动暂停，重新获得焦点自动恢复；MANUAL：由业务自行处理焦点事件')
                                .fontSize(AppFont.caption)
                                .fontColor(AppColor.textTertiary)
                                .lineHeight(18)
                        }
                        .width('100%')
                        .alignItems(HorizontalAlign.Start)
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
        .title({ main: '音乐播放', sub: 'MusicSample' }, { backgroundColor: AppColor.background })
        .backgroundColor(AppColor.background)
    }
}
