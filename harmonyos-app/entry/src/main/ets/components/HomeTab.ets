import { router } from '@kit.ArkUI';
import { BannerInfo, CategoryInfo, Product } from '../common/Types';
import { HttpClient } from '../common/HttpClient';
import { Layout, Theme } from '../common/Theme';
import { Repository } from '../model/Repository';
import { ProductCard } from './ProductCard';

@Component
export struct HomeTab {
  @Prop breakpoint: string = Layout.SM;
  @Prop winWidth: number = 360;
  @State private banners: BannerInfo[] = [];
  @State private categories: CategoryInfo[] = [];
  @State private products: Product[] = [];
  @State private selectedCategory: number = 0;
  @State private keyword: string = '';
  @State private sort: string = 'default';
  @State private loading: boolean = false;
  @State private bannerIndex: number = 0;

  async aboutToAppear(): Promise<void> {
    await this.reload();
  }

  private contentW(): number {
    return this.winWidth > 1080 ? 1080 : this.winWidth;
  }

  private bannerH(): number {
    if (this.breakpoint === Layout.LG) return 220;
    if (this.breakpoint === Layout.MD) return 196;
    return 166;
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
    if (this.sort === 'priceAsc') return '价格从低到高';
    if (this.sort === 'priceDesc') return '价格从高到低';
    if (this.sort === 'sales') return '销量优先';
    return '综合排序';
  }

  private breakpointLabel(): string {
    if (this.breakpoint === Layout.LG) return '桌面布局 · 4 列';
    if (this.breakpoint === Layout.MD) return '平板布局 · 3 列';
    return '';
  }

  async reload(): Promise<void> {
    this.loading = true;
    this.banners = await Repository.fetchBanners();
    this.categories = await Repository.fetchCategories();
    this.products = await Repository.fetchProducts(this.selectedCategory, this.keyword, this.sort);
    this.loading = false;
  }

  private async doSearch(): Promise<void> {
    this.loading = true;
    this.products = await Repository.fetchProducts(this.selectedCategory, this.keyword, this.sort);
    this.loading = false;
  }

  private async chooseCategory(id: number): Promise<void> {
    this.selectedCategory = id;
    await this.doSearch();
  }

  private cycleSort(): void {
    const order: string[] = ['default', 'priceAsc', 'priceDesc', 'sales'];
    const next = (order.indexOf(this.sort) + 1) % order.length;
    this.sort = order[next];
    this.doSearch();
  }

  @Builder
  headerBar() {
    Row({ space: 12 }) {
      Stack() {
        Image($r('app.media.ic_leaf'))
          .width(21)
          .height(21)
          .fillColor(Theme.PRIMARY_DARK)
      }
      .width(42)
      .height(42)
      .borderRadius(15)
      .linearGradient({ angle: 140, colors: [['#E9F9F0', 0.95], ['#C9EBDA', 0.95]] })
      .backdropBlur(18)
      .border({ width: 1, color: '#F5FFFFFF' })
      .shadow({ radius: 14, color: '#242F9369', offsetX: 0, offsetY: 6 })
      .alignContent(Alignment.Center)

      Column({ space: 2 }) {
        Text('助农果蔬直采')
          .fontSize(21)
          .fontWeight(FontWeight.Bold)
          .fontColor(Theme.TEXT)
        Text('产地直采 · 今日新鲜已上架')
          .fontSize(11)
          .fontColor(Theme.TEXT_MUTED)
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      if (this.breakpointLabel().length > 0) {
        Text(this.breakpointLabel())
          .fontSize(10)
          .fontColor(Theme.PRIMARY_DARK)
          .padding({ left: 10, right: 10, top: 6, bottom: 6 })
          .borderRadius(14)
          .backgroundColor('#CCEAF6EE')
          .backdropBlur(14)
          .border({ width: 1, color: '#D9FFFFFF' })
      }
    }
    .width('100%')
    .padding({ left: 18, right: 18, top: 12, bottom: 8 })
  }

  @Builder
  searchBar() {
    Row({ space: 8 }) {
      Image($r('app.media.ic_search'))
        .width(17)
        .height(17)
        .fillColor(Theme.TEXT_MUTED)
      TextInput({ text: this.keyword, placeholder: '搜索果蔬名称、产地或描述' })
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
        .onSubmit(() => this.doSearch())

      Stack() {
        Image($r('app.media.ic_search'))
          .width(15)
          .height(15)
          .fillColor('#FFFFFF')
      }
      .width(34)
      .height(34)
      .borderRadius(17)
      .linearGradient({ angle: 135, colors: [['#3DA57A', 0.96], ['#24805B', 0.98]] })
      .backdropBlur(16)
      .border({ width: 1, color: '#59FFFFFF' })
      .shadow({ radius: 10, color: '#40248A60', offsetX: 0, offsetY: 4 })
      .alignContent(Alignment.Center)
      .onClick(() => this.doSearch())
    }
    .width('100%')
    .height(46)
    .padding({ left: 14, right: 6 })
    .borderRadius(23)
    .backgroundColor('#CCFFFFFF')
    .backdropBlur(22)
    .border({ width: 1, color: '#F2FFFFFF' })
    .shadow({ radius: 16, color: '#141E6F4C', offsetX: 0, offsetY: 6 })
  }

  @Builder
  bannerSection() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Swiper() {
        ForEach(this.banners, (banner: BannerInfo) => {
          Stack({ alignContent: Alignment.BottomStart }) {
            Image(HttpClient.absolute(banner.imageUrl))
              .width('100%')
              .height(this.bannerH())
              .objectFit(ImageFit.Cover)
              .alt($r('app.media.startIcon'))
            Column({ space: 4 }) {
              Text(banner.title)
                .fontSize(this.breakpoint === Layout.SM ? 18 : 22)
                .fontWeight(FontWeight.Bold)
                .fontColor('#FFFFFF')
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
              Text(banner.subtitle)
                .fontSize(11)
                .fontColor('#E6FFFFFF')
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
              Row({ space: 4 }) {
                Text('立即查看')
                  .fontSize(11)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(Theme.PRIMARY_DEEP)
              }
              .padding({ left: 10, right: 10, top: 5, bottom: 5 })
              .borderRadius(12)
              .backgroundColor('#D9FFFFFF')
              .backdropBlur(14)
              .margin({ top: 6 })
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 34, bottom: 18 })
            .alignItems(HorizontalAlign.Start)
            .linearGradient({ angle: 180, colors: [['#00102418', 0.0], ['#99102418', 0.88]] })
          }
          .width('100%')
          .height(this.bannerH())
          .borderRadius(24)
          .clip(true)
          .onClick(() => {
            if (banner.linkProductId > 0) {
              router.pushUrl({ url: 'pages/ProductDetailPage', params: { productId: banner.linkProductId } });
            }
          })
        }, (banner: BannerInfo) => banner.id.toString())
      }
      .autoPlay(true)
      .interval(4200)
      .loop(true)
      .indicator(false)
      .height(this.bannerH())
      .onChange((index: number) => {
        this.bannerIndex = index;
      })

