import { router } from '@kit.ArkUI';
import { Product, ToastUtil } from '../common/Types';
import { HttpClient } from '../common/HttpClient';
import { Constants } from '../common/Constants';
import { Theme } from '../common/Theme';
import { Repository } from '../model/Repository';

@Component
export struct ProductCard {
  @Prop product: Product = new Product();
  @Prop wide: boolean = false;

  private async addCart(): Promise<void> {
    if (!this.isLoggedIn()) {
      ToastUtil.show('请先登录后再加购');
      router.pushUrl({ url: 'pages/LoginPage' });
      return;
    }
    if (this.product.stock <= 0) {
      ToastUtil.show('该商品暂时售罄');
      return;
    }
    const res = await Repository.addToCart(this.product.id, 1);
    if (res.code === 200) {
      AppStorage.setOrCreate('cart_changed', (AppStorage.get<number>('cart_changed') ?? 0) + 1);
      ToastUtil.show('已加入购物车：' + this.product.name);
    } else {
      ToastUtil.show(res.message);
    }
  }

  private isLoggedIn(): boolean {
    return (AppStorage.get<string>(Constants.KEY_TOKEN) ?? '').length > 0;
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        Stack({ alignContent: Alignment.TopStart }) {
          Image(HttpClient.absolute(this.product.imageUrl))
            .width('100%')
            .height(this.wide ? 150 : 122)
            .objectFit(ImageFit.Cover)
            .alt($r('app.media.startIcon'))

          Text(this.product.categoryName)
            .fontSize(9)
            .fontWeight(FontWeight.Medium)
            .fontColor('#FFFFFF')
            .padding({ left: 8, right: 8, top: 4, bottom: 4 })
            .borderRadius(11)
            .backgroundColor('#660B1F14')
            .backdropBlur(14)
            .border({ width: 0.8, color: '#4DFFFFFF' })
            .margin({ left: 9, top: 9 })

          if (this.product.stock <= 0) {
            Text('暂时售罄')
              .fontSize(10)
              .fontColor('#FFFFFF')
              .padding({ left: 8, right: 8, top: 4, bottom: 4 })
              .borderRadius(10)
              .backgroundColor('#99000000')
              .alignSelf(ItemAlign.End)
              .margin({ right: 9, top: 9 })
          }
        }
        .width('100%')
        .borderRadius({ topLeft: 18, topRight: 18 })
        .clip(true)

        Column({ space: 6 }) {
          Text(this.product.name)
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(Theme.TEXT)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')

          Row({ space: 3 }) {
            Image($r('app.media.ic_location'))
              .width(11)
              .height(11)
              .fillColor(Theme.TEXT_MUTED)
            Text(this.product.origin)
              .fontSize(11)
              .fontColor(Theme.TEXT_SUB)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .layoutWeight(1)
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)

          Row() {
            Text('¥')
              .fontSize(11)
              .fontWeight(FontWeight.Medium)
              .fontColor(Theme.ACCENT)
              .margin({ bottom: 1 })
            Text(this.product.price.toFixed(2))
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor(Theme.ACCENT)
            Text('/' + this.product.unit)
              .fontSize(10)
              .fontColor(Theme.TEXT_MUTED)
              .margin({ left: 2, bottom: 1 })
          }
          .width('100%')
          .alignItems(VerticalAlign.Bottom)

          Row({ space: 8 }) {
            Text('已售 ' + this.product.sales.toString())
              .fontSize(10)
              .fontColor(Theme.TEXT_MUTED)
            Row({ space: 3 }) {
              Image($r('app.media.ic_heart'))
                .width(10)
                .height(10)
                .fillColor(Theme.TEXT_MUTED)
              Text(this.product.voteCount.toString())
                .fontSize(10)
                .fontColor(Theme.TEXT_MUTED)
            }
            .alignItems(VerticalAlign.Center)
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
        }
        .width('100%')
        .padding({ left: 10, right: 10, top: 9, bottom: 12 })
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .backgroundColor('#E6FFFFFF')
      .backdropBlur(20)
      .borderRadius(18)
      .border({ width: 1, color: '#F5FFFFFF' })
      .shadow({ radius: 16, color: '#141E6F4C', offsetX: 0, offsetY: 6 })
      .onClick(() => {
        router.pushUrl({ url: 'pages/ProductDetailPage', params: { productId: this.product.id } });
      })

      Stack() {
        Image($r('app.media.ic_plus'))
          .width(14)
          .height(14)
          .fillColor('#FFFFFF')
      }
      .width(30)
      .height(30)
      .borderRadius(15)
      .linearGradient({ angle: 135, colors: [['#3DA57A', 0.96], ['#24805B', 0.98]] })
      .backdropBlur(16)
      .border({ width: 1, color: '#59FFFFFF' })
      .shadow({ radius: 10, color: '#40248A60', offsetX: 0, offsetY: 4 })
      .alignContent(Alignment.Center)
      .margin({ right: 10, bottom: 10 })
      .onClick(() => this.addCart())
    }
    .width('100%')
  }
}
