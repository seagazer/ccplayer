import { MusicSample } from './MusicSample'
import { CcPlayerViewSample } from './CcPlayerViewSample'
import { VideoSample } from './VideoSample'
import { PagePlayerSample } from './PagePlayerSample'
import { CustomOverlaySample } from './CustomOverlaySample'
import { CcPlayerViewSampleV2 } from './CcPlayerViewSampleV2'
import { IjkSample } from './IjkSample'
import { MultiPlayerSample } from './MultiPlayerSample'
import { StabilitySample } from './StabilitySample'
import { AppColor, AppFont, AppMotion, AppRadius, AppSpace } from '../common/Theme'

interface SampleEntry {
    route: string
    title: string
    desc: string
    icon: Resource
}

interface SampleGroup {
    title: string
    entries: SampleEntry[]
}

/**
 * 示例首页：按基础播放、组件示例、进阶场景三组展示全部示例入口。
 */
@Entry
@Component
struct Home {
    private navRouter = new NavPathStack()
    private navigationId: string = 'navId'
    private groups: SampleGroup[] = [
        {
            title: '基础播放',
            entries: [
                {
                    route: 'MusicSample',
                    title: '音乐播放',
                    desc: '音频焦点 · 播控中心 · 倍速与循环',
                    icon: $r('sys.symbol.music_note_list')
                },
                {
                    route: 'VideoSample',
                    title: '视频播放',
                    desc: 'XComponent 渲染 · 缩略图 · 画中画',
                    icon: $r('sys.symbol.film')
                }
            ]
        },
        {
            title: '组件示例',
            entries: [
                {
                    route: 'CcPlayerViewSample',
                    title: '视频组件',
                    desc: '画面比例 · 手势 · 默认控制面板',
                    icon: $r('sys.symbol.play_round_rectangle')
                },
                {
                    route: 'CcPlayerViewSampleV2',
                    title: '视频组件 V2',
                    desc: '状态管理 V2 · 网络与 HLS 播放',
                    icon: $r('sys.symbol.play_circle_fill')
                },
                {
                    route: 'CustomOverlaySample',
                    title: '自定义面板',
                    desc: '自定义手势 UI · 自定义控制条',
                    icon: $r('sys.symbol.slider_horizontal_2')
                }
            ]
        },
        {
            title: '进阶场景',
            entries: [
                {
                    route: 'PagePlayerSample',
                    title: '列表预加载',
                    desc: '上下滑动切换 · CcPlayerPool 复用',
                    icon: $r('sys.symbol.rectangle_stack')
                },
                {
                    route: 'MultiPlayerSample',
                    title: '同页双播',
                    desc: '双播放器 · 独立手势通道',
                    icon: $r('sys.symbol.square_grid_2x2')
                },
                {
                    route: 'IjkSample',
                    title: 'Ijk 内核',
                    desc: 'IjkPlayer 插件 · 网络流播放',
                    icon: $r('sys.symbol.bolt_fill')
                },
                {
                    route: 'StabilitySample',
                    title: '稳定性验证',
                    desc: '媒体源复用 · 异步生命周期 · 平台门禁',
                    icon: $r('sys.symbol.checkmark_shield')
                }
            ]
        }
    ]

    @Builder
    RouterMap(name: string) {
        if (name === 'MusicSample') {
            MusicSample()
        } else if (name === 'VideoSample') {
            VideoSample()
        } else if (name === 'CcPlayerViewSample') {
            CcPlayerViewSample({ navigationId: this.navigationId })
        } else if (name === 'CcPlayerViewSampleV2') {
            CcPlayerViewSampleV2({ navigationId: this.navigationId })
        } else if (name === 'CustomOverlaySample') {
            CustomOverlaySample()
        } else if (name === 'PagePlayerSample') {
            PagePlayerSample()
        } else if (name === 'MultiPlayerSample') {
            MultiPlayerSample()
        } else if (name === 'IjkSample') {
            IjkSample()
        } else if (name === 'StabilitySample') {
            StabilitySample()
        }
    }

