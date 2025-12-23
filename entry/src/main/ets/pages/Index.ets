import { EventModel } from '../model/EventModel'
import { DateUtil, CalendarDay } from '../utils/DateUtil'
import { LunarUtil } from '../utils/LunarUtil'
import { DataManager } from '../manager/DataManager'
import { NotificationManager } from '../manager/NotificationManager'
import { FileManager } from '../manager/FileManager'
import { SubscriptionManager, SubscriptionInfo } from '../manager/SubscriptionManager'
import { ICalUtil } from '../utils/ICalUtil'
import { AddEventDialog } from '../components/AddEventDialog'
import { common } from '@kit.AbilityKit'
import { promptAction } from '@kit.ArkUI'

// 视图模式枚举
enum ViewMode {
  MONTH = 0,
  WEEK = 1,
  DAY = 2
}

@Entry
@Component
struct Index {
  @State currentDate: Date = new Date()
  @State selectedDate: Date = new Date()
  @State viewMode: ViewMode = ViewMode.MONTH
  @State events: EventModel[] = []
  @State editingEvent: EventModel | null = null
  // ===== 日程提醒相关状态（前台轮询） =====
  @State reminderCheckInterval: number = 0
  @State reminderMessage: string = ''
  @State showReminderAlert: boolean = false

  private dataManager: DataManager = DataManager.getInstance()
  private notificationManager: NotificationManager = NotificationManager.getInstance()
  private fileManager: FileManager = FileManager.getInstance()
  private subscriptionManager: SubscriptionManager = SubscriptionManager.getInstance()
  private dialogController: CustomDialogController | null = null
  @State showMenu: boolean = false
  @State showSubscriptionDialog: boolean = false
  @State subscriptionName: string = ''
  @State subscriptionUrl: string = ''
  @State subscriptionList: SubscriptionInfo[] = []

  async aboutToAppear() {
    // 初始化数据管理器
    const context = getContext(this) as common.UIAbilityContext
    await this.dataManager.init(context)
    // 初始化订阅管理器
    await this.subscriptionManager.init(context)
    // 加载事件数据
    await this.loadEvents()
    // 启动前台轮询提醒检查
    this.startReminderCheck()
    // 请求通知权限
    await this.notificationManager.requestPermission()
  }

  aboutToDisappear() {
    // 页面销毁时清理定时器，防止内存泄漏
    if (this.reminderCheckInterval !== 0) {
      clearInterval(this.reminderCheckInterval)
      this.reminderCheckInterval = 0
    }
  }

  // 启动定时检查日程提醒
  private startReminderCheck(): void {
    // 避免重复启动
    if (this.reminderCheckInterval !== 0) {
      return
    }

    // 每 10 秒检查一次
      this.reminderCheckInterval = setInterval(() => {
        this.checkReminders()
      }, 10000) as number

    // 立即检查一次，防止刚进入页面时错过提醒
    this.checkReminders()
  }

  // 核心提醒检查逻辑（前台轮询）
  private async checkReminders() {
    if (!this.events || this.events.length === 0) {
      return
    }

    const now: Date = new Date()
    const nowTime: number = now.getTime()

    for (let i: number = 0; i < this.events.length; i++) {
      const event: EventModel = this.events[i]

      // 只处理开启了提醒且还未提醒过的事件
      if (!event.reminder || event.reminderMinutes <= 0 || event.reminded) {
        continue
      }

      if (!event.date || !event.startTime) {
        continue
      }

      // 将日期 + 开始时间转换为具体时间点
      const dateParts: string[] = event.date.split('-')
      const timeParts: string[] = event.startTime.split(':')
      if (dateParts.length !== 3 || timeParts.length < 2) {
        continue
      }

      const year: number = parseInt(dateParts[0])
      const month: number = parseInt(dateParts[1]) - 1
      const day: number = parseInt(dateParts[2])
      const hour: number = parseInt(timeParts[0])
      const minute: number = parseInt(timeParts[1])

      if (isNaN(year) || isNaN(month) || isNaN(day) || isNaN(hour) || isNaN(minute)) {
        continue
      }

      const eventDateTime: Date = new Date(year, month, day, hour, minute, 0, 0)
      const eventTime: number = eventDateTime.getTime()
      const reminderTime: number = eventTime - event.reminderMinutes * 60 * 1000

      // 只在「应该提醒」且「未过事件开始时间」的时间段内触发
      if (nowTime >= reminderTime && nowTime < eventTime) {
        // 设置提醒文案并显示前台弹窗
        this.reminderMessage = `【${event.title}】将在${event.reminderMinutes}分钟后开始`
        this.showReminderAlert = true

  // 发送系统通知，实现应用外部提醒
  this.notificationManager.sendNotification(event)

        // 标记为已提醒，防止重复弹窗
        event.reminded = true
        // 同步到本地存储
  await this.dataManager.updateEvent(event)

        // 更新本地状态数组以触发 UI 刷新
        const index = this.events.findIndex(e => e.id === event.id)
        if (index !== -1) {
          const newEvents = [...this.events]
          newEvents[index] = event
          this.events = newEvents
        }

        // 一次只提醒一个事件，避免弹窗重叠
        break
      }
    }
  }

