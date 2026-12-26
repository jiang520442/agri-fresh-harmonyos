import { Theme } from '../common/Theme';

@Component
export struct GlassButton {
  @Prop label: string = '';
  @Prop kind: string = 'primary';
  @Prop btnHeight: number = 46;
  @Prop fontSize: number = 14;
  @Prop radius: number = 16;
  @Prop disabled: boolean = false;
  @Prop bold: boolean = true;
  onTap: () => void = () => {};
  @State private pressed: boolean = false;

  private textColor(): string {
    if (this.kind === 'primary') return '#FFFFFF';
    if (this.kind === 'danger') return Theme.DANGER;
    if (this.kind === 'soft') return Theme.PRIMARY_DARK;
    if (this.kind === 'outline') return Theme.PRIMARY_DARK;
    return Theme.TEXT;
  }

  private glassBg(): string {
    if (this.kind === 'danger') return '#D9FDECE8';
    if (this.kind === 'soft') return '#C7E6F6EC';
    if (this.kind === 'outline') return '#99FFFFFF';
    return '#CCFFFFFF';
  }

  build() {
    Row() {
      Text(this.label)
        .fontSize(this.fontSize)
        .fontWeight(this.bold ? FontWeight.Medium : FontWeight.Regular)
        .fontColor(this.textColor())
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .textAlign(TextAlign.Center)
    }
    .width('100%')
    .height(this.btnHeight)
    .padding({ left: 12, right: 12 })
    .justifyContent(FlexAlign.Center)
    .borderRadius(this.radius)
    .backgroundColor(this.kind === 'primary' ? '#00000000' : this.glassBg())
    .linearGradient(this.kind === 'primary'
      ? { angle: 135, colors: [['#3DA57A', 0.94], ['#24805B', 0.96]] }
      : { angle: 135, colors: [['#00FFFFFF', 0.0], ['#00FFFFFF', 0.0]] })
    .backdropBlur(22)
    .border({ width: 1, color: '#E6FFFFFF' })
    .shadow({
      radius: this.kind === 'primary' ? 18 : 10,
      color: this.kind === 'primary' ? '#40248A60' : '#121E6F4C',
      offsetX: 0,
      offsetY: this.kind === 'primary' ? 8 : 4
    })
    .opacity(this.disabled ? 0.55 : (this.pressed ? 0.86 : 1))
    .scale({ x: this.pressed ? 0.97 : 1, y: this.pressed ? 0.97 : 1 })
    .animation({ duration: 130, curve: Curve.EaseOut })
    .onTouch((event: TouchEvent) => {
      if (this.disabled) return;
      if (event.type === TouchType.Down) {
        this.pressed = true;
      } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
        this.pressed = false;
      }
    })
    .onClick(() => {
      if (!this.disabled) this.onTap();
    })
  }
}

@Component
export struct GlassIconButton {
  icon: Resource = $r('app.media.ic_close');
  @Prop btnSize: number = 40;
  @Prop iconSize: number = 19;
  @Prop tint: string = Theme.TEXT;
  @Prop strong: boolean = false;
  @Prop disabled: boolean = false;
  @Prop glassBg: string = '#B8FFFFFF';
  onTap: () => void = () => {};
  @State private pressed: boolean = false;

  build() {
    Stack() {
      Image(this.icon)
        .width(this.iconSize)
        .height(this.iconSize)
        .fillColor(this.tint)
        .objectFit(ImageFit.Contain)
    }
    .width(this.btnSize)
    .height(this.btnSize)
    .borderRadius(this.btnSize / 2)
    .backgroundColor(this.glassBg)
    .backdropBlur(20)
    .border({ width: 1, color: '#F2FFFFFF' })
    .shadow({ radius: 10, color: '#121E6F4C', offsetX: 0, offsetY: 4 })
    .opacity(this.disabled ? 0.45 : (this.pressed ? 0.8 : 1))
    .scale({ x: this.pressed ? 0.92 : 1, y: this.pressed ? 0.92 : 1 })
    .animation({ duration: 120, curve: Curve.EaseOut })
    .onTouch((event: TouchEvent) => {
      if (this.disabled) return;
      if (event.type === TouchType.Down) {
        this.pressed = true;
      } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
        this.pressed = false;
      }
    })
    .onClick(() => {
      if (!this.disabled) this.onTap();
    })
  }
}
