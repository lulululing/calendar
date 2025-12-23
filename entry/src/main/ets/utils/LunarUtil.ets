export interface LunarInfo {
  year: number
  month: number
  day: number
  isLeap: boolean
  yearStr: string
  monthStr: string
  dayStr: string
  zodiac: string
}

export class LunarUtil {
  private static lunarInfo: number[] = [
    0x04bd8, 0x04ae0, 0x0a570, 0x054d5, 0x0d260, 0x0d950, 0x16554, 0x056a0, 0x09ad0, 0x055d2,
    0x04ae0, 0x0a5b6, 0x0a4d0, 0x0d250, 0x1d255, 0x0b540, 0x0d6a0, 0x0ada2, 0x095b0, 0x14977,
    0x04970, 0x0a4b0, 0x0b4b5, 0x06a50, 0x06d40, 0x1ab54, 0x02b60, 0x09570, 0x052f2, 0x04970,
    0x06566, 0x0d4a0, 0x0ea50, 0x06e95, 0x05ad0, 0x02b60, 0x186e3, 0x092e0, 0x1c8d7, 0x0c950,
    0x0d4a0, 0x1d8a6, 0x0b550, 0x056a0, 0x1a5b4, 0x025d0, 0x092d0, 0x0d2b2, 0x0a950, 0x0b557,
    0x06ca0, 0x0b550, 0x15355, 0x04da0, 0x0a5d0, 0x14573, 0x052d0, 0x0a9a8, 0x0e950, 0x06aa0,
    0x0aea6, 0x0ab50, 0x04b60, 0x0aae4, 0x0a570, 0x05260, 0x0f263, 0x0d950, 0x05b57, 0x056a0,
    0x096d0, 0x04dd5, 0x04ad0, 0x0a4d0, 0x0d4d4, 0x0d250, 0x0d558, 0x0b540, 0x0b5a0, 0x195a6,
    0x095b0, 0x049b0, 0x0a974, 0x0a4b0, 0x0b27a, 0x06a50, 0x06d40, 0x0af46, 0x0ab60, 0x09570,
    0x04af5, 0x04970, 0x064b0, 0x074a3, 0x0ea50, 0x06b58, 0x055c0, 0x0ab60, 0x096d5, 0x092e0,
    0x0c960, 0x0d954, 0x0d4a0, 0x0da50, 0x07552, 0x056a0, 0x0abb7, 0x025d0, 0x092d0, 0x0cab5,
    0x0a950, 0x0b4a0, 0x0baa4, 0x0ad50, 0x055d9, 0x04ba0, 0x0a5b0, 0x15176, 0x052b0, 0x0a930,
    0x07954, 0x06aa0, 0x0ad50, 0x05b52, 0x04b60, 0x0a6e6, 0x0a4e0, 0x0d260, 0x0ea65, 0x0d530,
    0x05aa0, 0x076a3, 0x096d0, 0x04bd7, 0x04ad0, 0x0a4d0, 0x1d0b6, 0x0d250, 0x0d520, 0x0dd45,
    0x0b5a0, 0x056d0, 0x055b2, 0x049b0, 0x0a577, 0x0a4b0, 0x0aa50, 0x1b255, 0x06d20, 0x0ada0,
    0x14b63, 0x09370, 0x049f8, 0x04970, 0x064b0, 0x168a6, 0x0ea50, 0x06b20, 0x1a6c4, 0x0aae0,
    0x0a2e0, 0x0d2e3, 0x0c960, 0x0d557, 0x0d4a0, 0x0da50, 0x05d55, 0x056a0, 0x0a6d0, 0x055d4,
    0x052d0, 0x0a9b8, 0x0a950, 0x0b4a0, 0x0b6a6, 0x0ad50, 0x055a0, 0x0aba4, 0x0a5b0, 0x052b0,
    0x0b273, 0x06930, 0x07337, 0x06aa0, 0x0ad50, 0x14b55, 0x04b60, 0x0a570, 0x054e4, 0x0d160,
    0x0e968, 0x0d520, 0x0daa0, 0x16aa6, 0x056d0, 0x04ae0, 0x0a9d4, 0x0a2d0, 0x0d150, 0x0f252,
    0x0d520
  ]

  private static tiangan: string[] = ['甲', '乙', '丙', '丁', '戊', '己', '庚', '辛', '壬', '癸']
  private static dizhi: string[] = ['子', '丑', '寅', '卯', '辰', '巳', '午', '未', '申', '酉', '戌', '亥']
  private static shengxiao: string[] = ['鼠', '牛', '虎', '兔', '龙', '蛇', '马', '羊', '猴', '鸡', '狗', '猪']
  private static lunarMonths: string[] = ['正', '二', '三', '四', '五', '六', '七', '八', '九', '十', '冬', '腊']
  private static lunarDays: string[] = ['初一', '初二', '初三', '初四', '初五', '初六', '初七', '初八', '初九', '初十', '十一', '十二', '十三', '十四', '十五', '十六', '十七', '十八', '十九', '二十', '廿一', '廿二', '廿三', '廿四', '廿五', '廿六', '廿七', '廿八', '廿九', '三十']

  // 阳历节日 (月-日: 节日名称)
  private static solarFestivals: Map<string, string> = new Map([
    ['1-1', '元旦'],
    ['3-8', '妇女节'],
    ['3-12', '植树节'],
    ['5-1', '劳动节'],
    ['5-4', '青年节'],
    ['6-1', '儿童节'],
    ['7-1', '建党节'],
    ['8-1', '建军节'],
    ['9-10', '教师节'],
    ['10-1', '国庆节'],
    ['12-25', '圣诞节']
  ])

