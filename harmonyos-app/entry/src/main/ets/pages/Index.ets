import { common } from '@kit.AbilityKit';
import { AuthStore } from '../common/AuthStore';
import { Layout, Theme } from '../common/Theme';
import { HomeTab } from '../components/HomeTab';
import { CategoryTab } from '../components/CategoryTab';
import { CartTab } from '../components/CartTab';
import { ProfileTab } from '../components/ProfileTab';
import { BottomNav } from '../components/BottomNav';
import { FloatingAgent } from '../components/FloatingAgent';
import { PageBackdrop } from '../components/CommonUi';

@Entry
@Component
struct Index {
  @State private currentIndex: number = 0;
  @State private breakpoint: string = Layout.SM;
  @State private winWidth: number = 360;
  @State private winHeight: number = 760;
  private controller: TabsController = new TabsController();

  async aboutToAppear(): Promise<void> {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    await AuthStore.init(context);
  }

  private switchTab(index: number): void {
    if (index === this.currentIndex) return;
    this.currentIndex = index;
    this.controller.changeIndex(index);
  }

  build() {
    Stack() {
      PageBackdrop()

      Column() {
        Tabs({ barPosition: BarPosition.End, index: this.currentIndex, controller: this.controller }) {
          TabContent() {
            HomeTab({ breakpoint: this.breakpoint, winWidth: this.winWidth })
          }

          TabContent() {
            CategoryTab({ breakpoint: this.breakpoint, winWidth: this.winWidth })
          }

          TabContent() {
            CartTab({ winWidth: this.winWidth, onGoHome: () => this.switchTab(0) })
          }

          TabContent() {
            ProfileTab({ winWidth: this.winWidth })
          }
        }
        .barHeight(0)
        .scrollable(false)
        .animationDuration(0)
        .layoutWeight(1)
        .width('100%')
        .onChange((index: number) => {
          this.currentIndex = index;
        })

        Column() {
          BottomNav({
            currentIndex: $currentIndex,
            onSelect: (index: number) => this.switchTab(index)
          })
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 6, bottom: 12 })
      }
      .width('100%')
      .height('100%')

      FloatingAgent({
        screenWidth: this.winWidth,
        screenHeight: this.winHeight,
        bottomOffset: this.currentIndex === 2 ? 174 : 96,
        rightOffset: 16
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Theme.BG)
    .onAreaChange((oldValue: Area, newValue: Area) => {
      const w = Number(newValue.width);
      const h = Number(newValue.height);
      if (w > 0) {
        this.winWidth = w;
        this.breakpoint = Layout.breakpointOf(w);
      }
      if (h > 0) this.winHeight = h;
    })
  }
}
