import {
    AspectRatio,
    CcGestureOverlay,
    CcPlayer,
    CcPlayerView,
    PlayerState
} from '@seagazer/ccplayer';
import { createAssetsSource, playerStateLabel, toast, VIDEO_SOURCES } from '../Extensions';
import { Logger } from '../Logger';
import { AppColor, AppFont, AppRadius, AppSpace } from '../common/Theme';
import { StatusBadge } from '../components/SectionCard';
import { IconButton } from '../components/SampleButton';

const TAG = '[MultiPlayerSample]'

/**
 * 同页双播示例：每个 CcPlayer 持有独立的 GestureLiveData 通道，
 * 拖动或双击画面 A / B 时只有对应的播放器响应，互不干扰。
 */
@Component
export struct MultiPlayerSample {
    private playerA: CcPlayer = new CcPlayer(this.getUIContext().getHostContext()!)
    private playerB: CcPlayer = new CcPlayer(this.getUIContext().getHostContext()!)
    private gestureA: CcGestureOverlay = new CcGestureOverlay(this.playerA)
    private gestureB: CcGestureOverlay = new CcGestureOverlay(this.playerB)
    @State ratioA: AspectRatio = AspectRatio.AUTO
    @State ratioB: AspectRatio = AspectRatio.AUTO
    @State stateA: PlayerState = PlayerState.STATE_NOT_INIT
    @State stateB: PlayerState = PlayerState.STATE_NOT_INIT

    private stateChangedA = (state: PlayerState) => {
        this.stateA = state
    }
    private stateChangedB = (state: PlayerState) => {
        this.stateB = state
    }
    private errorListener = (code: number, message: string) => {
        Logger.e(TAG, 'play error= ' + code + ', ' + message)
        toast(this.getUIContext(), '播放失败：' + message)
    }

    aboutToAppear(): void {
        this.gestureA.setTextSize(14)
        this.gestureA.setIconSize(16)
        this.gestureA.setTextColor(AppColor.onStage)
        this.gestureB.setTextSize(14)
        this.gestureB.setIconSize(16)
        this.gestureB.setTextColor(AppColor.onStage)
        this.playerA.addOnStateChangedListener(this.stateChangedA).addOnErrorListener(this.errorListener)
        this.playerB.addOnStateChangedListener(this.stateChangedB).addOnErrorListener(this.errorListener)
    }

    aboutToDisappear(): void {
        this.playerA.removeOnStateChangedListener(this.stateChangedA).removeOnErrorListener(this.errorListener)
        this.playerB.removeOnStateChangedListener(this.stateChangedB).removeOnErrorListener(this.errorListener)
        // 释放并等待画中画、后台任务、播控中心清理完成
        this.playerA.releaseAsync().catch((e: Error) => {
            Logger.e(TAG, 'release A error= ' + JSON.stringify(e))
        })
        this.playerB.releaseAsync().catch((e: Error) => {
            Logger.e(TAG, 'release B error= ' + JSON.stringify(e))
        })
    }

    private isPlaying(state: PlayerState): boolean {
        return state === PlayerState.STATE_STARTED || state === PlayerState.STATE_BUFFER_START
    }

    private playSource(player: CcPlayer, index: number): void {
        player.setMediaSource(createAssetsSource(VIDEO_SOURCES[index]), () => {
            player.start()
        })
    }

    private togglePlayer(player: CcPlayer, state: PlayerState, sourceIndex: number): void {
        if (this.isPlaying(state)) {
            player.pause()
        } else if (state === PlayerState.STATE_COMPLETED) {
            player.startTo(0)
        } else if (state === PlayerState.STATE_PREPARED || state === PlayerState.STATE_PAUSED) {
            player.start()
        } else {
            this.playSource(player, sourceIndex)
        }
    }

    @Builder
    PlayerCard(title: string, tag: string, isA: boolean) {
        Column({ space: 12 }) {
            Row({ space: 8 }) {
                Stack() {
                    Text(tag)
                        .fontSize(AppFont.caption + 2)
                        .fontWeight(FontWeight.Bold)
                        .fontColor(AppColor.accent)
                }
                .width(28)
                .height(28)
                .borderRadius(8)
                .backgroundColor(AppColor.accentSoft)

                Text(title)
                    .fontSize(AppFont.body)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(AppColor.textPrimary)
                StatusBadge({ text: playerStateLabel(isA ? this.stateA : this.stateB) })
                Blank()
                IconButton({
                    icon: this.isPlaying(isA ? this.stateA : this.stateB) ?
                    $r('sys.symbol.pause') : $r('sys.symbol.play_fill'),
                    diameter: 36,
                    iconSize: 16,
                    primary: true,
                    onTap: () => {
                        if (isA) {
                            this.togglePlayer(this.playerA, this.stateA, 0)
                        } else {
                            this.togglePlayer(this.playerB, this.stateB, 1)
                        }
                    }
                })
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)

            Stack() {
                if (isA) {
                    CcPlayerView({
                        player: this.playerA,
                        asRatio: this.ratioA,
                        customAspectRatioValue: 1.78
                    })
                } else {
                    CcPlayerView({
                        player: this.playerB,
                        asRatio: this.ratioB,
                        customAspectRatioValue: 1.78
                    })
                }
                NodeContainer(isA ? this.gestureA : this.gestureB)
            }
            .width('100%')
            .aspectRatio(16 / 9)
            .borderRadius(AppRadius.inner)
            .clip(true)
            .backgroundColor(AppColor.stage)
        }
        .width('100%')
        .padding(14)
        .backgroundColor(AppColor.surface)
        .borderRadius(AppRadius.card)
        .border({ width: 1, color: AppColor.stroke })
    }

    build() {
        NavDestination() {
            Scroll() {
                Column({ space: 14 }) {
                    Row({ space: 8 }) {
                        SymbolGlyph($r('sys.symbol.info_circle'))
                            .fontSize(16)
                            .fontColor([AppColor.accent])
                        Text('拖动或双击任意画面，只有对应的播放器响应')
                            .fontSize(AppFont.caption + 1)
                            .fontColor(AppColor.textSecondary)
                    }
                    .width('100%')
                    .padding({ left: 14, right: 14, top: 12, bottom: 12 })
                    .backgroundColor(AppColor.accentSoft)
                    .borderRadius(AppRadius.inner)

                    this.PlayerCard('播放器 A', 'A', true)
                    this.PlayerCard('播放器 B', 'B', false)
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
        .title({ main: '同页双播', sub: 'MultiPlayerSample' }, { backgroundColor: AppColor.background })
        .backgroundColor(AppColor.background)
    }
}
