import http from '@ohos.net.http'
import { BusinessError } from '@kit.BasicServicesKit'
import { EventModel } from '../model/EventModel'
import { ICalUtil } from '../utils/ICalUtil'
import preferences from '@ohos.data.preferences'
import { common } from '@kit.AbilityKit'

/**
 * 网络订阅信息
 */
export interface SubscriptionInfo {
  id: string
  name: string
  url: string
  lastUpdate: number
  enabled: boolean
}

/**
 * 网络订阅管理器
 * 支持订阅远程 iCalendar 日历
 */
export class SubscriptionManager {
  private static instance: SubscriptionManager
  private subscriptions: Map<string, SubscriptionInfo> = new Map()
  private preferences?: preferences.Preferences
  private context?: common.UIAbilityContext

  private constructor() {
  }

  static getInstance(): SubscriptionManager {
    if (!SubscriptionManager.instance) {
      SubscriptionManager.instance = new SubscriptionManager()
    }
    return SubscriptionManager.instance
  }

  /**
   * 初始化（需要在使用前调用）
   */
  async init(context: common.UIAbilityContext): Promise<void> {
    this.context = context
    this.preferences = await preferences.getPreferences(context, 'subscriptions')
    await this.loadSubscriptions()
  }

  /**
   * 添加订阅
   */
  addSubscription(name: string, url: string): string {
    const id = Date.now().toString(36) + Math.random().toString(36).substring(2)
    const subscription: SubscriptionInfo = {
      id: id,
      name: name,
      url: url,
      lastUpdate: 0,
      enabled: true
    }
    
    this.subscriptions.set(id, subscription)
    this.saveSubscriptions()
    
    console.info('✅ 添加订阅成功:', name, url)
    return id
  }

  /**
   * 删除订阅
   */
  deleteSubscription(id: string): boolean {
    const result = this.subscriptions.delete(id)
    if (result) {
      this.saveSubscriptions()
      console.info('✅ 删除订阅成功:', id)
    }
    return result
  }

  /**
   * 获取所有订阅
   */
  getSubscriptions(): SubscriptionInfo[] {
    return Array.from(this.subscriptions.values())
  }

  /**
   * 启用/禁用订阅
   */
  setSubscriptionEnabled(id: string, enabled: boolean): boolean {
    const subscription = this.subscriptions.get(id)
    if (subscription) {
      subscription.enabled = enabled
      this.saveSubscriptions()
      console.info(`✅ ${enabled ? '启用' : '禁用'}订阅:`, id)
      return true
    }
    return false
  }

  /**
   * 同步订阅（下载并解析日历数据）
   */
  async syncSubscription(id: string): Promise<EventModel[]> {
    const subscription = this.subscriptions.get(id)
    if (!subscription) {
      console.error('❌ 订阅不存在:', id)
      return []
    }

    if (!subscription.enabled) {
      console.warn('⚠️ 订阅已禁用:', subscription.name)
      return []
    }

    console.info('🔄 开始同步订阅:', subscription.name, subscription.url)

    try {
      // 创建 HTTP 请求
      const httpRequest = http.createHttp()
      console.info('📡 发起 HTTP 请求:', subscription.url)
      
      const response = await httpRequest.request(subscription.url, {
        method: http.RequestMethod.GET,
        connectTimeout: 30000,
        readTimeout: 30000,
        header: {
          'Content-Type': 'text/calendar'
        }
      })

      console.info('📥 HTTP 响应码:', response.responseCode)
      console.info('📥 HTTP 响应头:', JSON.stringify(response.header))

      if (response.responseCode !== 200) {
        console.error('❌ HTTP 请求失败:', response.responseCode)
        return []
      }

      const content = response.result as string
      console.info('✅ 下载完成，大小:', content.length, 'bytes')
      console.info('📄 内容前500字符:', content.substring(0, 500))

      // 解析 iCalendar 数据
      const events = ICalUtil.importFromICS(content)
      console.info('✅ 解析成功，事件数量:', events.length)

      // 给每个事件标记订阅源ID
      events.forEach(event => {
        event.subscriptionId = id
      })
      
      // 验证标记是否成功
      const markedCount = events.filter(e => e.subscriptionId === id).length
      console.info('✅ 标记订阅ID成功:', markedCount, '个事件, ID:', id)
      
      // 打印前3个事件的标记情况
      events.slice(0, 3).forEach(e => {
        console.info(`  事件: ${e.title}, subscriptionId: ${e.subscriptionId}`)
      })

      // 更新最后同步时间
      subscription.lastUpdate = Date.now()
      this.saveSubscriptions()

      // 销毁 HTTP 请求
      httpRequest.destroy()

      return events
    } catch (err) {
      const error = err as BusinessError
      console.error('❌ 同步订阅失败:', error.message, 'Code:', error.code)
      return []
    }
  }

  /**
   * 同步所有启用的订阅
   */
  async syncAllSubscriptions(): Promise<EventModel[]> {
    console.info('🔄 开始同步所有订阅')
    const allEvents: EventModel[] = []

    for (const subscription of this.subscriptions.values()) {
      if (subscription.enabled) {
        const events = await this.syncSubscription(subscription.id)
        allEvents.push(...events)
      }
    }

    console.info('✅ 所有订阅同步完成，总事件数:', allEvents.length)
    return allEvents
  }

  /**
   * 保存订阅列表到本地存储
   */
  private async saveSubscriptions(): Promise<void> {
    try {
      if (!this.preferences) {
        console.warn('⚠️ Preferences 未初始化')
        return
      }
      const data = Array.from(this.subscriptions.values())
      const jsonStr = JSON.stringify(data)
      await this.preferences.put('subscriptions', jsonStr)
      await this.preferences.flush()
      console.info('💾 保存订阅列表:', data.length, '个订阅')
    } catch (err) {
      console.error('❌ 保存订阅列表失败:', err)
    }
  }

  /**
   * 从本地存储加载订阅列表
   */
  private async loadSubscriptions(): Promise<void> {
    try {
      if (!this.preferences) {
        console.warn('⚠️ Preferences 未初始化')
        return
      }
      const jsonStr = await this.preferences.get('subscriptions', '[]') as string
      const data = JSON.parse(jsonStr) as SubscriptionInfo[]
      this.subscriptions.clear()
      data.forEach(sub => {
        this.subscriptions.set(sub.id, sub)
      })
      console.info('📖 加载订阅列表:', data.length, '个订阅')
    } catch (err) {
      console.error('❌ 加载订阅列表失败:', err)
    }
  }
}