  // 加载事件数据
  async loadEvents() {
    this.events = await this.dataManager.loadEvents()
  }

  // 获取当前视图的标题
  getViewTitle(): string {
    const year = this.currentDate.getFullYear()
    const month = this.currentDate.getMonth() + 1
    const day = this.currentDate.getDate()

    switch (this.viewMode) {
      case ViewMode.MONTH:
        return `${year}年${month}月`
      case ViewMode.WEEK:
        return `${year}年 第${this.getWeekNumber()}周`
      case ViewMode.DAY:
        return `${year}年${month}月${day}日`
      default:
        return ''
    }
  }

  // 获取周数
  getWeekNumber(): number {
    const firstDay = new Date(this.currentDate.getFullYear(), 0, 1)
    const days = Math.floor((this.currentDate.getTime() - firstDay.getTime()) / (24 * 60 * 60 * 1000))
    return Math.ceil((days + firstDay.getDay() + 1) / 7)
  }

  // 切换到上一个时间段
  previousPeriod() {
    const newDate = new Date(this.currentDate)
    switch (this.viewMode) {
      case ViewMode.MONTH:
        newDate.setMonth(newDate.getMonth() - 1)
        break
      case ViewMode.WEEK:
        newDate.setDate(newDate.getDate() - 7)
        break
      case ViewMode.DAY:
        newDate.setDate(newDate.getDate() - 1)
        break
    }
    this.currentDate = newDate
    // 日视图下同时更新选中日期
    if (this.viewMode === ViewMode.DAY) {
      this.selectedDate = newDate
    }
  }

  // 切换到下一个时间段
  nextPeriod() {
    const newDate = new Date(this.currentDate)
    switch (this.viewMode) {
      case ViewMode.MONTH:
        newDate.setMonth(newDate.getMonth() + 1)
        break
      case ViewMode.WEEK:
        newDate.setDate(newDate.getDate() + 7)
        break
      case ViewMode.DAY:
        newDate.setDate(newDate.getDate() + 1)
        break
    }
    this.currentDate = newDate
    // 日视图下同时更新选中日期
    if (this.viewMode === ViewMode.DAY) {
      this.selectedDate = newDate
    }
  }

  // 回到今天
  goToToday() {
    this.currentDate = new Date()
    this.selectedDate = new Date()
  }

  // 获取指定日期的事件数量
  getEventsCountForDate(date: Date): number {
    const dateStr = DateUtil.formatDate(date)
    return this.events.filter(e => e.date === dateStr).length
  }

  // 获取选中日期的事件列表
  getSelectedDateEvents(): EventModel[] {
    const dateStr = DateUtil.formatDate(this.selectedDate)
    return this.events.filter(e => e.date === dateStr).sort((a, b) => {
      return a.startTime.localeCompare(b.startTime)
    })
  }

  // 打开添加事件对话框
  openAddEventDialog() {
    this.editingEvent = null
    this.dialogController = new CustomDialogController({
      builder: AddEventDialog({
        selectedDate: this.selectedDate,
        editingEvent: null,
        onSave: async (event: EventModel) => {
          // 1. 先保存事件到数据库
          await this.dataManager.addEvent(event)
          
          // 2. 如果开启了提醒，向系统注册提醒
          if (event.reminder) {
            await this.notificationManager.scheduleEventNotification(event)
            // 3. 关键：将系统返回的 reminderId 持久化到数据库
            await this.dataManager.updateEvent(event)
          }
          
          await this.loadEvents()
        }
      }),
      alignment: DialogAlignment.Center,
      autoCancel: true
    })
    this.dialogController.open()
  }

