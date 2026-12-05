import {
    AspectRatio,
    CcControllerOverlay,
    CcGestureOverlay,
    CcLoadingOverlay,
    CcPlayer,
    CcPlayerViewV2,
    CcTitleBarOverlay,
    GestureType,
    MediaSourceFactory,
    PlayerState
} from '@seagazer/ccplayer';
import { toast } from '../Extensions';
import { Logger } from '../Logger';
import common from '@ohos.app.ability.common';
import wantAgent from '@ohos.app.ability.wantAgent';
import { CButton } from './CButton';
import { PiPWindow, window } from '@kit.ArkUI';

const TAG = '[CcPlayerViewSampleV2]'

@ComponentV2
export struct CcPlayerViewSampleV2 {
    private player = new CcPlayer(this.getUIContext().getHostContext()!)
    @Local ratio: AspectRatio = AspectRatio.AUTO
    @Local customRatioValue: number = 1
    @Local ratioText: string = "AUTO"
    @Local totalDuration: number = 0
    @Param navigationId: string = ''
    @Local state: PlayerState = PlayerState.STATE_NOT_INIT
    private playIndex: number = 0
    private preparedListener = () => {
        this.totalDuration = this.player.getDuration()
        Logger.d(TAG, "prepared= " + this.totalDuration)
    }
    private stateChangedListener = (state: PlayerState) => {
        Logger.d(TAG, "new state= " + state)
        this.state = state
    }
    private errorListener = (code: number, message: string) => {
        Logger.e(TAG, "play error= " + code + ", " + message)
        toast("Play error= " + message)
    }
    private pipStateChangedListener = (state: PiPWindow.PiPState, reason: string) => {
        Logger.d(TAG, "pip state= " + state + ', reason= ' + reason)
        if (state === PiPWindow.PiPState.STOPPED) {
            this.player.stopPip()
        }
    }
    private loadingOverlay: CcLoadingOverlay = new CcLoadingOverlay(this.player)
    private gestureOverlay: CcGestureOverlay = new CcGestureOverlay(this.player)
    private controllerOverlay: CcControllerOverlay = new CcControllerOverlay(this.player)
    private titleOverlay: CcTitleBarOverlay = new CcTitleBarOverlay(this.player)
    private playerWindow?: window.Window = undefined
    private controllerHideTimer = -1
    private ijkXComponentId: string = "ccplayer_view2_sample"

