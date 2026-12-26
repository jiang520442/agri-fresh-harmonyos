import { router } from '@kit.ArkUI';
import { CategoryInfo, Product, ToastUtil } from '../common/Types';
import { HttpClient } from '../common/HttpClient';
import { Constants } from '../common/Constants';
import { Layout, Theme } from '../common/Theme';
import { Repository } from '../model/Repository';
import { ProductCard } from './ProductCard';

@Component
export struct CategoryTab {
  @Prop breakpoint: string = Layout.SM;
  @Prop winWidth: number = 360;
  @State private categories: CategoryInfo[] = [];
  @State private products: Product[] = [];
  @State private selectedCategory: number = 0;
  @State private keyword: string = '';
  @State private sort: string = 'default';
  @State private loading: boolean = false;

  async aboutToAppear(): Promise<void> {
    this.categories = await Repository.fetchCategories();
    await this.query();
  }

  private contentW(): number {
    return this.winWidth > 1080 ? 1080 : this.winWidth;
  }

  private columns(): number {
    if (this.breakpoint === Layout.LG) return 4;
    if (this.breakpoint === Layout.MD) return 3;
    return 2;
  }

  private gridTemplate(): string {
    const n = this.columns();
    if (n === 4) return '1fr 1fr 1fr 1fr';
    if (n === 3) return '1fr 1fr 1fr';
    return '1fr 1fr';
  }

  private sortLabel(): string {
    if (this.sort === 'priceAsc') return '价格↑';
    if (this.sort === 'priceDesc') return '价格↓';
    if (this.sort === 'sales') return '销量优先';
    return '综合排序';
  }

  async query(): Promise<void> {
    this.loading = true;
    this.products = await Repository.fetchProducts(this.selectedCategory, this.keyword, this.sort);
    this.loading = false;
  }

  private async addCart(product: Product): Promise<void> {
    if ((AppStorage.get<string>(Constants.KEY_TOKEN) ?? '').length === 0) {
      ToastUtil.show('请先登录');
      router.pushUrl({ url: 'pages/LoginPage' });
      return;
    }
    if (product.stock <= 0) {
      ToastUtil.show('该商品暂时售罄');
      return;
    }
    const res = await Repository.addToCart(product.id, 1);
    if (res.code === 200) {
      AppStorage.setOrCreate('cart_changed', (AppStorage.get<number>('cart_changed') ?? 0) + 1);
      ToastUtil.show('已加入购物车：' + product.name);
    } else {
      ToastUtil.show(res.message);
    }
  }

  private cycleSort(): void {
    const order: string[] = ['default', 'priceAsc', 'priceDesc', 'sales'];
    this.sort = order[(order.indexOf(this.sort) + 1) % order.length];
    this.query();
  }

