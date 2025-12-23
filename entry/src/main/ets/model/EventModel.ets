// 日程事件数据模型
export class EventModel {
  id: string = ''
  title: string = ''
  date: string = '' // 格式: YYYY-MM-DD
  startTime: string = '' // 格式: HH:mm
  endTime: string = '' // 格式: HH:mm
  description: string = ''
  location: string = ''
  reminder: boolean = false
  reminderMinutes: number = 15 // 提前提醒时间（分钟）
  reminderId: number = -1 // 系统提醒ID
  // 是否已经在应用内提醒过（用于前台轮询提醒，防止重复弹窗）
  reminded: boolean = false
  color: string = '#FF6B9D' // 事件颜色
  subscriptionId?: string // 订阅源ID（如果是订阅事件）

  constructor(
    title: string = '',
    date: string = '',
    startTime: string = '',
    endTime: string = '',
    description: string = '',
    location: string = '',
    reminder: boolean = false,
    reminderMinutes: number = 15,
    color: string = '#FF6B9D'
  ) {
    this.id = this.generateId()
    this.title = title
    this.date = date
    this.startTime = startTime
    this.endTime = endTime
    this.description = description
    this.location = location
    this.reminder = reminder
    this.reminderMinutes = reminderMinutes
    this.reminded = false
    this.color = color
  }

  private generateId(): string {
    return Date.now().toString() + Math.random().toString(36).substr(2, 9)
  }

  // 转换为JSON对象
  toJson(): Record<string, Object> {
    return {
      'id': this.id,
      'title': this.title,
      'date': this.date,
      'startTime': this.startTime,
      'endTime': this.endTime,
      'description': this.description,
      'location': this.location,
      'reminder': this.reminder,
      'reminderMinutes': this.reminderMinutes,
      'reminderId': this.reminderId,
      'reminded': this.reminded,
      'color': this.color,
      'subscriptionId': this.subscriptionId || ''
    }
  }

  // 从JSON对象创建
  static fromJson(json: Record<string, Object>): EventModel {
    const event = new EventModel()
    event.id = (json['id'] as string) || event.generateId()
    event.title = (json['title'] as string) || ''
    event.date = (json['date'] as string) || ''
    event.startTime = (json['startTime'] as string) || ''
    event.endTime = (json['endTime'] as string) || ''
    event.description = (json['description'] as string) || ''
    event.location = (json['location'] as string) || ''
    event.reminder = (json['reminder'] as boolean) || false
    event.reminderMinutes = (json['reminderMinutes'] as number) || 15
    event.reminderId = (json['reminderId'] as number) || -1
    event.reminded = (json['reminded'] as boolean) || false
    event.color = (json['color'] as string) || '#FF6B9D'
    event.subscriptionId = (json['subscriptionId'] as string) || undefined
    return event
  }
}
