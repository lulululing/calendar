import { notificationManager } from '@kit.NotificationKit'
import { EventModel } from '../model/EventModel'
import { wantAgent, WantAgent } from '@kit.AbilityKit'
import { BusinessError } from '@kit.BasicServicesKit'
import reminderAgentManager from '@ohos.reminderAgentManager'

// 通知管理器
export class NotificationManager {
  private static instance: NotificationManager
  private timers: Map<string, number> = new Map() // 存储定时器ID

  private constructor() {}

  static getInstance(): NotificationManager {
    if (!NotificationManager.instance) {
      NotificationManager.instance = new NotificationManager()
    }
    return NotificationManager.instance
  }

  // 请求通知权限
  async requestPermission(): Promise<boolean> {
    try {
      console.info('🔔 Requesting notification permission...')
      await notificationManager.requestEnableNotification()
      console.info('✅ Notification permission granted!')
      return true
    } catch (err) {
      const error = err as BusinessError
      console.error('❌ Failed to request notification permission:', error.message, 'Code:', error.code)
      return false
    }
  }

  // 检查是否有通知权限
  async isNotificationEnabled(): Promise<boolean> {
    try {
      const isEnabled = await notificationManager.isNotificationEnabled()
      return isEnabled
    } catch (err) {
      const error = err as BusinessError
      console.error('Failed to check notification status:', error.message)
      return false
    }
  }

  // 为日程创建通知（使用系统代理接口）
  async scheduleEventNotification(event: EventModel): Promise<void> {
    if (!event.reminder) {
      console.info('⚠️ Reminder is disabled for this event')
      return
    }

    console.info('========== SCHEDULE NOTIFICATION START ==========')
    console.info(`📅 Event ID: ${event.id}`)
    console.info(`📝 Event Title: ${event.title}`)
    console.info(`⏰ Event Time: ${event.startTime} - ${event.endTime}`)
    console.info(`⏱️ Reminder: ${event.reminderMinutes} minutes before`)

    try {
      // 检查权限
      const hasPermission = await this.isNotificationEnabled()
      if (!hasPermission) {
        console.warn('⚠️ 通知权限未授予，正在请求...')
        const granted = await this.requestPermission()
        if (!granted) {
          console.error('❌ 用户拒绝通知权限')
          return
        }
      }

      const eventDateTime = this.parseEventDateTime(event.date, event.startTime)
      
      // 1. 直接调用系统代理接口
      const reminderId = await this.publishSystemReminder(event, eventDateTime)
      
      // 2. 将系统生成的 ID 存回 event（内存中）
      event.reminderId = reminderId
      console.info(`✅ 系统代理提醒已注册，ID: ${reminderId}`)
      console.info(`⚠️ 重要：调用方需要调用 DataManager.updateEvent() 将 reminderId 持久化到数据库`)
      console.info('========== SCHEDULE NOTIFICATION END ==========')

    } catch (err) {
      const error = err as BusinessError
      console.error('❌ 设置系统提醒失败:', error.message, error.code)
    }
  }

  // 完善后的系统提醒代理发布（单次提醒）
  private async publishSystemReminder(event: EventModel, eventDateTime: Date): Promise<number> {
    const reminderTime = new Date(eventDateTime.getTime() - event.reminderMinutes * 60 * 1000)
    
    if (reminderTime.getTime() <= Date.now()) {
      throw new Error('提醒时间已过，无法设置')
    }
    
    console.info(`📅 设置提醒时间: ${reminderTime.getFullYear()}-${reminderTime.getMonth() + 1}-${reminderTime.getDate()} ${reminderTime.getHours()}:${reminderTime.getMinutes()}`)

    const reminderRequest: reminderAgentManager.ReminderRequestCalendar = {
      reminderType: reminderAgentManager.ReminderType.REMINDER_TYPE_CALENDAR,
      dateTime: {
        year: reminderTime.getFullYear(),
        month: reminderTime.getMonth() + 1,
        day: reminderTime.getDate(),
        hour: reminderTime.getHours(),
        minute: reminderTime.getMinutes()
      },
      title: '📅 日程提醒',
      content: event.title,
      slotType: notificationManager.SlotType.SOCIAL_COMMUNICATION
    }

    const reminderId = await reminderAgentManager.publishReminder(reminderRequest)
    console.info(`✅ 系统提醒已发布，ID: ${reminderId}`)
    return reminderId
  }

  // 立即发送通知（给定时检查用）
  async sendImmediateNotification(event: EventModel): Promise<void> {
    try {
      const notificationId = parseInt(event.id.substring(0, 8), 16)

      console.info('⏰ 立即发送提醒通知...')
      console.info(`Event: ${event.title}, Time: ${event.startTime} - ${event.endTime}`)

      const notificationRequest: notificationManager.NotificationRequest = {
        id: notificationId,
        content: {
          notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
          normal: {
            title: '📅 日程提醒',
            text: event.title,
            additionalText: `时间: ${event.startTime} - ${event.endTime}`
          }
        },
      }

      await notificationManager.publish(notificationRequest)
      console.info('✅ 提醒通知已发送!')

    } catch (err) {
      const error = err as BusinessError
      console.error('❌ 发送提醒失败:', error.message, 'Code:', error.code)
    }
  }

  // 发送通知
  public async sendNotification(event: EventModel): Promise<void> {
    return this.sendImmediateNotification(event)
  }

  // 取消日程通知（取消系统提醒）
  async cancelEventNotification(reminderId: number): Promise<void> {
    if (reminderId <= 0) {
      console.warn('⚠️ 无效的reminderId，无法取消提醒')
      return
    }
    
    try {
      await reminderAgentManager.cancelReminder(reminderId)
      console.info(`✅ 系统提醒已取消，ID: ${reminderId}`)
    } catch (err) {
      const error = err as BusinessError
      console.error('❌ 取消提醒失败:', error.message, 'Code:', error.code)
    }
  }

  // 取消所有通知
  async cancelAllNotifications(): Promise<void> {
    try {
      await reminderAgentManager.cancelAllReminders()
      console.info('All system reminders cancelled')
    } catch (err) {
      const error = err as BusinessError
      console.error('Failed to cancel all reminders:', error.message)
    }
  }

  // 解析日期时间
  private parseEventDateTime(date: string, time: string): Date {
    const dateParts: number[] = date.split('-').map(Number)
    const timeParts: number[] = time.split(':').map(Number)
    const year: number = dateParts[0]
    const month: number = dateParts[1]
    const day: number = dateParts[2]
    const hour: number = timeParts[0]
    const minute: number = timeParts[1]
    return new Date(year, month - 1, day, hour, minute)
  }

  // 创建WantAgent用于点击通知时打开应用
  private async createWantAgent(): Promise<WantAgent> {
    const wantAgentInfo: wantAgent.WantAgentInfo = {
      wants: [
        {
          bundleName: 'com.example.calendar',
          abilityName: 'EntryAbility'
        }
      ],
      requestCode: 0,
      operationType: wantAgent.OperationType.START_ABILITY,
      wantAgentFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG]
    }

    try {
      const agent = await wantAgent.getWantAgent(wantAgentInfo)
      return agent
    } catch (err) {
      const error = err as BusinessError
      console.error('Failed to create want agent:', error.message)
      throw new Error(`Failed to create want agent: ${error.message}`)
    }
  }
}
