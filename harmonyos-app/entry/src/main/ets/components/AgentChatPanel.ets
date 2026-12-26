import { ChatResult, ToastUtil, ToolCallInfo } from '../common/Types';
import { Theme } from '../common/Theme';
import { Repository } from '../model/Repository';

export class ChatMessage {
  id: number = 0;
  isUser: boolean = false;
  text: string = '';
  mode: string = 'llm';
  toolCalls: ToolCallInfo[] = [];
  sources: string[] = [];
}

@Component
export struct AgentChatPanel {
  @Prop compact: boolean = false;
  @State private mode: string = 'llm';
  @State private inputText: string = '';
  @State private messages: ChatMessage[] = [];
  @State private thinking: boolean = false;
  private nextId: number = 1;
  private scroller: Scroller = new Scroller();

  aboutToAppear(): void {
    const welcome = new ChatMessage();
    welcome.id = this.nextId++;
    welcome.isUser = false;
    welcome.mode = 'llm';
    welcome.text = '你好，我是助农果蔬 AI 选购助手。可以问我今天什么新鲜、哪款销量最高，或切换到「资料库」让我自动查库。';
    this.messages = [welcome];
  }

  private appendMessage(msg: ChatMessage): void {
    this.messages = [...this.messages, msg];
    this.scrollToBottom();
  }

  private scrollToBottom(): void {
    setTimeout(() => {
      this.scroller.scrollEdge(Edge.Bottom);
    }, 80);
  }

  private async sendQuestion(question: string): Promise<void> {
    const text = question.trim();
    if (text.length === 0) {
      ToastUtil.show('请输入提问内容');
      return;
    }
    if (this.thinking) return;
    const userMsg = new ChatMessage();
    userMsg.id = this.nextId++;
    userMsg.isUser = true;
    userMsg.text = text;
    userMsg.mode = this.mode;
    this.appendMessage(userMsg);
    this.inputText = '';
    this.thinking = true;
    this.scrollToBottom();
    const requestMode = this.mode;
    const result: ChatResult = await Repository.chat(text, requestMode);
    this.thinking = false;
    const answerMsg = new ChatMessage();
    answerMsg.id = this.nextId++;
    answerMsg.isUser = false;
    answerMsg.text = result.answer;
    answerMsg.mode = requestMode;
    answerMsg.toolCalls = result.toolCalls;
    answerMsg.sources = result.sources;
    this.appendMessage(answerMsg);
  }

  private switchMode(mode: string): void {
    if (this.mode === mode) return;
    this.mode = mode;
    const tip = new ChatMessage();
    tip.id = this.nextId++;
    tip.isUser = false;
    tip.mode = mode;
    tip.text = mode === 'kb'
      ? '已切换到「资料库智能体」：提问后会自动调用商品库、订单表、运营统计与资料库检索，并展示调用轨迹。'
      : '已切换到「大模型对话」：可以聊选购建议、产地溯源和下单流程。';
    this.appendMessage(tip);
  }

  private quickQuestions(): string[] {
    return ['销量最高的水果是什么？', '查询最近的订单和平台统计', '下单流程是什么？'];
  }

  @Builder
  modeBar() {
    Row() {
      Text('大模型对话')
        .fontSize(12)
        .fontWeight(this.mode === 'llm' ? FontWeight.Medium : FontWeight.Regular)
        .fontColor(this.mode === 'llm' ? '#FFFFFF' : Theme.TEXT_SUB)
        .textAlign(TextAlign.Center)
        .height(30)
        .layoutWeight(1)
        .borderRadius(15)
        .backgroundColor(this.mode === 'llm' ? '#D92F9369' : '#00000000')
        .animation({ duration: 240, curve: Curve.EaseOut })
        .onClick(() => this.switchMode('llm'))
      Text('资料库智能体')
        .fontSize(12)
        .fontWeight(this.mode === 'kb' ? FontWeight.Medium : FontWeight.Regular)
        .fontColor(this.mode === 'kb' ? '#FFFFFF' : Theme.TEXT_SUB)
        .textAlign(TextAlign.Center)
        .height(30)
        .layoutWeight(1)
        .borderRadius(15)
        .backgroundColor(this.mode === 'kb' ? '#D92F9369' : '#00000000')
        .animation({ duration: 240, curve: Curve.EaseOut })
        .onClick(() => this.switchMode('kb'))
    }
    .width('100%')
    .padding(3)
    .borderRadius(18)
    .backgroundColor('#99FFFFFF')
    .backdropBlur(18)
    .border({ width: 1, color: '#F2FFFFFF' })
  }

