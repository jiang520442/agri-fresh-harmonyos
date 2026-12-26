import { router } from '@kit.ArkUI';
import { Layout, Theme } from '../common/Theme';
import { Product, ToastUtil } from '../common/Types';
import { Repository } from '../model/Repository';
import { GlassButton } from '../components/GlassButton';
import { PageBackdrop, GlassTopBar } from '../components/CommonUi';

export class NavDetailParam {
  title: string = '';
  content: string = '';
}

@Entry
@Component
struct NavigationPage {
  @State private pathStack: NavPathStack = new NavPathStack();
  @State private products: Product[] = [];
  @State private realBreakpoint: string = Layout.SM;
  @State private previewMode: string = 'auto';
  @State private winWidth: number = 360;

  async aboutToAppear(): Promise<void> {
    this.products = await Repository.fetchProducts(0, '', 'sales');
  }

  private contentW(): number {
    return this.winWidth > 1100 ? 1100 : this.winWidth;
  }

  private activeBreakpoint(): string {
    return this.previewMode === 'auto' ? this.realBreakpoint : this.previewMode;
  }

  private columns(): number {
    const bp = this.activeBreakpoint();
    if (bp === Layout.LG) return 2;
    if (bp === Layout.MD) return 3;
    return 2;
  }

  private gridTemplate(): string {
    const n = this.columns();
    if (n === 3) return '1fr 1fr 1fr';
    return '1fr 1fr';
  }

  private modeLabel(mode: string): string {
    if (mode === 'auto') return '跟随窗口';
    if (mode === 'sm') return '手机';
    if (mode === 'md') return '平板';
    return '桌面';
  }

  @Builder
  destinationBuilder(name: string, param: Object) {
    NavDestination() {
      Scroll() {
        Column() {
          Column({ space: 14 }) {
            Row({ space: 10 }) {
              Stack() {
                Image($r('app.media.ic_shield'))
                  .width(18)
                  .height(18)
                  .fillColor(Theme.PRIMARY_DARK)
              }
              .width(40)
              .height(40)
              .borderRadius(14)
              .backgroundColor('#CCE4F5EB')
              .alignContent(Alignment.Center)

              Column({ space: 2 }) {
                Text(name)
                  .fontSize(18)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Theme.TEXT)
                Text('NavDestination 溯源详情')
                  .fontSize(11)
                  .fontColor(Theme.TEXT_MUTED)
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)

            Divider().strokeWidth(0.5).color(Theme.LINE)

            Text((param as NavDetailParam).content)
              .fontSize(13)
              .fontColor(Theme.TEXT_SUB)
              .lineHeight(24)
              .width('100%')

            Row() {
              GlassButton({
                label: '返回导航页',
                kind: 'primary',
                btnHeight: 44,
                fontSize: 13,
                radius: 22,
                onTap: () => this.pathStack.pop()
              })
            }
            .width(150)
          }
          .width(this.winWidth >= 600 ? 560 : this.winWidth - 36)
          .padding(18)
          .borderRadius(24)
          .backgroundColor('#E6FFFFFF')
          .backdropBlur(24)
          .border({ width: 1, color: '#F5FFFFFF' })
          .shadow({ radius: 20, color: '#1A205C45', offsetX: 0, offsetY: 8 })
          .alignItems(HorizontalAlign.Start)
        }
        .width('100%')
        .padding({ top: 16, bottom: 24 })
        .alignItems(HorizontalAlign.Center)
      }
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
    }
    .title('溯源详情')
    .backgroundColor('#F3FAF5')
  }

