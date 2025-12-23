import { EventModel } from '../model/EventModel'
import { DateUtil } from '../utils/DateUtil'
import { promptAction } from '@kit.ArkUI'

@CustomDialog
export struct AddEventDialog {
  controller: CustomDialogController
  selectedDate: Date = new Date()
  editingEvent: EventModel | null = null
  onSave: (event: EventModel) => void = () => {}

  @State eventTitle: string = ''
  @State eventStartTime: string = '09:00'
  @State eventEndTime: string = '10:00'
  @State eventDescription: string = ''
  @State eventLocation: string = ''
  @State eventReminder: boolean = false
  @State eventReminderMinutes: number = 15
  @State showTimePicker: boolean = false
  @State isEditingStartTime: boolean = true

  aboutToAppear() {
    if (this.editingEvent) {
      this.eventTitle = this.editingEvent.title
      this.eventStartTime = this.editingEvent.startTime
      this.eventEndTime = this.editingEvent.endTime
      this.eventDescription = this.editingEvent.description
      this.eventLocation = this.editingEvent.location
      this.eventReminder = this.editingEvent.reminder
      this.eventReminderMinutes = this.editingEvent.reminderMinutes
    }
  }

  saveEvent() {
    if (!this.eventTitle || this.eventTitle.trim() === '') {
      promptAction.showToast({ message: '请输入日程标题' })
      return
    }

    const dateStr = DateUtil.formatDate(this.selectedDate)

    if (this.editingEvent) {
      // 更新现有事件
      this.editingEvent.title = this.eventTitle
      this.editingEvent.date = dateStr
      this.editingEvent.startTime = this.eventStartTime
      this.editingEvent.endTime = this.eventEndTime
      this.editingEvent.description = this.eventDescription
      this.editingEvent.location = this.eventLocation
      this.editingEvent.reminder = this.eventReminder
      this.editingEvent.reminderMinutes = this.eventReminderMinutes
      // 修改时间或提醒设置后，允许再次在前台触发提醒
      this.editingEvent.reminded = false
      this.onSave(this.editingEvent)
    } else {
      // 创建新事件
      const newEvent = new EventModel(
        this.eventTitle,
        dateStr,
        this.eventStartTime,
        this.eventEndTime,
        this.eventDescription,
        this.eventLocation,
        this.eventReminder,
        this.eventReminderMinutes
      )
      // 新建事件默认未提醒
      newEvent.reminded = false
      this.onSave(newEvent)
    }

    this.controller.close()
  }

  build() {
    Column() {
      // 对话框标题
      Text(this.editingEvent ? '编辑日程' : '添加日程')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: 20 })

