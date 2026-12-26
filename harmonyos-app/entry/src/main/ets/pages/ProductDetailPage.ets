import { router } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
import { AuthStore } from '../common/AuthStore';
import { HttpClient } from '../common/HttpClient';
import { Converters } from '../common/Converters';
import { MediaUtil } from '../common/MediaUtil';
import { Theme } from '../common/Theme';
import { CommentInfo, Product, ToastUtil } from '../common/Types';
import { Validator } from '../common/Validator';
import { Repository } from '../model/Repository';
import { GlassButton, GlassIconButton } from '../components/GlassButton';
import { PageBackdrop, GlassTopBar } from '../components/CommonUi';
import { FloatingAgent } from '../components/FloatingAgent';

@Entry
@Component
struct ProductDetailPage {
  @State private product: Product = new Product();
  @State private comments: CommentInfo[] = [];
  @State private commentText: string = '';
  @State private rating: number = 5;
  @State private commentImageUrl: string = '';
  @State private voted: boolean = false;
  @State private previewUrl: string = '';
  @State private showPreview: boolean = false;
  @State private submitting: boolean = false;
  @State private winWidth: number = 360;
  @State private winHeight: number = 760;
  private productId: number = 0;

  async aboutToAppear(): Promise<void> {
    const params = router.getParams() as Record<string, Object>;
    this.productId = Number(params['productId'] ?? 0);
    if (this.productId > 0) {
      await this.loadData();
    }
  }

  private contentW(): number {
    return this.winWidth > 1080 ? 1080 : this.winWidth;
  }

  private isDesktop(): boolean {
    return this.winWidth >= 840;
  }

  private heroHeight(): number {
    if (this.isDesktop()) return 320;
    if (this.winWidth >= 600) return 260;
    return 230;
  }

  private copyProductWithVote(voteCount: number): Product {
    const p = new Product();
    p.id = this.product.id;
    p.categoryId = this.product.categoryId;
    p.categoryName = this.product.categoryName;
    p.name = this.product.name;
    p.price = this.product.price;
    p.unit = this.product.unit;
    p.stock = this.product.stock;
    p.origin = this.product.origin;
    p.farmer = this.product.farmer;
    p.harvestDate = this.product.harvestDate;
    p.imageUrl = this.product.imageUrl;
    p.description = this.product.description;
    p.sales = this.product.sales;
    p.status = this.product.status;
    p.voteCount = voteCount;
    p.commentCount = this.product.commentCount;
    return p;
  }

  async loadData(): Promise<void> {
    const p = await Repository.fetchProduct(this.productId);
    if (p !== null) this.product = p;
    this.comments = await Repository.fetchComments(this.productId);
    const res = await HttpClient.get('/api/votes?productId=' + this.productId.toString(), false);
    if (res.code === 200) {
      const user = AuthStore.getUser();
      let liked = false;
      if (user !== null) {
        for (const raw of Converters.asArray(res.data)) {
          const rec = Converters.asRecord(raw);
          if (Number(rec['userId'] ?? 0) === user.id) {
            liked = true;
          }
        }
      }
      this.voted = liked;
    }
  }

  private async addCart(): Promise<void> {
    if (!AuthStore.isLoggedIn()) {
      ToastUtil.show('请先登录');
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
      ToastUtil.show('已加入购物车');
    } else {
      ToastUtil.show(res.message);
    }
  }

  private async toggleVote(): Promise<void> {
    if (!AuthStore.isLoggedIn()) {
      ToastUtil.show('请先登录后点赞');
      return;
    }
    const res = await Repository.toggleVote(this.product.id);
    if (res.code === 200) {
      const data = res.data as Record<string, Object>;
      this.voted = data['voted'] === true;
      this.product = this.copyProductWithVote(Number(data['voteCount'] ?? 0));
      ToastUtil.show(this.voted ? '点赞成功' : '已取消点赞');
    } else {
      ToastUtil.show(res.message);
    }
  }

