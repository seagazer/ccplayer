import { AppColor, AppFont, AppRadius, AppSpace } from '../common/Theme';

/**
 * 白底圆角信息卡：统一页面的分组标题与内容边距，可选在标题右侧展示状态徽标。
 */
@Component
export struct SectionCard {
    @Prop title: string = ''
    @Prop subtitle: string = ''
    @Prop badge: string = ''
    @BuilderParam content: () => void = this.emptyContent

    @Builder
    emptyContent() {
    }

    build() {
        Column({ space: 14 }) {
            if (this.title.length > 0) {
                Row({ space: 12 }) {
                    Column({ space: 2 }) {
                        Text(this.title)
                            .fontSize(AppFont.body)
                            .fontWeight(FontWeight.Medium)
                            .fontColor(AppColor.textPrimary)
                        if (this.subtitle.length > 0) {
                            Text(this.subtitle)
                                .fontSize(AppFont.caption)
                                .fontColor(AppColor.textTertiary)
                        }
                    }
                    .layoutWeight(1)
                    .alignItems(HorizontalAlign.Start)

                    if (this.badge.length > 0) {
                        StatusBadge({ text: this.badge })
                    }
                }
                .width('100%')
                .alignItems(VerticalAlign.Top)
            }
            this.content()
        }
        .width('100%')
        .padding(AppSpace.card)
        .backgroundColor(AppColor.surface)
        .borderRadius(AppRadius.card)
        .border({ width: 1, color: AppColor.stroke })
        .alignItems(HorizontalAlign.Start)
    }
}

/**
 * 状态徽标：展示播放器当前状态等只读信息。
 */
@Component
export struct StatusBadge {
    @Prop text: string = ''

    build() {
        Row({ space: 6 }) {
            Column()
                .width(6)
                .height(6)
                .borderRadius(3)
                .backgroundColor(AppColor.accent)
            Text(this.text)
                .fontSize(AppFont.caption)
                .fontWeight(FontWeight.Medium)
                .fontColor(AppColor.accent)
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .padding({ left: 10, right: 10, top: 5, bottom: 5 })
        .backgroundColor(AppColor.accentSoft)
        .borderRadius(AppRadius.chip)
    }
}
