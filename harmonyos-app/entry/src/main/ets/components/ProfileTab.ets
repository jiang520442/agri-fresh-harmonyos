import { router } from '@kit.ArkUI';
import { AuthStore } from '../common/AuthStore';
import { Constants } from '../common/Constants';
import { HttpClient } from '../common/HttpClient';
import { Theme } from '../common/Theme';
import { ToastUtil, UserInfo } from '../common/Types';
import { Repository } from '../model/Repository';
import { GlassButton } from './GlassButton';

@Component
export struct ProfileTab {
  @Prop winWidth: number = 360;
  @StorageLink(Constants.KEY_USER_JSON) private userJson: string = '';
  @StorageLink(Constants.KEY_BASE_URL) private baseUrl: string = Constants.DEFAULT_BASE_URL;
  @State private showServerDialog: boolean = false;
  @State private serverInput: string = Constants.DEFAULT_BASE_URL;

  private contentW(): number {
    return this.winWidth > 960 ? 960 : this.winWidth;
  }

  private isDesktop(): boolean {
    return this.winWidth >= 840;
  }

  private currentUser(): UserInfo | null {
    return AuthStore.getUser();
  }

  private async uploadAvatar(): Promise<void> {
    if (!AuthStore.isLoggedIn()) {
      ToastUtil.show('请先登录');
      return;
    }
    const url = await Repository.uploadAvatar();
    if (url.length > 0) ToastUtil.show('头像已更新');
  }

  private async logout(): Promise<void> {
    await AuthStore.clearSession();
    ToastUtil.show('已退出登录');
    router.replaceUrl({ url: 'pages/LoginPage' });
  }

  private async saveServerUrl(): Promise<void> {
    await AuthStore.setBaseUrl(this.serverInput);
    this.serverInput = AuthStore.getBaseUrl();
    this.showServerDialog = false;
    ToastUtil.show('服务地址已更新');
  }

