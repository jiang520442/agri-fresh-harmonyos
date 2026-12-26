import { router } from '@kit.ArkUI';
import { Theme } from '../common/Theme';
import { AgentChatPanel } from '../components/AgentChatPanel';
import { PageBackdrop, GlassTopBar } from '../components/CommonUi';

@Entry
@Component
struct AgentChatPage {
  @State private winWidth: number = 360;
  @State private winHeight: number = 760;

  private contentW(): number {
    return this.winWidth > 820 ? 820 : this.winWidth;
  }

  build() {
    Stack() {
      PageBackdrop()

      Column() {
        Column() {
          GlassTopBar({
            title: 'AI 智能体',
            subtitle: '大模型对话 · 资料库自动查库',
            showBack: true,
            onBack: () => router.back()
          })
        }
        .width(this.contentW())

        Column() {
          Column() {
            AgentChatPanel({ compact: false })
          }
          .width('100%')
          .height('100%')
          .borderRadius(26)
          .backgroundColor('#D9FFFFFF')
          .backdropBlur(28)
          .border({ width: 1.2, color: '#F5FFFFFF' })
          .shadow({ radius: 28, color: '#1F205C45', offsetX: 0, offsetY: 12 })
          .clip(true)
        }
        .width(this.contentW())
        .layoutWeight(1)
        .padding({ left: 14, right: 14, top: 2, bottom: 12 })
      }
      .width('100%')
      .height('100%')
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Theme.BG)
    .onAreaChange((oldValue: Area, newValue: Area) => {
      const w = Number(newValue.width);
      const h = Number(newValue.height);
      if (w > 0) this.winWidth = w;
      if (h > 0) this.winHeight = h;
    })
  }
}