  // 打开编辑事件对话框
  openEditEventDialog(event: EventModel) {
    this.dialogController = new CustomDialogController({
      builder: AddEventDialog({
        selectedDate: this.selectedDate,
        editingEvent: event,
        onSave: async (updatedEvent: EventModel) => {
          // 1. 获取旧事件以获取reminderId
          const oldEvent = this.events.find(e => e.id === updatedEvent.id)
          
          // 2. 先取消旧的系统提醒（如果存在）
          if (oldEvent && oldEvent.reminderId > 0) {
            await this.notificationManager.cancelEventNotification(oldEvent.reminderId)
          }
          
          // 3. 更新事件到数据库
          await this.dataManager.updateEvent(updatedEvent)
          
          // 4. 如果开启了提醒，重新注册系统提醒
          if (updatedEvent.reminder) {
            await this.notificationManager.scheduleEventNotification(updatedEvent)
            // 5. 关键：将新的 reminderId 持久化到数据库
            await this.dataManager.updateEvent(updatedEvent)
          }
          
          await this.loadEvents()
        }
      }),
      alignment: DialogAlignment.Center,
      autoCancel: true
    })
    this.dialogController.open()
  }

  // 删除事件
  async deleteEvent(event: EventModel) {
    // 取消系统提醒
    if (event.reminderId > 0) {
      await this.notificationManager.cancelEventNotification(event.reminderId)
    }
    // 删除事件
    await this.dataManager.deleteEvent(event.id)
    await this.loadEvents()
  }

  // 导出日历事件
  async exportEvents() {
    try {
      console.info('📤 开始导出事件')
      const icsContent = ICalUtil.exportToICS(this.events)
      const fileName = `calendar_${DateUtil.formatDate(new Date())}.ics`
      const success = await this.fileManager.exportFile(icsContent, fileName)
      
      if (success) {
        promptAction.showToast({
          message: '导出成功！',
          duration: 2000
        })
      } else {
        promptAction.showToast({
          message: '导出取消',
          duration: 2000
        })
      }
    } catch (err) {
      console.error('❌ 导出失败:', err)
      promptAction.showToast({
        message: '导出失败',
        duration: 2000
      })
    }
  }

  // 导入日历事件
  async importEvents() {
    try {
      console.info('📥 开始导入事件')
      const content = await this.fileManager.importFile()
      
      console.info('📄 文件读取结果:', content ? `成功，长度: ${content.length}` : '失败或取消')
      
      if (!content) {
        promptAction.showToast({
          message: '导入取消或文件读取失败',
          duration: 2000
        })
        return
      }

      console.info('🔍 开始解析 iCalendar 内容...')
      const importedEvents = ICalUtil.importFromICS(content)
      console.info('📋 解析到', importedEvents.length, '个事件')
      
      if (importedEvents.length === 0) {
        promptAction.showToast({
          message: '文件中没有找到有效事件',
          duration: 2000
        })
        return
      }

      // 保存导入的事件
      for (const event of importedEvents) {
        await this.dataManager.addEvent(event)
      }

      await this.loadEvents()

      promptAction.showToast({
        message: `成功导入 ${importedEvents.length} 个事件！`,
        duration: 2000
      })
    } catch (err) {
      console.error('❌ 导入失败:', err)
      promptAction.showToast({
        message: '导入失败',
        duration: 2000
      })
    }
  }

  // 同步网络订阅
  async syncSubscriptions() {
    try {
      console.info('🔄 开始同步订阅')
      const subscriptions = this.subscriptionManager.getSubscriptions()
      
      if (subscriptions.length === 0) {
        promptAction.showToast({
          message: '没有订阅源，请先添加订阅',
          duration: 2000
        })
        return
      }

      promptAction.showToast({
        message: '正在同步订阅...',
        duration: 2000
      })

      const subscriptionEvents = await this.subscriptionManager.syncAllSubscriptions()
      console.info('📋 同步到', subscriptionEvents.length, '个事件')
      
      // 验证事件是否有订阅ID
      const withSubId = subscriptionEvents.filter(e => e.subscriptionId).length
      console.info('📋 其中有订阅ID的:', withSubId, '个')
      
      // 打印前3个事件的信息
      subscriptionEvents.slice(0, 3).forEach(e => {
        console.info(`  准备保存: ${e.title}, subscriptionId: ${e.subscriptionId}`)
      })

      // 保存订阅事件（可以添加标记区分订阅事件和本地事件）
      for (const event of subscriptionEvents) {
        await this.dataManager.addEvent(event)
      }

      await this.loadEvents()

      promptAction.showToast({
        message: `同步成功！新增 ${subscriptionEvents.length} 个事件`,
        duration: 2000
      })
    } catch (err) {
      console.error('❌ 同步失败:', err)
      promptAction.showToast({
        message: '同步失败',
        duration: 2000
      })
    }
  }

