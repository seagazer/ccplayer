import {
    AspectRatio,
    CcPlayer,
    CcPlayerView,
    MediaSource,
    PlatformSupport,
    PlayerFeature,
    PlayerState
} from '@seagazer/ccplayer';
import { createAssetsSource, playerStateLabel, toast, VIDEO_SOURCES } from '../Extensions';
import { Logger } from '../Logger';
import { AppColor, AppFont, AppRadius, AppSpace } from '../common/Theme';
import { ChoiceChip } from '../components/ChoiceChip';
import { SectionCard, StatusBadge } from '../components/SectionCard';
import { SampleButton } from '../components/SampleButton';

const TAG = '[StabilitySample]'

interface RatioOption {
    label: string
    ratio: AspectRatio
    customValue: number
}

const RATIO_OPTIONS: RatioOption[] = [
    { label: 'AUTO', ratio: AspectRatio.AUTO, customValue: 0.5625 },
    { label: 'FILL', ratio: AspectRatio.FILL, customValue: 0.5625 },
    { label: 'STRETCH', ratio: AspectRatio.STRETCH, customValue: 0.5625 },
    { label: '9:16', ratio: AspectRatio.CUSTOM, customValue: 9 / 16 }
]

/**
 * 稳定性验证示例：覆盖 v1.3.5 的媒体源复用、异步生命周期（stopAsync / resetAsync）、
 * 画面比例模式与平台能力门禁（PlatformSupport）。
 */
@Component
export struct StabilitySample {
    private player: CcPlayer = new CcPlayer(this.getUIContext().getHostContext()!)
    private sourceA: MediaSource = createAssetsSource(VIDEO_SOURCES[0])
    private sourceB: MediaSource = createAssetsSource(VIDEO_SOURCES[1])
    @State ratio: AspectRatio = AspectRatio.AUTO
    @State customRatioValue: number = 0.5625
    @State state: PlayerState = PlayerState.STATE_NOT_INIT
    @State status: string = '等待操作'
    @State apiVersion: number = 0
    @State apiAtLeast26: boolean = false
    @State preciseSpeed: boolean = false

    private stateChangedListener = (state: PlayerState) => {
        this.state = state
    }
    private errorListener = (code: number, message: string) => {
        Logger.e(TAG, 'play error= ' + code + ', ' + message)
        this.status = '播放错误（' + code + '）：' + message
    }

    aboutToAppear(): void {
        this.apiVersion = PlatformSupport.apiVersion()
        this.apiAtLeast26 = PlatformSupport.atLeast(26)
        this.preciseSpeed = this.player.isFeatureSupported(PlayerFeature.PRECISE_SPEED)
        this.player.addOnStateChangedListener(this.stateChangedListener)
        this.player.addOnErrorListener(this.errorListener)
    }

    aboutToDisappear(): void {
        this.player.removeOnStateChangedListener(this.stateChangedListener)
        this.player.removeOnErrorListener(this.errorListener)
        this.player.releaseAsync().catch((e: Error) => {
            Logger.e(TAG, 'release error= ' + JSON.stringify(e))
        })
    }

    private play(source: MediaSource): void {
        this.status = '设置媒体源：' + source.title
        this.player.setMediaSource(source, () => {
            this.player.start()
        })
    }

    private selectRatio(option: RatioOption): void {
        if (option.ratio === AspectRatio.CUSTOM) {
            this.customRatioValue = option.customValue
        }
        this.ratio = option.ratio
    }

    private async stopAsync(): Promise<void> {
        try {
            await this.player.stopAsync()
            this.status = 'stopAsync 完成'
        } catch (e) {
            this.status = 'stopAsync 失败：' + JSON.stringify(e)
            toast(this.getUIContext(), 'stopAsync 失败')
        }
    }

    private async resetAsync(): Promise<void> {
        try {
            await this.player.resetAsync()
            this.status = 'resetAsync 完成'
        } catch (e) {
            this.status = 'resetAsync 失败：' + JSON.stringify(e)
            toast(this.getUIContext(), 'resetAsync 失败')
        }
    }