  @Builder
  messageBubble(msg: ChatMessage) {
    if (msg.isUser) {
      Row() {
        Text(msg.text)
          .fontSize(13)
          .fontColor('#FFFFFF')
          .lineHeight(20)
          .padding({ left: 13, right: 13, top: 9, bottom: 9 })
          .borderRadius({ topLeft: 16, topRight: 6, bottomLeft: 16, bottomRight: 16 })
          .linearGradient({ angle: 135, colors: [['#3AA278', 0.94], ['#24805B', 0.96]] })
          .backdropBlur(18)
          .border({ width: 1, color: '#59FFFFFF' })
          .shadow({ radius: 12, color: '#33248A60', offsetX: 0, offsetY: 5 })
          .constraintSize({ maxWidth: this.compact ? '82%' : '78%' })
      }
      .width('100%')
      .justifyContent(FlexAlign.End)
    } else {
      Row({ space: 8 }) {
        Stack() {
          Image($r('app.media.ic_sparkle'))
            .width(13)
            .height(13)
            .fillColor('#FFFFFF')
        }
        .width(26)
        .height(26)
        .borderRadius(13)
        .linearGradient({ angle: 135, colors: [['#4BB58A', 1], ['#2A8761', 1]] })
        .shadow({ radius: 8, color: '#33248A60', offsetX: 0, offsetY: 3 })
        .alignContent(Alignment.Center)

        Column({ space: 6 }) {
          Text(msg.mode === 'kb' ? '资料库智能体' : 'AI 选购助手')
            .fontSize(10)
            .fontColor(Theme.TEXT_MUTED)
          Column({ space: 8 }) {
            Text(msg.text)
              .fontSize(13)
              .fontColor(Theme.TEXT)
              .lineHeight(20)
              .width('100%')
              .copyOption(CopyOptions.LocalDevice)
            if (msg.toolCalls.length > 0) {
              Column({ space: 4 }) {
                Text('自动调用轨迹')
                  .fontSize(10)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(Theme.PRIMARY_DARK)
                ForEach(msg.toolCalls, (call: ToolCallInfo) => {
                  Text(call.name + ' · ' + call.summary)
                    .fontSize(10)
                    .fontColor('#3F6E5A')
                    .lineHeight(16)
                    .width('100%')
                }, (call: ToolCallInfo) => call.name)
              }
              .width('100%')
              .padding(9)
              .borderRadius(10)
              .backgroundColor('#CCEEF7F1')
              .alignItems(HorizontalAlign.Start)
            }
            if (msg.sources.length > 0) {
              Text('资料库来源：' + msg.sources.join('、'))
                .fontSize(10)
                .fontColor(Theme.TEXT_MUTED)
                .width('100%')
            }
          }
          .padding({ left: 12, right: 12, top: 10, bottom: 10 })
          .borderRadius({ topLeft: 6, topRight: 16, bottomLeft: 16, bottomRight: 16 })
          .backgroundColor('#E6FFFFFF')
          .backdropBlur(18)
          .border({ width: 1, color: '#F2FFFFFF' })
          .shadow({ radius: 12, color: '#121E6F4C', offsetX: 0, offsetY: 4 })
          .alignItems(HorizontalAlign.Start)
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)
    }
  }

  build() {
    Column() {
      this.modeBar()

      Scroll(this.scroller) {
        Column({ space: 12 }) {
          ForEach(this.messages, (msg: ChatMessage) => {
            this.messageBubble(msg)
          }, (msg: ChatMessage) => msg.id.toString())

          if (this.thinking) {
            Row({ space: 8 }) {
              Stack() {
                Image($r('app.media.ic_sparkle'))
                  .width(13)
                  .height(13)
                  .fillColor('#FFFFFF')
              }
              .width(26)
              .height(26)
              .borderRadius(13)
              .linearGradient({ angle: 135, colors: [['#4BB58A', 1], ['#2A8761', 1]] })
              .alignContent(Alignment.Center)

              Row({ space: 8 }) {
                LoadingProgress()
                  .width(16)
                  .height(16)
                  .color(Theme.PRIMARY)
                Text('正在思考并检索数据...')
                  .fontSize(12)
                  .fontColor(Theme.TEXT_SUB)
              }
              .padding({ left: 12, right: 14, top: 9, bottom: 9 })
              .borderRadius(16)
              .backgroundColor('#CCFFFFFF')
              .border({ width: 1, color: '#F2FFFFFF' })
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)
          }
        }
        .width('100%')
        .padding({ left: 10, right: 10, top: 12, bottom: 10 })
      }
      .layoutWeight(1)
      .width('100%')
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)

      Scroll() {
        Row({ space: 8 }) {
          ForEach(this.quickQuestions(), (q: string) => {
            Text(q)
              .fontSize(11)
              .fontColor(Theme.PRIMARY_DARK)
              .padding({ left: 12, right: 12, top: 7, bottom: 7 })
              .borderRadius(16)
              .backgroundColor('#CCEAF6EE')
              .backdropBlur(14)
              .border({ width: 1, color: '#CCFFFFFF' })
              .onClick(() => this.sendQuestion(q))
          }, (q: string) => q)
        }
        .padding({ left: 2, right: 2 })
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')
      .padding({ left: 10, right: 10, top: 4, bottom: 8 })

      Row({ space: 8 }) {
        TextInput({ text: this.inputText, placeholder: '问问 AI：今天吃什么新鲜？' })
          .layoutWeight(1)
          .height(42)
          .fontSize(13)
          .fontColor(Theme.TEXT)
          .placeholderColor(Theme.TEXT_MUTED)
          .backgroundColor('#CCFFFFFF')
          .backdropBlur(18)
          .borderRadius(21)
          .border({ width: 1, color: '#F2FFFFFF' })
          .padding({ left: 14, right: 14 })
          .onChange((value: string) => {
            this.inputText = value;
          })
          .onSubmit(() => this.sendQuestion(this.inputText))

        Stack() {
          Image($r('app.media.ic_send'))
            .width(18)
            .height(18)
            .fillColor('#FFFFFF')
        }
        .width(42)
        .height(42)
        .borderRadius(21)
        .linearGradient({ angle: 135, colors: [['#3DA57A', 0.96], ['#24805B', 0.98]] })
        .backdropBlur(18)
        .border({ width: 1, color: '#59FFFFFF' })
        .shadow({ radius: 12, color: '#40248A60', offsetX: 0, offsetY: 5 })
        .opacity(this.thinking || this.inputText.trim().length === 0 ? 0.45 : 1)
        .onClick(() => this.sendQuestion(this.inputText))
      }
      .width('100%')
      .padding({ left: 10, right: 10, top: 2, bottom: 10 })
    }
    .width('100%')
    .height('100%')
  }
}