  // 农历节日 (月-日: 节日名称)
  private static lunarFestivals: Map<string, string> = new Map([
    ['1-1', '春节'],
    ['1-15', '元宵节'],
    ['2-2', '龙抬头'],
    ['5-5', '端午节'],
    ['7-7', '七夕节'],
    ['8-15', '中秋节'],
    ['9-9', '重阳节'],
    ['12-8', '腊八节']
  ])

  private static getLeapMonth(year: number): number {
    if (year < 1900 || year > 2100) {
      return 0
    }
    return LunarUtil.lunarInfo[year - 1900] & 0xf
  }

  private static getLunarYearDays(year: number): number {
    if (year < 1900 || year > 2100) {
      return 0
    }
    let sum = 348
    const info = LunarUtil.lunarInfo[year - 1900]
    for (let i = 0x8000; i > 0x8; i >>= 1) {
      if (info & i) {
        sum++
      }
    }
    return sum + LunarUtil.getLeapMonthDays(year)
  }

  private static getLeapMonthDays(year: number): number {
    if (LunarUtil.getLeapMonth(year) === 0) {
      return 0
    }
    const info = LunarUtil.lunarInfo[year - 1900]
    return (info & 0x10000) ? 30 : 29
  }

  private static getLunarMonthDays(year: number, month: number): number {
    if (year < 1900 || year > 2100 || month < 1 || month > 12) {
      return 0
    }
    const info = LunarUtil.lunarInfo[year - 1900]
    return (info & (0x10000 >> month)) ? 30 : 29
  }

  static toLunar(date: Date): LunarInfo {
    const year = date.getFullYear()
    const month = date.getMonth()
    const day = date.getDate()

    if (year < 1900 || year > 2100) {
      return {
        year: year,
        month: 1,
        day: 1,
        isLeap: false,
        yearStr: '',
        monthStr: '正月',
        dayStr: '初一',
        zodiac: ''
      }
    }

    const baseDate = new Date(1900, 0, 31)
    const offset = Math.floor((date.getTime() - baseDate.getTime()) / 86400000)

    let lunarYear = 1900
    let lunarMonth = 1
    let lunarDay = 1
    let isLeap = false
    let daysLeft = offset

    let yearDays = 0
    for (let y = 1900; y <= 2100 && daysLeft > 0; y++) {
      yearDays = LunarUtil.getLunarYearDays(y)
      if (daysLeft < yearDays) {
        lunarYear = y
        break
      }
      daysLeft -= yearDays
    }

    const leapMonth = LunarUtil.getLeapMonth(lunarYear)
    
    for (let m = 1; m <= 12; m++) {
      // 正常月份的天数
      let monthDays = LunarUtil.getLunarMonthDays(lunarYear, m)
      
      if (daysLeft < monthDays) {
        lunarMonth = m
        lunarDay = daysLeft + 1
        break
      }
      daysLeft -= monthDays
      
      // 如果有闰月，处理闰月
      if (leapMonth > 0 && m === leapMonth) {
        monthDays = LunarUtil.getLeapMonthDays(lunarYear)
        if (daysLeft < monthDays) {
          lunarMonth = m
          lunarDay = daysLeft + 1
          isLeap = true
          break
        }
        daysLeft -= monthDays
      }
    }

    const ganIndex = (lunarYear - 4) % 10
    const zhiIndex = (lunarYear - 4) % 12
    const yearStr = LunarUtil.tiangan[ganIndex] + LunarUtil.dizhi[zhiIndex]
    const monthStr = (isLeap ? '闰' : '') + LunarUtil.lunarMonths[lunarMonth - 1] + '月'
    const dayStr = LunarUtil.lunarDays[lunarDay - 1]
    const zodiac = LunarUtil.shengxiao[zhiIndex]

    return {
      year: lunarYear,
      month: lunarMonth,
      day: lunarDay,
      isLeap: isLeap,
      yearStr: yearStr,
      monthStr: monthStr,
      dayStr: dayStr,
      zodiac: zodiac
    }
  }

  static getLunarDayString(date: Date): string {
    const lunar = LunarUtil.toLunar(date)
    if (lunar.day === 1) {
      return lunar.monthStr
    }
    return lunar.dayStr
  }

  static getLunarDateString(date: Date): string {
    const lunar = LunarUtil.toLunar(date)
    return `${lunar.yearStr}年${lunar.monthStr}${lunar.dayStr}`
  }

  // 获取阳历节日
  static getSolarFestival(date: Date): string {
    const month = date.getMonth() + 1
    const day = date.getDate()
    const key = `${month}-${day}`
    return LunarUtil.solarFestivals.get(key) || ''
  }

  // 获取农历节日（包括除夕）
  static getLunarFestival(date: Date): string {
    const lunar = LunarUtil.toLunar(date)
    
    // 检查是否为除夕（农历年最后一天）
    const nextDay = new Date(date.getTime() + 86400000)
    const nextLunar = LunarUtil.toLunar(nextDay)
    if (nextLunar.month === 1 && nextLunar.day === 1) {
      return '除夕'
    }
    
    const key = `${lunar.month}-${lunar.day}`
    return LunarUtil.lunarFestivals.get(key) || ''
  }

  // 获取节日（优先显示节日，其次显示农历）
  static getFestivalOrLunar(date: Date): string {
    // 先检查阳历节日
    const solarFestival = LunarUtil.getSolarFestival(date)
    if (solarFestival) {
      return solarFestival
    }
    
    // 再检查农历节日
    const lunarFestival = LunarUtil.getLunarFestival(date)
    if (lunarFestival) {
      return lunarFestival
    }
    
    // 没有节日则返回农历日期
    return LunarUtil.getLunarDayString(date)
  }
}
