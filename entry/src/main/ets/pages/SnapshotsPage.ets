/**
 * 场景快照：保存当前环境 + 设备 + 规则集；加载时二次确认后整体覆盖。
 */
import { common } from '@kit.AbilityKit';
import { AppContext } from '../viewmodel/AppContext';
import { PageHeader } from '../components/PageHeader';
import {
  COLOR_ACCENT,
  COLOR_BG,
  COLOR_BLUE,
  COLOR_BORDER,
  COLOR_CARD,
  COLOR_CARD_DEEP,
  COLOR_DELAY,
  COLOR_MUTED,
  COLOR_TEXT,
  COLOR_WARN
} from '../model/Types';
import { Snapshot, snapshotDeviceSummary } from '../model/Snapshot';

@Entry
@Component
struct SnapshotsPage {
  @State snapshots: Snapshot[] = [];
  @State nameInput: string = '';
  @State pendingLoadId: string = '';
  @State pendingDeleteId: string = '';
  @State feedback: string = '';
  @State loaded: boolean = false;
  private app: AppContext = AppContext.shared();

  aboutToAppear(): void {
    this.loadData();
  }

  private async loadData(): Promise<void> {
    await this.app.ensureLoaded(getContext(this) as common.UIAbilityContext);
    this.snapshots = this.app.state.snapshots;
    this.loaded = true;
  }

  private findSnapshot(id: string): Snapshot | null {
    for (let i = 0; i < this.snapshots.length; i++) {
      if (this.snapshots[i].id === id) {
        return this.snapshots[i];
      }
    }
    return null;
  }

  private async saveCurrent(): Promise<void> {
    if (this.nameInput.trim().length === 0) {
      this.feedback = '请输入快照名称后再保存';
      return;
    }
    let ok: boolean = await this.app.saveSnapshot(this.nameInput);
    this.snapshots = this.app.state.snapshots;
    if (ok) {
      this.feedback = '已保存快照「' + this.nameInput.trim() + '」';
      this.nameInput = '';
    } else {
      this.feedback = '保存失败，请重试';
    }
  }

  private async confirmLoad(): Promise<void> {
    if (this.pendingLoadId.length === 0) {
      return;
    }
    let snapshot: Snapshot | null = this.findSnapshot(this.pendingLoadId);
    let name: string = snapshot === null ? this.pendingLoadId : snapshot.name;
    let ok: boolean = await this.app.loadSnapshot(this.pendingLoadId);
    this.pendingLoadId = '';
    if (ok) {
      this.snapshots = this.app.state.snapshots;
      this.feedback = '已加载「' + name + '」：环境、设备与规则集已整体覆盖';
    } else {
      this.feedback = '快照不存在或加载失败';
    }
  }

  private async confirmDelete(): Promise<void> {
    if (this.pendingDeleteId.length === 0) {
      return;
    }
    let id: string = this.pendingDeleteId;
    let snapshot: Snapshot | null = this.findSnapshot(id);
    let name: string = snapshot === null ? id : snapshot.name;
    this.pendingDeleteId = '';
    await this.app.deleteSnapshot(id);
    this.snapshots = this.app.state.snapshots;
    this.feedback = '已删除快照「' + name + '」';
  }

  private pendingSnapshotName(): string {
    let target: Snapshot | null = this.findSnapshot(this.pendingLoadId);
    if (target === null) {
      return this.pendingLoadId;
    }
    return target.name;
  }

