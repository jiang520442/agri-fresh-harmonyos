import { router } from '@kit.ArkUI';
import { CartItem, ToastUtil } from '../common/Types';
import { HttpClient } from '../common/HttpClient';
import { Constants } from '../common/Constants';
import { Theme } from '../common/Theme';
import { Repository } from '../model/Repository';
import { GlassButton, GlassIconButton } from './GlassButton';

export class CheckoutRouteParams {
  itemIds: string = '';
}

@Component
export struct CartTab {
  @Prop winWidth: number = 360;
  onGoHome: () => void = () => {};
  @StorageLink(Constants.KEY_TOKEN) private token: string = '';
  @StorageLink('cart_changed') @Watch('reload') private cartChanged: number = 0;
  @State private items: CartItem[] = [];
  @State private loading: boolean = false;

  async aboutToAppear(): Promise<void> {
    await this.reload();
  }

  private contentW(): number {
    return this.winWidth > 900 ? 900 : this.winWidth;
  }

  async reload(): Promise<void> {
    if (this.token.length === 0) {
      this.items = [];
      return;
    }
    this.loading = true;
    this.items = await Repository.fetchCart();
    this.loading = false;
  }

  private selectedItems(): CartItem[] {
    return this.items.filter((item: CartItem) => item.selected);
  }

  private totalAmount(): number {
    return Number(this.selectedItems().reduce((sum: number, item: CartItem) => sum + item.price * item.quantity, 0).toFixed(2));
  }

  private async changeQuantity(item: CartItem, delta: number): Promise<void> {
    const next = item.quantity + delta;
    if (next < 1) return;
    if (next > item.stock) {
      ToastUtil.show('库存仅剩 ' + item.stock.toString() + item.unit);
      return;
    }
    const res = await Repository.updateCartItem(item.id, next, item.selected);
    if (res.code === 200) {
      this.items = await Repository.fetchCart();
    } else {
      ToastUtil.show(res.message);
    }
  }

  private async toggleSelected(item: CartItem): Promise<void> {
    const res = await Repository.updateCartItem(item.id, item.quantity, !item.selected);
    if (res.code === 200) {
      this.items = await Repository.fetchCart();
    }
  }

  private async removeItem(item: CartItem): Promise<void> {
    const res = await Repository.removeCartItem(item.id);
    if (res.code === 200) {
      this.items = await Repository.fetchCart();
      ToastUtil.show('已移除商品');
    }
  }

  private goCheckout(): void {
    const selected = this.selectedItems();
    if (selected.length === 0) {
      ToastUtil.show('请先勾选要结算的商品');
      return;
    }
    const params = new CheckoutRouteParams();
    params.itemIds = selected.map((item: CartItem) => item.id.toString()).join(',');
    router.pushUrl({ url: 'pages/CheckoutPage', params: params });
  }

