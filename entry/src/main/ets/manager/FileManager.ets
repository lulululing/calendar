import fs from '@ohos.file.fs'
import picker from '@ohos.file.picker'
import { BusinessError } from '@kit.BasicServicesKit'

/**
 * 文件管理器
 * 负责文件的导入和导出操作
 */
export class FileManager {
  private static instance: FileManager

  private constructor() {}

  static getInstance(): FileManager {
    if (!FileManager.instance) {
      FileManager.instance = new FileManager()
    }
    return FileManager.instance
  }

  /**
   * 导出文件
   * @param content 文件内容
   * @param fileName 文件名
   */
  async exportFile(content: string, fileName: string): Promise<boolean> {
    try {
      console.info('📤 开始导出文件:', fileName)
      console.info('📝 内容长度:', content.length, 'bytes')
      console.info('📝 内容预览:', content.substring(0, 200))
      
      // 创建文档保存选择器
      const documentSaveOptions = new picker.DocumentSaveOptions()
      documentSaveOptions.newFileNames = [fileName]
      
      console.info('🔍 打开文件保存对话框...')
      const documentPicker = new picker.DocumentViewPicker()
      const uris = await documentPicker.save(documentSaveOptions)
      
      console.info('📋 保存结果:', uris)
      
      if (!uris || uris.length === 0) {
        console.warn('⚠️ 用户取消保存')
        return false
      }
      
      const uri = uris[0]
      console.info('📁 保存路径:', uri)
      
      // 打开文件并写入内容
      console.info('🔓 正在打开文件写入...')
      const file = fs.openSync(uri, fs.OpenMode.WRITE_ONLY | fs.OpenMode.CREATE)
      console.info('✅ 文件已打开，fd:', file.fd)
      
      console.info('✍️ 正在写入内容...')
      const writeLen = fs.writeSync(file.fd, content)
      console.info('✅ 写入完成，写入字节数:', writeLen)
      
      fs.closeSync(file)
      
      console.info('✅ 文件导出成功')
      return true
    } catch (err) {
      const error = err as BusinessError
      console.error('❌ 导出文件失败:', error.message, 'Code:', error.code)
      return false
    }
  }

  /**
   * 导入文件
   * @returns 文件内容
   */
  async importFile(): Promise<string | null> {
    try {
      console.info('📥 开始导入文件')
      
      // 创建文档选择器
      const documentSelectOptions = new picker.DocumentSelectOptions()
      documentSelectOptions.maxSelectNumber = 1
      
      console.info('🔍 打开文件选择器...')
      const documentPicker = new picker.DocumentViewPicker()
      
      let uris: Array<string>
      try {
        uris = await documentPicker.select(documentSelectOptions)
      } catch (selectErr) {
        const selectError = selectErr as BusinessError
        console.error('❌ 文件选择失败:', selectError.message, 'Code:', selectError.code)
        return null
      }
      
      console.info('📋 选择结果:', uris)
      
      if (!uris || uris.length === 0) {
        console.warn('⚠️ 用户取消选择或未选择文件')
        return null
      }
      
      const uri = uris[0]
      console.info('📁 选中文件 URI:', uri)
      
      // 将 URI 转换为真实文件路径
      let realPath: string
      
      // 手动解析 URI
      // URI 格式: file://docs/storage/Users/currentUser/Download/xxx.ics
      // 需要转换为: /storage/Users/currentUser/Download/xxx.ics
      if (uri.startsWith('file://docs')) {
        realPath = uri.replace('file://docs', '')
        console.info('🔄 手动转换路径 (移除 file://docs):', realPath)
      } else if (uri.startsWith('file://')) {
        realPath = uri.replace('file://', '')
        console.info('🔄 手动转换路径 (移除 file://):', realPath)
      } else {
        realPath = uri
        console.info('🔄 直接使用原路径:', realPath)
      }
      
      console.info('📁 最终文件路径:', realPath)
      
      let file: fs.File | undefined = undefined
      let stat: fs.Stat
      
      try {
        // 打开文件
        console.info('🔓 正在打开文件...')
        file = fs.openSync(realPath, fs.OpenMode.READ_ONLY)
        console.info('✅ 文件已打开，fd:', file.fd)
        
        // 获取文件信息
        stat = fs.statSync(realPath)
        console.info('📊 文件大小:', stat.size, 'bytes')
        
        if (stat.size === 0) {
          console.error('❌ 文件大小为 0')
          fs.closeSync(file)
          return null
        }
        
        // 读取文件内容
        console.info('📖 正在读取文件内容...')
        const buffer = new ArrayBuffer(stat.size)
        const readLen = fs.readSync(file.fd, buffer)
        console.info('✅ 读取完成，读取字节数:', readLen)
        
        fs.closeSync(file)
        
        // 将 ArrayBuffer 转换为字符串
        console.info('🔄 正在转换为字符串...')
        const uint8Array = new Uint8Array(buffer)
        let content = ''
        for (let i = 0; i < uint8Array.length; i++) {
          content += String.fromCharCode(uint8Array[i])
        }
        
        console.info('✅ 转换完成，内容长度:', content.length)
        console.info('📝 文件内容预览:', content.substring(0, 200))
        
        if (!content || content.length === 0) {
          console.error('❌ 转换后内容为空')
          return null
        }
        
        return content
      } catch (fileErr) {
        const fileError = fileErr as BusinessError
        console.error('❌ 文件操作失败:', fileError.message, 'Code:', fileError.code)
        if (file && file.fd) {
          try {
            fs.closeSync(file)
          } catch (closeErr) {
            console.error('❌ 关闭文件失败:', closeErr)
          }
        }
        return null
      }
    } catch (err) {
      const error = err as BusinessError
      console.error('❌ 导入文件整体失败:', error.message, 'Code:', error.code)
      return null
    }
  }
}
