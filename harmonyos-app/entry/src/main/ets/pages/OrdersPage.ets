import { router } from '@kit.ArkUI';
import { OrderInfo, OrderItem } from '../common/Types';
import { Theme } from '../common/Theme';
import { Repository } from '../model/Repository';
import { PageBackdrop, GlassTopBar } from '../components/CommonUi';
import { FloatingAgent } from '../components/FloatingAgent';

@Entry
@Component
struct OrdersPage {
  @State private orders: OrderInfo[] = [];
  @State private loading: boolean = false;
  @State private winWidth: number = 360;
  @State private winHeight: number = 760;

  async aboutToAppear(): Promise<void> {
    await this.reload();
  }

  private contentW(): number {
    return this.winWidth > 900 ? 900 : this.winWidth;
  }

  async reload(): Promise<void> {
    this.loading = true;
    this.orders = await Repository.fetchOrders(false);
    this.loading = false;
  }

  private statusBg(status: string): string {
    if (status === '待发货') return '#CCFDF0DA';
    if (status === '已发货') return '#CCE3F1FB';
    if (status === '已完成') return '#CCE4F5EB';
    return '#CCEDF0EE';
  }

  private statusFg(status: string): string {
    if (status === '待发货') return '#B7771E';
    if (status === '已发货') return '#2D6FA3';
    if (status === '已完成') return Theme.PRIMARY_DARK;
    return Theme.TEXT_SUB;
  }

  @Builder
  orderCard(order: OrderInfo) {
    Column({ space: 10 }) {
      Row({ space: 8 }) {
        Column({ space: 2 }) {
          Text('订单号')
            .fontSize(9)
            .fontColor(Theme.TEXT_MUTED)
          Text(order.orderNo)
            .fontSize(11)
            .fontColor(Theme.TEXT_SUB)
        }
        .alignItems(HorizontalAlign.Start)

        Blank()

        Text(order.status)
          .fontSize(11)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.statusFg(order.status))
          .padding({ left: 10, right: 10, top: 5, bottom: 5 })
          .borderRadius(12)
          .backgroundColor(this.statusBg(order.status))
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Divider().strokeWidth(0.5).color(Theme.LINE)

      Column({ space: 8 }) {
        ForEach(order.items, (it: OrderItem) => {
          Row() {
            Text(it.productName)
              .fontSize(13)
              .fontColor(Theme.TEXT)
              .layoutWeight(1)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
            Text('¥' + it.price.toFixed(2) + ' × ' + it.quantity.toString())
              .fontSize(12)
              .fontColor(Theme.TEXT_SUB)
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
        }, (it: OrderItem) => it.id.toString())
      }
      .width('100%')

      Divider().strokeWidth(0.5).color(Theme.LINE)

      Row() {
        Row({ space: 4 }) {
          Image($r('app.media.ic_location'))
            .width(12)
            .height(12)
            .fillColor(Theme.TEXT_MUTED)
          Text(order.receiver + '  ' + order.phone)
            .fontSize(11)
            .fontColor(Theme.TEXT_SUB)
        }
        .layoutWeight(1)
        .alignItems(VerticalAlign.Center)

        Text('¥' + order.totalAmount.toFixed(2))
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(Theme.ACCENT)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Text(order.address + (order.remark.length > 0 ? '（备注：' + order.remark + '）' : ''))
        .fontSize(11)
        .fontColor(Theme.TEXT_MUTED)
        .lineHeight(17)
        .width('100%')
    }
    .width('100%')
    .padding(16)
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
            title: '我的订单',
            subtitle: '共 ' + this.orders.length.toString() + ' 笔订单',
            showBack: true,
            rightText: '刷新',
            onBack: () => router.back(),
            onRight: () => this.reload()
          })
        }
        .width(this.contentW())

        if (this.loading && this.orders.length === 0) {
          Column({ space: 10 }) {
            LoadingProgress()
              .width(28)
              .height(28)
              .color(Theme.PRIMARY)
            Text('正在加载订单...')
              .fontSize(12)
              .fontColor(Theme.TEXT_MUTED)
          }
          .width('100%')
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else if (this.orders.length === 0) {
          Column({ space: 10 }) {
            Stack() {
              Image($r('app.media.ic_orders'))
                .width(30)
                .height(30)
                .fillColor(Theme.PRIMARY)
            }
            .width(68)
            .height(68)
            .borderRadius(24)
            .linearGradient({ angle: 140, colors: [['#E9F9F0', 0.95], ['#C9EBDA', 0.95]] })
            .alignContent(Alignment.Center)

            Text('暂无订单')
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor(Theme.TEXT)
            Text('去首页挑选新鲜果蔬，下单后会显示在这里')
              .fontSize(12)
              .fontColor(Theme.TEXT_MUTED)
          }
          .width('100%')
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else {
          Scroll() {
            Column({ space: 12 }) {
              ForEach(this.orders, (order: OrderInfo) => {
                this.orderCard(order)
              }, (order: OrderInfo) => order.id.toString())
            }
            .width(this.contentW())
            .padding({ left: 18, right: 18, top: 4, bottom: 96 })
          }
          .layoutWeight(1)
          .width('100%')
          .scrollBar(BarState.Off)
          .edgeEffect(EdgeEffect.Spring)
          .align(Alignment.Top)
        }
      }
      .width('100%')
      .height('100%')
      .alignItems(HorizontalAlign.Center)

      FloatingAgent({
        screenWidth: this.winWidth,
        screenHeight: this.winHeight,
        bottomOffset: 24,
        rightOffset: 16
      })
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
