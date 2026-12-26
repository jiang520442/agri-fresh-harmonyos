import { router } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
import { AuthStore } from '../common/AuthStore';
import { Constants } from '../common/Constants';
import { HttpClient } from '../common/HttpClient';
import { MediaUtil, PickedImage } from '../common/MediaUtil';
import { Theme } from '../common/Theme';
import { ToastUtil, UserInfo } from '../common/Types';
import { Validator } from '../common/Validator';
import { AvatarBody, Repository } from '../model/Repository';
import { GlassButton } from '../components/GlassButton';
import { PageBackdrop } from '../components/CommonUi';

@Entry
@Component
struct LoginPage {
  @State private username: string = '';
  @State private password: string = '';
  @State private avatarPreview: string = '';
  @State private isRegister: boolean = false;
  @State private phone: string = '';
  @State private errorText: string = '';
  @State private submitting: boolean = false;
  @State private showServerDialog: boolean = false;
  @State private serverInput: string = Constants.DEFAULT_BASE_URL;
  @State private winWidth: number = 360;
  @StorageLink(Constants.KEY_BASE_URL) private baseUrl: string = Constants.DEFAULT_BASE_URL;
  private pickedAvatar: PickedImage | null = null;

  async aboutToAppear(): Promise<void> {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    await AuthStore.init(context);
    this.username = AuthStore.getLastUser();
    this.serverInput = AuthStore.getBaseUrl();
    if (AuthStore.isLoggedIn()) {
      router.replaceUrl({ url: 'pages/Index' });
    }
  }

  private isDesktop(): boolean {
    return this.winWidth >= 840;
  }

  private cardWidth(): number {
    if (this.winWidth >= 840) return 420;
    if (this.winWidth >= 600) return 460;
    return this.winWidth - 36;
  }

  private async pickAvatar(): Promise<void> {
    const image = await MediaUtil.pickImage();
    if (image === null) return;
    this.pickedAvatar = image;
    this.avatarPreview = image.uri;
    ToastUtil.show('头像已选择，登录后自动上传');
  }

  private fillDemoAccount(user: string, pwd: string): void {
    this.username = user;
    this.password = pwd;
    this.errorText = '';
  }

  private async submit(): Promise<void> {
    const error = this.isRegister
      ? Validator.validateRegister(this.username, this.password, this.phone)
      : Validator.validateLogin(this.username, this.password);
    if (error.length > 0) {
      this.errorText = error;
      return;
    }
    this.errorText = '';
    this.submitting = true;
    const result = this.isRegister
      ? await Repository.register(this.username.trim(), this.password, this.phone.trim())
      : await Repository.login(this.username.trim(), this.password);
    if (!result.ok || result.user === null) {
      this.submitting = false;
      this.errorText = result.message.length > 0 ? result.message : '登录失败';
      return;
    }
    let finalUser: UserInfo = result.user;
    await AuthStore.saveSession(result.token, finalUser);
    if (this.pickedAvatar !== null) {
      const uploaded = await Repository.uploadImage(this.pickedAvatar);
      if (uploaded.length > 0) {
        const body = new AvatarBody();
        body.avatarUrl = uploaded;
        const avatarRes = await HttpClient.put('/api/auth/avatar', body);
        if (avatarRes.code === 200) {
          finalUser = {
            id: finalUser.id, username: finalUser.username, avatarUrl: uploaded,
            phone: finalUser.phone, role: finalUser.role, createdAt: finalUser.createdAt
          };
          await AuthStore.updateUser(finalUser);
        }
      }
    }
    this.submitting = false;
    ToastUtil.show(this.isRegister ? '注册成功' : '欢迎回来，' + finalUser.username);
    router.replaceUrl({ url: 'pages/Index' });
  }

  private async saveServerUrl(): Promise<void> {
    await AuthStore.setBaseUrl(this.serverInput);
    this.serverInput = AuthStore.getBaseUrl();
    this.showServerDialog = false;
    ToastUtil.show('服务地址已更新：' + AuthStore.getBaseUrl());
  }