  // 管理订阅
  manageSubscriptions() {
    // 打开对话框时刷新订阅列表
    this.subscriptionList = this.subscriptionManager.getSubscriptions()
    this.showSubscriptionDialog = true
  }

  // 添加订阅
  addSubscription() {
    if (!this.subscriptionName.trim() || !this.subscriptionUrl.trim()) {
      promptAction.showToast({
        message: '请输入订阅名称和URL',
        duration: 2000
      })
      return
    }

    try {
      const id = this.subscriptionManager.addSubscription(this.subscriptionName, this.subscriptionUrl)
      console.info('✅ 添加订阅成功:', id)
      promptAction.showToast({
        message: '添加订阅成功',
        duration: 2000
      })
      // 清空输入
      this.subscriptionName = ''
      this.subscriptionUrl = ''
      // 刷新订阅列表
      this.subscriptionList = this.subscriptionManager.getSubscriptions()
    } catch (err) {
      console.error('❌ 添加订阅失败:', err)
      promptAction.showToast({
        message: '添加订阅失败',
        duration: 2000
      })
    }
  }

  // 清除所有订阅事件
  async clearAllSubscriptionEvents() {
    promptAction.showDialog({
      message: '确定要清除所有订阅事件吗？这将删除所有从订阅源导入的事件。',
      buttons: [
        { text: '取消', color: '#666666' },
        { text: '清除', color: '#FF0000' }
      ]
    }).then(async (data: promptAction.ShowDialogSuccessResponse) => {
      if (data.index === 1) {
        try {
          // 获取所有事件
          const allEvents = await this.dataManager.loadEvents()
          console.info('📊 总事件数:', allEvents.length)
          
          // 筛选出订阅事件
          const subscriptionEvents = allEvents.filter(e => e.subscriptionId)
          console.info('📊 订阅事件数:', subscriptionEvents.length)
          const count = subscriptionEvents.length
          
          // 删除所有订阅事件
          const remainingEvents = allEvents.filter(e => !e.subscriptionId)
          await this.dataManager.saveEvents(remainingEvents)
          
          // 重新加载
          await this.loadEvents()
          
          promptAction.showToast({
            message: `已清除 ${count} 个订阅事件`,
            duration: 2000
          })
        } catch (err) {
          console.error('❌ 清除订阅事件失败:', err)
          promptAction.showToast({
            message: '清除失败',
            duration: 2000
          })
        }
      }
    })
  }

  // 删除所有事件（危险操作）
  async clearAllEvents() {
    promptAction.showDialog({
      message: '⚠️ 警告：这将删除所有事件（包括手动添加和订阅导入的），无法恢复！确定要继续吗？',
      buttons: [
        { text: '取消', color: '#666666' },
        { text: '全部删除', color: '#FF0000' }
      ]
    }).then(async (data: promptAction.ShowDialogSuccessResponse) => {
      if (data.index === 1) {
        try {
          const allEvents = await this.dataManager.loadEvents()
          const count = allEvents.length
          
          // 删除所有事件
          await this.dataManager.saveEvents([])
          
          // 重新加载
          await this.loadEvents()
          
          promptAction.showToast({
            message: `已删除所有 ${count} 个事件`,
            duration: 2000
          })
        } catch (err) {
          console.error('❌ 删除失败:', err)
          promptAction.showToast({
            message: '删除失败',
            duration: 2000
          })
        }
      }
    })
  }



