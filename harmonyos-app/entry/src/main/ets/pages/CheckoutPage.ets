import { router } from '@kit.ArkUI';
import { CartItem, ToastUtil } from '../common/Types';
import { Validator } from '../common/Validator';
import { HttpClient } from '../common/HttpClient';
import { Theme } from '../common/Theme';
import { OrderSubmitPayload, Repository } from '../model/Repository';
import { CheckoutRouteParams } from '../components/CartTab';
import { GlassButton } from '../components/GlassButton';
import { PageBackdrop, GlassTopBar } from '../components/CommonUi';

@Entry
@Component
struct CheckoutPage {
  @State private receiver: string = '';
  @State private phone: string = '';
  @State private address: string = '';
  @State private remark: string = '';
  @State private errorText: string = '';
  @State private items: CartItem[] = [];
  @State private submitting: boolean = false;
  @State private winWidth: number = 360;
  private itemIds: number[] = [];

  async aboutToAppear(): Promise<void> {
    const params = router.getParams() as CheckoutRouteParams;
    const raw = params !== undefined && params !== null ? params.itemIds : '';
    this.itemIds = raw.split(',').filter((s: string) => s.length > 0).map((s: string) => Number(s));
    const cart = await Repository.fetchCart();
    this.items = cart.filter((item: CartItem) => this.itemIds.includes(item.id));
  }

  private contentW(): number {
    return this.winWidth > 760 ? 760 : this.winWidth;
  }

  private totalAmount(): number {
    return Number(this.items.reduce((sum: number, it: CartItem) => sum + it.price * it.quantity, 0).toFixed(2));
  }

  private async submit(): Promise<void> {
    const error = Validator.validateOrder(this.receiver, this.phone, this.address);
    if (error.length > 0) {
      this.errorText = error;
      return;
    }
    if (this.items.length === 0) {
      this.errorText = '没有可结算的商品';
      return;
    }
    this.errorText = '';
    this.submitting = true;
    const payload = new OrderSubmitPayload();
    payload.receiver = this.receiver.trim();
    payload.phone = this.phone.trim();
    payload.address = this.address.trim();
    payload.remark = this.remark.trim();
    payload.itemIds = this.itemIds;
    const res = await Repository.submitOrder(payload);
    this.submitting = false;
    if (res.code !== 200) {
      this.errorText = res.message;
      return;
    }
    AppStorage.setOrCreate('cart_changed', (AppStorage.get<number>('cart_changed') ?? 0) + 1);
    ToastUtil.show('下单成功，订单号已生成');
    router.replaceUrl({ url: 'pages/OrdersPage' });
  }

  @Builder
  fieldLabel(text: string) {
    Text(text)
      .fontSize(11)
      .fontColor(Theme.TEXT_SUB)
      .width('100%')
  }

