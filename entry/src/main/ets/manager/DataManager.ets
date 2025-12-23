import preferences from '@ohos.data.preferences'
import { EventModel } from '../model/EventModel'

// 数据存储管理类
export class DataManager {
  private static instance: DataManager
  private preferences: preferences.Preferences | null = null
  private readonly STORE_NAME = 'CalendarData'
  private readonly EVENTS_KEY = 'events'

  private constructor() {}

  static getInstance(): DataManager {
    if (!DataManager.instance) {
      DataManager.instance = new DataManager()
    }
    return DataManager.instance
  }

  // 初始化数据存储
  async init(context: Context): Promise<void> {
    try {
      this.preferences = await preferences.getPreferences(context, this.STORE_NAME)
      console.info('DataManager initialized successfully')
    } catch (err) {
      console.error('Failed to initialize DataManager:', JSON.stringify(err))
    }
  }

  // 保存事件列表
  async saveEvents(events: EventModel[]): Promise<boolean> {
    if (!this.preferences) {
      console.error('Preferences not initialized')
      return false
    }

    try {
      const eventsJson = events.map(event => event.toJson())
      await this.preferences.put(this.EVENTS_KEY, JSON.stringify(eventsJson))
      await this.preferences.flush()
      console.info('Events saved successfully')
      return true
    } catch (err) {
      console.error('Failed to save events:', JSON.stringify(err))
      return false
    }
  }

  // 加载事件列表
  async loadEvents(): Promise<EventModel[]> {
    if (!this.preferences) {
      console.error('Preferences not initialized')
      return []
    }

    try {
      const eventsStr = await this.preferences.get(this.EVENTS_KEY, '[]') as string
      const eventsJson: Object[] = JSON.parse(eventsStr) as Object[]
      const events = eventsJson.map((json: Object) => EventModel.fromJson(json as Record<string, Object>))
      console.info(`Loaded ${events.length} events`)
      return events
    } catch (err) {
      console.error('Failed to load events:', JSON.stringify(err))
      return []
    }
  }

  // 添加事件
  async addEvent(event: EventModel): Promise<boolean> {
    const events = await this.loadEvents()
    events.push(event)
    return await this.saveEvents(events)
  }

  // 更新事件
  async updateEvent(event: EventModel): Promise<boolean> {
    const events = await this.loadEvents()
    const index = events.findIndex(e => e.id === event.id)
    if (index !== -1) {
      events[index] = event
      return await this.saveEvents(events)
    }
    return false
  }

  // 删除事件
  async deleteEvent(eventId: string): Promise<boolean> {
    const events = await this.loadEvents()
    const filteredEvents = events.filter(e => e.id !== eventId)
    return await this.saveEvents(filteredEvents)
  }

  // 删除订阅源的所有事件
  async deleteEventsBySubscription(subscriptionId: string): Promise<number> {
    const events = await this.loadEvents()
    console.info(`📊 总事件数: ${events.length}`)
    
    // 统计有订阅ID的事件
    const eventsWithSubId = events.filter(e => e.subscriptionId)
    console.info(`📊 有订阅ID的事件: ${eventsWithSubId.length}`)
    
    // 查找匹配的事件
    const matchingEvents = events.filter(e => e.subscriptionId === subscriptionId)
    console.info(`📊 匹配订阅ID ${subscriptionId} 的事件: ${matchingEvents.length}`)
    
    const beforeCount = events.length
    const filteredEvents = events.filter(e => e.subscriptionId !== subscriptionId)
    const deletedCount = beforeCount - filteredEvents.length
    await this.saveEvents(filteredEvents)
    console.info(`✅ 删除订阅 ${subscriptionId} 的 ${deletedCount} 个事件`)
    return deletedCount
  }

  // 获取指定日期的事件
  async getEventsByDate(date: string): Promise<EventModel[]> {
    const events = await this.loadEvents()
    return events.filter(e => e.date === date)
  }

  // 获取指定日期范围的事件
  async getEventsByDateRange(startDate: string, endDate: string): Promise<EventModel[]> {
    const events = await this.loadEvents()
    return events.filter(e => e.date >= startDate && e.date <= endDate)
  }

  // 清除所有数据
  async clearAllData(): Promise<boolean> {
    if (!this.preferences) {
      console.error('Preferences not initialized')
      return false
    }

    try {
      await this.preferences.clear()
      await this.preferences.flush()
      console.info('All data cleared')
      return true
    } catch (err) {
      console.error('Failed to clear data:', JSON.stringify(err))
      return false
    }
  }
}
