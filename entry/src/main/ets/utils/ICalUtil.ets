import { EventModel } from '../model/EventModel'

/**
 * iCalendar (ICS) 格式工具类
 * 支持事件的导入和导出
 */
export class ICalUtil {
  
  /**
   * 将事件列表导出为 iCalendar 格式字符串
   */
  static exportToICS(events: EventModel[]): string {
    const lines: string[] = []
    
    // iCalendar 文件头
    lines.push('BEGIN:VCALENDAR')
    lines.push('VERSION:2.0')
    lines.push('PRODID:-//Calendar App//HarmonyOS//CN')
    lines.push('CALSCALE:GREGORIAN')
    lines.push('METHOD:PUBLISH')
    
    // 遍历每个事件
    events.forEach((event: EventModel) => {
      lines.push('BEGIN:VEVENT')
      
      // UID: 唯一标识符
      lines.push(`UID:${event.id}@calendar.app`)
      
      // DTSTAMP: 创建时间戳
      const now = new Date()
      lines.push(`DTSTAMP:${ICalUtil.formatDateTime(now)}`)
      
      // DTSTART: 开始时间
      const startDateTime = ICalUtil.parseEventDateTime(event.date, event.startTime)
      lines.push(`DTSTART:${ICalUtil.formatDateTime(startDateTime)}`)
      
      // DTEND: 结束时间
      const endDateTime = ICalUtil.parseEventDateTime(event.date, event.endTime)
      lines.push(`DTEND:${ICalUtil.formatDateTime(endDateTime)}`)
      
      // SUMMARY: 事件标题
      lines.push(`SUMMARY:${ICalUtil.escapeText(event.title)}`)
      
      // DESCRIPTION: 事件描述
      if (event.description) {
        lines.push(`DESCRIPTION:${ICalUtil.escapeText(event.description)}`)
      }
      
      // LOCATION: 地点
      if (event.location) {
        lines.push(`LOCATION:${ICalUtil.escapeText(event.location)}`)
      }
      
      // 提醒设置
      if (event.reminder) {
        lines.push('BEGIN:VALARM')
        lines.push('ACTION:DISPLAY')
        lines.push(`DESCRIPTION:${ICalUtil.escapeText(event.title)}`)
        lines.push(`TRIGGER:-PT${event.reminderMinutes}M`) // 提前N分钟
        lines.push('END:VALARM')
      }
      
      lines.push('END:VEVENT')
    })
    
    lines.push('END:VCALENDAR')
    
    return lines.join('\r\n')
  }
  
  /**
   * 从 iCalendar 格式字符串导入事件列表
   */
  static importFromICS(icsContent: string): EventModel[] {
    const events: EventModel[] = []
    const lines = icsContent.split(/\r?\n/)
    
    let currentEvent: EventModel | null = null
    let inEvent = false
    let inAlarm = false
    
    lines.forEach((line: string) => {
      const trimmed = line.trim()
      
      if (trimmed === 'BEGIN:VEVENT') {
        inEvent = true
        currentEvent = new EventModel(
          ICalUtil.generateId(),
          '',
          '',
          '09:00',
          '10:00'
        )
      } else if (trimmed === 'END:VEVENT') {
        if (currentEvent && currentEvent.title) {
          events.push(currentEvent)
        }
        currentEvent = null
        inEvent = false
      } else if (trimmed === 'BEGIN:VALARM') {
        inAlarm = true
        if (currentEvent) {
          currentEvent.reminder = true
        }
      } else if (trimmed === 'END:VALARM') {
        inAlarm = false
      } else if (inEvent && currentEvent) {
        const colonIndex = trimmed.indexOf(':')
        if (colonIndex === -1) {
          return
        }
        const key = trimmed.substring(0, colonIndex)
        const value = trimmed.substring(colonIndex + 1)
        
        if (key.startsWith('SUMMARY')) {
          currentEvent.title = ICalUtil.unescapeText(value)
        } else if (key.startsWith('DESCRIPTION')) {
          currentEvent.description = ICalUtil.unescapeText(value)
        } else if (key.startsWith('LOCATION')) {
          currentEvent.location = ICalUtil.unescapeText(value)
        } else if (key.startsWith('DTSTART')) {
          const dateTime = ICalUtil.parseICalDateTime(value)
          if (dateTime) {
            currentEvent.date = ICalUtil.formatDate(dateTime)
            currentEvent.startTime = ICalUtil.formatTime(dateTime)
          }
        } else if (key.startsWith('DTEND')) {
          const dateTime = ICalUtil.parseICalDateTime(value)
          if (dateTime) {
            currentEvent.endTime = ICalUtil.formatTime(dateTime)
          }
        } else if (key.startsWith('TRIGGER') && inAlarm) {
          // 解析提醒时间 例如: -PT15M
          const match = value.match(/-?PT(\d+)M/)
          if (match) {
            currentEvent.reminderMinutes = parseInt(match[1])
          }
        }
      }
    })
    
    return events
  }
  