  @Builder
  navCard(p: Product) {
    Column({ space: 6 }) {
      Row() {
        Text(p.name)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(Theme.TEXT)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
        Text(p.categoryName)
          .fontSize(9)
          .fontColor(Theme.PRIMARY_DARK)
          .padding({ left: 7, right: 7, top: 3, bottom: 3 })
          .borderRadius(9)
          .backgroundColor('#CCE4F5EB')
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Row({ space: 3 }) {
        Image($r('app.media.ic_location'))
          .width(11)
          .height(11)
          .fillColor(Theme.TEXT_MUTED)
        Text(p.origin + ' · ' + p.farmer)
          .fontSize(10)
          .fontColor(Theme.TEXT_SUB)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Row() {
        Row() {
          Text('¥')
            .fontSize(10)
            .fontWeight(FontWeight.Medium)
            .fontColor(Theme.ACCENT)
            .margin({ bottom: 1 })
          Text(p.price.toFixed(2))
            .fontSize(15)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.ACCENT)
          Text('/' + p.unit)
            .fontSize(9)
            .fontColor(Theme.TEXT_MUTED)
            .margin({ left: 1, bottom: 1 })
        }
        .alignItems(VerticalAlign.Bottom)

        Blank()

        Text('销量 ' + p.sales.toString())
          .fontSize(10)
          .fontColor(Theme.TEXT_MUTED)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Row({ space: 3 }) {
        Text('查看溯源')
          .fontSize(11)
          .fontWeight(FontWeight.Medium)
          .fontColor(Theme.PRIMARY_DARK)
        Image($r('app.media.ic_chevron_right'))
          .width(10)
          .height(10)
          .fillColor(Theme.PRIMARY_DARK)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .padding(12)
    .borderRadius(18)
    .backgroundColor('#E6FFFFFF')
    .backdropBlur(20)
    .border({ width: 1, color: '#F5FFFFFF' })
    .shadow({ radius: 14, color: '#101E6F4C', offsetX: 0, offsetY: 5 })
    .alignItems(HorizontalAlign.Start)
    .onClick(() => {
      const param = new NavDetailParam();
      param.title = p.name;
      param.content = '产地：' + p.origin + '\n合作农户：' + p.farmer +
        '\n采摘日期：' + p.harvestDate + '\n价格：¥' + p.price.toFixed(2) + '/' + p.unit +
        '\n库存：' + p.stock.toString() + '\n描述：' + p.description;
      this.pathStack.pushPathByName(p.name, param);
    })
  }

  @Builder
  demoPanel() {
    Column({ space: 10 }) {
      Row({ space: 8 }) {
        Stack() {
          Image($r('app.media.ic_expand'))
            .width(15)
            .height(15)
            .fillColor(Theme.PRIMARY_DARK)
        }
        .width(30)
        .height(30)
        .borderRadius(11)
        .backgroundColor('#CCE4F5EB')
        .alignContent(Alignment.Center)

        Text('一次开发，多端部署')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(Theme.TEXT)
        Blank()
        Text(this.activeBreakpoint().toUpperCase())
          .fontSize(10)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .padding({ left: 9, right: 9, top: 4, bottom: 4 })
          .borderRadius(10)
          .linearGradient({ angle: 135, colors: [['#3DA57A', 0.95], ['#24805B', 0.97]] })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Text('同一套 ArkTS / ArkUI 代码，根据窗口宽度自动切换断点与布局：')
        .fontSize(11)
        .fontColor(Theme.TEXT_SUB)
        .lineHeight(17)
        .width('100%')

      Row({ space: 6 }) {
        Text('实际 ' + Math.round(this.winWidth).toString() + 'vp')
          .fontSize(10)
          .fontColor(Theme.PRIMARY_DARK)
          .padding({ left: 9, right: 9, top: 5, bottom: 5 })
          .borderRadius(11)
          .backgroundColor('#CCE4F5EB')
        Text('自动断点 ' + this.realBreakpoint)
          .fontSize(10)
          .fontColor(Theme.PRIMARY_DARK)
          .padding({ left: 9, right: 9, top: 5, bottom: 5 })
          .borderRadius(11)
          .backgroundColor('#CCE4F5EB')
        Text('网格 ' + this.columns().toString() + ' 列')
          .fontSize(10)
          .fontColor(Theme.PRIMARY_DARK)
          .padding({ left: 9, right: 9, top: 5, bottom: 5 })
          .borderRadius(11)
          .backgroundColor('#CCE4F5EB')
      }
      .width('100%')

      Row({ space: 6 }) {
        ForEach(['auto', 'sm', 'md', 'lg'], (mode: string) => {
          Text(this.modeLabel(mode))
            .fontSize(11)
            .fontWeight(this.previewMode === mode ? FontWeight.Medium : FontWeight.Regular)
            .fontColor(this.previewMode === mode ? '#FFFFFF' : Theme.TEXT_SUB)
            .textAlign(TextAlign.Center)
            .layoutWeight(1)
            .padding({ top: 8, bottom: 8 })
            .borderRadius(16)
            .backgroundColor(this.previewMode === mode ? '#00000000' : '#99FFFFFF')
            .linearGradient(this.previewMode === mode
              ? { angle: 135, colors: [['#3DA57A', 0.95], ['#24805B', 0.97]] }
              : { angle: 135, colors: [['#00FFFFFF', 0.0], ['#00FFFFFF', 0.0]] })
            .backdropBlur(14)
            .border({ width: 1, color: this.previewMode === mode ? '#59FFFFFF' : '#F2FFFFFF' })
            .onClick(() => {
              this.previewMode = mode;
            })
        }, (mode: string) => mode)
      }
      .width('100%')
      .padding(3)
      .borderRadius(19)
      .backgroundColor('#80FFFFFF')
      .border({ width: 1, color: '#E6FFFFFF' })
    }
    .width('100%')
    .padding(14)
    .borderRadius(22)
    .backgroundColor('#E6FFFFFF')
    .backdropBlur(22)
    .border({ width: 1, color: '#F5FFFFFF' })
    .shadow({ radius: 16, color: '#101E6F4C', offsetX: 0, offsetY: 6 })
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Stack() {
      PageBackdrop()

      Column() {
        Column() {
          GlassTopBar({
            title: '导航与一多适配',
            subtitle: 'Navigation 路由栈与断点布局演示',
            showBack: true,
            onBack: () => router.back()
          })
        }
        .width(this.contentW())

        Column() {
          this.demoPanel()
        }
        .width(this.contentW())
        .padding({ left: 18, right: 18, top: 2, bottom: 8 })

        Column() {
          Navigation(this.pathStack) {
            Row() {
              if (this.activeBreakpoint() === Layout.LG) {
                Column({ space: 8 }) {
                  Text('侧边导航')
                    .fontSize(12)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(Theme.TEXT_MUTED)
                    .width('100%')
                    .padding({ left: 4, bottom: 2 })
                  ForEach(['产地优选', '当季热销', '智能助手', '订单中心'], (item: string) => {
                    Text(item)
                      .fontSize(12)
                      .fontWeight(FontWeight.Medium)
                      .fontColor(Theme.PRIMARY_DARK)
                      .width('100%')
                      .padding({ left: 12, right: 12, top: 11, bottom: 11 })
                      .borderRadius(14)
                      .backgroundColor('#CCEAF6EE')
                      .onClick(() => {
                        if (item === '智能助手') router.pushUrl({ url: 'pages/AgentChatPage' });
                        else if (item === '订单中心') router.pushUrl({ url: 'pages/OrdersPage' });
                        else ToastUtil.show('已选择：' + item);
                      })
                  }, (item: string) => item)
                }
                .width(140)
                .flexShrink(0)
                .height('100%')
                .padding(10)
                .borderRadius(20)
                .backgroundColor('#D9FFFFFF')
                .backdropBlur(22)
                .border({ width: 1, color: '#F5FFFFFF' })
                .shadow({ radius: 16, color: '#101E6F4C', offsetX: 0, offsetY: 6 })
                .margin({ right: 12 })
                .alignItems(HorizontalAlign.Start)
              }

              Scroll() {
                Column({ space: 12 }) {
                  Row() {
                    Text('热销商品导航')
                      .fontSize(14)
                      .fontWeight(FontWeight.Medium)
                      .fontColor(Theme.TEXT)
                    Blank()
                    Text('点击进入 NavDestination')
                      .fontSize(10)
                      .fontColor(Theme.TEXT_MUTED)
                  }
                  .width('100%')
                  .alignItems(VerticalAlign.Center)

                  Grid() {
                    ForEach(this.products, (p: Product) => {
                      GridItem() {
                        this.navCard(p)
                      }
                    }, (p: Product) => p.id.toString())
                  }
                  .columnsTemplate(this.gridTemplate())
                  .columnsGap(10)
                  .rowsGap(10)
                  .width('100%')
                }
                .width('100%')
                .padding({ bottom: 20 })
              }
              .layoutWeight(1)
              .scrollBar(BarState.Off)
              .edgeEffect(EdgeEffect.Spring)
              .align(Alignment.Top)
            }
            .width('100%')
            .height('100%')
          }
          .mode(NavigationMode.Stack)
          .navDestination(this.destinationBuilder)
          .layoutWeight(1)
          .width('100%')
        }
        .width(this.contentW())
        .layoutWeight(1)
        .padding({ left: 18, right: 18, bottom: 10 })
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
      if (w > 0) {
        this.winWidth = w;
        this.realBreakpoint = Layout.breakpointOf(w);
      }
    })
  }
}