    build() {
        Navigation(this.navRouter) {
            Scroll() {
                Column() {
                    Row({ space: 12 }) {
                        Stack() {
                            SymbolGlyph($r('sys.symbol.play_fill'))
                                .fontSize(20)
                                .fontColor([AppColor.onAccent])
                        }
                        .width(44)
                        .height(44)
                        .borderRadius(AppRadius.inner)
                        .backgroundColor(AppColor.accent)

                        Column({ space: 2 }) {
                            Text('CcPlayer')
                                .fontSize(AppFont.hero)
                                .fontWeight(FontWeight.Bold)
                                .fontColor(AppColor.textPrimary)
                            Text('音视频播放示例')
                                .fontSize(AppFont.caption + 1)
                                .fontColor(AppColor.textSecondary)
                        }
                        .alignItems(HorizontalAlign.Start)
                    }
                    .width('100%')
                    .padding({ top: 8 })

                    ForEach(this.groups, (group: SampleGroup) => {
                        Column({ space: 10 }) {
                            Text(group.title)
                                .fontSize(AppFont.caption)
                                .fontWeight(FontWeight.Medium)
                                .fontColor(AppColor.textTertiary)
                                .letterSpacing(0.8)
                                .padding({ left: 4 })

                            Column() {
                                ForEach(group.entries, (item: SampleEntry, index: number) => {
                                    if (index > 0) {
                                        Divider()
                                            .color(AppColor.divider)
                                            .strokeWidth(1)
                                            .margin({ left: 66 })
                                    }
                                    SampleRow({
                                        title: item.title,
                                        desc: item.desc,
                                        icon: item.icon,
                                        onTap: () => {
                                            this.navRouter.pushPathByName(item.route, null)
                                        }
                                    })
                                }, (item: SampleEntry) => item.route)
                            }
                            .width('100%')
                            .backgroundColor(AppColor.surface)
                            .borderRadius(AppRadius.card)
                            .border({ width: 1, color: AppColor.stroke })
                        }
                        .width('100%')
                        .alignItems(HorizontalAlign.Start)
                        .margin({ top: AppSpace.section })
                    }, (group: SampleGroup) => group.title)
                }
                .width('100%')
                .padding({ left: AppSpace.page, right: AppSpace.page, top: 8, bottom: 32 })
            }
            .width('100%')
            .height('100%')
            .scrollBar(BarState.Off)
            .edgeEffect(EdgeEffect.Spring)
            .align(Alignment.Top)
            .backgroundColor(AppColor.background)
        }
        .width('100%')
        .height('100%')
        .mode(NavigationMode.Stack)
        .hideTitleBar(true)
        .navDestination(this.RouterMap)
        .id(this.navigationId)
        .backgroundColor(AppColor.background)
    }
}

@Component
struct SampleRow {
    @Prop title: string = ''
    @Prop desc: string = ''
    @Prop icon: Resource = $r('sys.symbol.play_fill')
    @State pressed: boolean = false
    onTap: () => void = () => {
    }

    build() {
        Row({ space: 14 }) {
            Stack() {
                SymbolGlyph(this.icon)
                    .fontSize(18)
                    .fontColor([AppColor.accent])
            }
            .width(38)
            .height(38)
            .borderRadius(AppRadius.tile)
            .backgroundColor(AppColor.accentSoft)

            Column({ space: 2 }) {
                Text(this.title)
                    .fontSize(AppFont.body)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(AppColor.textPrimary)
                Text(this.desc)
                    .fontSize(AppFont.caption)
                    .fontColor(AppColor.textSecondary)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)

            SymbolGlyph($r('sys.symbol.chevron_right'))
                .fontSize(14)
                .fontColor([AppColor.textTertiary])
        }
        .width('100%')
        .padding({ left: 14, right: 14, top: 12, bottom: 12 })
        .backgroundColor(this.pressed ? AppColor.surfaceAlt : Color.Transparent)
        .animation({ duration: AppMotion.fast, curve: Curve.EaseOut })
        .onTouch((event: TouchEvent) => {
            if (event.type === TouchType.Down) {
                this.pressed = true
            } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
                this.pressed = false
            }
        })
        .onClick(() => {
            this.onTap()
        })
    }
}