      // 滚动容器
      Scroll() {
        Column() {
          // 标题输入
          Column() {
        Text('标题 *')
          .fontSize(14)
          .fontColor('#666666')
          .alignSelf(ItemAlign.Start)
          .margin({ bottom: 4 })

        TextInput({ placeholder: '输入日程标题', text: this.eventTitle })
          .onChange((value: string) => {
            this.eventTitle = value
          })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .margin({ bottom: 16 })

      // 日期显示
      Column() {
        Text('日期')
          .fontSize(14)
          .fontColor('#666666')
          .alignSelf(ItemAlign.Start)
          .margin({ bottom: 4 })

        Text(DateUtil.formatDate(this.selectedDate))
          .fontSize(16)
          .fontColor('#333333')
          .alignSelf(ItemAlign.Start)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .margin({ bottom: 16 })

      // 时间选择
      Row() {
        Column() {
          Text('开始时间')
            .fontSize(14)
            .fontColor('#666666')
            .margin({ bottom: 4 })

          Text(this.eventStartTime)
            .fontSize(16)
            .fontColor('#333333')
            .width('100%')
            .height(40)
            .backgroundColor('#F5F5F5')
            .borderRadius(8)
            .padding({ left: 12, right: 12 })
            .textAlign(TextAlign.Start)
            .onClick(() => {
              this.isEditingStartTime = true
              this.showTimePicker = true
            })
        }
        .layoutWeight(1)

        Column()
          .width(16)

        Column() {
          Text('结束时间')
            .fontSize(14)
            .fontColor('#666666')
            .margin({ bottom: 4 })

          Text(this.eventEndTime)
            .fontSize(16)
            .fontColor('#333333')
            .width('100%')
            .height(40)
            .backgroundColor('#F5F5F5')
            .borderRadius(8)
            .padding({ left: 12, right: 12 })
            .textAlign(TextAlign.Start)
            .onClick(() => {
              this.isEditingStartTime = false
              this.showTimePicker = true
            })
        }
        .layoutWeight(1)
      }
      .width('100%')
      .margin({ bottom: 16 })

      // 地点输入
      Column() {
        Text('地点')
          .fontSize(14)
          .fontColor('#666666')
          .alignSelf(ItemAlign.Start)
          .margin({ bottom: 4 })

        TextInput({ placeholder: '输入地点（可选）', text: this.eventLocation })
          .onChange((value: string) => {
            this.eventLocation = value
          })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .margin({ bottom: 16 })

      // 描述输入
      Column() {
        Text('备注')
          .fontSize(14)
          .fontColor('#666666')
          .alignSelf(ItemAlign.Start)
          .margin({ bottom: 4 })

        TextArea({ placeholder: '输入备注（可选）', text: this.eventDescription })
          .height(80)
          .onChange((value: string) => {
            this.eventDescription = value
          })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .margin({ bottom: 16 })

      // 提醒设置
      Column() {
        Row() {
          Text('提醒')
            .fontSize(14)
            .fontColor('#666666')
            .layoutWeight(1)

          Toggle({ type: ToggleType.Switch, isOn: this.eventReminder })
            .onChange((isOn: boolean) => {
              this.eventReminder = isOn
            })
        }
        .width('100%')
        .margin({ bottom: 8 })

        if (this.eventReminder) {
          Column() {
            Text('提前提醒时间（分钟）')
              .fontSize(12)
              .fontColor('#999999')
              .alignSelf(ItemAlign.Start)
              .margin({ bottom: 4 })

            Row({ space: 8 }) {
              Button('5分钟')
                .fontSize(12)
                .height(32)
                .backgroundColor(this.eventReminderMinutes === 5 ? '#FF6B9D' : '#F0F0F0')
                .fontColor(this.eventReminderMinutes === 5 ? Color.White : '#333333')
                .onClick(() => this.eventReminderMinutes = 5)

              Button('15分钟')
                .fontSize(12)
                .height(32)
                .backgroundColor(this.eventReminderMinutes === 15 ? '#FF6B9D' : '#F0F0F0')
                .fontColor(this.eventReminderMinutes === 15 ? Color.White : '#333333')
                .onClick(() => this.eventReminderMinutes = 15)

              Button('30分钟')
                .fontSize(12)
                .height(32)
                .backgroundColor(this.eventReminderMinutes === 30 ? '#FF6B9D' : '#F0F0F0')
                .fontColor(this.eventReminderMinutes === 30 ? Color.White : '#333333')
                .onClick(() => this.eventReminderMinutes = 30)

              Button('1小时')
                .fontSize(12)
                .height(32)
                .backgroundColor(this.eventReminderMinutes === 60 ? '#FF6B9D' : '#F0F0F0')
                .fontColor(this.eventReminderMinutes === 60 ? Color.White : '#333333')
                .onClick(() => this.eventReminderMinutes = 60)
            }
            .width('100%')

            Row() {
              Text('自定义：')
                .fontSize(12)
                .fontColor('#666666')

              TextInput({ text: this.eventReminderMinutes.toString() })
                .width(80)
                .height(32)
                .type(InputType.Number)
                .fontSize(12)
                .onChange((value: string) => {
                  const num = parseInt(value)
                  if (!isNaN(num) && num > 0) {
                    this.eventReminderMinutes = num
                  }
                })

              Text('分钟')
                .fontSize(12)
                .fontColor('#666666')
                .margin({ left: 4 })
            }
            .margin({ top: 8 })
          }
          .width('100%')
        }
      }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .margin({ bottom: 16 })
        }
        .width('100%')
      }
      .width('100%')
      .layoutWeight(1)
      .scrollable(ScrollDirection.Vertical)
      .scrollBar(BarState.Auto)

      // 按钮组
      Row() {
        Button('取消')
          .fontSize(16)
          .backgroundColor('#F0F0F0')
          .fontColor('#333333')
          .layoutWeight(1)
          .onClick(() => {
            this.controller.close()
          })

        Button('保存')
          .fontSize(16)
          .backgroundColor('#FF6B9D')
          .fontColor(Color.White)
          .layoutWeight(1)
          .margin({ left: 12 })
          .onClick(() => {
            this.saveEvent()
          })
      }
      .width('100%')
      .margin({ top: 16 })
    }
    .width('100%')
    .constraintSize({ maxHeight: '80%' })
    .padding(24)
    .backgroundColor(Color.White)
    .borderRadius(16)
    .bindSheet(this.showTimePicker, this.buildTimePicker(), {
      height: 360,
      dragBar: true,
      onDisappear: () => {
        this.showTimePicker = false
      }
    })
  }

  @Builder buildTimePicker() {
    Column() {
      Text(this.isEditingStartTime ? '选择开始时间' : '选择结束时间')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 16, bottom: 16 })

      TimePicker({
        selected: this.parseTime(this.isEditingStartTime ? this.eventStartTime : this.eventEndTime)
      })
        .onChange((value: TimePickerResult) => {
          const hour = value.hour.toString().padStart(2, '0')
          const minute = value.minute.toString().padStart(2, '0')
          const timeStr = `${hour}:${minute}`
          if (this.isEditingStartTime) {
            this.eventStartTime = timeStr
          } else {
            this.eventEndTime = timeStr
          }
        })

      Blank(0).layoutWeight(1)
      Button('确定')
        .width('90%')
        .margin({ top: 16, bottom: 16 })
        .backgroundColor('#FF6B9D')
        .onClick(() => {
          this.showTimePicker = false
        })
    }
    .width('100%')
    .padding({ left: 16, right: 16, bottom: 12 })
  }

  private parseTime(timeStr: string): Date {
    const parts = timeStr.split(':')
    const hour = parseInt(parts[0]) || 9
    const minute = parseInt(parts[1]) || 0
    const date = new Date()
    date.setHours(hour, minute, 0, 0)
    return date
  }
}