  @Builder
  cartCard(item: CartItem) {
    Row({ space: 10 }) {
      Stack() {
        if (item.selected) {
          Image($r('app.media.ic_check'))
            .width(13)
            .height(13)
            .fillColor('#FFFFFF')
        }
      }
      .width(24)
      .height(24)
      .borderRadius(12)
      .backgroundColor(item.selected ? '#00000000' : '#80FFFFFF')
      .linearGradient(item.selected
        ? { angle: 135, colors: [['#3DA57A', 0.96], ['#24805B', 0.98]] }
        : { angle: 135, colors: [['#00FFFFFF', 0.0], ['#00FFFFFF', 0.0]] })
      .backdropBlur(14)
      .border({ width: 1.5, color: item.selected ? '#59FFFFFF' : '#B3C9D6CD' })
      .shadow({
        radius: item.selected ? 8 : 0,
        color: '#40248A60',
        offsetX: 0,
        offsetY: 3
      })
      .alignContent(Alignment.Center)
      .onClick(() => this.toggleSelected(item))

      Image(HttpClient.absolute(item.imageUrl))
        .width(74)
        .height(74)
        .borderRadius(16)
        .objectFit(ImageFit.Cover)
        .alt($r('app.media.startIcon'))

      Column({ space: 5 }) {
        Row({ space: 6 }) {
          Text(item.name)
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(Theme.TEXT)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)
          GlassIconButton({
            icon: $r('app.media.ic_trash'),
            btnSize: 28,
            iconSize: 13,
            tint: Theme.DANGER,
            glassBg: '#CCFDECE8',
            onTap: () => this.removeItem(item)
          })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Text(item.origin)
          .fontSize(11)
          .fontColor(Theme.TEXT_MUTED)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')

        Row() {
          Row() {
            Text('¥')
              .fontSize(11)
              .fontWeight(FontWeight.Medium)
              .fontColor(Theme.ACCENT)
              .margin({ bottom: 1 })
            Text(item.price.toFixed(2))
              .fontSize(17)
              .fontWeight(FontWeight.Bold)
              .fontColor(Theme.ACCENT)
          }
          .alignItems(VerticalAlign.Bottom)

          Blank()

          Row() {
            Stack() {
              Image($r('app.media.ic_minus'))
                .width(12)
                .height(12)
                .fillColor(Theme.PRIMARY_DARK)
            }
            .width(26)
            .height(26)
            .borderRadius(13)
            .backgroundColor('#B3FFFFFF')
            .alignContent(Alignment.Center)
            .onClick(() => this.changeQuantity(item, -1))

            Text(item.quantity.toString())
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor(Theme.TEXT)
              .textAlign(TextAlign.Center)
              .width(30)

            Stack() {
              Image($r('app.media.ic_plus'))
                .width(12)
                .height(12)
                .fillColor('#FFFFFF')
            }
            .width(26)
            .height(26)
            .borderRadius(13)
            .linearGradient({ angle: 135, colors: [['#3DA57A', 0.96], ['#24805B', 0.98]] })
            .alignContent(Alignment.Center)
            .onClick(() => this.changeQuantity(item, 1))
          }
          .padding(3)
          .borderRadius(16)
          .backgroundColor('#99FFFFFF')
          .backdropBlur(14)
          .border({ width: 1, color: '#F2FFFFFF' })
          .alignItems(VerticalAlign.Center)
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding(12)
    .borderRadius(20)
    .backgroundColor('#E6FFFFFF')
    .backdropBlur(22)
    .border({ width: 1, color: '#F5FFFFFF' })
    .shadow({ radius: 16, color: '#121E6F4C', offsetX: 0, offsetY: 6 })
  }

  @Builder
  emptyBlock(icon: Resource, title: string, subtitle: string) {
    Column({ space: 10 }) {
      Stack() {
        Image(icon)
          .width(30)
          .height(30)
          .fillColor(Theme.PRIMARY)
      }
      .width(68)
      .height(68)
      .borderRadius(24)
      .linearGradient({ angle: 140, colors: [['#E9F9F0', 0.95], ['#C9EBDA', 0.95]] })
      .backdropBlur(18)
      .border({ width: 1, color: '#F5FFFFFF' })
      .shadow({ radius: 16, color: '#222F9369', offsetX: 0, offsetY: 7 })
      .alignContent(Alignment.Center)

      Text(title)
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor(Theme.TEXT)
      Text(subtitle)
        .fontSize(12)
        .fontColor(Theme.TEXT_MUTED)
    }
    .width('100%')
    .padding({ top: 34, bottom: 34, left: 18, right: 18 })
    .borderRadius(24)
    .backgroundColor('#B3FFFFFF')
    .backdropBlur(22)
    .border({ width: 1, color: '#F5FFFFFF' })
    .shadow({ radius: 18, color: '#101E6F4C', offsetX: 0, offsetY: 8 })
  }

  build() {
    Column() {
      Column({ space: 2 }) {
        Text('购物车')
          .fontSize(21)
          .fontWeight(FontWeight.Bold)
          .fontColor(Theme.TEXT)
        Text(this.token.length === 0
          ? '登录后同步你的新鲜清单'
          : ('共 ' + this.items.length.toString() + ' 项 · 已选 ' + this.selectedItems().length.toString() + ' 项'))
          .fontSize(11)
          .fontColor(Theme.TEXT_MUTED)
      }
      .width(this.contentW())
      .padding({ left: 18, right: 18, top: 14, bottom: 10 })
      .alignItems(HorizontalAlign.Start)

      if (this.token.length === 0) {
        Column() {
          Column({ space: 14 }) {
            this.emptyBlock($r('app.media.ic_nav_cart'), '登录后查看购物车', '登录即可同步购物车并提交订单')
            Row() {
              GlassButton({
                label: '去登录',
                kind: 'primary',
                btnHeight: 44,
                fontSize: 14,
                radius: 22,
                onTap: () => router.pushUrl({ url: 'pages/LoginPage' })
              })
            }
            .width(150)
          }
          .width(this.contentW())
          .padding({ left: 18, right: 18, top: 20 })
        }
        .width('100%')
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Center)
      } else {
        Scroll() {
          Column({ space: 12 }) {
            if (this.loading && this.items.length === 0) {
              Column({ space: 10 }) {
                LoadingProgress()
                  .width(28)
                  .height(28)
                  .color(Theme.PRIMARY)
                Text('正在加载购物车...')
                  .fontSize(12)
                  .fontColor(Theme.TEXT_MUTED)
              }
              .width('100%')
              .padding({ top: 40, bottom: 40 })
            } else if (this.items.length === 0) {
              Column({ space: 14 }) {
                this.emptyBlock($r('app.media.ic_box'), '购物车还是空的', '去首页挑选新鲜果蔬吧')
                Row() {
                  GlassButton({
                    label: '去逛逛',
                    kind: 'soft',
                    btnHeight: 40,
                    fontSize: 13,
                    radius: 20,
                    onTap: () => this.onGoHome()
                  })
                }
                .width(140)
              }
              .width('100%')
              .padding({ top: 12 })
            } else {
              ForEach(this.items, (item: CartItem) => {
                this.cartCard(item)
              }, (item: CartItem) => item.id.toString())
            }
          }
          .width(this.contentW())
          .padding({ left: 18, right: 18, top: 4, bottom: 16 })
        }
        .layoutWeight(1)
        .width('100%')
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
        .align(Alignment.Top)

        if (this.items.length > 0) {
          Column() {
            Row({ space: 12 }) {
              Column({ space: 2 }) {
                Row() {
                  Text('合计 ')
                    .fontSize(12)
                    .fontColor(Theme.TEXT_SUB)
                    .margin({ bottom: 2 })
                  Text('¥')
                    .fontSize(13)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(Theme.ACCENT)
                    .margin({ bottom: 2 })
                  Text(this.totalAmount().toFixed(2))
                    .fontSize(22)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(Theme.ACCENT)
                }
                .alignItems(VerticalAlign.Bottom)

                Text('已选 ' + this.selectedItems().length.toString() + ' 件商品 · 不含运费')
                  .fontSize(10)
                  .fontColor(Theme.TEXT_MUTED)
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)

              Row() {
                GlassButton({
                  label: '去结算',
                  kind: 'primary',
                  btnHeight: 46,
                  fontSize: 15,
                  radius: 23,
                  onTap: () => this.goCheckout()
                })
              }
              .width(124)
            }
            .width('100%')
            .padding({ left: 18, right: 10, top: 10, bottom: 10 })
            .borderRadius(28)
            .backgroundColor('#E6FFFFFF')
            .backdropBlur(28)
            .border({ width: 1, color: '#F5FFFFFF' })
            .shadow({ radius: 24, color: '#26205C45', offsetX: 0, offsetY: 10 })
          }
          .width(this.contentW())
          .padding({ left: 18, right: 18, bottom: 8 })
        }
      }
    }
    .width('100%')
    .height('100%')
    .alignItems(HorizontalAlign.Center)
  }
}
