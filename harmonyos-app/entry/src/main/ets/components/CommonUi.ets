import { router } from '@kit.ArkUI';
import { Theme } from '../common/Theme';
import { GlassIconButton } from './GlassButton';

@Component
export struct PageBackdrop {
  build() {
    Stack() {
      Column()
        .width('100%')
        .height('100%')
        .linearGradient({
          angle: 172,
          colors: [['#E4F5EC', 0.0], ['#F4FBF7', 0.26], ['#FFFFFF', 0.52], ['#EEF8F2', 0.8], ['#E2F3EA', 1.0]]
        })
    }
    .width('100%')
    .height('100%')
    .clip(true)
  }
}

@Component
export struct GlassTopBar {
  @Prop title: string = '';
  @Prop subtitle: string = '';
  @Prop showBack: boolean = true;
  rightText: string = '';
  onBack: () => void = () => {
    router.back();
  };
  onRight: () => void = () => {};

  build() {
    Row({ space: 12 }) {
      if (this.showBack) {
        GlassIconButton({
          icon: $r('app.media.ic_back'),
          btnSize: 38,
          iconSize: 18,
          tint: Theme.TEXT,
          onTap: () => this.onBack()
        })
      }
      Column({ space: 1 }) {
        Text(this.title)
          .fontSize(19)
          .fontWeight(FontWeight.Medium)
          .fontColor(Theme.TEXT)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        if (this.subtitle.length > 0) {
          Text(this.subtitle)
            .fontSize(11)
            .fontColor(Theme.TEXT_MUTED)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      if (this.rightText.length > 0) {
        Text(this.rightText)
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(Theme.PRIMARY_DARK)
          .padding({ left: 14, right: 14, top: 8, bottom: 8 })
          .borderRadius(18)
          .backgroundColor('#CCFFFFFF')
          .backdropBlur(18)
          .border({ width: 1, color: '#F2FFFFFF' })
          .shadow({ radius: 10, color: '#101E6F4C', offsetX: 0, offsetY: 4 })
          .onClick(() => this.onRight())
      }
    }
    .width('100%')
    .height(62)
    .padding({ left: 16, right: 16 })
  }
}