  @Builder
  envMini(label: string, value: string, accent: string) {
    Column() {
      Text(value)
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .fontColor(accent)
      Text(label)
        .fontSize(8)
        .fontColor(COLOR_MUTED)
        .margin({ top: 1 })
    }
    .layoutWeight(1)
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  snapshotCard(snapshot: Snapshot) {
    Column() {
      Row() {
        Column() {
          Text(snapshot.name)
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .fontColor(COLOR_TEXT)
          Text(snapshot.id + ' · ' + snapshot.createdAt)
            .fontSize(9)
            .fontColor(COLOR_MUTED)
            .margin({ top: 3 })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        if (snapshot.id === 'S01' || snapshot.id === 'S02') {
          Text('预置')
            .fontSize(8)
            .fontColor(COLOR_DELAY)
            .padding({ left: 7, right: 7, top: 3, bottom: 3 })
            .backgroundColor('#2A2414')
            .borderRadius(5)
        }
      }
      .width('100%')

      Row() {
        this.envMini('温度', snapshot.environment.temperature.toFixed(1) + '℃', COLOR_DELAY)
        this.envMini('湿度', snapshot.environment.humidity.toFixed(0) + '%RH', COLOR_BLUE)
        this.envMini('光照', snapshot.environment.illuminance.toFixed(0) + 'lx', COLOR_ACCENT)
        Column() {
          Text(snapshot.rules.length.toString())
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(COLOR_TEXT)
          Text('条规则')
            .fontSize(8)
            .fontColor(COLOR_MUTED)
            .margin({ top: 1 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .padding({ top: 12, bottom: 12 })
      .margin({ top: 10 })
      .border({ width: { top: 1, bottom: 1 }, color: COLOR_BORDER })

      Text(snapshotDeviceSummary(snapshot))
        .fontSize(9)
        .fontColor(COLOR_MUTED)
        .width('100%')
        .lineHeight(15)

      Row() {
        Text('保存于 tick ' + snapshot.tick.toString())
          .fontSize(9)
          .fontColor(COLOR_MUTED)
        Blank()
        Button('加载')
          .fontSize(11)
          .fontWeight(FontWeight.Medium)
          .fontColor('#08130F')
          .backgroundColor(COLOR_ACCENT)
          .height(36)
          .borderRadius(9)
          .padding({ left: 16, right: 16 })
          .onClick(() => {
            this.pendingLoadId = snapshot.id;
            this.pendingDeleteId = '';
          })
        Button('删除')
          .fontSize(11)
          .fontColor(COLOR_WARN)
          .backgroundColor('#2A1A17')
          .height(36)
          .borderRadius(9)
          .padding({ left: 12, right: 12 })
          .margin({ left: 6 })
          .onClick(() => {
            this.pendingDeleteId = snapshot.id;
            this.pendingLoadId = '';
          })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
      .margin({ top: 10 })
    }
    .width('100%')
    .padding(14)
    .backgroundColor(COLOR_CARD)
    .borderRadius(14)
    .border({ width: 1, color: COLOR_BORDER })
  }

  build() {
    Column() {
      PageHeader({
        title: '场景快照',
        subtitle: 'ENVIRONMENT + DEVICES + RULES',
        showBack: true
      })

      Scroll() {
        Column() {
          Column() {
            Row() {
              Text('快照是什么')
                .fontSize(13)
                .fontWeight(FontWeight.Bold)
                .fontColor(COLOR_TEXT)
              Blank()
              Text('SNAPSHOT')
                .fontSize(8)
                .fontColor(COLOR_ACCENT)
                .letterSpacing(1)
            }
            .width('100%')
            Text('把当前 tick 的环境值、4 台设备状态与整套规则打包保存。加载时会整体覆盖当前配置，并终止正在进行的会话，历史运行记录保留。')
              .fontSize(10)
              .fontColor(COLOR_MUTED)
              .lineHeight(17)
              .width('100%')
              .margin({ top: 7 })
          }
          .width('100%')
          .padding(14)
          .backgroundColor(COLOR_CARD)
          .borderRadius(13)
          .border({ width: 1, color: COLOR_BORDER })

          if (this.feedback.length > 0) {
            Row() {
              Text(this.feedback)
                .fontSize(10)
                .fontColor(COLOR_ACCENT)
                .layoutWeight(1)
              Text('×')
                .fontSize(16)
                .fontColor(COLOR_MUTED)
                .onClick(() => {
                  this.feedback = '';
                })
            }
            .width('100%')
            .padding(10)
            .backgroundColor('#13231D')
            .borderRadius(9)
            .margin({ top: 10 })
          }

          if (this.pendingLoadId.length > 0) {
            Column() {
              Text('加载「' + this.pendingSnapshotName() + '」将整体覆盖当前环境、设备与规则集，并结束当前仿真会话。')
                .fontSize(11)
                .fontColor(COLOR_TEXT)
                .lineHeight(18)
              Text('此操作不会删除历史运行记录，但未保存的当前状态将丢失。')
                .fontSize(9)
                .fontColor(COLOR_MUTED)
                .margin({ top: 4 })
              Row({ space: 8 }) {
                Button('确认加载')
                  .fontSize(11)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#08130F')
                  .backgroundColor(COLOR_ACCENT)
                  .height(38)
                  .borderRadius(9)
                  .layoutWeight(1)
                  .onClick(() => {
                    this.confirmLoad();
                  })
                Button('取消')
                  .fontSize(11)
                  .fontColor(COLOR_TEXT)
                  .backgroundColor('#22312B')
                  .height(38)
                  .borderRadius(9)
                  .layoutWeight(1)
                  .onClick(() => {
                    this.pendingLoadId = '';
                  })
              }
              .width('100%')
              .margin({ top: 10 })
            }
            .width('100%')
            .padding(12)
            .backgroundColor('#2A2414')
            .borderRadius(12)
            .border({ width: 1, color: '#4A3D1C' })
            .margin({ top: 10 })
          }

          if (this.pendingDeleteId.length > 0) {
            Column() {
              Text('删除快照 ' + this.pendingDeleteId + '？该操作不可撤销。')
                .fontSize(11)
                .fontColor(COLOR_TEXT)
              Row({ space: 8 }) {
                Button('确认删除')
                  .fontSize(11)
                  .fontColor('#FFFFFF')
                  .backgroundColor(COLOR_WARN)
                  .height(38)
                  .borderRadius(9)
                  .layoutWeight(1)
                  .onClick(() => {
                    this.confirmDelete();
                  })
                Button('取消')
                  .fontSize(11)
                  .fontColor(COLOR_TEXT)
                  .backgroundColor('#22312B')
                  .height(38)
                  .borderRadius(9)
                  .layoutWeight(1)
                  .onClick(() => {
                    this.pendingDeleteId = '';
                  })
              }
              .width('100%')
              .margin({ top: 10 })
            }
            .width('100%')
            .padding(12)
            .backgroundColor('#2A1A17')
            .borderRadius(12)
            .margin({ top: 10 })
          }

          Row() {
            Text('快照列表')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_TEXT)
            Text(this.snapshots.length.toString() + ' 组')
              .fontSize(10)
              .fontColor(COLOR_MUTED)
              .margin({ left: 8 })
            Blank()
            Text('加载覆盖当前')
              .fontSize(9)
              .fontColor(COLOR_MUTED)
          }
          .width('100%')
          .margin({ top: 20, bottom: 8 })

          Column({ space: 10 }) {
            ForEach(this.snapshots, (snapshot: Snapshot) => {
              this.snapshotCard(snapshot)
            }, (snapshot: Snapshot) => snapshot.id + snapshot.name)
          }
          .width('100%')

          if (this.snapshots.length === 0) {
            Text('暂无快照，使用底部输入框保存当前场景。')
              .fontSize(11)
              .fontColor(COLOR_MUTED)
              .width('100%')
              .padding({ top: 50, bottom: 50 })
          }
          Text('提示：预置「酷暑夜」与「考试周清晨」可直接加载，用于对比不同环境下的规则命中差异。')
            .fontSize(9)
            .fontColor(COLOR_MUTED)
            .lineHeight(15)
            .width('100%')
            .margin({ top: 12, bottom: 20 })
        }
        .width('100%')
        .padding({ left: 20, right: 20 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)

      // 底部保存区
      Row({ space: 8 }) {
        TextInput({ text: this.nameInput, placeholder: '输入快照名称，例如：周末午后' })
          .fontSize(11)
          .fontColor(COLOR_TEXT)
          .placeholderColor(COLOR_MUTED)
          .backgroundColor(COLOR_CARD)
          .border({ width: 1, color: COLOR_BORDER })
          .height(44)
          .borderRadius(11)
          .layoutWeight(1)
          .padding({ left: 12, right: 12 })
          .onChange((value: string) => {
            this.nameInput = value;
          })
        Button('保存当前')
          .fontSize(12)
          .fontWeight(FontWeight.Bold)
          .fontColor('#08130F')
          .backgroundColor(COLOR_ACCENT)
          .height(44)
          .borderRadius(11)
          .padding({ left: 14, right: 14 })
          .onClick(() => {
            this.saveCurrent();
          })
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 12, bottom: 22 })
      .backgroundColor(COLOR_CARD_DEEP)
      .border({ width: { top: 1 }, color: COLOR_BORDER })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(COLOR_BG)
  }
}