  @Builder
  addressCard() {
    Column({ space: 10 }) {
      Row({ space: 8 }) {
        Stack() {
          Image($r('app.media.ic_location'))
            .width(15)
            .height(15)
            .fillColor(Theme.PRIMARY_DARK)
        }
        .width(30)
        .height(30)
        .borderRadius(11)
        .backgroundColor('#CCE4F5EB')
        .alignContent(Alignment.Center)
        Text('收货信息')
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(Theme.TEXT)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      this.fieldLabel('收货人 *')
      TextInput({ text: this.receiver, placeholder: '请输入收货人姓名' })
        .width('100%')
        .height(46)
        .fontSize(14)
        .fontColor(Theme.TEXT)
        .placeholderColor(Theme.TEXT_MUTED)
        .backgroundColor('#99FFFFFF')
        .border({ width: 1, color: '#E6F0E9' })
        .borderRadius(14)
        .padding({ left: 14, right: 14 })
        .onChange((value: string) => {
          this.receiver = value;
          this.errorText = '';
        })

      this.fieldLabel('手机号 *')
      TextInput({ text: this.phone, placeholder: '11 位手机号' })
        .type(InputType.PhoneNumber)
        .width('100%')
        .height(46)
        .fontSize(14)
        .fontColor(Theme.TEXT)
        .placeholderColor(Theme.TEXT_MUTED)
        .backgroundColor('#99FFFFFF')
        .border({ width: 1, color: '#E6F0E9' })
        .borderRadius(14)
        .padding({ left: 14, right: 14 })
        .onChange((value: string) => {
          this.phone = value;
          this.errorText = '';
        })

      this.fieldLabel('收货地址 *')
      TextInput({ text: this.address, placeholder: '省市区 + 详细地址' })
        .width('100%')
        .height(46)
        .fontSize(14)
        .fontColor(Theme.TEXT)
        .placeholderColor(Theme.TEXT_MUTED)
        .backgroundColor('#99FFFFFF')
        .border({ width: 1, color: '#E6F0E9' })
        .borderRadius(14)
        .padding({ left: 14, right: 14 })
        .onChange((value: string) => {
          this.address = value;
          this.errorText = '';
        })

      this.fieldLabel('订单备注（选填）')
      TextInput({ text: this.remark, placeholder: '例如：请放门卫 / 工作日送达' })
        .width('100%')
        .height(46)
        .fontSize(14)
        .fontColor(Theme.TEXT)
        .placeholderColor(Theme.TEXT_MUTED)
        .backgroundColor('#99FFFFFF')
        .border({ width: 1, color: '#E6F0E9' })
        .borderRadius(14)
        .padding({ left: 14, right: 14 })
        .onChange((value: string) => {
          this.remark = value;
        })

      if (this.errorText.length > 0) {
        Row({ space: 6 }) {
          Circle().width(6).height(6).fill(Theme.DANGER)
          Text(this.errorText)
            .fontSize(12)
            .fontColor(Theme.DANGER)
            .layoutWeight(1)
        }
        .width('100%')
        .padding({ left: 2, right: 2 })
      }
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

  @Builder
  itemsCard() {
    Column({ space: 12 }) {
      Row() {
        Text('商品清单')
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(Theme.TEXT)
        Text('（' + this.items.length.toString() + ' 种）')
          .fontSize(12)
          .fontColor(Theme.TEXT_MUTED)
        Blank()
        Text('服务端事务校验库存')
          .fontSize(10)
          .fontColor(Theme.PRIMARY_DARK)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      if (this.items.length === 0) {
        Text('没有可结算的商品，请返回购物车重新勾选')
          .fontSize(12)
          .fontColor(Theme.TEXT_MUTED)
          .width('100%')
      }

      ForEach(this.items, (item: CartItem) => {
        Row({ space: 10 }) {
          Image(HttpClient.absolute(item.imageUrl))
            .width(54)
            .height(54)
            .borderRadius(13)
            .objectFit(ImageFit.Cover)
            .alt($r('app.media.startIcon'))
          Column({ space: 3 }) {
            Text(item.name)
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor(Theme.TEXT)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
            Text('¥' + item.price.toFixed(2) + ' × ' + item.quantity.toString())
              .fontSize(11)
              .fontColor(Theme.TEXT_MUTED)
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)
          Text('¥' + (item.price * item.quantity).toFixed(2))
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(Theme.ACCENT)
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
      }, (item: CartItem) => item.id.toString())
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
            title: '确认下单',
            subtitle: '填写收货信息，提交后可在订单页查看',
            showBack: true,
            onBack: () => router.back()
          })
        }
        .width(this.contentW())

        Scroll() {
          Column({ space: 14 }) {
            this.addressCard()
            this.itemsCard()
          }
          .width(this.contentW())
          .padding({ left: 18, right: 18, top: 4, bottom: 16 })
        }
        .layoutWeight(1)
        .width('100%')
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
        .align(Alignment.Top)

        Column() {
          Row({ space: 12 }) {
            Column({ space: 2 }) {
              Row() {
                Text('订单总额 ')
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

              Text('共 ' + this.items.length.toString() + ' 种商品 · 提交后扣减库存')
                .fontSize(10)
                .fontColor(Theme.TEXT_MUTED)
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)

            Row() {
              GlassButton({
                label: this.submitting ? '提交中...' : '提交订单',
                kind: 'primary',
                btnHeight: 46,
                fontSize: 15,
                radius: 23,
                disabled: this.submitting,
                onTap: () => this.submit()
              })
            }
            .width(128)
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
      if (w > 0) this.winWidth = w;
    })
  }
}
