// 日历日期项接口
export interface CalendarDay {
  day: number
  isCurrentMonth: boolean
  date: Date
}

// 日期工具类
export class DateUtil {
  // 格式化日期为 YYYY-MM-DD
  static formatDate(date: Date): string {
    const year = date.getFullYear()
    const month = String(date.getMonth() + 1).padStart(2, '0')
    const day = String(date.getDate()).padStart(2, '0')
    return `${year}-${month}-${day}`
  }

  // 格式化时间为 HH:mm
  static formatTime(date: Date): string {
    const hours = String(date.getHours()).padStart(2, '0')
    const minutes = String(date.getMinutes()).padStart(2, '0')
    return `${hours}:${minutes}`
  }

  // 获取月份第一天是星期几 (0-6, 0代表周日)
  static getFirstDayOfMonth(year: number, month: number): number {
    return new Date(year, month, 1).getDay()
  }

  // 获取月份天数
  static getDaysInMonth(year: number, month: number): number {
    return new Date(year, month + 1, 0).getDate()
  }

  // 获取某年某月的日历数组（包含上月和下月的日期）
  static getCalendarDays(year: number, month: number): CalendarDay[] {
    const firstDay = DateUtil.getFirstDayOfMonth(year, month)
    const daysInMonth = DateUtil.getDaysInMonth(year, month)
    
    // 计算上个月的年份和月份
    let prevYear = year
    let prevMonth = month - 1
    if (prevMonth < 0) {
      prevMonth = 11
      prevYear = year - 1
    }
    const daysInPrevMonth = DateUtil.getDaysInMonth(prevYear, prevMonth)

    const days: CalendarDay[] = []

    // 添加上个月的日期
    for (let i = firstDay - 1; i >= 0; i--) {
      const day = daysInPrevMonth - i
      const date = new Date(prevYear, prevMonth, day)
      const item: CalendarDay = { day: day, isCurrentMonth: false, date: date }
      days.push(item)
    }

    // 添加当前月的日期
    for (let day = 1; day <= daysInMonth; day++) {
      const date = new Date(year, month, day)
      const item: CalendarDay = { day: day, isCurrentMonth: true, date: date }
      days.push(item)
    }

    // 计算下个月的年份和月份
    let nextYear = year
    let nextMonth = month + 1
    if (nextMonth > 11) {
      nextMonth = 0
      nextYear = year + 1
    }
    
    // 添加下个月的日期，补齐到42天（6周）
    const remainingDays = 42 - days.length
    for (let day = 1; day <= remainingDays; day++) {
      const date = new Date(nextYear, nextMonth, day)
      const item: CalendarDay = { day: day, isCurrentMonth: false, date: date }
      days.push(item)
    }

    return days
  }

  // 获取某周的日期数组
  static getWeekDays(date: Date): Array<Date> {
    const dayOfWeek = date.getDay()
    const days: Array<Date> = []
    
    // 从周日开始
    for (let i = 0; i < 7; i++) {
      const d = new Date(date)
      d.setDate(date.getDate() - dayOfWeek + i)
      days.push(d)
    }
    
    return days
  }

  // 获取月份名称
  static getMonthName(month: number): string {
    const monthNames = ['一月', '二月', '三月', '四月', '五月', '六月',
      '七月', '八月', '九月', '十月', '十一月', '十二月']
    return monthNames[month]
  }

  // 获取星期名称
  static getWeekdayName(day: number): string {
    const weekdays = ['日', '一', '二', '三', '四', '五', '六']
    return weekdays[day]
  }

  // 判断是否是今天
  static isToday(date: Date): boolean {
    const today = new Date()
    return date.getDate() === today.getDate() &&
      date.getMonth() === today.getMonth() &&
      date.getFullYear() === today.getFullYear()
  }

  // 判断两个日期是否是同一天
  static isSameDay(date1: Date, date2: Date): boolean {
    return date1.getDate() === date2.getDate() &&
      date1.getMonth() === date2.getMonth() &&
      date1.getFullYear() === date2.getFullYear()
  }

  // 解析日期字符串 YYYY-MM-DD
  static parseDate(dateStr: string): Date {
    const parts = dateStr.split('-')
    return new Date(parseInt(parts[0]), parseInt(parts[1]) - 1, parseInt(parts[2]))
  }
}