  @Builder
  searchAndSort() {
    Column({ space: 12 }) {
      Row({ space: 8 }) {
        Image($r('app.media.ic_search'))
          .width(17)
          .height(17)
          .fillColor(Theme.TEXT_MUTED)
        TextInput({ text: this.keyword, placeholder: '按名称、产地、描述搜索' })
          .layoutWeight(1)
          .height(42)
          .fontSize(13)
          .fontColor(Theme.TEXT)
          .placeholderColor(Theme.TEXT_MUTED)
          .backgroundColor('#00000000')
          .padding({ left: 0, right: 0 })
          .onChange((value: string) => {
            this.keyword = value;
          })
          .onSubmit(() => this.query())
        Text('搜索')
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor('#FFFFFF')
          .padding({ left: 14, right: 14, top: 7, bottom: 7 })
          .borderRadius(16)
          .linearGradient({ angle: 135, colors: [['#3DA57A', 0.96], ['#24805B', 0.98]] })
          .backdropBlur(16)
          .border({ width: 1, color: '#59FFFFFF' })
          .onClick(() => this.query())
      }
      .width('100%')
      .height(46)
      .padding({ left: 14, right: 6 })
      .borderRadius(23)
      .backgroundColor('#CCFFFFFF')
      .backdropBlur(22)
      .border({ width: 1, color: '#F2FFFFFF' })
      .shadow({ radius: 16, color: '#141E6F4C', offsetX: 0, offsetY: 6 })

      Row({ space: 8 }) {
        Text('共 ' + this.products.length.toString() + ' 种商品')
          .fontSize(11)
          .fontColor(Theme.TEXT_MUTED)
        Blank()
        Row({ space: 5 }) {
          Image($r('app.media.ic_chart'))
            .width(13)
            .height(13)
            .fillColor(Theme.PRIMARY_DARK)
          Text(this.sortLabel())
            .fontSize(11)
            .fontWeight(FontWeight.Medium)
            .fontColor(Theme.PRIMARY_DARK)
          Image($r('app.media.ic_chevron_right'))
            .width(11)
            .height(11)
            .fillColor(Theme.PRIMARY_DARK)
            .rotate({ angle: 90 })
        }
        .padding({ left: 12, right: 12, top: 7, bottom: 7 })
        .borderRadius(16)
        .backgroundColor('#CCEAF6EE')
        .backdropBlur(16)
        .border({ width: 1, color: '#E6FFFFFF' })
        .onClick(() => this.cycleSort())
      }
      .width('100%')
    }
  }

