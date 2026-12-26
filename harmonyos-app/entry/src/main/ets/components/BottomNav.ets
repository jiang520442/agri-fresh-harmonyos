import { curves } from '@kit.ArkUI';
import { Theme } from '../common/Theme';

class NavItem {
  label: string = '';
  icon: Resource = $r('app.media.ic_nav_home');
}

function makeNavItem(label: string, icon: Resource): NavItem {
  const item = new NavItem();
  item.label = label;
  item.icon = icon;
  return item;
}

@Component
export struct BottomNav {
  @Link currentIndex: number;
  onSelect: (index: number) => void = () => {};
  @State private barWidth: number = 0;

  private items: NavItem[] = [
    makeNavItem('首页', $r('app.media.ic_nav_home')),
    makeNavItem('分类', $r('app.media.ic_nav_category')),
    makeNavItem('购物车', $r('app.media.ic_nav_cart')),
    makeNavItem('我的', $r('app.media.ic_nav_user'))
  ];

  private itemWidth(): number {
    return this.barWidth > 0 ? this.barWidth / 4 : 0;
  }

  build() {
    Row() {
      Stack({ alignContent: Alignment.Start }) {
        if (this.barWidth > 0) {
          Row()
            .width(this.itemWidth() - 6)
            .height(50)
            .borderRadius(25)
            .linearGradient({ angle: 135, colors: [['#E6F7EE', 0.96], ['#C6EBDA', 0.96]] })
            .backdropBlur(18)
            .border({ width: 1, color: '#F2FFFFFF' })
            .shadow({ radius: 10, color: '#2E2F9369', offsetX: 0, offsetY: 3 })
            .translate({ x: this.currentIndex * this.itemWidth() + 3 })
            .animation({ duration: 420, curve: curves.springMotion(0.42, 0.76) })
        }

        Row() {
          ForEach(this.items, (item: NavItem, index: number) => {
            Column({ space: 3 }) {
              Image(item.icon)
                .width(22)
                .height(22)
                .fillColor(this.currentIndex === index ? Theme.PRIMARY_DARK : '#8FA79A')
                .scale({
                  x: this.currentIndex === index ? 1.08 : 1,
                  y: this.currentIndex === index ? 1.08 : 1
                })
                .animation({ duration: 300, curve: Curve.EaseOut })
              Text(item.label)
                .fontSize(11)
                .fontWeight(this.currentIndex === index ? FontWeight.Medium : FontWeight.Regular)
                .fontColor(this.currentIndex === index ? Theme.PRIMARY_DARK : '#8FA79A')
                .animation({ duration: 260, curve: Curve.EaseOut })
            }
            .width(this.itemWidth())
            .height(54)
            .justifyContent(FlexAlign.Center)
            .onClick(() => {
              this.onSelect(index);
            })
          }, (item: NavItem) => item.label)
        }
      }
      .height(54)
      .width('100%')
      .onAreaChange((oldValue: Area, newValue: Area) => {
        this.barWidth = Number(newValue.width);
      })
    }
    .width('100%')
    .height(66)
    .padding(6)
    .borderRadius(33)
    .backgroundColor('#D9FFFFFF')
    .backdropBlur(26)
    .border({ width: 1, color: '#F5FFFFFF' })
    .shadow({ radius: 26, color: '#261E6F4C', offsetX: 0, offsetY: 10 })
  }
}
