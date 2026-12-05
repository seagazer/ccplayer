import { AspectRatio, CcGestureOverlay, CcPlayer, CcPlayerView, MediaSourceFactory } from '@seagazer/ccplayer';
import { MOCK_SOURCE } from '../Extensions';
import { CButton } from './CButton';

/**
 * 同页两个播放器的示例。
 *
 * 两个播放器各自拥有独立的 GestureLiveData 通道（由 CcPlayer 持有），因此拖动/双击左侧画面
 * 只会影响播放器 A，右侧只会影响播放器 B。该页面用于验证 v1.3.4 的手势通道隔离。
 */
@Component
export struct MultiPlayerSample {
    private playerA: CcPlayer = new CcPlayer(this.getUIContext().getHostContext()!)
    private playerB: CcPlayer = new CcPlayer(this.getUIContext().getHostContext()!)
    private gestureA: CcGestureOverlay = new CcGestureOverlay(this.playerA)
    private gestureB: CcGestureOverlay = new CcGestureOverlay(this.playerB)
    @State ratioA: AspectRatio = AspectRatio.AUTO
    @State ratioB: AspectRatio = AspectRatio.AUTO

    aboutToDisappear(): void {
        // 释放并等待画中画、后台任务、播控中心清理完成
        this.playerA.releaseAsync()
        this.playerB.releaseAsync()
    }

    private playA() {
        let src = MediaSourceFactory.createAssets(MOCK_SOURCE[0][0], MOCK_SOURCE[0][1], MOCK_SOURCE[0][2])
        this.playerA.setMediaSource(src, () => {
            this.playerA.start()
        })
    }

    private playB() {
        let src = MediaSourceFactory.createAssets(MOCK_SOURCE[1][0], MOCK_SOURCE[1][1], MOCK_SOURCE[1][2])
        this.playerB.setMediaSource(src, () => {
            this.playerB.start()
        })
    }

    build() {
        NavDestination() {
            Column() {
                Stack() {
                    CcPlayerView({
                        player: this.playerA,
                        asRatio: this.ratioA,
                        customAspectRatioValue: 1.78
                    })
                    NodeContainer(this.gestureA)
                }
                .width("100%")
                .height(200)
                .clip(true)

                Row() {
                    CButton({
                        text: "play A",
                        onAction: () => {
                            this.playA()
                        }
                    })
                    CButton({
                        text: "pause A",
                        onAction: () => {
                            this.playerA.pause()
                        }
                    })
                }
                .width("100%")
                .margin({ top: 8 })
                .justifyContent(FlexAlign.SpaceEvenly)

                Stack() {
                    CcPlayerView({
                        player: this.playerB,
                        asRatio: this.ratioB,
                        customAspectRatioValue: 1.78
                    })
                    NodeContainer(this.gestureB)
                }
                .width("100%")
                .height(200)
                .margin({ top: 16 })
                .clip(true)

                Row() {
                    CButton({
                        text: "play B",
                        onAction: () => {
                            this.playB()
                        }
                    })
                    CButton({
                        text: "pause B",
                        onAction: () => {
                            this.playerB.pause()
                        }
                    })
                }
                .width("100%")
                .margin({ top: 8 })
                .justifyContent(FlexAlign.SpaceEvenly)

                Text("拖动或双击画面 A/B，只有对应的播放器响应")
                    .fontSize(13)
                    .fontColor('#ff666666')
                    .margin({ top: 16 })
            }
            .width("100%")
            .height("100%")
            .padding(16)
            .justifyContent(FlexAlign.Center)
        }
        .width("100%")
        .height("100%")
        .title("MultiPlayerSample")
    }
}