      if (this.banners.length > 1) {
        Row({ space: 5 }) {
          ForEach(this.banners, (banner: BannerInfo, index: number) => {
            Row()
              .width(this.bannerIndex === index ? 18 : 6)
              .height(6)
              .borderRadius(3)
              .backgroundColor(this.bannerIndex === index ? '#FFFFFF' : '#80FFFFFF')
              .animation({ duration: 260, curve: Curve.EaseOut })
          }, (banner: BannerInfo) => banner.id.toString())
        }
        .margin({ right: 16, bottom: 14 })
      }
    }
    .width('100%')
    .height(this.bannerH())
    .borderRadius(24)
    .shadow({ radius: 24, color: '#26205C45', offsetX: 0, offsetY: 12 })
  }

  @Builder
  categoryChips() {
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
          .onClick(() => this.chooseCategory(0))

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
            .onClick(() => this.chooseCategory(cat.id))
        }, (cat: CategoryInfo) => cat.id.toString())
      }
      .padding({ left: 18, right: 18 })
    }
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
    .width('100%')
  }

  @Builder
  sectionHeader() {
    Row({ space: 10 }) {
      Column({ space: 2 }) {
        Text('产地优选')
          .fontSize(17)
          .fontWeight(FontWeight.Medium)
          .fontColor(Theme.TEXT)
        Text(this.selectedCategory === 0 ? '来自田间的新鲜好物' : '已按所选品类筛选')
          .fontSize(11)
          .fontColor(Theme.TEXT_MUTED)
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      Row({ space: 6 }) {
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
      .padding({ left: 12, right: 12, top: 8, bottom: 8 })
      .borderRadius(17)
      .backgroundColor('#CCEAF6EE')
      .backdropBlur(18)
      .border({ width: 1, color: '#E6FFFFFF' })
      .shadow({ radius: 8, color: '#0F1E6F4C', offsetX: 0, offsetY: 3 })
      .onClick(() => this.cycleSort())
    }
    .width('100%')
  }

  @Builder
  emptyState() {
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

      Text('没有找到相关商品')
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor(Theme.TEXT)
      Text('换个关键词或品类试试吧')
        .fontSize(12)
        .fontColor(Theme.TEXT_MUTED)
    }
    .width('100%')
    .padding({ top: 34, bottom: 34 })
    .borderRadius(20)
    .backgroundColor('#99FFFFFF')
    .backdropBlur(18)
    .border({ width: 1, color: '#F2FFFFFF' })
  }

  build() {
    Column() {
      Column() {
        this.headerBar()
        this.searchBar()
      }
      .width(this.contentW())
      .padding({ left: 0, right: 0 })

      Scroll() {
        Column({ space: 0 }) {
          Column() {
            this.bannerSection()
          }
          .width('100%')
          .padding({ left: 18, right: 18, top: 8 })

          Column() {
            this.categoryChips()
          }
          .width('100%')
          .padding({ top: 14 })

          Column() {
            this.sectionHeader()
          }
          .width('100%')
          .padding({ left: 18, right: 18, top: 16, bottom: 10 })

          if (this.loading && this.products.length === 0) {
            Column({ space: 10 }) {
              LoadingProgress()
                .width(28)
                .height(28)
                .color(Theme.PRIMARY)
              Text('正在加载新鲜好物...')
                .fontSize(12)
                .fontColor(Theme.TEXT_MUTED)
            }
            .width('100%')
            .padding({ top: 36, bottom: 36 })
          } else if (this.products.length === 0) {
            Column() {
              this.emptyState()
            }
            .width('100%')
            .padding({ left: 18, right: 18 })
          } else {
            Grid() {
              ForEach(this.products, (item: Product) => {
                GridItem() {
                  ProductCard({ product: item, wide: this.columns() >= 3 })
                }
              }, (item: Product) => item.id.toString())
            }
            .columnsTemplate(this.gridTemplate())
            .columnsGap(12)
            .rowsGap(12)
            .width('100%')
            .padding({ left: 18, right: 18, bottom: 96 })
          }
        }
        .width(this.contentW())
      }
      .layoutWeight(1)
      .width('100%')
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
      .align(Alignment.Top)
    }
    .width('100%')
    .height('100%')
    .alignItems(HorizontalAlign.Center)
  }
}