  @Builder
  profileCard() {
    Column({ space: 14 }) {
      Row({ space: 14 }) {
        Stack({ alignContent: Alignment.BottomEnd }) {
          Stack() {
            if (this.currentUser() !== null && this.currentUser()!.avatarUrl.length > 0) {
              Image(HttpClient.absolute(this.currentUser()!.avatarUrl))
                .width(66)
                .height(66)
                .borderRadius(33)
                .objectFit(ImageFit.Cover)
            } else {
              Stack() {
                Image($r('app.media.ic_nav_user'))
                  .width(32)
                  .height(32)
                  .fillColor('#FFFFFF')
              }
              .width(66)
              .height(66)
              .borderRadius(33)
              .linearGradient({ angle: 140, colors: [['#7FD3AE', 1], ['#2F9369', 1]] })
              .alignContent(Alignment.Center)
            }
          }
          .width(74)
          .height(74)
          .borderRadius(37)
          .backgroundColor('#CCFFFFFF')
          .backdropBlur(16)
          .border({ width: 2, color: '#FFFFFF' })
          .shadow({ radius: 14, color: '#1F2F9369', offsetX: 0, offsetY: 6 })
          .alignContent(Alignment.Center)
          .onClick(() => this.uploadAvatar())

          Stack() {
            Image($r('app.media.ic_image'))
              .width(11)
              .height(11)
              .fillColor('#FFFFFF')
          }
          .width(24)
          .height(24)
          .borderRadius(12)
          .linearGradient({ angle: 135, colors: [['#3DA57A', 1], ['#24805B', 1]] })
          .border({ width: 1.5, color: '#FFFFFF' })
          .alignContent(Alignment.Center)
        }

        Column({ space: 6 }) {
          Text(this.currentUser() !== null ? this.currentUser()!.username : '未登录')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.TEXT)
          Row({ space: 6 }) {
            Text(this.currentUser() !== null
              ? (this.currentUser()!.role === 'admin' ? '管理员' : '助农直采会员')
              : '点击登录')
              .fontSize(10)
              .fontWeight(FontWeight.Medium)
              .fontColor(Theme.PRIMARY_DARK)
              .padding({ left: 9, right: 9, top: 4, bottom: 4 })
              .borderRadius(10)
              .backgroundColor('#CCE4F5EB')
            Text(this.currentUser() !== null ? '点击头像可更换' : '登录后享受完整功能')
              .fontSize(11)
              .fontColor(Theme.TEXT_MUTED)
          }
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        if (this.currentUser() === null) {
          Row() {
            GlassButton({
              label: '登录',
              kind: 'primary',
              btnHeight: 36,
              fontSize: 12,
              radius: 18,
              onTap: () => router.pushUrl({ url: 'pages/LoginPage' })
            })
          }
          .width(80)
        }
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Row({ space: 8 }) {
        this.heroTag('产地直采')
        this.heroTag('全程溯源')
        this.heroTag('AI 助手')
      }
      .width('100%')
    }
    .width('100%')
    .padding(18)
    .borderRadius(26)
    .linearGradient({ angle: 145, colors: [['#F2FCF6', 0.94], ['#DDF3E6', 0.94]] })
    .backdropBlur(24)
    .border({ width: 1.2, color: '#F5FFFFFF' })
    .shadow({ radius: 26, color: '#1F205C45', offsetX: 0, offsetY: 12 })
  }

  @Builder
  heroTag(text: string) {
    Text(text)
      .fontSize(10)
      .fontColor(Theme.PRIMARY_DARK)
      .padding({ left: 10, right: 10, top: 5, bottom: 5 })
      .borderRadius(12)
      .backgroundColor('#99FFFFFF')
      .backdropBlur(12)
      .border({ width: 0.8, color: '#E6FFFFFF' })
  }

  @Builder
  menuItem(icon: Resource, title: string, subtitle: string, danger: boolean, action: () => void) {
    Row({ space: 12 }) {
      Stack() {
        Image(icon)
          .width(18)
          .height(18)
          .fillColor(danger ? Theme.DANGER : Theme.PRIMARY_DARK)
      }
      .width(38)
      .height(38)
      .borderRadius(13)
      .backgroundColor(danger ? '#CCFDECE8' : '#CCE4F5EB')
      .alignContent(Alignment.Center)

      Column({ space: 2 }) {
        Text(title)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(danger ? Theme.DANGER : Theme.TEXT)
        Text(subtitle)
          .fontSize(11)
          .fontColor(Theme.TEXT_MUTED)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      Image($r('app.media.ic_chevron_right'))
        .width(14)
        .height(14)
        .fillColor(Theme.TEXT_MUTED)
    }
    .width('100%')
    .padding({ left: 14, right: 14, top: 11, bottom: 11 })
    .onClick(action)
  }

  @Builder
  menuGroup() {
    Column({ space: 12 }) {
      Column() {
        this.menuItem($r('app.media.ic_orders'), '我的订单', '查看下单记录与订单状态', false, () => {
          if (!AuthStore.isLoggedIn()) {
            ToastUtil.show('请先登录');
            return;
          }
          router.pushUrl({ url: 'pages/OrdersPage' });
        })
        Divider().strokeWidth(0.5).color(Theme.LINE).margin({ left: 64, right: 14 })
        if (this.currentUser() !== null && this.currentUser()!.role === 'admin') {
          this.menuItem($r('app.media.ic_chart'), '后台管理', '商品、订单与运营数据管理', false, () => {
            router.pushUrl({ url: 'pages/AdminPage' });
          })
          Divider().strokeWidth(0.5).color(Theme.LINE).margin({ left: 64, right: 14 })
        }
        this.menuItem($r('app.media.ic_expand'), '导航与一多适配', '一次开发、多端部署效果演示', false, () => {
          router.pushUrl({ url: 'pages/NavigationPage' });
        })
      }
      .width('100%')
      .borderRadius(22)
      .backgroundColor('#E6FFFFFF')
      .backdropBlur(22)
      .border({ width: 1, color: '#F5FFFFFF' })
      .shadow({ radius: 16, color: '#101E6F4C', offsetX: 0, offsetY: 6 })

      Column() {
        Row({ space: 12 }) {
          Stack() {
            Image($r('app.media.ic_server'))
              .width(18)
              .height(18)
              .fillColor(Theme.PRIMARY_DARK)
          }
          .width(38)
          .height(38)
          .borderRadius(13)
          .backgroundColor('#CCE4F5EB')
          .alignContent(Alignment.Center)

          Column({ space: 2 }) {
            Text('服务器地址')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(Theme.TEXT)
            Text('当前：' + this.baseUrl)
              .fontSize(11)
              .fontColor(Theme.TEXT_MUTED)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)

          Image($r('app.media.ic_chevron_right'))
            .width(14)
            .height(14)
            .fillColor(Theme.TEXT_MUTED)
        }
        .width('100%')
        .padding({ left: 14, right: 14, top: 11, bottom: 11 })
        .onClick(() => {
          this.serverInput = AuthStore.getBaseUrl();
          this.showServerDialog = true;
        })
        Divider().strokeWidth(0.5).color(Theme.LINE).margin({ left: 64, right: 14 })
        this.menuItem($r('app.media.ic_info'), '关于平台', '产地直采 · 溯源可见 · 课程设计演示', false, () => {
          ToastUtil.show('HarmonyOS ArkTS 课程设计项目');
        })
      }
      .width('100%')
      .borderRadius(22)
      .backgroundColor('#E6FFFFFF')
      .backdropBlur(22)
      .border({ width: 1, color: '#F5FFFFFF' })
      .shadow({ radius: 16, color: '#101E6F4C', offsetX: 0, offsetY: 6 })

      if (this.currentUser() !== null) {
        GlassButton({
          label: '退出登录',
          kind: 'danger',
          btnHeight: 46,
          fontSize: 14,
          radius: 23,
          onTap: () => this.logout()
        })
      }
    }
    .width('100%')
  }

  @Builder
  serverDialog() {
    Column() {
      Column({ space: 14 }) {
        Row({ space: 8 }) {
          Stack() {
            Image($r('app.media.ic_server'))
              .width(18)
              .height(18)
              .fillColor(Theme.PRIMARY_DARK)
          }
          .width(38)
          .height(38)
          .borderRadius(14)
          .backgroundColor(Theme.PRIMARY_LIGHT)
          .alignContent(Alignment.Center)
          Column({ space: 2 }) {
            Text('设置后端服务地址')
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor(Theme.TEXT)
            Text('模拟器需先执行 hdc rport 转发')
              .fontSize(10)
              .fontColor(Theme.TEXT_MUTED)
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)
        }
        .width('100%')

        Text('真机联调时填写电脑局域网 IP，确保手机与电脑在同一网络。')
          .fontSize(12)
          .fontColor(Theme.TEXT_SUB)
          .lineHeight(18)
          .width('100%')

        TextInput({ text: this.serverInput, placeholder: 'http://192.168.1.10:3000' })
          .width('100%')
          .height(46)
          .fontSize(13)
          .fontColor(Theme.TEXT)
          .backgroundColor('#99FFFFFF')
          .border({ width: 1, color: '#E6F0E9' })
          .borderRadius(14)
          .padding({ left: 14, right: 14 })
          .onChange((value: string) => {
            this.serverInput = value;
          })

        Row({ space: 10 }) {
          Row() {
            GlassButton({
              label: '取消',
              kind: 'ghost',
              btnHeight: 42,
              fontSize: 13,
              radius: 21,
              onTap: () => {
                this.showServerDialog = false;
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
              onTap: () => this.saveServerUrl()
            })
          }
          .layoutWeight(1)
        }
        .width('100%')
      }
      .width(this.winWidth >= 600 ? 380 : this.winWidth - 56)
      .padding(20)
      .borderRadius(26)
      .backgroundColor('#E6FFFFFF')
      .backdropBlur(32)
      .border({ width: 1.2, color: '#FFFFFF' })
      .shadow({ radius: 36, color: '#33205C45', offsetX: 0, offsetY: 14 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor('#660B1F14')
  }

  build() {
    Stack() {
      Scroll() {
        Column({ space: 12 }) {
          Column({ space: 2 }) {
            Text('我的')
              .fontSize(21)
              .fontWeight(FontWeight.Bold)
              .fontColor(Theme.TEXT)
            Text('管理订单、服务地址与个人资料')
              .fontSize(11)
              .fontColor(Theme.TEXT_MUTED)
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .padding({ top: 4, bottom: 2 })

          if (this.isDesktop()) {
            Row({ space: 16 }) {
              Column() {
                this.profileCard()
              }
              .width(320)
              .alignSelf(ItemAlign.Start)

              Column() {
                this.menuGroup()
              }
              .layoutWeight(1)
            }
            .width('100%')
            .alignItems(VerticalAlign.Top)
          } else {
            this.profileCard()
            this.menuGroup()
          }
        }
        .width(this.contentW())
        .padding({ left: 18, right: 18, top: 14, bottom: 110 })
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
      .align(Alignment.Top)

      if (this.showServerDialog) {
        this.serverDialog()
      }
    }
    .width('100%')
    .height('100%')
    .alignContent(Alignment.Center)
  }
}