  build() {
    Column() {
      // 顶部导航栏
      this.TopBar()

      // 日历视图
      if (this.viewMode === ViewMode.MONTH) {
        this.MonthView()
      } else if (this.viewMode === ViewMode.WEEK) {
        this.WeekView()
      } else {
        this.DayView()
      }

      // 事件列表
      this.EventList()

      // 添加事件按钮
      Button() {
        Text('+')
          .fontSize(32)
          .fontColor(Color.White)
      }
      .width(56)
      .height(56)
      .borderRadius(28)
      .backgroundColor('#FF6B9D')
      .position({ x: '82%', y: '90%' })
      .onClick(() => this.openAddEventDialog())

      // 前台提醒弹窗（基于轮询）
      if (this.showReminderAlert) {
        Column() {
          Column() {
            // 闹钟图标
            Text('⏰')
              .fontSize(48)
              .margin({ bottom: 12 })

            // 标题
            Text('日程提醒')
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .margin({ bottom: 8 })

            // 内容
            Text(this.reminderMessage)
              .fontSize(16)
              .textAlign(TextAlign.Center)
              .margin({ bottom: 16 })

            // 确认按钮
            Button('我知道了')
              .width('100%')
              .height(40)
              .backgroundColor('#FF6B9D')
              .fontColor(Color.White)
              .onClick(() => {
                this.showReminderAlert = false
              })
          }
          .width('80%')
          .padding(20)
          .backgroundColor(Color.White)
          .borderRadius(12)

        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .backgroundColor('rgba(0,0,0,0.4)')
        .position({ x: 0, y: 0 })
      }

      // 订阅管理对话框
      if (this.showSubscriptionDialog) {
        Column() {
          Column() {
            Text('管理订阅')
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .margin({ bottom: 20 })

            // 添加订阅区域
            Column() {
              Text('添加新订阅')
                .fontSize(16)
                .fontWeight(FontWeight.Medium)
                .margin({ bottom: 10 })

              TextInput({ placeholder: '订阅名称（如：中国节假日）' })
                .onChange((value: string) => {
                  this.subscriptionName = value
                })
                .margin({ bottom: 10 })

              TextInput({ placeholder: 'iCalendar URL' })
                .onChange((value: string) => {
                  this.subscriptionUrl = value
                })
                .margin({ bottom: 10 })

              Button('添加订阅')
                .width('100%')
                .onClick(() => this.addSubscription())
            }
            .width('100%')
            .padding(15)
            .backgroundColor('#F5F5F5')
            .borderRadius(8)
            .margin({ bottom: 20 })

            // 现有订阅列表
            Text('已有订阅')
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .margin({ bottom: 10 })

            List() {
              ForEach(this.subscriptionList, (sub: SubscriptionInfo) => {
                ListItem() {
                  Row() {
                    Column() {
                      Text(sub.name)
                        .fontSize(14)
                        .fontWeight(FontWeight.Medium)
                      Text(sub.url)
                        .fontSize(12)
                        .fontColor('#666666')
                        .margin({ top: 4 })
                    }
                    .alignItems(HorizontalAlign.Start)
                    .layoutWeight(1)

                    Button('删除')
                      .fontSize(12)
                      .height(30)
                      .backgroundColor('#FF4444')
                      .onClick(async () => {
                        promptAction.showDialog({
                          message: '删除订阅将同时删除该订阅源的所有事件，确定要删除吗？',
                          buttons: [
                            { text: '取消', color: '#666666' },
                            { text: '删除', color: '#FF0000' }
                          ]
                        }).then(async (data: promptAction.ShowDialogSuccessResponse) => {
                          if (data.index === 1) {
                            // 先删除订阅源的所有事件
                            const deletedCount = await this.dataManager.deleteEventsBySubscription(sub.id)
                            // 再删除订阅源
                            this.subscriptionManager.deleteSubscription(sub.id)
                            // 刷新订阅列表
                            this.subscriptionList = this.subscriptionManager.getSubscriptions()
                            // 重新加载事件
                            await this.loadEvents()
                            promptAction.showToast({ 
                              message: `删除成功，已删除 ${deletedCount} 个事件` 
                            })
                          }
                        })
                      })
                  }
                  .width('100%')
                  .padding(10)
                  .backgroundColor(Color.White)
                  .borderRadius(4)
                  .margin({ bottom: 8 })
                }
              })
            }
            .height(200)
            .width('100%')

            // 清除所有订阅事件按钮
            Button('清除所有订阅事件')
              .width('100%')
              .margin({ top: 15 })
              .backgroundColor('#FFA500')
              .onClick(() => this.clearAllSubscriptionEvents())

            // 关闭按钮
            Button('关闭')
              .width('100%')
              .margin({ top: 10 })
              .onClick(() => {
                this.showSubscriptionDialog = false
              })
          }
          .width('85%')
          .padding(20)
          .backgroundColor(Color.White)
          .borderRadius(12)
        }
        .width('100%')
        .height('100%')
        .backgroundColor('rgba(0,0,0,0.5)')
        .justifyContent(FlexAlign.Center)
        .position({ x: 0, y: 0 })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.White)
  }

  // 顶部导航栏
  @Builder TopBar() {
    Column() {
      // 第一行：视图模式切换和通知按钮
      Row() {
        // 左侧：视图模式切换
        Row() {
          Text('月')
            .fontSize(14)
            .fontColor(this.viewMode === ViewMode.MONTH ? Color.White : '#333333')
            .padding({ left: 12, right: 12, top: 6, bottom: 6 })
            .backgroundColor(this.viewMode === ViewMode.MONTH ? '#FF6B9D' : Color.Transparent)
            .borderRadius(4)
            .onClick(() => this.viewMode = ViewMode.MONTH)

          Text('周')
            .fontSize(14)
            .fontColor(this.viewMode === ViewMode.WEEK ? Color.White : '#333333')
            .padding({ left: 12, right: 12, top: 6, bottom: 6 })
            .backgroundColor(this.viewMode === ViewMode.WEEK ? '#FF6B9D' : Color.Transparent)
            .borderRadius(4)
            .margin({ left: 8 })
            .onClick(() => this.viewMode = ViewMode.WEEK)

          Text('日')
            .fontSize(14)
            .fontColor(this.viewMode === ViewMode.DAY ? Color.White : '#333333')
            .padding({ left: 12, right: 12, top: 6, bottom: 6 })
            .backgroundColor(this.viewMode === ViewMode.DAY ? '#FF6B9D' : Color.Transparent)
            .borderRadius(4)
            .margin({ left: 8 })
            .onClick(() => this.viewMode = ViewMode.DAY)
        }

        Blank()

        // 菜单按钮
        Text('☰')
          .fontSize(20)
          .padding(6)
          .bindMenu([
            {
              value: '导出日历',
              action: () => this.exportEvents()
            },
            {
              value: '导入日历',
              action: () => this.importEvents()
            },
            {
              value: '管理订阅',
              action: () => this.manageSubscriptions()
            },
            {
              value: '同步订阅',
              action: () => this.syncSubscriptions()
            },
            {
              value: '删除所有事件',
              action: () => this.clearAllEvents()
            }
          ])

        // 通知权限按钮
        Text('🔔')
          .fontSize(18)
          .padding(6)
          .margin({ left: 8 })
          .onClick(async () => {
            const enabled = await this.notificationManager.isNotificationEnabled()
            if (enabled) {
              promptAction.showToast({ message: '通知权限已开启' })
            } else {
              const granted = await this.notificationManager.requestPermission()
              if (granted) {
                promptAction.showToast({ message: '通知权限已授予' })
              } else {
                promptAction.showToast({ message: '请在系统设置中开启通知权限' })
              }
            }
          })
      }
      .width('100%')
      .padding({ bottom: 8 })

      // 第二行：日期导航
      Row() {
        // 左侧：左箭头 + 日期 + 右箭头
        Row() {
          Text('<')
            .fontSize(18)
            .fontColor('#333333')
            .padding(6)
            .onClick(() => this.previousPeriod())

          Text(this.getViewTitle())
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .margin({ left: 4, right: 4 })

          Text('>')
            .fontSize(18)
            .fontColor('#333333')
            .padding(6)
            .onClick(() => this.nextPeriod())
        }

        Blank()

        // 右侧：今天按钮
        Button('今天')
          .fontSize(12)
          .height(28)
          .padding({ left: 8, right: 8 })
          .backgroundColor('#FF6B9D')
          .onClick(() => this.goToToday())
      }
      .width('100%')
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 10, bottom: 10 })
    .backgroundColor('#FFF5F8')
    .shadow({ radius: 4, color: '#10000000' })
  }

  // 月视图
  @Builder MonthView() {
    Column({ space: 0 }) {
    // 星期标题
    Row() {
      ForEach(['日', '一', '二', '三', '四', '五', '六'], (day: string) => {
        Text(day)
          .fontSize(14)
          .fontColor('#666666')
          .width(`${100 / 7}%`)
          .textAlign(TextAlign.Center)
      })
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
    .margin(0)
    .backgroundColor('#FFF5F8')

    // 日期网格（可滚动）
    Scroll() {
      Grid() {
        ForEach(DateUtil.getCalendarDays(
          this.currentDate.getFullYear(),
          this.currentDate.getMonth()
        ), (item: CalendarDay) => {
          GridItem() {
            this.buildDayCell(item.date, item.isCurrentMonth)
          }
        }, (item: CalendarDay) => item.date.getTime().toString())
      }
      .columnsTemplate('1fr 1fr 1fr 1fr 1fr 1fr 1fr')
      .columnsGap(0)
      .rowsGap(0)
      .width('100%')
      .padding(0)
      .margin(0)
      .backgroundColor(Color.White)
    }
    .width('100%')
    .layoutWeight(1)
    .align(Alignment.Top)
    .scrollable(ScrollDirection.Vertical)
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.None)
    .padding(0)
    .margin(0)
    }
    .margin({ top: 50 })
  }

  // 周视图
  @Builder WeekView() {
    Column() {
    // 星期标题
    Row() {
      ForEach(['日', '一', '二', '三', '四', '五', '六'], (day: string) => {
        Text(day)
          .fontSize(14)
          .fontColor('#666666')
          .width(`${100 / 7}%`)
          .textAlign(TextAlign.Center)
      })
    }
    .width('100%')
    .padding({ top: 12, bottom: 12 })
    .backgroundColor(Color.White)

    // 本周日期和日程
    Scroll() {
      Row() {
        ForEach(DateUtil.getWeekDays(this.currentDate), (date: Date) => {
          Column() {
            // 日期单元格
            this.buildDayCell(date, true)

            // 该日的日程列表
            Column() {
              ForEach(this.events.filter((e: EventModel) => e.date === DateUtil.formatDate(date))
                .sort((a: EventModel, b: EventModel) => a.startTime.localeCompare(b.startTime))
                .slice(0, 10), (event: EventModel) => {
                Column() {
                  Text(event.startTime)
                    .fontSize(10)
                    .fontColor('#999999')
                  Text(event.title)
                    .fontSize(11)
                    .fontColor('#333333')
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .margin({ top: 2 })
                }
                .width('100%')
                .padding(4)
                .backgroundColor('#FFF0F5')
                .borderRadius(4)
                .margin({ top: 4 })
                .onClick(() => {
                  this.selectedDate = date
                })
              })

              // 如果有更多日程，显示提示
              if (this.events.filter((e: EventModel) => e.date === DateUtil.formatDate(date)).length > 10) {
                Text(`+${this.events.filter((e: EventModel) => e.date === DateUtil.formatDate(date)).length - 10}`)
                  .fontSize(10)
                  .fontColor('#FF6B9D')
                  .margin({ top: 4 })
              }
            }
            .width('100%')
            .padding({ left: 2, right: 2, bottom: 4 })
          }
          .width(`${100 / 7}%`)
          .padding(2)
        })
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)
    }
    .width('100%')
    .layoutWeight(1)
    .scrollable(ScrollDirection.Vertical)
    .backgroundColor(Color.White)
    }
  }

  // 日视图
  @Builder DayView() {
    Column() {
    Text(DateUtil.formatDate(this.currentDate))
      .fontSize(20)
      .fontWeight(FontWeight.Bold)
      .margin({ top: 16, bottom: 8 })

    Row() {
      Text(LunarUtil.getLunarDateString(this.currentDate))
        .fontSize(14)
        .fontColor('#666666')
      
      // 显示节日标签
      if (LunarUtil.getSolarFestival(this.currentDate) || LunarUtil.getLunarFestival(this.currentDate)) {
        Text(LunarUtil.getSolarFestival(this.currentDate) || LunarUtil.getLunarFestival(this.currentDate))
          .fontSize(12)
          .fontColor('#FF6B6B')
          .backgroundColor('#FFE6E6')
          .padding({ left: 8, right: 8, top: 2, bottom: 2 })
          .borderRadius(4)
          .margin({ left: 8 })
      }
    }
    .margin({ bottom: 16 })
    }
    .width('100%')
    .backgroundColor(Color.White)
    .padding(16)
  }

  // 日期单元格
  @Builder buildDayCell(date: Date, isCurrentMonth: boolean) {
  Column() {
    Text(date.getDate().toString())
      .fontSize(16)
      .fontColor(
        DateUtil.isToday(date) ? Color.White :
          (date.getMonth() === this.currentDate.getMonth() && 
           date.getFullYear() === this.currentDate.getFullYear()) ? '#333333' : '#CCCCCC'
      )
      .fontWeight(DateUtil.isToday(date) ? FontWeight.Bold : FontWeight.Normal)

    // 显示节日或农历
    Text(LunarUtil.getFestivalOrLunar(date))
      .fontSize(10)
      .fontColor(
        DateUtil.isToday(date) ? Color.White :
          (LunarUtil.getSolarFestival(date) !== '' || LunarUtil.getLunarFestival(date) !== '') ? '#FF6B6B' :
          (date.getMonth() === this.currentDate.getMonth() && 
           date.getFullYear() === this.currentDate.getFullYear()) ? '#999999' : '#DDDDDD'
      )
      .fontWeight((LunarUtil.getSolarFestival(date) !== '' || LunarUtil.getLunarFestival(date) !== '') ? FontWeight.Medium : FontWeight.Normal)
      .margin({ top: 2 })

    // 事件指示点
    if (this.getEventsCountForDate(date) > 0) {
      Row() {
        Circle({ width: 4, height: 4 })
          .fill(DateUtil.isToday(date) ? Color.White : '#FF6B9D')
      }
      .margin({ top: 2 })
    }
  }
  .width('100%')
  .height(80)
  .padding(4)
  .justifyContent(FlexAlign.Center)
  .backgroundColor(
    DateUtil.isToday(date) ? '#FF6B9D' :
      DateUtil.isSameDay(date, this.selectedDate) ? '#FFE5EF' : Color.Transparent
  )
  .borderRadius(8)
  .onClick(() => {
    this.selectedDate = date
  })
  }  // 事件列表
  @Builder EventList() {
    Column() {
    Row() {
      Text(`${DateUtil.formatDate(this.selectedDate)} 的日程`)
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .layoutWeight(1)

      Text(`共${this.getSelectedDateEvents().length}项`)
        .fontSize(14)
        .fontColor('#666666')
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 12 })

    List({ space: 8 }) {
      ForEach(this.getSelectedDateEvents(), (event: EventModel) => {
        ListItem() {
          this.buildEventItem(event)
        }
      })
    }
    .width('100%')
    .layoutWeight(1)
    .padding({ left: 16, right: 16 })
    .scrollBar(BarState.Auto)
    }
    .width('100%')
    .height(400)
    .backgroundColor(Color.White)
    .margin({ top: 8 })
  }