    aboutToAppear(): void {
        // 使用ijk扩展插件
        // const ijkPlayer = new IjkPlayer()
        // ijkPlayer.setXComponentId(this.ijkXComponentId)
        // this.player.setPlayer(ijkPlayer)
        this.player.setKeepScreenOn(this.getUIContext(), true)
        this.player.addOnPipStateChangedListener(this.pipStateChangedListener)
        this.playerWindow = window.findWindow(this.getUIContext().getWindowName())
        // set the gesture overlay ui config
        this.gestureOverlay.setTextSize(18)
        this.gestureOverlay.setIconSize(20)
        this.gestureOverlay.setTextColor('#ffead981')
        this.loadingOverlay.setLoadingText("loading...")
        // bind av session
        const context = this.getUIContext().getHostContext()! as common.UIAbilityContext
        this.player.bindAvSession(this.getUIContext().getHostContext()!, 'VideoViewSample', 'video', {
            wants: [{
                bundleName: context.abilityInfo.bundleName,
                abilityName: context.abilityInfo.name
            }],
            requestCode: 0x112,
            actionType: wantAgent.OperationType.START_ABILITIES,
            wantAgentFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG]
        }).then(() => {
            // set background play
            this.player.setBackgroundPlayEnable(true)
        })
        // set the listeners of player
        this.player
            .addOnPreparedListener(this.preparedListener)
            .addOnStateChangedListener(this.stateChangedListener)
            .addOnErrorListener(this.errorListener)
    }

    aboutToDisappear(): void {
        this.player.setKeepScreenOn(this.getUIContext(), false)
        clearTimeout(this.controllerHideTimer)
        this.player
            .removeOnPreparedListener(this.preparedListener)
            .removeOnStateChangedListener(this.stateChangedListener)
            .removeOnErrorListener(this.errorListener)
        this.player.removeOnPipStateChangedListener(this.pipStateChangedListener)
    }

    // 用户自己手动处理手势事件
    private handleGestureAction(type: GestureType, percent: number, isTouchUp: boolean) {
        switch (type) {
            case GestureType.PROGRESS:
                let seekPosition = this.totalDuration * percent
                if (isTouchUp) {
                    this.player.seekTo(seekPosition)
                }
                break
            case GestureType.BRIGHTNESS:
                this.playerWindow?.setWindowBrightness(percent)
                break
            case GestureType.VOLUME:
                this.player.setVolume(percent)
                break
        }
    }

    build() {
        NavDestination() {
            Column() {
                RelativeContainer() {
                    // video view
                    CcPlayerViewV2({
                        xComponentId: this.ijkXComponentId, //使用ijk插件时必须设置
                        player: this.player,
                        asRatio: this.ratio,
                        renderType: XComponentType.SURFACE,
                        // 如果需要使用AspectRatio.Custom，需要设置该属性
                        customAspectRatioValue: this.customRatioValue,
                        // onGestureAction: (type: GestureType, percent: number, isTouchUp: boolean) => {
                        //     // 用户可以参考下面代码自己手动处理手势事件
                        //     // this.gestureOverlay.setGestureType(type)
                        //     // this.gestureOverlay.setGesturePercent(percent)
                        //     // this.handleGestureAction(type, percent, isTouchUp)
                        // },
                        onSurfaceCreated: () => {
                            this.playIndex = 0
                            let src = MediaSourceFactory.createUrl("",
                                "https://sf1-cdn-tos.huoshanstatic.com/obj/media-fe/xgplayer_doc_video/mp4/xgplayer-demo-360p.mp4")
                            this.player.setMediaSource(src, () => {
                                // 模拟1.5s的loading状态，用于展示LoadingOverlay
                                setTimeout(() => {
                                    this.player.start()
                                }, 1500)
                            })
                        }
                    })
                    // default gesture overlay
                    NodeContainer(this.gestureOverlay)
                        .alignRules({
                            center: { anchor: '__container__', align: VerticalAlign.Center },
                            middle: { anchor: '__container__', align: HorizontalAlign.Center },
                        })
                    // default controller overlay
                    NodeContainer(this.controllerOverlay)
                        .alignRules({
                            bottom: { anchor: '__container__', align: VerticalAlign.Bottom },
                        })
                    // default title overlay
                    NodeContainer(this.titleOverlay)
                        .alignRules({
                            top: { anchor: '__container__', align: VerticalAlign.Top },
                        })
                    // default loading overlay
                    NodeContainer(this.loadingOverlay)
                        .alignRules({
                            center: { anchor: '__container__', align: VerticalAlign.Center },
                            middle: { anchor: '__container__', align: HorizontalAlign.Center },
                        })
                }
                .width("100%")
                .height(500)
                .onTouch((ev) => {
                    if (ev.type === TouchType.Down) {
                        clearTimeout(this.controllerHideTimer)
                        this.titleOverlay.setVisible(true)
                        this.controllerOverlay.setVisible(true)
                    }
                    if (ev.type === TouchType.Up) {
                        this.controllerHideTimer = setTimeout(() => {
                            this.titleOverlay.setVisible(false)
                            this.controllerOverlay.setVisible(false)
                        }, 2000)
                    }
                })

                // display player state
                Text(this.state)
                    .fontSize(24)

                Row() {
                    CButton({
                        text: "start",
                        onAction: () => {
                            this.player.start()
                        }
                    })
                    CButton({
                        text: "pause",
                        onAction: () => {
                            this.player.pause()
                        }
                    })
                    CButton({
                        text: "StartPip",
                        onAction: async () => {
                            await this.player.enablePip(this.navigationId)
                            this.player.startPip()
                        }
                    })
                    CButton({
                        text: "StopPip",
                        onAction: () => {
                            this.player.stopPip()
                        }
                    })
                    CButton({
                        text: "next",
                        onAction: () => {
                            if (this.playIndex === 0) {
                                this.playIndex = 1
                                // let src = MediaSourceFactory.createUrl("", "http://vjs.zencdn.net/v/oceans.mp4")
                                let src = MediaSourceFactory.createUrl("",
                                    "https://sf1-cdn-tos.huoshanstatic.com/obj/media-fe/xgplayer_doc_video/hls/xgplayer-demo.m3u8")
                                this.player.setMediaSource(src, () => {
                                    // 模拟1.5s的loading状态，用于展示LoadingOverlay
                                    setTimeout(() => {
                                        this.player.start()
                                    }, 1500)
                                })
                            } else {
                                this.playIndex = 0
                                let src = MediaSourceFactory.createUrl("",
                                    "https://sf1-cdn-tos.huoshanstatic.com/obj/media-fe/xgplayer_doc_video/mp4/xgplayer-demo-360p.mp4")
                                this.player.setMediaSource(src, () => {
                                    // 模拟1.5s的loading状态，用于展示LoadingOverlay
                                    setTimeout(() => {
                                        this.player.start()
                                    }, 1500)
                                })
                            }
                        }
                    })
                }
                .width("100%")
                .margin({ top: 16 })
                .justifyContent(FlexAlign.SpaceEvenly)

                Text("Video AspectRatio: " + this.ratioText)
                    .width("100%")
                    .textAlign(TextAlign.Start)
                    .margin({ top: 16, bottom: 8 })
                Row() {
                    CButton({
                        text: "AUTO",
                        onAction: () => {
                            this.ratio = AspectRatio.AUTO
                            this.ratioText = "AUTO"
                        }
                    })
                    CButton({
                        text: "21:9",
                        onAction: () => {
                            this.ratio = AspectRatio.W_21_9
                            this.ratioText = "21:9"
                        }
                    })
                    CButton({
                        text: "16:9",
                        onAction: () => {
                            this.ratio = AspectRatio.W_16_9
                            this.ratioText = "16:9"
                        }
                    })
                    CButton({
                        text: "4:3",
                        onAction: () => {
                            this.ratio = AspectRatio.W_4_3
                            this.ratioText = "4:3"
                        }
                    })
                }
                .width("100%")
                .justifyContent(FlexAlign.SpaceEvenly)

                Row() {
                    CButton({
                        text: "FILL",
                        onAction: () => {
                            this.ratio = AspectRatio.FILL
                            this.ratioText = "FILL"
                        }
                    })
                    CButton({
                        text: "STRETCH",
                        onAction: () => {
                            this.ratio = AspectRatio.STRETCH
                            this.ratioText = "STRETCH"
                        }
                    })
                    CButton({
                        text: "Custom",
                        onAction: () => {
                            this.customRatioValue = 1
                            this.ratio = AspectRatio.CUSTOM
                            this.ratioText = "Custom 1:1"
                        }
                    })
                }
                .width("100%")
                .justifyContent(FlexAlign.SpaceEvenly)
            }
            .width("100%")
            .height("100%")
            .padding(16)
            .justifyContent(FlexAlign.Center)
        }
        .width("100%")
        .height("100%")
        .title("CcPlayerViewSampleV2")
        .onWillDisappear(() => {
            // 注意：导航组件，需要在该方法中释放
            // 释放并等待画中画、后台任务、播控中心清理完成
            this.player.releaseAsync()
        })
    }
}