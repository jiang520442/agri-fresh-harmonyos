import { router, curves } from '@kit.ArkUI';
import { Theme } from '../common/Theme';
import { AgentChatPanel } from './AgentChatPanel';
import { GlassIconButton } from './GlassButton';

@Component
export struct FloatingAgent {
  @Prop screenWidth: number = 360;
  @Prop screenHeight: number = 760;
  @Prop bottomOffset: number = 96;
  @Prop rightOffset: number = 16;
  @Prop showFullEntry: boolean = true;
  @State private expanded: boolean = false;

  private panelWidth(): number {
    if (this.screenWidth <= 0) return 320;
    const maxW = this.screenWidth - 24;
    return maxW > 400 ? 400 : maxW;
  }

  private panelHeight(): number {
    if (this.screenHeight <= 0) return 480;
    const target = this.screenHeight * 0.64;
    return target > 560 ? 560 : target;
  }

  private rootHeight(): number {
    return this.expanded ? this.panelHeight() + 12 + 56 : 56;
  }

  private rootX(): number {
    const x = this.screenWidth - this.panelWidth() - this.rightOffset;
    return x > 0 ? x : 8;
  }

  private rootY(): number {
    const y = this.screenHeight - this.rootHeight() - this.bottomOffset;
    return y > 0 ? y : 8;
  }

  private toggle(): void {
    animateTo({ duration: 320, curve: curves.springMotion(0.42, 0.8) }, () => {
      this.expanded = !this.expanded;
    });
  }

  private closePanel(): void {
    if (this.expanded) {
      animateTo({ duration: 220, curve: Curve.EaseOut }, () => {
        this.expanded = false;
      });
    }
  }

  private openFullPage(): void {
    this.closePanel();
    router.pushUrl({ url: 'pages/AgentChatPage' });
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column({ space: 12 }) {
        if (this.expanded) {
          Column() {
            Row({ space: 10 }) {
              Stack() {
                Image($r('app.media.ic_sparkle'))
                  .width(17)
                  .height(17)
                  .fillColor('#FFFFFF')
              }
              .width(34)
              .height(34)
              .borderRadius(17)
              .linearGradient({ angle: 135, colors: [['#4BB58A', 1], ['#2A8761', 1]] })
              .shadow({ radius: 10, color: '#33248A60', offsetX: 0, offsetY: 4 })
              .alignContent(Alignment.Center)

              Column({ space: 1 }) {
                Text('AI 选购助手')
                  .fontSize(14)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(Theme.TEXT)
                Text('智能查库 · 实时答疑')
                  .fontSize(10)
                  .fontColor(Theme.TEXT_MUTED)
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)

              if (this.showFullEntry) {
                GlassIconButton({
                  icon: $r('app.media.ic_expand'),
                  btnSize: 34,
                  iconSize: 15,
                  tint: Theme.PRIMARY_DARK,
                  glassBg: '#B8EAF6EE',
                  onTap: () => this.openFullPage()
                })
              }
              GlassIconButton({
                icon: $r('app.media.ic_close'),
                btnSize: 34,
                iconSize: 14,
                tint: Theme.TEXT_SUB,
                onTap: () => this.closePanel()
              })
            }
            .width('100%')
            .padding({ left: 12, right: 10, top: 10, bottom: 4 })

            Column() {
              AgentChatPanel({ compact: true })
            }
            .width('100%')
            .layoutWeight(1)
          }
          .width('100%')
          .height(this.panelHeight())
          .borderRadius(26)
          .backgroundColor('#F2FFFFFF')
          .backdropBlur(30)
          .border({ width: 1, color: '#F5FFFFFF' })
          .shadow({ radius: 34, color: '#33205C45', offsetX: 0, offsetY: 14 })
          .clip(true)
          .transition(
            TransitionEffect.opacity(0)
              .combine(TransitionEffect.scale({ x: 0.86, y: 0.86, centerX: '100%', centerY: '100%' }))
              .combine(TransitionEffect.translate({ y: 24 }))
              .animation({ duration: 300, curve: curves.springMotion(0.42, 0.82) })
          )
        }

        Stack() {
          Image(this.expanded ? $r('app.media.ic_close') : $r('app.media.ic_sparkle'))
            .width(this.expanded ? 22 : 26)
            .height(this.expanded ? 22 : 26)
            .fillColor('#FFFFFF')
            .rotate({ angle: this.expanded ? 90 : 0 })
            .animation({ duration: 320, curve: Curve.EaseOut })
        }
        .width(56)
        .height(56)
        .borderRadius(28)
        .linearGradient({ angle: 140, colors: [['#4CC091', 0.95], ['#23805B', 0.98]] })
        .backdropBlur(22)
        .border({ width: 1.5, color: '#B3FFFFFF' })
        .shadow({ radius: 24, color: '#592A9168', offsetX: 0, offsetY: 10 })
        .onClick(() => this.toggle())
      }
      .alignItems(HorizontalAlign.End)
      .width('100%')
    }
    .width(this.panelWidth())
    .height(this.rootHeight())
    .position({ x: this.rootX(), y: this.rootY() })
  }
}