  @Builder
  listRow(item: Product) {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Row({ space: 12 }) {
        Image(HttpClient.absolute(item.imageUrl))
          .width(92)
          .height(92)
          .borderRadius(16)
          .objectFit(ImageFit.Cover)
          .alt($r('app.media.startIcon'))
        Column({ space: 4 }) {
          Text(item.name)
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor(Theme.TEXT)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(item.origin + ' · ' + item.farmer)
            .fontSize(11)
            .fontColor(Theme.TEXT_SUB)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text('库存 ' + item.stock.toString() + item.unit + ' · 已售 ' + item.sales.toString())
            .fontSize(10)
            .fontColor(Theme.TEXT_MUTED)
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
            Text('/' + item.unit)
              .fontSize(10)
              .fontColor(Theme.TEXT_MUTED)
              .margin({ left: 2, bottom: 1 })
          }
          .width('100%')
          .padding({ right: 34 })
          .alignItems(VerticalAlign.Bottom)
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .padding(10)
      .borderRadius(20)
      .backgroundColor('#E6FFFFFF')
      .backdropBlur(20)
      .border({ width: 1, color: '#F5FFFFFF' })
      .shadow({ radius: 16, color: '#121E6F4C', offsetX: 0, offsetY: 6 })
      .onClick(() => {
        router.pushUrl({ url: 'pages/ProductDetailPage', params: { productId: item.id } });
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
      .onClick(() => this.addCart(item))
    }
    .width('100%')
  }

  build() {
    Column() {
      Column({ space: 12 }) {
        Column({ space: 2 }) {
          Text('分类')
            .fontSize(21)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.TEXT)
          Text('按品类探索产地新鲜好物')
            .fontSize(11)
            .fontColor(Theme.TEXT_MUTED)
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)

        Scroll() {
          Row({ space: 8 }) {
            Text('全部')
              .fontSize(12)
              .fontWeight(this.selectedCategory === 0 ? FontWeight.Medium : FontWeight.Regular)
              .fontColor(this.selectedCategory === 0 ? '#FFFFFF' : Theme.TEXT_SUB)
              .padding({ left: 14, right: 14, top: 8, bottom: 8 })
              .borderRadius(18)
              .backgroundColor(this.selectedCategory === 0 ? '#00000000' : '#B8FFFFFF')
              .linearGradient(this.selectedCategory === 0
                ? { angle: 135, colors: [['#3DA57A', 0.95], ['#24805B', 0.97]] }
                : { angle: 135, colors: [['#00FFFFFF', 0.0], ['#00FFFFFF', 0.0]] })
              .backdropBlur(18)
              .border({ width: 1, color: this.selectedCategory === 0 ? '#59FFFFFF' : '#F2FFFFFF' })
              .shadow({
                radius: this.selectedCategory === 0 ? 12 : 6,
                color: this.selectedCategory === 0 ? '#33248A60' : '#0D1E6F4C',
                offsetX: 0,
                offsetY: this.selectedCategory === 0 ? 5 : 2
              })
              .onClick(() => {
                this.selectedCategory = 0;
                this.query();
              })

            ForEach(this.categories, (cat: CategoryInfo) => {
              Text(cat.name)
                .fontSize(12)
                .fontWeight(this.selectedCategory === cat.id ? FontWeight.Medium : FontWeight.Regular)
                .fontColor(this.selectedCategory === cat.id ? '#FFFFFF' : Theme.TEXT_SUB)
                .padding({ left: 14, right: 14, top: 8, bottom: 8 })
                .borderRadius(18)
                .backgroundColor(this.selectedCategory === cat.id ? '#00000000' : '#B8FFFFFF')
                .linearGradient(this.selectedCategory === cat.id
                  ? { angle: 135, colors: [['#3DA57A', 0.95], ['#24805B', 0.97]] }
                  : { angle: 135, colors: [['#00FFFFFF', 0.0], ['#00FFFFFF', 0.0]] })
                .backdropBlur(18)
                .border({ width: 1, color: this.selectedCategory === cat.id ? '#59FFFFFF' : '#F2FFFFFF' })
                .shadow({
                  radius: this.selectedCategory === cat.id ? 12 : 6,
                  color: this.selectedCategory === cat.id ? '#33248A60' : '#0D1E6F4C',
                  offsetX: 0,
                  offsetY: this.selectedCategory === cat.id ? 5 : 2
                })
                .onClick(() => {
                  this.selectedCategory = cat.id;
                  this.query();
                })
            }, (cat: CategoryInfo) => cat.id.toString())
          }
          .padding({ left: 18, right: 18 })
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
        .width('100%')

        this.searchAndSort()
      }
      .width(this.contentW())
      .padding({ left: 18, right: 18, top: 14 })

      if (this.loading && this.products.length === 0) {
        Column({ space: 10 }) {
          LoadingProgress()
            .width(28)
            .height(28)
            .color(Theme.PRIMARY)
          Text('正在加载商品...')
            .fontSize(12)
            .fontColor(Theme.TEXT_MUTED)
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else if (this.products.length === 0) {
        Column({ space: 10 }) {
          Stack() {
            Image($r('app.media.ic_box'))
              .width(30)
              .height(30)
              .fillColor(Theme.PRIMARY)
          }
          .width(64)
          .height(64)
          .borderRadius(22)
          .backgroundColor('#CCEAF6EE')
          .alignContent(Alignment.Center)

          Text('未查询到符合条件的商品')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(Theme.TEXT)
          Text('换个关键词或品类试试吧')
            .fontSize(12)
            .fontColor(Theme.TEXT_MUTED)
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else if (this.breakpoint === Layout.SM) {
        Scroll() {
          Column({ space: 12 }) {
            ForEach(this.products, (item: Product) => {
              this.listRow(item)
            }, (item: Product) => item.id.toString())
          }
          .width('100%')
          .padding({ left: 18, right: 18, top: 12, bottom: 96 })
        }
        .layoutWeight(1)
        .width('100%')
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
        .align(Alignment.Top)
      } else {
        Scroll() {
          Grid() {
            ForEach(this.products, (item: Product) => {
              GridItem() {
                ProductCard({ product: item, wide: true })
              }
            }, (item: Product) => item.id.toString())
          }
          .columnsTemplate(this.gridTemplate())
          .columnsGap(12)
          .rowsGap(12)
          .width('100%')
          .padding({ left: 18, right: 18, top: 12, bottom: 96 })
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
  }
}
