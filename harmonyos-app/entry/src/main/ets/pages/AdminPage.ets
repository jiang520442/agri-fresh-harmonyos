import { router } from '@kit.ArkUI';
import { CategoryInfo, CategoryStat, Product, ToastUtil, AdminOverview, OrderInfo, OrderItem } from '../common/Types';
import { HttpClient } from '../common/HttpClient';
import { Layout, Theme } from '../common/Theme';
import { ProductPayload, Repository } from '../model/Repository';
import { GlassButton, GlassIconButton } from '../components/GlassButton';
import { PageBackdrop, GlassTopBar } from '../components/CommonUi';

@Entry
@Component
struct AdminPage {
  @State private activeTab: number = 0;
  @State private overview: AdminOverview | null = null;
  @State private orders: OrderInfo[] = [];
  @State private products: Product[] = [];
  @State private categories: CategoryInfo[] = [];
  @State private showAddDialog: boolean = false;
  @State private editingProduct: Product | null = null;
  @State private formName: string = '';
  @State private formCategoryId: number = 1;
  @State private formPrice: string = '';
  @State private formStock: string = '';
  @State private formUnit: string = '斤';
  @State private formHarvestDate: string = '';
  @State private formOrigin: string = '';
  @State private formFarmer: string = '';
  @State private formDesc: string = '';
  @State private formError: string = '';
  @State private winWidth: number = 360;
  @State private winHeight: number = 760;

  async aboutToAppear(): Promise<void> {
    await this.reload();
  }

  private contentW(): number {
    return this.winWidth > 1080 ? 1080 : this.winWidth;
  }

  private isWide(): boolean {
    return this.winWidth >= 840;
  }

  private dialogW(): number {
    return this.winWidth > 460 ? 420 : this.winWidth - 36;
  }

  private maxCategoryCount(): number {
    if (this.overview === null || this.overview.categories.length === 0) return 1;
    let max = 1;
    for (const c of this.overview.categories) {
      if (c.productCount > max) max = c.productCount;
    }
    return max;
  }

  private categoryBarWidth(count: number): string {
    const pct = Math.round(count * 100 / this.maxCategoryCount());
    return (pct < 6 ? 6 : pct).toString() + '%';
  }