  private async pickCommentImage(): Promise<void> {
    if (!AuthStore.isLoggedIn()) {
      ToastUtil.show('请先登录');
      return;
    }
    const image = await MediaUtil.pickImage();
    if (image === null) return;
    const url = await Repository.uploadImage(image);
    if (url.length > 0) {
      this.commentImageUrl = url;
      ToastUtil.show('评论图片已上传');
    }
  }

  private async submitComment(): Promise<void> {
    const error = Validator.validateComment(this.commentText, this.rating);
    if (error.length > 0) {
      ToastUtil.show(error);
      return;
    }
    if (!AuthStore.isLoggedIn()) {
      ToastUtil.show('请先登录');
      return;
    }
    this.submitting = true;
    const res = await Repository.postComment(this.product.id, this.commentText.trim(), this.rating, this.commentImageUrl);
    this.submitting = false;
    if (res.code === 200) {
      this.commentText = '';
      this.commentImageUrl = '';
      await this.loadData();
      ToastUtil.show('评论发表成功');
    } else {
      ToastUtil.show(res.message);
    }
  }

  private async deleteComment(id: number): Promise<void> {
    const res = await Repository.deleteComment(id);
    if (res.code === 200) {
      await this.loadData();
      ToastUtil.show('评论已删除');
    } else {
      ToastUtil.show(res.message);
    }
  }

  private async downloadAndView(url: string, prefix: string): Promise<void> {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    const clean = url.split('?')[0];
    const dot = clean.lastIndexOf('.');
    let ext = '.jpg';
    if (dot >= 0) {
      const rawExt = clean.substring(dot).toLowerCase();
      if (rawExt === '.jpg' || rawExt === '.jpeg' || rawExt === '.png' || rawExt === '.webp' || rawExt === '.svg') {
        ext = rawExt;
      }
    }
    const local = await MediaUtil.downloadToSandbox(HttpClient.absolute(url), prefix + ext, context);
    if (local.length > 0) {
      this.previewUrl = local;
      this.showPreview = true;
      ToastUtil.show('已下载到应用沙箱并打开查看');
    }
  }

  @Builder
  heroImage() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Stack({ alignContent: Alignment.TopStart }) {
        Image(HttpClient.absolute(this.product.imageUrl))
          .width('100%')
          .height(this.heroHeight())
          .objectFit(ImageFit.Cover)
          .alt($r('app.media.startIcon'))

        if (this.product.categoryName.length > 0) {
          Text(this.product.categoryName)
            .fontSize(10)
            .fontWeight(FontWeight.Medium)
            .fontColor('#FFFFFF')
            .padding({ left: 10, right: 10, top: 5, bottom: 5 })
            .borderRadius(13)
            .backgroundColor('#660B1F14')
            .backdropBlur(14)
            .border({ width: 0.8, color: '#4DFFFFFF' })
            .margin({ left: 12, top: 12 })
        }
      }
      .width('100%')
      .height(this.heroHeight())

