import { AppColor, AppFont, AppRadius } from '../common/Theme';
import { Logger } from '../Logger';

const TAG = '[Logo]'

/**
 * 启动页：品牌标识渐入，短暂停留后使用 replaceUrl 进入示例首页。
 */
@Entry
@Component
struct Logo {
    @State entered: boolean = false
    private navTimer: number = -1

    aboutToAppear(): void {
        this.navTimer = setTimeout(() => {
            this.goHome()
        }, 1100)
    }

    aboutToDisappear(): void {
        this.clearNavTimer()
    }

    private clearNavTimer(): void {
        if (this.navTimer >= 0) {
            clearTimeout(this.navTimer)
            this.navTimer = -1
        }
    }

    private goHome(): void {
        this.clearNavTimer()
        this.getUIContext().getRouter().replaceUrl({ url: 'pages/Home' }).catch((e: Error) => {
            Logger.e(TAG, 'navigate to home error= ' + JSON.stringify(e))
        })
    }

    build() {
        Column({ space: 18 }) {
            Stack() {
                SymbolGlyph($r('sys.symbol.play_fill'))
                    .fontSize(34)
                    .fontColor([AppColor.onAccent])
            }
            .width(76)
            .height(76)
            .borderRadius(AppRadius.card)
            .backgroundColor(AppColor.accent)
            .shadow({ radius: 24, color: '#330A59F7', offsetX: 0, offsetY: 10 })

            Row() {
                Text('cc')
                    .fontSize(38)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(AppColor.accent)
                Text('player')
                    .fontSize(38)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(AppColor.textPrimary)
            }

            Text('轻量级音视频播放框架')
                .fontSize(AppFont.label)
                .fontColor(AppColor.textSecondary)
                .letterSpacing(1)
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor(AppColor.background)
        .opacity(this.entered ? 1 : 0)
        .translate({ y: this.entered ? 0 : 16 })
        .onAppear(() => {
            this.getUIContext().animateTo({ duration: 420, curve: Curve.EaseOut }, () => {
                this.entered = true
            })
        })
        .onClick(() => {
            this.goHome()
        })
    }
}