  private itemsSummary(order: OrderInfo): string {
    const parts: string[] = [];
    for (const it of order.items) {
      parts.push(it.productName + ' ×' + it.quantity.toString());
    }
    return parts.length > 0 ? parts.join('、') : '无商品明细';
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

  async reload(): Promise<void> {
    this.overview = await Repository.fetchAdminOverview();
    this.orders = await Repository.fetchOrders(true);
    this.products = await Repository.fetchProducts(0, '', 'default');
    this.categories = await Repository.fetchCategories();
  }

  private openAdd(): void {
    this.editingProduct = null;
    this.formName = '';
    this.formCategoryId = this.categories.length > 0 ? this.categories[0].id : 1;
    this.formPrice = '';
    this.formStock = '';
    this.formUnit = '斤';
    this.formHarvestDate = '';
    this.formOrigin = '';
    this.formFarmer = '';
    this.formDesc = '';
    this.formError = '';
    this.showAddDialog = true;
  }

  private openEdit(product: Product): void {
    this.editingProduct = product;
    this.formName = product.name;
    this.formCategoryId = product.categoryId;
    this.formPrice = product.price.toFixed(2);
    this.formStock = product.stock.toString();
    this.formUnit = product.unit;
    this.formHarvestDate = product.harvestDate;
    this.formOrigin = product.origin;
    this.formFarmer = product.farmer;
    this.formDesc = product.description;
    this.formError = '';
    this.showAddDialog = true;
  }

  private async saveProduct(): Promise<void> {
    if (this.formName.trim().length === 0) {
      this.formError = '商品名称不能为空';
      return;
    }
    const price = Number(this.formPrice);
    const stock = Number(this.formStock);
    if (!Number.isFinite(price) || price < 0) {
      this.formError = '价格需为非负数字';
      return;
    }
    if (!Number.isInteger(stock) || stock < 0) {
      this.formError = '库存需为非负整数';
      return;
    }
    const payload = new ProductPayload();
    payload.name = this.formName.trim();
    payload.categoryId = this.formCategoryId;
    payload.price = price;
    payload.stock = stock;
    payload.unit = this.formUnit.trim().length > 0 ? this.formUnit.trim() : '斤';
    payload.harvestDate = this.formHarvestDate.trim();
    payload.origin = this.formOrigin.trim();
    payload.farmer = this.formFarmer.trim();
    payload.description = this.formDesc.trim();
    payload.imageUrl = this.editingProduct !== null ? this.editingProduct.imageUrl : '/uploads/product-01.jpg';
    const res = this.editingProduct === null
      ? await Repository.createProduct(payload)
      : await Repository.updateProduct(this.editingProduct.id, payload);
    if (res.code !== 200) {
      this.formError = res.message;
      return;
    }
    this.showAddDialog = false;
    await this.reload();
    ToastUtil.show(this.editingProduct === null ? '商品已新增' : '商品已更新');
  }

  private async deleteProduct(product: Product): Promise<void> {
    const res = await Repository.deleteProduct(product.id);
    if (res.code === 200) {
      await this.reload();
      ToastUtil.show('商品已下架');
    } else {
      ToastUtil.show(res.message);
    }
  }

  private async changeOrderStatus(order: OrderInfo, status: string): Promise<void> {
    const res = await Repository.updateOrderStatus(order.id, status);
    if (res.code === 200) {
      await this.reload();
      ToastUtil.show('订单状态已更新为：' + status);
    } else {
      ToastUtil.show(res.message);
    }
  }

  @Builder
  tabBar() {
    Row() {
      ForEach(['数据概览', '订单管理', '商品管理'], (title: string, index: number) => {
        Text(title)
          .fontSize(13)
          .fontWeight(this.activeTab === index ? FontWeight.Medium : FontWeight.Regular)
          .fontColor(this.activeTab === index ? '#FFFFFF' : Theme.TEXT_SUB)
          .textAlign(TextAlign.Center)
          .layoutWeight(1)
          .height(36)
          .borderRadius(18)
          .backgroundColor(this.activeTab === index ? '#00000000' : '#99FFFFFF')
          .linearGradient(this.activeTab === index
            ? { angle: 135, colors: [['#3DA57A', 0.95], ['#24805B', 0.97]] }
            : { angle: 135, colors: [['#00FFFFFF', 0.0], ['#00FFFFFF', 0.0]] })
          .backdropBlur(16)
          .border({ width: 1, color: this.activeTab === index ? '#59FFFFFF' : '#F2FFFFFF' })
          .shadow({
            radius: this.activeTab === index ? 10 : 0,
            color: '#33248A60',
            offsetX: 0,
            offsetY: 4
          })
          .onClick(() => {
            this.activeTab = index;
          })
      }, (title: string) => title)
    }
    .width('100%')
    .padding(4)
    .borderRadius(22)
    .backgroundColor('#99FFFFFF')
    .backdropBlur(22)
    .border({ width: 1, color: '#F2FFFFFF' })
    .shadow({ radius: 14, color: '#101E6F4C', offsetX: 0, offsetY: 5 })
  }

  private statValue(key: string): string {
    if (this.overview === null) return '0';
    const s = this.overview.stats;
    if (key === 'products') return s.products.toString();
    if (key === 'orders') return s.orders.toString();
    if (key === 'amount') return '¥' + s.amount;
    return s.users.toString();
  }

  @Builder
  statCard(icon: Resource, label: string, valueKey: string, accent: boolean) {
    Column({ space: 8 }) {
      Row({ space: 6 }) {
        Stack() {
          Image(icon)
            .width(14)
            .height(14)
            .fillColor(accent ? Theme.ACCENT : Theme.PRIMARY_DARK)
        }
        .width(28)
        .height(28)
        .borderRadius(10)
        .backgroundColor(accent ? '#CCFDECE8' : '#CCE4F5EB')
        .alignContent(Alignment.Center)
        Text(label)
          .fontSize(11)
          .fontColor(Theme.TEXT_SUB)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Text(this.statValue(valueKey))
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .fontColor(accent ? Theme.ACCENT : Theme.TEXT)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
    }
    .layoutWeight(1)
    .padding(14)
    .borderRadius(20)
    .backgroundColor('#E6FFFFFF')
    .backdropBlur(22)
    .border({ width: 1, color: '#F5FFFFFF' })
    .shadow({ radius: 14, color: '#101E6F4C', offsetX: 0, offsetY: 5 })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  overviewTab() {
    Scroll() {
      Column({ space: 12 }) {
        if (this.overview !== null) {
          if (this.isWide()) {
            Row({ space: 10 }) {
              this.statCard($r('app.media.ic_box'), '在售商品', 'products', false)
              this.statCard($r('app.media.ic_orders'), '订单总数', 'orders', false)
              this.statCard($r('app.media.ic_chart'), '累计成交额', 'amount', true)
              this.statCard($r('app.media.ic_nav_user'), '注册用户', 'users', false)
            }
            .width('100%')
          } else {
            Column({ space: 10 }) {
              Row({ space: 10 }) {
                this.statCard($r('app.media.ic_box'), '在售商品', 'products', false)
                this.statCard($r('app.media.ic_orders'), '订单总数', 'orders', false)
              }
              .width('100%')
              Row({ space: 10 }) {
                this.statCard($r('app.media.ic_chart'), '累计成交额', 'amount', true)
                this.statCard($r('app.media.ic_nav_user'), '注册用户', 'users', false)
              }
              .width('100%')
            }
            .width('100%')
          }

          Row({ space: 10 }) {
            Row({ space: 6 }) {
              Image($r('app.media.ic_heart'))
                .width(13)
                .height(13)
                .fillColor(Theme.PRIMARY)
              Text('评论互动 ' + this.overview!.stats.comments.toString() + ' 条')
                .fontSize(11)
                .fontColor(Theme.TEXT_SUB)
            }
            .layoutWeight(1)
            .justifyContent(FlexAlign.Center)
            .padding({ top: 10, bottom: 10 })
            .borderRadius(16)
            .backgroundColor('#B3FFFFFF')
            .backdropBlur(16)
            .border({ width: 1, color: '#F2FFFFFF' })

            Row({ space: 6 }) {
              Image($r('app.media.ic_star'))
                .width(13)
                .height(13)
                .fillColor(Theme.WARN)
              Text('累计点赞 ' + this.overview!.stats.votes.toString() + ' 次')
                .fontSize(11)
                .fontColor(Theme.TEXT_SUB)
            }
            .layoutWeight(1)
            .justifyContent(FlexAlign.Center)
            .padding({ top: 10, bottom: 10 })
            .borderRadius(16)
            .backgroundColor('#B3FFFFFF')
            .backdropBlur(16)
            .border({ width: 1, color: '#F2FFFFFF' })
          }
          .width('100%')

          Column({ space: 12 }) {
            Row() {
              Text('各品类商品数量')
                .fontSize(15)
                .fontWeight(FontWeight.Medium)
                .fontColor(Theme.TEXT)
              Blank()
              Text('共 ' + this.overview!.categories.length.toString() + ' 个品类')
                .fontSize(10)
                .fontColor(Theme.TEXT_MUTED)
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)

            ForEach(this.overview!.categories, (cat: CategoryStat) => {
              Column({ space: 6 }) {
                Row() {
                  Text(cat.name)
                    .fontSize(12)
                    .fontColor(Theme.TEXT)
                  Blank()
                  Text(cat.productCount.toString() + ' 种')
                    .fontSize(12)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(Theme.PRIMARY_DARK)
                }
                .width('100%')

                Stack({ alignContent: Alignment.Start }) {
                  Row()
                    .width('100%')
                    .height(8)
                    .borderRadius(4)
                    .backgroundColor('#E6EFF4EA')
                  Row()
                    .width(this.categoryBarWidth(cat.productCount))
                    .height(8)
                    .borderRadius(4)
                    .linearGradient({ angle: 90, colors: [['#5CC194', 0.95], ['#2F9369', 0.98]] })
                }
                .width('100%')
                .height(8)
              }
              .width('100%')
              .alignItems(HorizontalAlign.Start)
            }, (cat: CategoryStat) => cat.id.toString())
          }
          .width('100%')
          .padding(16)
          .borderRadius(22)
          .backgroundColor('#E6FFFFFF')
          .backdropBlur(22)
          .border({ width: 1, color: '#F5FFFFFF' })
          .shadow({ radius: 16, color: '#101E6F4C', offsetX: 0, offsetY: 6 })
          .alignItems(HorizontalAlign.Start)
        } else {
          Column({ space: 10 }) {
            LoadingProgress()
              .width(28)
              .height(28)
              .color(Theme.PRIMARY)
            Text('正在加载运营数据...')
              .fontSize(12)
              .fontColor(Theme.TEXT_MUTED)
          }
          .width('100%')
          .padding({ top: 40, bottom: 40 })
        }
      }
      .width('100%')
      .padding({ bottom: 24 })
    }
    .layoutWeight(1)
    .width('100%')
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
    .align(Alignment.Top)
  }

  @Builder
  ordersTab() {
    Scroll() {
      Column({ space: 12 }) {
        if (this.orders.length === 0) {
          Text('暂无订单数据')
            .fontSize(13)
            .fontColor(Theme.TEXT_MUTED)
            .padding({ top: 40 })
            .width('100%')
            .textAlign(TextAlign.Center)
        }
        ForEach(this.orders, (order: OrderInfo) => {
          Column({ space: 8 }) {
            Row({ space: 8 }) {
              Column({ space: 2 }) {
                Text(order.orderNo)
                  .fontSize(11)
                  .fontColor(Theme.TEXT_SUB)
                Text('用户 ' + order.username + ' · ' + order.receiver + ' ' + order.phone)
                  .fontSize(10)
                  .fontColor(Theme.TEXT_MUTED)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)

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

            Text(this.itemsSummary(order))
              .fontSize(12)
              .fontColor(Theme.TEXT)
              .lineHeight(18)
              .width('100%')

            Text(order.address)
              .fontSize(10)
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
                Text(order.totalAmount.toFixed(2))
                  .fontSize(18)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Theme.ACCENT)
              }
              .alignItems(VerticalAlign.Bottom)

              Blank()

              if (order.status === '待发货') {
                Row() {
                  GlassButton({
                    label: '标记发货',
                    kind: 'soft',
                    btnHeight: 34,
                    fontSize: 11,
                    radius: 17,
                    onTap: () => this.changeOrderStatus(order, '已发货')
                  })
                }
                .width(94)
              } else if (order.status === '已发货') {
                Row() {
                  GlassButton({
                    label: '完成订单',
                    kind: 'primary',
                    btnHeight: 34,
                    fontSize: 11,
                    radius: 17,
                    onTap: () => this.changeOrderStatus(order, '已完成')
                  })
                }
                .width(94)
              } else {
                Text('无待办操作')
                  .fontSize(10)
                  .fontColor(Theme.TEXT_MUTED)
              }
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)
          }
          .width('100%')
          .padding(15)
          .borderRadius(22)
          .backgroundColor('#E6FFFFFF')
          .backdropBlur(22)
          .border({ width: 1, color: '#F5FFFFFF' })
          .shadow({ radius: 16, color: '#101E6F4C', offsetX: 0, offsetY: 6 })
          .alignItems(HorizontalAlign.Start)
        }, (order: OrderInfo) => order.id.toString())
      }
      .width('100%')
      .padding({ bottom: 24 })
    }
    .layoutWeight(1)
    .width('100%')
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
    .align(Alignment.Top)
  }

  @Builder
  productsTab() {
    Column({ space: 10 }) {
      Row() {
        Text('在售商品 ' + this.products.length.toString() + ' 种')
          .fontSize(12)
          .fontColor(Theme.TEXT_SUB)
        Blank()
        Row() {
          GlassButton({
            label: '+ 新增商品',
            kind: 'primary',
            btnHeight: 36,
            fontSize: 12,
            radius: 18,
            onTap: () => this.openAdd()
          })
        }
        .width(112)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Scroll() {
        Column({ space: 10 }) {
          ForEach(this.products, (p: Product) => {
            Row({ space: 10 }) {
              Image(HttpClient.absolute(p.imageUrl))
                .width(56)
                .height(56)
                .borderRadius(14)
                .objectFit(ImageFit.Cover)
                .alt($r('app.media.startIcon'))
              Column({ space: 3 }) {
                Text(p.name)
                  .fontSize(14)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(Theme.TEXT)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                Text('¥' + p.price.toFixed(2) + '/' + p.unit + ' · 库存 ' + p.stock.toString())
                  .fontSize(11)
                  .fontColor(Theme.TEXT_SUB)
                Text(p.origin + ' · 已售 ' + p.sales.toString())
                  .fontSize(10)
                  .fontColor(Theme.TEXT_MUTED)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)

              Row() {
                GlassButton({
                  label: '编辑',
                  kind: 'soft',
                  btnHeight: 32,
                  fontSize: 11,
                  radius: 16,
                  onTap: () => this.openEdit(p)
                })
              }
              .width(52)

              Row() {
                GlassButton({
                  label: '下架',
                  kind: 'danger',
                  btnHeight: 32,
                  fontSize: 11,
                  radius: 16,
                  onTap: () => this.deleteProduct(p)
                })
              }
              .width(52)
            }
            .width('100%')
            .padding(12)
            .borderRadius(20)
            .backgroundColor('#E6FFFFFF')
            .backdropBlur(22)
            .border({ width: 1, color: '#F5FFFFFF' })
            .shadow({ radius: 14, color: '#101E6F4C', offsetX: 0, offsetY: 5 })
            .alignItems(VerticalAlign.Center)
          }, (p: Product) => p.id.toString())
        }
        .width('100%')
        .padding({ bottom: 24 })
      }
      .layoutWeight(1)
      .width('100%')
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
      .align(Alignment.Top)
    }
    .layoutWeight(1)
    .width('100%')
  }

  @Builder
  productDialog() {
    Column() {
      Scroll() {
        Column({ space: 10 }) {
          Row() {
            Column({ space: 2 }) {
              Text(this.editingProduct === null ? '新增商品' : '编辑商品')
                .fontSize(17)
                .fontWeight(FontWeight.Bold)
                .fontColor(Theme.TEXT)
              Text(this.editingProduct === null ? '填写商品信息并保存上架' : '修改后保存即可生效')
                .fontSize(11)
                .fontColor(Theme.TEXT_MUTED)
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)

            GlassIconButton({
              icon: $r('app.media.ic_close'),
              btnSize: 32,
              iconSize: 13,
              tint: Theme.TEXT_SUB,
              onTap: () => {
                this.showAddDialog = false;
              }
            })
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)

          TextInput({ text: this.formName, placeholder: '商品名称 *' })
            .height(42)
            .fontSize(13)
            .fontColor(Theme.TEXT)
            .placeholderColor(Theme.TEXT_MUTED)
            .backgroundColor('#99FFFFFF')
            .border({ width: 1, color: '#E6F0E9' })
            .borderRadius(13)
            .padding({ left: 12, right: 12 })
            .width('100%')
            .onChange((v: string) => {
              this.formName = v;
            })

          Scroll() {
            Row({ space: 6 }) {
              ForEach(this.categories, (cat: CategoryInfo) => {
                Text(cat.name)
                  .fontSize(11)
                  .fontWeight(this.formCategoryId === cat.id ? FontWeight.Medium : FontWeight.Regular)
                  .fontColor(this.formCategoryId === cat.id ? '#FFFFFF' : Theme.TEXT_SUB)
                  .padding({ left: 11, right: 11, top: 6, bottom: 6 })
                  .borderRadius(14)
                  .backgroundColor(this.formCategoryId === cat.id ? '#00000000' : '#CCEAF6EE')
                  .linearGradient(this.formCategoryId === cat.id
                    ? { angle: 135, colors: [['#3DA57A', 0.95], ['#24805B', 0.97]] }
                    : { angle: 135, colors: [['#00FFFFFF', 0.0], ['#00FFFFFF', 0.0]] })
                  .onClick(() => {
                    this.formCategoryId = cat.id;
                  })
              }, (cat: CategoryInfo) => cat.id.toString())
            }
          }
          .scrollable(ScrollDirection.Horizontal)
          .scrollBar(BarState.Off)
          .width('100%')

          Row({ space: 8 }) {
            TextInput({ text: this.formPrice, placeholder: '单价（元）*' })
              .layoutWeight(1)
              .height(42)
              .fontSize(13)
              .fontColor(Theme.TEXT)
              .placeholderColor(Theme.TEXT_MUTED)
              .backgroundColor('#99FFFFFF')
              .border({ width: 1, color: '#E6F0E9' })
              .borderRadius(13)
              .padding({ left: 12, right: 12 })
              .onChange((v: string) => {
                this.formPrice = v;
              })
            TextInput({ text: this.formStock, placeholder: '库存 *' })
              .layoutWeight(1)
              .height(42)
              .fontSize(13)
              .fontColor(Theme.TEXT)
              .placeholderColor(Theme.TEXT_MUTED)
              .backgroundColor('#99FFFFFF')
              .border({ width: 1, color: '#E6F0E9' })
              .borderRadius(13)
              .padding({ left: 12, right: 12 })
              .onChange((v: string) => {
                this.formStock = v;
              })
          }
          .width('100%')

          Row({ space: 8 }) {
            TextInput({ text: this.formUnit, placeholder: '单位（斤/盒）' })
              .layoutWeight(1)
              .height(42)
              .fontSize(13)
              .fontColor(Theme.TEXT)
              .placeholderColor(Theme.TEXT_MUTED)
              .backgroundColor('#99FFFFFF')
              .border({ width: 1, color: '#E6F0E9' })
              .borderRadius(13)
              .padding({ left: 12, right: 12 })
              .onChange((v: string) => {
                this.formUnit = v;
              })
            TextInput({ text: this.formHarvestDate, placeholder: '采摘日期' })
              .layoutWeight(1)
              .height(42)
              .fontSize(13)
              .fontColor(Theme.TEXT)
              .placeholderColor(Theme.TEXT_MUTED)
              .backgroundColor('#99FFFFFF')
              .border({ width: 1, color: '#E6F0E9' })
              .borderRadius(13)
              .padding({ left: 12, right: 12 })
              .onChange((v: string) => {
                this.formHarvestDate = v;
              })
          }
          .width('100%')

          TextInput({ text: this.formOrigin, placeholder: '产地（如：陕西洛川）' })
            .height(42)
            .fontSize(13)
            .fontColor(Theme.TEXT)
            .placeholderColor(Theme.TEXT_MUTED)
            .backgroundColor('#99FFFFFF')
            .border({ width: 1, color: '#E6F0E9' })
            .borderRadius(13)
            .padding({ left: 12, right: 12 })
            .width('100%')
            .onChange((v: string) => {
              this.formOrigin = v;
            })

          TextInput({ text: this.formFarmer, placeholder: '合作农户' })
            .height(42)
            .fontSize(13)
            .fontColor(Theme.TEXT)
            .placeholderColor(Theme.TEXT_MUTED)
            .backgroundColor('#99FFFFFF')
            .border({ width: 1, color: '#E6F0E9' })
            .borderRadius(13)
            .padding({ left: 12, right: 12 })
            .width('100%')
            .onChange((v: string) => {
              this.formFarmer = v;
            })

          TextArea({ text: this.formDesc, placeholder: '商品描述' })
            .height(66)
            .fontSize(13)
            .fontColor(Theme.TEXT)
            .placeholderColor(Theme.TEXT_MUTED)
            .backgroundColor('#99FFFFFF')
            .border({ width: 1, color: '#E6F0E9' })
            .borderRadius(13)
            .padding(10)
            .width('100%')
            .onChange((v: string) => {
              this.formDesc = v;
            })

          if (this.formError.length > 0) {
            Row({ space: 6 }) {
              Circle().width(6).height(6).fill(Theme.DANGER)
              Text(this.formError)
                .fontSize(11)
                .fontColor(Theme.DANGER)
                .layoutWeight(1)
            }
            .width('100%')
          }

          Row({ space: 10 }) {
            Row() {
              GlassButton({
                label: '取消',
                kind: 'ghost',
                btnHeight: 42,
                fontSize: 13,
                radius: 21,
                onTap: () => {
                  this.showAddDialog = false;
                }
              })
            }
            .layoutWeight(1)

            Row() {
              GlassButton({
                label: '保存',
                kind: 'primary',
                btnHeight: 42,
                fontSize: 13,
                radius: 21,
                onTap: () => this.saveProduct()
              })
            }
            .layoutWeight(1)
          }
          .width('100%')
          .padding({ top: 2 })
        }
        .width('100%')
        .padding(18)
        .borderRadius(26)
        .backgroundColor('#F2FFFFFF')
        .backdropBlur(30)
        .border({ width: 1.2, color: '#FFFFFF' })
        .shadow({ radius: 36, color: '#33205C45', offsetX: 0, offsetY: 14 })
        .alignItems(HorizontalAlign.Start)
      }
      .width(this.dialogW())
      .constraintSize({ maxHeight: this.winHeight * 0.84 })
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor('#660B1F14')
  }

  build() {
    Stack() {
      PageBackdrop()

      Column() {
        Column() {
          GlassTopBar({
            title: '服务端管理后台',
            subtitle: '运营数据 · 订单状态 · 商品管理',
            showBack: true,
            onBack: () => router.back()
          })
        }
        .width(this.contentW())

        Column({ space: 12 }) {
          this.tabBar()
          if (this.activeTab === 0) {
            this.overviewTab()
          } else if (this.activeTab === 1) {
            this.ordersTab()
          } else {
            this.productsTab()
          }
        }
        .width(this.contentW())
        .layoutWeight(1)
        .padding({ left: 18, right: 18, top: 2, bottom: 10 })
      }
      .width('100%')
      .height('100%')
      .alignItems(HorizontalAlign.Center)

      if (this.showAddDialog) {
        this.productDialog()
      }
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