      Row({ space: 5 }) {
        Image($r('app.media.ic_download'))
          .width(13)
          .height(13)
          .fillColor('#FFFFFF')
        Text('下载并查看')
          .fontSize(11)
          .fontWeight(FontWeight.Medium)
          .fontColor('#FFFFFF')
      }
      .padding({ left: 12, right: 12, top: 8, bottom: 8 })
      .borderRadius(18)
      .backgroundColor('#800B1F14')
      .backdropBlur(18)
      .border({ width: 1, color: '#4DFFFFFF' })
      .margin({ right: 12, bottom: 12 })
      .onClick(() => this.downloadAndView(this.product.imageUrl, 'product-' + this.product.id.toString()))
    }
    .width('100%')
    .height(this.heroHeight())
    .borderRadius(24)
    .clip(true)
    .shadow({ radius: 24, color: '#26205C45', offsetX: 0, offsetY: 12 })
  }

  @Builder
  infoCard() {
    Column({ space: 10 }) {
      Row() {
        Row() {
          Text('¥')
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor(Theme.ACCENT)
            .margin({ bottom: 3 })
          Text(this.product.price.toFixed(2))
            .fontSize(28)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.ACCENT)
          Text('/' + this.product.unit)
            .fontSize(12)
            .fontColor(Theme.TEXT_MUTED)
            .margin({ left: 3, bottom: 3 })
        }
        .alignItems(VerticalAlign.Bottom)

        Blank()

        Text('库存 ' + this.product.stock.toString() + ' · 已售 ' + this.product.sales.toString())
          .fontSize(11)
          .fontColor(Theme.PRIMARY_DARK)
          .padding({ left: 10, right: 10, top: 6, bottom: 6 })
          .borderRadius(14)
          .backgroundColor('#CCE4F5EB')
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Text(this.product.name)
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor(Theme.TEXT)
        .width('100%')

      Text(this.product.description)
        .fontSize(13)
        .fontColor(Theme.TEXT_SUB)
        .lineHeight(21)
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

  @Builder
  traceRow(label: string, value: string) {
    Row({ space: 10 }) {
      Circle().width(6).height(6).fill(Theme.PRIMARY)
      Text(label)
        .fontSize(12)
        .fontColor(Theme.TEXT_MUTED)
        .width(64)
      Text(value)
        .fontSize(13)
        .fontWeight(FontWeight.Medium)
        .fontColor(Theme.TEXT)
        .layoutWeight(1)
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  traceCard() {
    Column({ space: 12 }) {
      Row({ space: 8 }) {
        Stack() {
          Image($r('app.media.ic_shield'))
            .width(15)
            .height(15)
            .fillColor(Theme.PRIMARY_DARK)
        }
        .width(30)
        .height(30)
        .borderRadius(11)
        .backgroundColor('#CCE4F5EB')
        .alignContent(Alignment.Center)
        Text('产地溯源')
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(Theme.TEXT)
        Blank()
        Text('48h 直达')
          .fontSize(10)
          .fontColor(Theme.PRIMARY_DARK)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Divider().strokeWidth(0.5).color(Theme.LINE)
      Row({ space: 10 }) {
        Circle().width(6).height(6).fill(Theme.PRIMARY)
        Text('产地').fontSize(12).fontColor(Theme.TEXT_MUTED).width(64)
        Text(this.product.origin).fontSize(13).fontWeight(FontWeight.Medium).fontColor(Theme.TEXT).layoutWeight(1)
      }.width('100%').alignItems(VerticalAlign.Center)
      Row({ space: 10 }) {
        Circle().width(6).height(6).fill(Theme.PRIMARY)
        Text('合作农户').fontSize(12).fontColor(Theme.TEXT_MUTED).width(64)
        Text(this.product.farmer).fontSize(13).fontWeight(FontWeight.Medium).fontColor(Theme.TEXT).layoutWeight(1)
      }.width('100%').alignItems(VerticalAlign.Center)
      Row({ space: 10 }) {
        Circle().width(6).height(6).fill(Theme.PRIMARY)
        Text('采摘日期').fontSize(12).fontColor(Theme.TEXT_MUTED).width(64)
        Text(this.product.harvestDate).fontSize(13).fontWeight(FontWeight.Medium).fontColor(Theme.TEXT).layoutWeight(1)
      }.width('100%').alignItems(VerticalAlign.Center)
      Row({ space: 10 }) {
        Circle().width(6).height(6).fill(Theme.PRIMARY)
        Text('所属品类').fontSize(12).fontColor(Theme.TEXT_MUTED).width(64)
        Text(this.product.categoryName).fontSize(13).fontWeight(FontWeight.Medium).fontColor(Theme.TEXT).layoutWeight(1)
      }.width('100%').alignItems(VerticalAlign.Center)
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
  commentsCard() {
    Column({ space: 12 }) {
      Row({ space: 8 }) {
        Text('用户评论')
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(Theme.TEXT)
        Text('(' + this.comments.length.toString() + ')')
          .fontSize(12)
          .fontColor(Theme.TEXT_MUTED)
        Blank()
        Row({ space: 4 }) {
          Image($r('app.media.ic_heart'))
            .width(12)
            .height(12)
            .fillColor(Theme.PRIMARY)
          Text('赞 ' + this.product.voteCount.toString())
            .fontSize(11)
            .fontColor(Theme.PRIMARY_DARK)
        }
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      if (this.comments.length === 0) {
        Text('还没有评论，来写下第一条体验吧')
          .fontSize(12)
          .fontColor(Theme.TEXT_MUTED)
          .padding({ top: 8, bottom: 8 })
          .width('100%')
      }

      ForEach(this.comments, (c: CommentInfo, index: number) => {
        Column({ space: 7 }) {
          Row({ space: 8 }) {
            Stack() {
              Text(c.username.length > 0 ? c.username.substring(0, 1).toUpperCase() : 'U')
                .fontSize(11)
                .fontWeight(FontWeight.Bold)
                .fontColor(Theme.PRIMARY_DARK)
            }
            .width(28)
            .height(28)
            .borderRadius(14)
            .backgroundColor('#CCE4F5EB')
            .alignContent(Alignment.Center)

            Text(c.username)
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor(Theme.TEXT)
            Blank()
            Row({ space: 2 }) {
              ForEach([1, 2, 3, 4, 5], (score: number) => {
                Image($r('app.media.ic_star'))
                  .width(11)
                  .height(11)
                  .fillColor(score <= c.rating ? Theme.WARN : '#DCE9E1')
              }, (score: number) => score.toString())
            }
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)

          Text(c.content)
            .fontSize(13)
            .fontColor(Theme.TEXT)
            .lineHeight(20)
            .width('100%')

          if (c.imageUrl.length > 0) {
            Image(HttpClient.absolute(c.imageUrl))
              .width(104)
              .height(82)
              .borderRadius(12)
              .objectFit(ImageFit.Cover)
              .onClick(() => this.downloadAndView(c.imageUrl, 'comment-' + c.id.toString()))
          }

          Row() {
            Text(c.createdAt.length >= 10 ? c.createdAt.substring(0, 10) : '')
              .fontSize(10)
              .fontColor(Theme.TEXT_MUTED)
            Blank()
            if (AuthStore.getUser() !== null && c.userId === AuthStore.getUser()!.id) {
              Row({ space: 4 }) {
                Image($r('app.media.ic_trash'))
                  .width(11)
                  .height(11)
                  .fillColor(Theme.DANGER)
                Text('删除')
                  .fontSize(11)
                  .fontColor(Theme.DANGER)
              }
              .onClick(() => this.deleteComment(c.id))
            }
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
        }
        .width('100%')
        .padding({ top: 4, bottom: 10 })
        .alignItems(HorizontalAlign.Start)

        if (index < this.comments.length - 1) {
          Divider().strokeWidth(0.5).color(Theme.LINE)
        }
      }, (c: CommentInfo) => c.id.toString())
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
  composerCard() {
    Column({ space: 10 }) {
      Text('发表评论')
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor(Theme.TEXT)
        .width('100%')

      TextArea({ text: this.commentText, placeholder: '分享口感、新鲜度或产地体验（不超过 300 字）' })
        .width('100%')
        .height(84)
        .fontSize(13)
        .fontColor(Theme.TEXT)
        .placeholderColor(Theme.TEXT_MUTED)
        .backgroundColor('#99FFFFFF')
        .border({ width: 1, color: '#E6F0E9' })
        .borderRadius(14)
        .padding(12)
        .onChange((value: string) => {
          this.commentText = value;
        })

      Row({ space: 8 }) {
        Text('评分')
          .fontSize(12)
          .fontColor(Theme.TEXT_SUB)
        ForEach([1, 2, 3, 4, 5], (score: number) => {
          Image($r('app.media.ic_star'))
            .width(21)
            .height(21)
            .fillColor(score <= this.rating ? Theme.WARN : '#DCE9E1')
            .onClick(() => {
              this.rating = score;
            })
        }, (score: number) => score.toString())
        Blank()
        Text(this.rating.toString() + '.0 分')
          .fontSize(11)
          .fontColor(Theme.TEXT_MUTED)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Row({ space: 10 }) {
        Row() {
          GlassButton({
            label: '上传图片',
            kind: 'soft',
            btnHeight: 36,
            fontSize: 12,
            radius: 18,
            onTap: () => this.pickCommentImage()
          })
        }
        .width(104)

        if (this.commentImageUrl.length > 0) {
          Row({ space: 4 }) {
            Image($r('app.media.ic_check'))
              .width(11)
              .height(11)
              .fillColor(Theme.PRIMARY)
            Text('已上传')
              .fontSize(11)
              .fontColor(Theme.PRIMARY_DARK)
          }
        }
        Blank()
        Row() {
          GlassButton({
            label: this.submitting ? '提交中' : '提交评论',
            kind: 'primary',
            btnHeight: 38,
            fontSize: 12,
            radius: 19,
            disabled: this.submitting,
            onTap: () => this.submitComment()
          })
        }
        .width(108)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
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
            title: '商品详情',
            subtitle: '产地直采 · 溯源可见',
            showBack: true,
            onBack: () => router.back()
          })
        }
        .width(this.contentW())

        Scroll() {
          if (this.isDesktop()) {
            Row({ space: 16 }) {
              Column({ space: 14 }) {
                this.heroImage()
                this.traceCard()
              }
              .layoutWeight(5)
              .alignSelf(ItemAlign.Start)

              Column({ space: 14 }) {
                this.infoCard()
                this.commentsCard()
                this.composerCard()
              }
              .layoutWeight(6)
              .alignSelf(ItemAlign.Start)
            }
            .width(this.contentW())
            .padding({ left: 18, right: 18, top: 4, bottom: 20 })
            .alignItems(VerticalAlign.Top)
          } else {
            Column({ space: 14 }) {
              this.heroImage()
              this.infoCard()
              this.traceCard()
              this.commentsCard()
              this.composerCard()
            }
            .width(this.contentW())
            .padding({ left: 18, right: 18, top: 4, bottom: 20 })
          }
        }
        .layoutWeight(1)
        .width('100%')
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
        .align(Alignment.Top)

        Column() {
          Row({ space: 12 }) {
            Row() {
              GlassButton({
                label: this.voted ? '已赞 ' + this.product.voteCount.toString() : '点赞 ' + this.product.voteCount.toString(),
                kind: 'soft',
                btnHeight: 46,
                fontSize: 13,
                radius: 23,
                onTap: () => this.toggleVote()
              })
            }
            .width(118)

            Row() {
              GlassButton({
                label: '加入购物车',
                kind: 'primary',
                btnHeight: 48,
                fontSize: 15,
                radius: 24,
                onTap: () => this.addCart()
              })
            }
            .layoutWeight(1)
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 10, bottom: 10 })
          .borderRadius(30)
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

      FloatingAgent({
        screenWidth: this.winWidth,
        screenHeight: this.winHeight,
        bottomOffset: 86,
        rightOffset: 16
      })

      if (this.showPreview) {
        Column() {
          Column({ space: 12 }) {
            Row() {
              Text('图片预览')
                .fontSize(15)
                .fontWeight(FontWeight.Medium)
                .fontColor(Theme.TEXT)
              Blank()
              GlassIconButton({
                icon: $r('app.media.ic_close'),
                btnSize: 34,
                iconSize: 14,
                tint: Theme.TEXT_SUB,
                onTap: () => {
                  this.showPreview = false;
                }
              })
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)

            Text('已从服务端下载到应用沙箱')
              .fontSize(11)
              .fontColor(Theme.TEXT_MUTED)
              .width('100%')

            Image(this.previewUrl)
              .width('100%')
              .height(340)
              .objectFit(ImageFit.Contain)
              .backgroundColor('#F3FAF5')
              .borderRadius(16)
          }
          .width(this.winWidth >= 600 ? 440 : this.winWidth - 40)
          .padding(16)
          .borderRadius(26)
          .backgroundColor('#F2FFFFFF')
          .backdropBlur(30)
          .border({ width: 1.2, color: '#FFFFFF' })
          .shadow({ radius: 36, color: '#33205C45', offsetX: 0, offsetY: 14 })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor('#660B1F14')
        .onClick(() => {
          this.showPreview = false;
        })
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