    private async checkPip(): Promise<void> {
        try {
            const active = await this.player.isPipActive()
            this.status = '画中画激活：' + (active ? '是' : '否')
        } catch (e) {
            this.status = '查询画中画失败：' + JSON.stringify(e)
        }
    }

    @Builder
    CapabilityRow(label: string, value: string) {
        Row() {
            Text(label)
                .fontSize(AppFont.label)
                .fontColor(AppColor.textSecondary)
            Blank()
            Text(value)
                .fontSize(AppFont.label)
                .fontWeight(FontWeight.Medium)
                .fontColor(AppColor.textPrimary)
        }
        .width('100%')
    }

    build() {
        NavDestination() {
            Scroll() {
                Column({ space: 16 }) {
                    CcPlayerView({
                        player: this.player,
                        asRatio: this.ratio,
                        customAspectRatioValue: this.customRatioValue
                    })
                        .width('100%')
                        // 舞台采用 3:2 非标比例，与 21:9 / 16:9 / 4:3 / 1:1 均不重合，便于看出每种比例模式与 FILL / STRETCH 的差异
                        .aspectRatio(3 / 2)
                        .borderRadius(AppRadius.card)
                        .clip(true)

                    SectionCard({ title: '运行状态', subtitle: '实时播放器状态与最近一次操作结果' }) {
                        Column({ space: 10 }) {
                            Row({ space: 8 }) {
                                StatusBadge({ text: playerStateLabel(this.state) })
                            }
                            Text(this.status)
                                .fontSize(AppFont.caption + 1)
                                .fontColor(AppColor.textSecondary)
                                .lineHeight(19)
                        }
                        .width('100%')
                        .alignItems(HorizontalAlign.Start)
                    }

                    SectionCard({ title: '媒体源复用', subtitle: '同一个 MediaSource 可重复设置与播放' }) {
                        Row({ space: 10 }) {
                            SampleButton({
                                label: '播放 A',
                                icon: $r('sys.symbol.play_fill'),
                                showIcon: true,
                                onTap: () => {
                                    this.play(this.sourceA)
                                }
                            })
                            SampleButton({
                                label: '播放 B',
                                icon: $r('sys.symbol.play_fill'),
                                showIcon: true,
                                onTap: () => {
                                    this.play(this.sourceB)
                                }
                            })
                            SampleButton({
                                label: '重播 A',
                                icon: $r('sys.symbol.arrow_clockwise'),
                                showIcon: true,
                                onTap: () => {
                                    this.play(this.sourceA)
                                }
                            })
                        }
                    }

                    SectionCard({ title: '画面比例', subtitle: 'AspectRatio 各模式切换' }) {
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

                    SectionCard({ title: '异步生命周期', subtitle: 'stopAsync / resetAsync / isPipActive' }) {
                        Row({ space: 10 }) {
                            SampleButton({
                                label: 'stopAsync',
                                onTap: () => {
                                    this.stopAsync()
                                }
                            })
                            SampleButton({
                                label: 'resetAsync',
                                onTap: () => {
                                    this.resetAsync()
                                }
                            })
                            SampleButton({
                                label: '查询画中画',
                                onTap: () => {
                                    this.checkPip()
                                }
                            })
                        }
                    }

                    SectionCard({ title: '平台能力', subtitle: 'PlatformSupport 运行时版本与能力门禁' }) {
                        Column({ space: 12 }) {
                            this.CapabilityRow('API 版本', `${this.apiVersion}`)
                            this.CapabilityRow('API 26+', this.apiAtLeast26 ? '是' : '否')
                            this.CapabilityRow('精确倍速', this.preciseSpeed ? '支持' : '不支持')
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
        .title({ main: '稳定性验证', sub: 'StabilitySample' }, { backgroundColor: AppColor.background })
        .backgroundColor(AppColor.background)
    }
}