  /**
   * 生成唯一 ID
   */
  private static generateId(): string {
    return Date.now().toString(36) + Math.random().toString(36).substring(2)
  }
  
  /**
   * 格式化日期时间为 iCalendar 格式
   * 格式: 20231225T093000
   */
  private static formatDateTime(date: Date): string {
    const year = date.getFullYear()
    const month = String(date.getMonth() + 1).padStart(2, '0')
    const day = String(date.getDate()).padStart(2, '0')
    const hour = String(date.getHours()).padStart(2, '0')
    const minute = String(date.getMinutes()).padStart(2, '0')
    const second = String(date.getSeconds()).padStart(2, '0')
    return `${year}${month}${day}T${hour}${minute}${second}`
  }
  
  /**
   * 解析 iCalendar 日期时间格式
   * 格式: 20231225T093000 或 20231225T093000Z
   */
  private static parseICalDateTime(dateTimeStr: string): Date | null {
    // 移除时区标识
    const cleaned = dateTimeStr.replace(/Z$/, '').replace(/T/, '')
    
    if (cleaned.length < 8) {
      return null
    }
    
    const year = parseInt(cleaned.substring(0, 4))
    const month = parseInt(cleaned.substring(4, 6)) - 1
    const day = parseInt(cleaned.substring(6, 8))
    const hour = cleaned.length >= 10 ? parseInt(cleaned.substring(8, 10)) : 0
    const minute = cleaned.length >= 12 ? parseInt(cleaned.substring(10, 12)) : 0
    const second = cleaned.length >= 14 ? parseInt(cleaned.substring(12, 14)) : 0
    
    return new Date(year, month, day, hour, minute, second)
  }
  
  /**
   * 解析事件日期和时间
   */
  private static parseEventDateTime(date: string, time: string): Date {
    const dateParts = date.split('-').map(Number)
    const timeParts = time.split(':').map(Number)
    return new Date(dateParts[0], dateParts[1] - 1, dateParts[2], timeParts[0], timeParts[1])
  }
  
  /**
   * 格式化日期
   */
  private static formatDate(date: Date): string {
    const year = date.getFullYear()
    const month = String(date.getMonth() + 1).padStart(2, '0')
    const day = String(date.getDate()).padStart(2, '0')
    return `${year}-${month}-${day}`
  }
  
  /**
   * 格式化时间
   */
  private static formatTime(date: Date): string {
    const hour = String(date.getHours()).padStart(2, '0')
    const minute = String(date.getMinutes()).padStart(2, '0')
    return `${hour}:${minute}`
  }
  
  /**
   * 转义特殊字符
   */
  private static escapeText(text: string): string {
    return text
      .replace(/\\/g, '\\\\')
      .replace(/;/g, '\\;')
      .replace(/,/g, '\\,')
      .replace(/\n/g, '\\n')
  }
  
  /**
   * 反转义特殊字符
   */
  private static unescapeText(text: string): string {
    return text
      .replace(/\\n/g, '\n')
      .replace(/\\,/g, ',')
      .replace(/\\;/g, ';')
      .replace(/\\\\/g, '\\')
  }
}