  // 事件项
  @Builder buildEventItem(event: EventModel) {
  Row() {
    // 时间线
    Column() {
      Text(event.startTime)
        .fontSize(12)
        .fontColor('#666666')

      Text('|')
        .fontSize(12)
        .fontColor('#CCCCCC')
        .margin({ top: 2, bottom: 2 })

      Text(event.endTime)
        .fontSize(12)
        .fontColor('#666666')
    }
    .width(50)

    // 事件内容
    Column() {
      Row() {
        Text(event.title)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .layoutWeight(1)

        // 编辑按钮
        Text('✏️')
          .fontSize(16)
          .padding(4)
          .onClick(() => this.openEditEventDialog(event))

        // 删除按钮
        Text('🗑️')
          .fontSize(16)
          .padding(4)
          .margin({ left: 8 })
          .onClick(() => {
            promptAction.showDialog({
              message: '确定要删除此日程吗？',
              buttons: [
                { text: '取消', color: '#666666' },
                { text: '删除', color: '#FF0000' }
              ]
            }).then((data: promptAction.ShowDialogSuccessResponse) => {
              if (data.index === 1) {
                this.deleteEvent(event)
              }
            }).catch(() => {
              console.error('Dialog error')
            })
          })
      }
      .width('100%')

      // 位置信息
      if (event.location) {
        Text(`📍 ${event.location}`)
          .fontSize(12)
          .fontColor('#666666')
          .margin({ top: 4 })
      }

      // 描述信息
      if (event.description) {
        Text(event.description)
          .fontSize(12)
          .fontColor('#999999')
          .margin({ top: 4 })
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }

      // 提醒信息
      if (event.reminder) {
        Text(`⏰ 提前${event.reminderMinutes}分钟提醒`)
          .fontSize(12)
          .fontColor('#FF6B9D')
          .margin({ top: 4 })
      }
    }
    .layoutWeight(1)
    .alignItems(HorizontalAlign.Start)
    .margin({ left: 12 })
    }
    .width('100%')
    .padding(12)
    .backgroundColor(Color.White)
    .borderRadius(8)
    .border({ width: 1, color: '#F0F0F0' })
  }
}