  @Builder
  brandBlock(compact: boolean) {
    Column({ space: compact ? 10 : 18 }) {
      Stack() {
        Image($r('app.media.ic_leaf'))
          .width(compact ? 28 : 42)
          .height(compact ? 28 : 42)
          .fillColor(Theme.PRIMARY_DARK)
      }
      .width(compact ? 62 : 92)
      .height(compact ? 62 : 92)
      .borderRadius(compact ? 20 : 28)
      .linearGradient({ angle: 140, colors: [['#E9F9F0', 0.92], ['#C9EBDA', 0.92]] })
      .backdropBlur(20)
      .border({ width: 1.5, color: '#F5FFFFFF' })
      .shadow({ radius: 22, color: '#262F9369', offsetX: 0, offsetY: 10 })
      .alignContent(Alignment.Center)

      Text('助农果蔬直采')
        .fontSize(compact ? 26 : 38)
        .fontWeight(FontWeight.Bold)
        .fontColor(Theme.TEXT)
        .letterSpacing(1)
      Text('产地直发 · 溯源可见 · 新鲜到家')
        .fontSize(compact ? 12 : 15)
        .fontColor(Theme.TEXT_SUB)
        .letterSpacing(1)

      if (!compact) {
        Column({ space: 10 }) {
          this.featurePill('48 小时产地直达')
          this.featurePill('每一份都可溯源')
          this.featurePill('AI 选购助手随时答疑')
        }
        .margin({ top: 8 })
        .alignItems(HorizontalAlign.Start)
      }
    }
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  featurePill(text: string) {
    Row({ space: 8 }) {
      Circle().width(7).height(7).fill(Theme.PRIMARY)
      Text(text).fontSize(12).fontColor(Theme.TEXT_SUB)
    }
    .padding({ left: 14, right: 16, top: 9, bottom: 9 })
    .borderRadius(18)
    .backgroundColor('#99FFFFFF')
    .backdropBlur(16)
    .border({ width: 1, color: '#F2FFFFFF' })
  }

  @Builder
  inputRow(icon: Resource, placeholder: string, isPassword: boolean, isPhone: boolean) {
    Row({ space: 10 }) {
      Image(icon)
        .width(18)
        .height(18)
        .fillColor(Theme.PRIMARY)
      if (isPassword) {
        TextInput({ text: this.password, placeholder: placeholder })
          .type(InputType.Password)
          .layoutWeight(1)
          .height(46)
          .fontSize(14)
          .fontColor(Theme.TEXT)
          .placeholderColor(Theme.TEXT_MUTED)
          .backgroundColor('#00000000')
          .padding({ left: 0, right: 0 })
          .onChange((value: string) => {
            this.password = value;
            this.errorText = '';
          })
      } else if (isPhone) {
        TextInput({ text: this.phone, placeholder: placeholder })
          .type(InputType.PhoneNumber)
          .layoutWeight(1)
          .height(46)
          .fontSize(14)
          .fontColor(Theme.TEXT)
          .placeholderColor(Theme.TEXT_MUTED)
          .backgroundColor('#00000000')
          .padding({ left: 0, right: 0 })
          .onChange((value: string) => {
            this.phone = value;
            this.errorText = '';
          })
      } else {
        TextInput({ text: this.username, placeholder: placeholder })
          .layoutWeight(1)
          .height(46)
          .fontSize(14)
          .fontColor(Theme.TEXT)
          .placeholderColor(Theme.TEXT_MUTED)
          .backgroundColor('#00000000')
          .padding({ left: 0, right: 0 })
          .onChange((value: string) => {
            this.username = value;
            this.errorText = '';
          })
      }
    }
    .width('100%')
    .height(48)
    .padding({ left: 14, right: 14 })
    .borderRadius(16)
    .backgroundColor('#99FFFFFF')
    .backdropBlur(16)
    .border({ width: 1, color: '#E6F0E9' })
  }

  @Builder
  loginCard() {
    Column({ space: 14 }) {
      Column({ space: 8 }) {
        Stack({ alignContent: Alignment.BottomEnd }) {
          Stack() {
            if (this.avatarPreview.length > 0) {
              Image(this.avatarPreview)
                .width(74)
                .height(74)
                .borderRadius(37)
                .objectFit(ImageFit.Cover)
            } else {
              Stack() {
                Image($r('app.media.ic_leaf'))
                  .width(34)
                  .height(34)
                  .fillColor('#FFFFFF')
              }
              .width(74)
              .height(74)
              .borderRadius(37)
              .linearGradient({ angle: 140, colors: [['#7FD3AE', 1], ['#2F9369', 1]] })
              .alignContent(Alignment.Center)
            }
          }
          .width(82)
          .height(82)
          .borderRadius(41)
          .backgroundColor('#CCFFFFFF')
          .backdropBlur(16)
          .border({ width: 2, color: '#FFFFFF' })
          .shadow({ radius: 14, color: '#1F2F9369', offsetX: 0, offsetY: 6 })
          .alignContent(Alignment.Center)
          .onClick(() => this.pickAvatar())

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
        .margin({ top: 2 })

        Text(this.isRegister ? '创建新账号' : '欢迎回来')
          .fontSize(21)
          .fontWeight(FontWeight.Medium)
          .fontColor(Theme.TEXT)
        Text(this.isRegister ? '注册后即可同步购物车与订单' : '登录后开启新鲜直采之旅')
          .fontSize(12)
          .fontColor(Theme.TEXT_MUTED)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Center)

      Column({ space: 10 }) {
        this.inputRow($r('app.media.ic_nav_user'), '请输入用户名（3-20 字符）', false, false)
        this.inputRow($r('app.media.ic_shield'), '请输入密码（不少于 6 位）', true, false)
        if (this.isRegister) {
          this.inputRow($r('app.media.ic_orders'), '手机号（选填，用于校验格式）', false, true)
        }
      }
      .width('100%')

      if (this.errorText.length > 0) {
        Row({ space: 6 }) {
          Circle().width(6).height(6).fill(Theme.DANGER)
          Text(this.errorText)
            .fontSize(12)
            .fontColor(Theme.DANGER)
            .layoutWeight(1)
        }
        .width('100%')
        .padding({ left: 4, right: 4 })
      }

      GlassButton({
        label: this.submitting ? '请稍候...' : (this.isRegister ? '注册并登录' : '登录'),
        kind: 'primary',
        btnHeight: 48,
        fontSize: 15,
        radius: 24,
        disabled: this.submitting,
        onTap: () => this.submit()
      })

      Row() {
        Text(this.isRegister ? '已有账号？返回登录' : '没有账号？立即注册')
          .fontSize(12)
          .fontColor(Theme.PRIMARY_DARK)
          .onClick(() => {
            this.isRegister = !this.isRegister;
            this.errorText = '';
          })
        Blank()
        Row({ space: 4 }) {
          Image($r('app.media.ic_server'))
            .width(13)
            .height(13)
            .fillColor(Theme.TEXT_SUB)
          Text('服务器设置')
            .fontSize(12)
            .fontColor(Theme.TEXT_SUB)
        }
        .onClick(() => {
          this.serverInput = AuthStore.getBaseUrl();
          this.showServerDialog = true;
        })
      }
      .width('100%')
      .padding({ left: 4, right: 4 })

      Row({ space: 8 }) {
        Divider().layoutWeight(1).strokeWidth(0.5).color(Theme.LINE)
        Text('演示账号 · 点击快速填充')
          .fontSize(10)
          .fontColor(Theme.TEXT_MUTED)
        Divider().layoutWeight(1).strokeWidth(0.5).color(Theme.LINE)
      }
      .width('100%')
      .margin({ top: 2 })

      Row({ space: 10 }) {
        Row() {
          GlassButton({
            label: '普通用户 user',
            kind: 'soft',
            btnHeight: 38,
            fontSize: 12,
            radius: 19,
            onTap: () => this.fillDemoAccount('user', 'user123')
          })
        }
        .layoutWeight(1)

        Row() {
          GlassButton({
            label: '管理员 admin',
            kind: 'soft',
            btnHeight: 38,
            fontSize: 12,
            radius: 19,
            onTap: () => this.fillDemoAccount('admin', 'admin123')
          })
        }
        .layoutWeight(1)
      }
      .width('100%')

      Row({ space: 6 }) {
        Circle().width(6).height(6).fill(Theme.PRIMARY)
        Text('当前服务：' + this.baseUrl)
          .fontSize(10)
          .fontColor(Theme.TEXT_MUTED)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .padding({ top: 2 })
    }
    .width(this.cardWidth())
    .padding({ left: 20, right: 20, top: 22, bottom: 18 })
    .borderRadius(28)
    .backgroundColor('#D9FFFFFF')
    .backdropBlur(30)
    .border({ width: 1.2, color: '#F5FFFFFF' })
    .shadow({ radius: 36, color: '#1F205C45', offsetX: 0, offsetY: 16 })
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
            Text('模拟器：http://127.0.0.1:3000（需 rport 转发）')
              .fontSize(10)
              .fontColor(Theme.TEXT_MUTED)
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)
        }
        .width('100%')

        Text('真机联调请填写电脑局域网 IP，例如 http://192.168.1.10:3000。')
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
      PageBackdrop()

      Scroll() {
        if (this.isDesktop()) {
          Row({ space: 64 }) {
            this.brandBlock(false)
            this.loginCard()
          }
          .width('100%')
          .constraintSize({ maxWidth: 1040 })
          .padding({ left: 32, right: 32, top: 40, bottom: 40 })
          .justifyContent(FlexAlign.Center)
          .alignItems(VerticalAlign.Center)
        } else {
          Column({ space: this.winWidth >= 600 ? 26 : 20 }) {
            this.brandBlock(this.winWidth < 600)
            this.loginCard()
          }
          .width('100%')
          .padding({ left: 18, right: 18, top: 30, bottom: 36 })
          .alignItems(HorizontalAlign.Center)
        }
      }
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)

      if (this.showServerDialog) {
        this.serverDialog()
      }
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
