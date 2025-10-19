; ===============================================
; 键盘和鼠标操作记录显示器 - AutoHotkey v2
; ===============================================
#Requires AutoHotkey v2.0
#SingleInstance Force

; 提高热键触发频率限制，避免警告
; A_MaxHotkeysPerInterval := 500
A_HotkeyInterval := 0

; ===============================================
; 配置变量
; ===============================================
global LogGui := ""
global LogList := []
; 注意：不再使用固定的 MaxLogItems，记录数量将不受限制，让 Edit 控件自然滚动显示

; 窗口尺寸配置
global InitialWindowWidth := 650  ; 初始窗口宽度（可调整）
global InitialWindowHeight := 800  ; 初始窗口高度（可调整）

; 窗口状态配置
global GuiTransparency := 220  ; 窗口透明度 (0-255)
global GuiAlwaysOnTop := true  ; 是否置顶
global GuiClickThrough := false  ; 是否鼠标穿透
global Recording := true  ; 是否正在记录
global ShowHelp := true  ; 是否显示帮助信息

; 颜色配置
global BgColor := "0x1E1E1E"  ; 背景颜色 (深灰色)
global TextColor := "0x00FF00"  ; 按键记录文字颜色 (绿色)
global StatusTextColor := "0x00FF00"  ; 状态栏文字颜色 (绿色)
global HelpTextColor := "0x808080"  ; 帮助信息文字颜色 (灰色)
global EditBorderColor := "0x3E3E3E"  ; 按键记录区域边框颜色 (深灰)

; 字体和布局配置
global HelpAreaHeight := 290  ; 帮助区域高度（固定值）
global StatusHelpGap := 25  ; 状态栏与帮助区域之间的间隔
global FontSize := 10  ; 按键记录区域字体大小（可调整，范围 6-24）
global MinFontSize := 6  ; 最小字体大小
global MaxFontSize := 24  ; 最大字体大小
global HelpFontSize := 10  ; 帮助信息和状态栏的固定字体大小
global StatusBarHeight := 25  ; 状态栏高度（固定值）

; 调试配置
global ShowDebugInfo := false  ; 是否显示调试信息（切换时的详细信息）

; 时间间隔显示配置
global ShowTimeInterval := false  ; 是否显示时间间隔
global LastLogTime := 0  ; 上一条记录的时间戳
global ShowTimestamp := true  ; 是否显示时间戳

; 窗口位置（从配置文件加载）
global SavedWinX := ""
global SavedWinY := ""

; INI 配置文件路径
global ConfigFile := A_ScriptDir . "\key_history_config.ini"

; ===============================================
; 加载配置
; ===============================================
LoadConfig() {
    global ConfigFile, GuiTransparency, GuiAlwaysOnTop, GuiClickThrough, ShowHelp, FontSize
    global BgColor, TextColor, StatusTextColor, HelpTextColor, EditBorderColor
    global InitialWindowWidth, InitialWindowHeight, HelpFontSize, SavedWinX, SavedWinY
    global ShowTimeInterval, ShowTimestamp, ShowDebugInfo
    
    if !FileExist(ConfigFile)
        return
    
    ; 读取窗口配置
    GuiTransparency := IniRead(ConfigFile, "Window", "Transparency", GuiTransparency)
    GuiAlwaysOnTop := IniRead(ConfigFile, "Window", "AlwaysOnTop", GuiAlwaysOnTop ? "1" : "0") = "1"
    GuiClickThrough := IniRead(ConfigFile, "Window", "ClickThrough", GuiClickThrough ? "1" : "0") = "1"
    ShowHelp := IniRead(ConfigFile, "Window", "ShowHelp", ShowHelp ? "1" : "0") = "1"
    ShowTimeInterval := IniRead(ConfigFile, "Window", "ShowTimeInterval", ShowTimeInterval ? "1" : "0") = "1"
    ShowTimestamp := IniRead(ConfigFile, "Window", "ShowTimestamp", ShowTimestamp ? "1" : "0") = "1"
    InitialWindowWidth := IniRead(ConfigFile, "Window", "Width", InitialWindowWidth)
    InitialWindowHeight := IniRead(ConfigFile, "Window", "Height", InitialWindowHeight)
    
    ; 读取位置信息（如果存在）
    SavedWinX := IniRead(ConfigFile, "Window", "X", "")
    SavedWinY := IniRead(ConfigFile, "Window", "Y", "")
    
    ; 读取字体配置
    FontSize := IniRead(ConfigFile, "Font", "RecordFontSize", FontSize)
    HelpFontSize := IniRead(ConfigFile, "Font", "HelpFontSize", HelpFontSize)
    
    ; 读取颜色配置
    BgColor := IniRead(ConfigFile, "Colors", "Background", BgColor)
    TextColor := IniRead(ConfigFile, "Colors", "RecordText", TextColor)
    StatusTextColor := IniRead(ConfigFile, "Colors", "StatusText", StatusTextColor)
    HelpTextColor := IniRead(ConfigFile, "Colors", "HelpText", HelpTextColor)
    EditBorderColor := IniRead(ConfigFile, "Colors", "EditBorder", EditBorderColor)
    
    ; 调试信息
    if (ShowDebugInfo) {
        debugMsg := Format("`n📂 加载配置调试信息:`n")
        debugMsg .= Format("  配置模式: {}`n", ShowHelp ? "完整模式" : "简洁模式")
        debugMsg .= Format("  加载的窗口尺寸: W={} H={}`n", InitialWindowWidth, InitialWindowHeight)
        debugMsg .= Format("  窗口位置: X={} Y={}`n", SavedWinX, SavedWinY)
        debugMsg .= Format("  透明度: {}`n", GuiTransparency)
        debugMsg .= Format("  置顶状态: {}`n", GuiAlwaysOnTop ? "是" : "否")
        debugMsg .= Format("  穿透状态: {}`n", GuiClickThrough ? "是" : "否")
        debugMsg .= Format("  时间间隔: {}`n", ShowTimeInterval ? "开启" : "关闭")
        debugMsg .= Format("  时间戳显示: {}`n", ShowTimestamp ? "开启" : "关闭")
        debugMsg .= Format("  字体大小: {} (帮助={})`n", FontSize, HelpFontSize)
        ; 延迟输出，等窗口创建后再显示
        SetTimer(() => AddLog(debugMsg), -100)
    }
}

; ===============================================
; 保存配置
; ===============================================
SaveConfig(*) {
    global ConfigFile, LogGui, GuiTransparency, GuiAlwaysOnTop, GuiClickThrough, ShowHelp, FontSize
    global BgColor, TextColor, StatusTextColor, HelpTextColor, EditBorderColor, HelpFontSize, ShowTimeInterval, ShowTimestamp
    global ShowDebugInfo
    
    ; 🔧 关键修复：获取客户区尺寸（不是窗口尺寸）
    ; 因为 LogGui.Show() 使用的 h 参数指定的是客户区高度
    WinGetPos(&winX, &winY, &winW, &winH, LogGui)
    WinGetClientPos(, , &clientW, &clientH, LogGui)
    
    ; 保存原始值用于调试
    originalClientH := clientH
    
    ; 🔧 如果当前是简洁模式，需要保存完整模式的高度（加上帮助区域高度）
    ; 这样下次以简洁模式启动时，能正确显示简洁模式的窗口大小
    global HelpAreaHeight, StatusHelpGap
    if (!ShowHelp) {
        ; 简洁模式：保存的高度应该是当前客户区高度 + 帮助区域高度
        clientH := clientH + HelpAreaHeight + StatusHelpGap + 10
    }
    
    ; 调试信息
    if (ShowDebugInfo) {
        debugMsg := Format("`n💾 保存配置调试信息:`n")
        debugMsg .= Format("  当前模式: {}`n", ShowHelp ? "完整模式" : "简洁模式")
        debugMsg .= Format("  窗口尺寸: W={} H={}`n", winW, winH)
        debugMsg .= Format("  客户区: W={} H={}`n", clientW, originalClientH)
        debugMsg .= Format("  保存高度: {} ({})`n", clientH, ShowHelp ? "直接保存客户区高度" : Format("客户区{} + 帮助区{}", originalClientH, HelpAreaHeight + StatusHelpGap + 10))
        debugMsg .= Format("  窗口位置: X={} Y={}`n", winX, winY)
        AddLog(debugMsg)
    }
    
    ; 保存窗口配置（保存客户区宽度和计算后的高度）
    IniWrite(GuiTransparency, ConfigFile, "Window", "Transparency")
    IniWrite(GuiAlwaysOnTop ? "1" : "0", ConfigFile, "Window", "AlwaysOnTop")
    IniWrite(GuiClickThrough ? "1" : "0", ConfigFile, "Window", "ClickThrough")
    IniWrite(ShowHelp ? "1" : "0", ConfigFile, "Window", "ShowHelp")
    IniWrite(clientW, ConfigFile, "Window", "Width")
    IniWrite(clientH, ConfigFile, "Window", "Height")
    IniWrite(winX, ConfigFile, "Window", "X")
    IniWrite(winY, ConfigFile, "Window", "Y")
    
    ; 保存时间间隔显示配置
    IniWrite(ShowTimeInterval ? "1" : "0", ConfigFile, "Window", "ShowTimeInterval")
    
    ; 保存时间戳显示配置
    IniWrite(ShowTimestamp ? "1" : "0", ConfigFile, "Window", "ShowTimestamp")
    
    ; 保存字体配置
    IniWrite(FontSize, ConfigFile, "Font", "RecordFontSize")
    IniWrite(HelpFontSize, ConfigFile, "Font", "HelpFontSize")
    
    ; 保存颜色配置
    IniWrite(BgColor, ConfigFile, "Colors", "Background")
    IniWrite(TextColor, ConfigFile, "Colors", "RecordText")
    IniWrite(StatusTextColor, ConfigFile, "Colors", "StatusText")
    IniWrite(HelpTextColor, ConfigFile, "Colors", "HelpText")
    IniWrite(EditBorderColor, ConfigFile, "Colors", "EditBorder")
    
    AddLog("配置已保存到: " . ConfigFile)
}

; ===============================================
; 创建 GUI 窗口
; ===============================================
CreateLogWindow() {
    global LogGui, GuiTransparency, GuiAlwaysOnTop, BgColor, TextColor, StatusTextColor, HelpTextColor
    global HelpAreaHeight, StatusHelpGap, FontSize, HelpFontSize, InitialWindowWidth, InitialWindowHeight
    global SavedWinX, SavedWinY, ShowHelp
    
    ; 有标题栏的窗口（固定显示）
    LogGui := Gui("+Resize -DPIScale", "按键记录器")
    LogGui.BackColor := BgColor
    
    ; 计算内容区域尺寸
    contentWidth := InitialWindowWidth - 20
    contentHeight := InitialWindowHeight - 100  ; 预留空间给状态栏和帮助区域
    
    ; 创建按键记录区域（使用可调整的字体）
    LogGui.SetFont("s" . FontSize . " c" . TextColor, "Consolas")
    global LogEdit := LogGui.Add("Edit", "x10 y0 w" . contentWidth . " h" . contentHeight . " -Wrap -VScroll", "等待操作...")
    LogEdit.Opt("+Background" . BgColor)
    
    ; 🔧 关键修复：设置文本限制为最大值（避免字符被截断）
    ; EM_SETLIMITTEXT (0x00C5): 0 = 无限制（实际上是 0x7FFFFFFE ≈ 2GB）
    SendMessage(0x00C5, 0, 0, LogEdit)
    
    ; 🔧 设置为只读但允许选择
    LogEdit.Opt("+ReadOnly")
    
    ; 监听焦点事件，禁用/启用按键记录
    LogEdit.OnEvent("Focus", (*) => DisableKeyRecording())
    LogEdit.OnEvent("LoseFocus", (*) => EnableKeyRecording())
    
    ; 为 LogEdit 添加右键菜单
    global LogEditMenu := Menu()
    LogEditMenu.Add("复制选中内容 (&C)", CopySelectedText)
    LogEditMenu.Add("全选 (&A)", SelectAllText)
    LogEditMenu.Add()  ; 分隔线
    LogEditMenu.Add("清空记录 (&L)", (*) => ClearLog())
    LogEdit.OnEvent("ContextMenu", ShowLogEditMenu)
    
    ; 创建状态栏（使用固定的小字体和状态栏颜色）
    statusY := contentHeight + 20
    LogGui.SetFont("s" . HelpFontSize . " c" . StatusTextColor, "Consolas")
    global StatusText := LogGui.Add("Text", "x10 y" . statusY . " w" . contentWidth . " h" . StatusBarHeight . " c" . StatusTextColor, 
        "透明度: " . GuiTransparency . " | 字体: " . FontSize . " | 状态: 记录中")
    
    ; 创建帮助信息（使用固定的小字体和帮助文字颜色，在状态栏下方留出间隔）
    helpStartY := statusY + StatusBarHeight + StatusHelpGap
    global HelpText := LogGui.Add("Text", "x10 y" . helpStartY . " w" . contentWidth . " h" . HelpAreaHeight . " c" . HelpTextColor, 
        "快捷键说明:`n" .
        "• LShift+滚轮: 调整窗口透明度`n" .
        "• LCtrl+滚轮: 调整记录区字体大小`n" .
        "• Ctrl+T: 切换置顶`n" .
        "• Ctrl+P: 切换鼠标穿透`n" .
        "• Ctrl+R: 切换记录/暂停`n" .
        "• Ctrl+H: 显示/隐藏帮助`n" .
        "• Ctrl+I: 切换时间间隔显示`n" .
        "• Ctrl+M: 切换时间戳显示`n" .
        "• Ctrl+S: 保存当前配置`n" .
        "• Ctrl+Shift+C: 清空记录`n" .
        "• 右键菜单: 复制/全选记录")
    
    ; 设置窗口大小事件
    LogGui.OnEvent("Size", GuiSize)
    
    ; 应用窗口状态配置
    global GuiClickThrough
    if (GuiAlwaysOnTop)
        LogGui.Opt("+AlwaysOnTop")
    
    ; 🔧 关键修复：在窗口显示前应用穿透状态
    ; 注意：必须在 Show() 之前设置，否则可能不生效
    
    ; 根据 ShowHelp 状态调整窗口高度
    if (!ShowHelp) {
        ; 简洁模式：不显示帮助区域
        LogGui.Opt("-Caption")
        HelpText.Visible := false
        displayHeight := InitialWindowHeight - HelpAreaHeight - StatusHelpGap - 10
    } else {
        LogGui.Opt("+Caption")
        displayHeight := InitialWindowHeight
    }
    
    ; 调试信息：显示窗口创建时的参数
    global ShowDebugInfo
    if (ShowDebugInfo) {
        debugMsg := Format("`n🪟 窗口创建调试信息:`n")
        debugMsg .= Format("  目标模式: {}`n", ShowHelp ? "完整模式" : "简洁模式")
        debugMsg .= Format("  InitialWindowHeight: {}`n", InitialWindowHeight)
        debugMsg .= Format("  显示高度: {}`n", displayHeight)
        if (!ShowHelp) {
            debugMsg .= Format("  计算: {} - {} - {} - 10 = {}`n", 
                InitialWindowHeight, HelpAreaHeight, StatusHelpGap, displayHeight)
        }
        ; 延迟输出，等窗口显示后再记录
        SetTimer(() => AddLog(debugMsg), -200)
    }
    
    ; 显示窗口（使用保存的位置，如果存在）
    if (SavedWinX != "" && SavedWinY != "") {
        LogGui.Show("x" . SavedWinX . " y" . SavedWinY . " w" . InitialWindowWidth . " h" . displayHeight)
    } else {
        LogGui.Show("w" . InitialWindowWidth . " h" . displayHeight)
    }
    
    WinSetTransparent(GuiTransparency, LogGui)
    
    ; 🔧 关键修复：在窗口显示后应用鼠标穿透状态
    if (GuiClickThrough) {
        WinSetExStyle("+0x20", LogGui)  ; WS_EX_TRANSPARENT
    }
    
    ; 🔧 关键修复：更新状态栏显示（显示置顶和穿透状态）
    UpdateStatus()
    
    ; 调试信息：显示实际窗口尺寸和状态
    if (ShowDebugInfo) {
        targetHeight := displayHeight  ; 保存目标高度供定时器使用
        SetTimer(ShowActualWindowSize, -300)
    }
    
    ; 监听鼠标悬停
    SetTimer(CheckMouseHover, 100)
    
    ; 启用 Ctrl+左键拖动窗口
    SetTimer(CheckCtrlDrag, 10)
}

; ===============================================
; 显示实际窗口尺寸（调试用）
; ===============================================
ShowActualWindowSize() {
    global LogGui, InitialWindowHeight, ShowHelp, HelpAreaHeight, StatusHelpGap
    global GuiAlwaysOnTop, GuiClickThrough, GuiTransparency
    
    WinGetPos(, , &actualW, &actualH, LogGui)
    WinGetClientPos(, , &actualClientW, &actualClientH, LogGui)
    
    ; 计算目标高度
    if (!ShowHelp) {
        targetHeight := InitialWindowHeight - HelpAreaHeight - StatusHelpGap - 10
    } else {
        targetHeight := InitialWindowHeight
    }
    
    ; 获取窗口实际状态
    actualAlwaysOnTop := WinGetExStyle(LogGui) & 0x8 ? true : false  ; WS_EX_TOPMOST
    actualClickThrough := WinGetExStyle(LogGui) & 0x20 ? true : false  ; WS_EX_TRANSPARENT
    
    debugMsg := Format("`n📐 实际窗口尺寸与状态:`n")
    debugMsg .= Format("  窗口尺寸: W={} H={}`n", actualW, actualH)
    debugMsg .= Format("  客户区: W={} H={}`n", actualClientW, actualClientH)
    debugMsg .= Format("  目标高度: {}`n", targetHeight)
    debugMsg .= Format("  高度差异: {} (实际-目标)`n", actualH - targetHeight)
    debugMsg .= Format("  透明度: {}`n", GuiTransparency)
    debugMsg .= Format("  置顶状态: {} (配置={}, 实际={})`n", 
        GuiAlwaysOnTop = actualAlwaysOnTop ? "✅一致" : "❌不一致", 
        GuiAlwaysOnTop ? "是" : "否", 
        actualAlwaysOnTop ? "是" : "否")
    debugMsg .= Format("  穿透状态: {} (配置={}, 实际={})`n", 
        GuiClickThrough = actualClickThrough ? "✅一致" : "❌不一致", 
        GuiClickThrough ? "是" : "否", 
        actualClickThrough ? "是" : "否")
    AddLog(debugMsg)
}

; ===============================================
; 窗口大小改变事件
; ===============================================
GuiSize(GuiObj, MinMax, Width, Height) {
    global LogEdit, StatusText, HelpText, ShowHelp, HelpAreaHeight, StatusHelpGap, IsToggling, StatusBarHeight
    
    if (MinMax = -1)  ; 窗口最小化
        return
    
    ; 🔧 如果正在切换过程中，忽略 Size 事件（避免重复调整）
    if (IsToggling)
        return
    
    ; 调整控件大小和位置
    if (ShowHelp) {
        ; 显示帮助时的布局（使用动态状态栏高度）
        helpTotalHeight := HelpAreaHeight + StatusBarHeight + StatusHelpGap  ; 帮助区域 + 状态栏高度 + 间距
        LogEdit.Move(10, 10, Width - 20, Height - helpTotalHeight - 20)
        StatusText.Move(10, Height - helpTotalHeight - 5, Width - 20, StatusBarHeight)
        HelpText.Move(10, Height - HelpAreaHeight - 5, Width - 20, HelpAreaHeight)
    } else {
        ; 隐藏帮助时的布局（使用动态状态栏高度）
        bottomMargin := StatusBarHeight + 10
        LogEdit.Move(10, 10, Width - 20, Height - bottomMargin - 20)
        StatusText.Move(10, Height - bottomMargin - 5, Width - 20, StatusBarHeight)
    }
}

; ===============================================
; 检查鼠标是否悬停在窗口上或窗口是否激活
; ===============================================
CheckMouseHover() {
    global LogGui, GuiClickThrough
    
    if !WinExist("ahk_id " . LogGui.Hwnd)
        return
        
    MouseGetPos(&MouseX, &MouseY, &WinID)
    
    ; 检查窗口是否为活动窗口
    isActiveWindow := WinActive("ahk_id " . LogGui.Hwnd)
    
    ; 鼠标在窗口上 或 窗口是前台激活窗口
    if (WinID = LogGui.Hwnd || isActiveWindow) {
        ; 启用热键
        Hotkey("~LShift & WheelUp", IncreaseTransparency, "On")
        Hotkey("~LShift & WheelDown", DecreaseTransparency, "On")
        Hotkey("~LCtrl & WheelUp", IncreaseFontSize, "On")
        Hotkey("~LCtrl & WheelDown", DecreaseFontSize, "On")
        Hotkey("~^t", ToggleAlwaysOnTop, "On")
        Hotkey("~^p", ToggleClickThrough, "On")
        Hotkey("~^r", ToggleRecording, "On")
        Hotkey("~^h", ToggleHelpDisplay, "On")
        Hotkey("~^i", ToggleTimeInterval, "On")  ; Ctrl+I 切换时间间隔显示
        Hotkey("~^m", ToggleTimestamp, "On")  ; Ctrl+M 切换时间戳显示
        Hotkey("~^s", SaveConfig, "On")  ; Ctrl+S 保存配置
        Hotkey("~^+c", ClearLog, "On")  ; Ctrl+Shift+C 清空记录
    } else {
        ; 鼠标不在窗口上且窗口未激活，禁用热键
        try Hotkey("~LShift & WheelUp", "Off")
        try Hotkey("~LShift & WheelDown", "Off")
        try Hotkey("~LCtrl & WheelUp", "Off")
        try Hotkey("~LCtrl & WheelDown", "Off")
        try Hotkey("~^t", "Off")
        try Hotkey("~^p", "Off")
        try Hotkey("~^r", "Off")
        try Hotkey("~^h", "Off")
        try Hotkey("~^i", "Off")
        try Hotkey("~^m", "Off")
        try Hotkey("~^s", "Off")
        try Hotkey("~^+c", "Off")
    }
}

; ===============================================
; 透明度调整
; ===============================================
; 调整整体透明度
; ===============================================
IncreaseTransparency(*) {
    global GuiTransparency, LogGui
    if (GuiTransparency < 255) {
        GuiTransparency := Min(GuiTransparency + 5, 255)
        WinSetTransparent(GuiTransparency, LogGui)
        UpdateStatus()
    }
}

DecreaseTransparency(*) {
    global GuiTransparency, LogGui
    if (GuiTransparency > 30) {
        GuiTransparency := Max(GuiTransparency - 5, 30)
        WinSetTransparent(GuiTransparency, LogGui)
        UpdateStatus()
    }
}

; ===============================================
; ===============================================
; 调整字体大小（仅调整按键记录区域）
; ===============================================
IncreaseFontSize(*) {
    global FontSize, LogEdit, MinFontSize, MaxFontSize, TextColor
    
    if (FontSize < MaxFontSize) {
        FontSize := Min(FontSize + 1, MaxFontSize)
        
        ; 保存当前内容
        currentText := LogEdit.Value
        
        ; 只为按键记录区域重新设置字体
        LogEdit.SetFont("s" . FontSize . " c" . TextColor, "Consolas")
        
        ; 恢复内容
        LogEdit.Value := currentText
        
        UpdateStatus()
        AddLog("记录区字体: " . FontSize)
    }
}

DecreaseFontSize(*) {
    global FontSize, LogEdit, MinFontSize, MaxFontSize, TextColor
    
    if (FontSize > MinFontSize) {
        FontSize := Max(FontSize - 1, MinFontSize)
        
        ; 保存当前内容
        currentText := LogEdit.Value
        
        ; 只为按键记录区域重新设置字体
        LogEdit.SetFont("s" . FontSize . " c" . TextColor, "Consolas")
        
        ; 恢复内容
        LogEdit.Value := currentText
        
        UpdateStatus()
        AddLog("记录区字体: " . FontSize)
    }
}

; ===============================================
; 禁用/启用按键记录（焦点在编辑框时）
; ===============================================
global KeyRecordingEnabled := true

DisableKeyRecording() {
    global KeyRecordingEnabled
    KeyRecordingEnabled := false
}

EnableKeyRecording() {
    global KeyRecordingEnabled
    KeyRecordingEnabled := true
}

; ===============================================
; 右键菜单相关函数
; ===============================================
ShowLogEditMenu(GuiCtrlObj, Item, IsRightClick, X, Y) {
    global LogEditMenu
    if (IsRightClick) {
        LogEditMenu.Show(X, Y)
    }
}

CopySelectedText(*) {
    global LogEdit
    ; 获取选中的文本
    try {
        ; 获取选中的起始和结束位置
        result := SendMessage(0x00B0, 0, 0, LogEdit)  ; EM_GETSEL
        start := result & 0xFFFF
        end := (result >> 16) & 0xFFFF
        
        if (start != end) {
            ; 有选中内容
            allText := LogEdit.Value
            selectedText := SubStr(allText, start + 1, end - start)
            A_Clipboard := selectedText
            AddLog("已复制 " . StrLen(selectedText) . " 个字符")
        } else {
            AddLog("请先选择要复制的内容")
        }
    }
}

SelectAllText(*) {
    global LogEdit
    ; 全选文本
    SendMessage(0x00B1, 0, -1, LogEdit)  ; EM_SETSEL
    AddLog("已全选记录")
}

; ===============================================
; 切换置顶状态
; ===============================================
ToggleAlwaysOnTop(*) {
    global GuiAlwaysOnTop, LogGui
    GuiAlwaysOnTop := !GuiAlwaysOnTop
    WinSetAlwaysOnTop(GuiAlwaysOnTop ? 1 : 0, LogGui)
    UpdateStatus()
    AddLog("窗口置顶: " . (GuiAlwaysOnTop ? "开启" : "关闭"))
}

; ===============================================
; 切换鼠标穿透
; ===============================================
ToggleClickThrough(*) {
    global GuiClickThrough, LogGui
    GuiClickThrough := !GuiClickThrough
    
    if (GuiClickThrough) {
        WinSetExStyle("+0x20", LogGui)  ; WS_EX_TRANSPARENT
    } else {
        WinSetExStyle("-0x20", LogGui)
    }
    
    UpdateStatus()
    AddLog("鼠标穿透: " . (GuiClickThrough ? "开启" : "关闭"))
}

; ===============================================
; 切换记录状态
; ===============================================
ToggleRecording(*) {
    global Recording
    Recording := !Recording
    UpdateStatus()
    AddLog("记录状态: " . (Recording ? "开启" : "暂停"))
}

; ===============================================
; 全局变量：标记是否在切换过程中（避免 Size 事件干扰）
; ===============================================
global IsToggling := false

; ===============================================
; 切换帮助显示（v3.0 - 使用整个窗口尺寸）
; ===============================================
ToggleHelpDisplay(*) {
    global ShowHelp, LogGui, HelpText, HelpAreaHeight, StatusHelpGap, LogEdit, StatusText, IsToggling, ShowDebugInfo
    
    ; 设置切换标志，防止 Size 事件干扰
    IsToggling := true
    
    ; 🔧 关键修复：获取整个窗口的大小（不是客户区）
    WinGetPos(&winX, &winY, &winW, &winH, LogGui)
    
    ; 切换状态
    ShowHelp := !ShowHelp

    ; 先切换窗口样式（显示/隐藏标题栏）
    if (ShowHelp)
        LogGui.Opt("+Caption")
    else
        LogGui.Opt("-Caption")
    
    ; 计算高度差（帮助区域的实际占用空间）
    heightDiff := HelpAreaHeight + StatusHelpGap + 10
    
    ; 计算新的整个窗口高度
    if (ShowHelp) {
        ; 显示帮助区域
        HelpText.Visible := true
        newWinHeight := winH + heightDiff
    } else {
        ; 隐藏帮助区域
        HelpText.Visible := false
        newWinHeight := winH - heightDiff
    }
    
    ; � 关键：使用 WinMove 设置整个窗口大小（不是客户区）
    WinMove(winX, winY, winW, newWinHeight, LogGui)
    
    ; 清除切换标志（让 GuiSize 事件自动调整控件）
    IsToggling := false
    
    ; 等待调整完成
    Sleep(10)
    
    ; 手动调整控件位置（修复简洁模式启动后显示帮助的位置Bug）
    WinGetClientPos(, , &clientW, &clientH, LogGui)
    GuiSize(LogGui, 0, clientW, clientH)
    
    ; 基础日志信息
    mode := ShowHelp ? "完整模式" : "简洁模式"
    logMessage := "界面显示: " . mode
    
    ; 如果启用调试信息，则添加详细信息
    if (ShowDebugInfo) {
        WinGetPos(, , &finalW, &finalH, LogGui)
        WinGetClientPos(, , &finalClientW, &finalClientH, LogGui)
        
        debugInfo := Format("`n📊 调试信息 (v3.0): {}`n", mode)
        debugInfo .= Format("  切换前窗口: W={} H={}`n", winW, winH)
        debugInfo .= Format("  目标窗口: W={} H={}`n", winW, newWinHeight)
        debugInfo .= Format("  最终窗口: W={} H={}`n", finalW, finalH)
        debugInfo .= Format("  最终客户区: W={} H={}`n", finalClientW, finalClientH)
        debugInfo .= Format("  窗口宽度变化: {} ({})`n", finalW - winW, (finalW = winW) ? "✅正常" : "❌异常!")
        debugInfo .= Format("  窗口高度变化: {} (预期{})`n", finalH - winH, ShowHelp ? heightDiff : -heightDiff)
        
        logMessage .= debugInfo
    }
    
    AddLog(logMessage)
}

; ===============================================
; 切换时间间隔显示
; ===============================================
ToggleTimeInterval(*) {
    global ShowTimeInterval, LastLogTime
    
    ShowTimeInterval := !ShowTimeInterval
    
    ; 重置时间基准
    if (ShowTimeInterval) {
        LastLogTime := A_TickCount
        AddLog("时间间隔显示: 已启用")
    } else {
        LastLogTime := 0
        AddLog("时间间隔显示: 已关闭")
    }
}

; ===============================================
; 切换时间戳显示
; ===============================================
ToggleTimestamp(*) {
    global ShowTimestamp
    
    ShowTimestamp := !ShowTimestamp
    
    if (ShowTimestamp) {
        AddLog("时间戳显示: 已启用")
    } else {
        AddLog("时间戳显示: 已关闭")
    }
}

; ===============================================
; 检查 Ctrl+左键拖动（优化版 - 支持鼠标移出窗口）
; ===============================================
CheckCtrlDrag() {
    global LogGui
    static dragging := false
    static startX := 0, startY := 0
    static winStartX := 0, winStartY := 0
    
    if !WinExist("ahk_id " . LogGui.Hwnd)
        return
    
    ; 🔧 优化1：先检查按键状态，再检查窗口位置
    isCtrlDown := GetKeyState("LCtrl", "P")
    isLButtonDown := GetKeyState("LButton", "P")
    
    if (isCtrlDown && isLButtonDown) {
        ; Ctrl+左键按下
        if (!dragging) {
            ; 检查鼠标是否在窗口内（仅在开始拖动时检查）
            MouseGetPos(&mouseX, &mouseY, &winUnderMouse)
            if (winUnderMouse = LogGui.Hwnd) {
                ; 🔧 优化2：开始拖动时设置鼠标捕获
                dragging := true
                CoordMode("Mouse", "Screen")
                MouseGetPos(&startX, &startY)
                WinGetPos(&winStartX, &winStartY, , , LogGui)
            }
        } else {
            ; 🔧 优化3：拖动中实时更新（不再检查鼠标是否在窗口内）
            CoordMode("Mouse", "Screen")
            MouseGetPos(&currentX, &currentY)
            
            ; 计算移动距离
            deltaX := currentX - startX
            deltaY := currentY - startY
            
            ; 移动窗口（使用相对于起始位置的偏移）
            WinMove(winStartX + deltaX, winStartY + deltaY, , , LogGui)
        }
    } else {
        ; 松开了 Ctrl 或左键，停止拖动
        if (dragging) {
            dragging := false
        }
    }
}

; ===============================================
; 处理窗口拖动（简洁模式下 - 保留原功能）
; ===============================================
WM_LBUTTONDOWN(wParam, lParam, msg, hwnd) {
    global LogGui, ShowHelp
    
    ; 只在简洁模式下启用窗口拖动
    if (!ShowHelp && hwnd = LogGui.Hwnd) {
        PostMessage(0xA1, 2)  ; WM_NCLBUTTONDOWN, HTCAPTION
    }
}

; ===============================================
; 清空记录
; ===============================================
ClearLog(*) {
    global LogList, LogEdit
    LogList := []
    LogEdit.Value := ""  ; 完全清空，让 AddLog 从空白开始追加
    AddLog("--- 记录已清空 ---")
}

; ===============================================
; 更新状态栏
; ===============================================
; 更新状态栏
; ===============================================
UpdateStatus() {
    global StatusText, GuiTransparency, Recording, GuiAlwaysOnTop, GuiClickThrough, FontSize
    
    status := Recording ? "记录中" : "已暂停"
    flags := ""
    if (GuiAlwaysOnTop)
        flags .= " [置顶]"
    if (GuiClickThrough)
        flags .= " [穿透]"
    
    StatusText.Value := "透明度: " . GuiTransparency . " | 字体: " . FontSize . " | 状态: " . status . flags
}

; ===============================================
; 添加日志记录
; ===============================================
AddLog(text) {
    global LogList, LogEdit, Recording, ShowTimeInterval, ShowTimestamp, LastLogTime
    
    if (!Recording && !InStr(text, "记录状态") && !InStr(text, "记录已清空") && !InStr(text, "窗口") && !InStr(text, "界面显示") && !InStr(text, "时间间隔") && !InStr(text, "时间戳"))
        return
    
    ; 获取带毫秒的时间戳
    timestamp := ""
    if (ShowTimestamp) {
        timestamp := FormatTime(, "HH:mm:ss")
        ms := Mod(A_TickCount, 1000)
        timestamp := "[" . timestamp . "." . Format("{:03}", ms) . "]"
    }
    
    ; 计算时间间隔
    intervalStr := ""
    if (ShowTimeInterval) {
        if (LastLogTime = 0) {
            intervalStr := " △00000"
        } else {
            interval := Min(A_TickCount - LastLogTime, 99999)
            intervalStr := Format(" △{:05}", interval)
        }
        LastLogTime := A_TickCount
    }
    
    ; 构建日志条目
    logEntry := ""
    if (ShowTimestamp)
        logEntry .= timestamp
    logEntry .= intervalStr
    if (ShowTimestamp || ShowTimeInterval)
        logEntry .= " "
    logEntry .= text
    
    LogList.Push(logEntry)
    
    ; 🔧 移除了行数限制，允许无限记录
    ; 如果需要限制内存使用，可以设置一个较大的上限（如 1000 行）
    ; if (LogList.Length > 1000)
    ;     LogList.RemoveAt(1)
    
    ; 🔧 增量更新方案：只追加新内容，避免重建整个文本
    ; 
    ; 原理：
    ; 1. 使用 EM_SETSEL 将光标移到末尾
    ; 2. 使用 EM_REPLACESEL 只在末尾插入新行
    ; 3. 不触发整个控件重绘，消除闪烁
    
    ; 禁用重绘（批量操作期间）
    SendMessage(0x000B, 0, 0, LogEdit)  ; WM_SETREDRAW = false
    
    ; 获取当前文本长度
    textLen := SendMessage(0x000E, 0, 0, LogEdit)  ; WM_GETTEXTLENGTH
    
    ; 移动光标到文本末尾
    SendMessage(0x00B1, textLen, textLen, LogEdit)  ; EM_SETSEL(end, end)
    
    ; 准备要追加的文本（带 CRLF 换行符）
    newText := (textLen > 0 ? "`r`n" : "") . logEntry
    
    ; 在光标位置插入文本（不可撤销以提升性能）
    SendMessage(0x00C2, 0, StrPtr(newText), LogEdit)  ; EM_REPLACESEL(canUndo=0, text)
    
    ; 重新启用重绘
    SendMessage(0x000B, 1, 0, LogEdit)  ; WM_SETREDRAW = true
    
    ; 滚动到底部
    SendMessage(0x115, 7, 0, LogEdit)  ; WM_VSCROLL, SB_BOTTOM
    
    ; 强制立即重绘（避免延迟）
    DllCall("UpdateWindow", "Ptr", LogEdit.Hwnd)
}

; ===============================================
; 获取友好的按键名称
; ===============================================
GetFriendlyKeyName(key) {
    ; 按键映射表
    keyMap := Map(
        "Up", "↑Up",
        "Down", "↓Down",
        "Left", "←Left",
        "Right", "→Right",
        "LShift", "L-Shift",
        "RShift", "R-Shift",
        "LCtrl", "L-Ctrl",
        "RCtrl", "R-Ctrl",
        "LAlt", "L-Alt",
        "RAlt", "R-Alt",
        "LWin", "L-Win",
        "RWin", "R-Win",
        "PgUp", "PageUp",
        "PgDn", "PageDown",
        "Escape", "Esc",
        "AppsKey", "Application",
        "PrintScreen", "PrintScreen",
        "NumpadDiv", "Num/",
        "NumpadMult", "Num*",
        "NumpadSub", "Num-",
        "NumpadAdd", "Num+",
        "NumpadDot", "Num.",
        "Numpad0", "Num0",
        "Numpad1", "Num1",
        "Numpad2", "Num2",
        "Numpad3", "Num3",
        "Numpad4", "Num4",
        "Numpad5", "Num5",
        "Numpad6", "Num6",
        "Numpad7", "Num7",
        "Numpad8", "Num8",
        "Numpad9", "Num9",
        "NumpadEnter", "NumEnter",
        "NumpadDel", "Num.(LockOFF)",
        "NumpadIns", "Num0(LockOFF)",
        "NumpadEnd", "Num1(LockOFF)",
        "NumpadDown", "Num2(LockOFF)",
        "NumpadPgDn", "Num3(LockOFF)",
        "NumpadLeft", "Num4(LockOFF)",
        "NumpadClear", "Num5(LockOFF)",
        "NumpadRight", "Num6(LockOFF)",
        "NumpadHome", "Num7(LockOFF)",
        "NumpadUp", "Num8(LockOFF)",
        "NumpadPgUp", "Num9(LockOFF)"
    )
    
    return keyMap.Has(key) ? keyMap[key] : StrUpper(SubStr(key, 1, 1)) . SubStr(key, 2)
}

; ===============================================
; 记录按键（带修饰键检测）
; ===============================================
RecordKey(key, action := "down") {
    global KeyRecordingEnabled
    
    ; 🔧 如果焦点在编辑框，不记录按键
    if (!KeyRecordingEnabled)
        return
    
    modifiers := ""
    
    ; 检测修饰键（排除当前按键本身）
    if (key != "LCtrl" && key != "RCtrl" && (GetKeyState("LCtrl") || GetKeyState("RCtrl")))
        modifiers .= "Ctrl+"
    if (key != "LAlt" && key != "RAlt" && (GetKeyState("LAlt") || GetKeyState("RAlt")))
        modifiers .= "Alt+"
    if (key != "LShift" && key != "RShift" && (GetKeyState("LShift") || GetKeyState("RShift")))
        modifiers .= "Shift+"
    if (key != "LWin" && key != "RWin" && (GetKeyState("LWin") || GetKeyState("RWin")))
        modifiers .= "Win+"
    
    friendlyName := GetFriendlyKeyName(key)
    keyName := modifiers . friendlyName
    
    ; 根据动作类型生成不同的日志消息
    actionText := (action = "down") ? "按键按下" : "按键抬起"
    AddLog(actionText . ": " . keyName)
}

; ===============================================
; 键盘钩子 - 记录所有按键
; ===============================================
; 字母键
~*a::
{
    RecordKey("A", "down")
}
~*a Up::
{
    RecordKey("A", "up")
}
~*b::
{
    RecordKey("B", "down")
}
~*b Up::
{
    RecordKey("B", "up")
}
~*c::
{
    RecordKey("C", "down")
}
~*c Up::
{
    RecordKey("C", "up")
}
~*d::
{
    RecordKey("D", "down")
}
~*d Up::
{
    RecordKey("D", "up")
}
~*e::
{
    RecordKey("E", "down")
}
~*e Up::
{
    RecordKey("E", "up")
}
~*f::
{
    RecordKey("F", "down")
}
~*f Up::
{
    RecordKey("F", "up")
}
~*g::
{
    RecordKey("G", "down")
}
~*g Up::
{
    RecordKey("G", "up")
}
~*h::
{
    RecordKey("H", "down")
}
~*h Up::
{
    RecordKey("H", "up")
}
~*i::
{
    RecordKey("I", "down")
}
~*i Up::
{
    RecordKey("I", "up")
}
~*j::
{
    RecordKey("J", "down")
}
~*j Up::
{
    RecordKey("J", "up")
}
~*k::
{
    RecordKey("K", "down")
}
~*k Up::
{
    RecordKey("K", "up")
}
~*l::
{
    RecordKey("L", "down")
}
~*l Up::
{
    RecordKey("L", "up")
}
~*m::
{
    RecordKey("M", "down")
}
~*m Up::
{
    RecordKey("M", "up")
}
~*n::
{
    RecordKey("N", "down")
}
~*n Up::
{
    RecordKey("N", "up")
}
~*o::
{
    RecordKey("O", "down")
}
~*o Up::
{
    RecordKey("O", "up")
}
~*p::
{
    RecordKey("P", "down")
}
~*p Up::
{
    RecordKey("P", "up")
}
~*q::
{
    RecordKey("Q", "down")
}
~*q Up::
{
    RecordKey("Q", "up")
}
~*r::
{
    RecordKey("R", "down")
}
~*r Up::
{
    RecordKey("R", "up")
}
~*s::
{
    RecordKey("S", "down")
}
~*s Up::
{
    RecordKey("S", "up")
}
~*t::
{
    RecordKey("T", "down")
}
~*t Up::
{
    RecordKey("T", "up")
}
~*u::
{
    RecordKey("U", "down")
}
~*u Up::
{
    RecordKey("U", "up")
}
~*v::
{
    RecordKey("V", "down")
}
~*v Up::
{
    RecordKey("V", "up")
}
~*w::
{
    RecordKey("W", "down")
}
~*w Up::
{
    RecordKey("W", "up")
}
~*x::
{
    RecordKey("X", "down")
}
~*x Up::
{
    RecordKey("X", "up")
}
~*y::
{
    RecordKey("Y", "down")
}
~*y Up::
{
    RecordKey("Y", "up")
}
~*z::
{
    RecordKey("Z", "down")
}
~*z Up::
{
    RecordKey("Z", "up")
}

; 数字键
~*0::
{
    RecordKey("0", "down")
}
~*0 Up::
{
    RecordKey("0", "up")
}
~*1::
{
    RecordKey("1", "down")
}
~*1 Up::
{
    RecordKey("1", "up")
}
~*2::
{
    RecordKey("2", "down")
}
~*2 Up::
{
    RecordKey("2", "up")
}
~*3::
{
    RecordKey("3", "down")
}
~*3 Up::
{
    RecordKey("3", "up")
}
~*4::
{
    RecordKey("4", "down")
}
~*4 Up::
{
    RecordKey("4", "up")
}
~*5::
{
    RecordKey("5", "down")
}
~*5 Up::
{
    RecordKey("5", "up")
}
~*6::
{
    RecordKey("6", "down")
}
~*6 Up::
{
    RecordKey("6", "up")
}
~*7::
{
    RecordKey("7", "down")
}
~*7 Up::
{
    RecordKey("7", "up")
}
~*8::
{
    RecordKey("8", "down")
}
~*8 Up::
{
    RecordKey("8", "up")
}
~*9::
{
    RecordKey("9", "down")
}
~*9 Up::
{
    RecordKey("9", "up")
}

; 方向键
~Up::
{
    RecordKey("Up", "down")
}
~Up Up::
{
    RecordKey("Up", "up")
}
~Down::
{
    RecordKey("Down", "down")
}
~Down Up::
{
    RecordKey("Down", "up")
}
~Left::
{
    RecordKey("Left", "down")
}
~Left Up::
{
    RecordKey("Left", "up")
}
~Right::
{
    RecordKey("Right", "down")
}
~Right Up::
{
    RecordKey("Right", "up")
}

; 功能键
~F1::
{
    RecordKey("F1", "down")
}
~F1 Up::
{
    RecordKey("F1", "up")
}
~F2::
{
    RecordKey("F2", "down")
}
~F2 Up::
{
    RecordKey("F2", "up")
}
~F3::
{
    RecordKey("F3", "down")
}
~F3 Up::
{
    RecordKey("F3", "up")
}
~F4::
{
    RecordKey("F4", "down")
}
~F4 Up::
{
    RecordKey("F4", "up")
}
~F5::
{
    RecordKey("F5", "down")
}
~F5 Up::
{
    RecordKey("F5", "up")
}
~F6::
{
    RecordKey("F6", "down")
}
~F6 Up::
{
    RecordKey("F6", "up")
}
~F7::
{
    RecordKey("F7", "down")
}
~F7 Up::
{
    RecordKey("F7", "up")
}
~F8::
{
    RecordKey("F8", "down")
}
~F8 Up::
{
    RecordKey("F8", "up")
}
~F9::
{
    RecordKey("F9", "down")
}
~F9 Up::
{
    RecordKey("F9", "up")
}
~F10::
{
    RecordKey("F10", "down")
}
~F10 Up::
{
    RecordKey("F10", "up")
}
~F11::
{
    RecordKey("F11", "down")
}
~F11 Up::
{
    RecordKey("F11", "up")
}
~F12::
{
    RecordKey("F12", "down")
}
~F12 Up::
{
    RecordKey("F12", "up")
}
~F13::
{
    RecordKey("F13", "down")
}
~F13 Up::
{
    RecordKey("F13", "up")
}
~F14::
{
    RecordKey("F14", "down")
}
~F14 Up::
{
    RecordKey("F14", "up")
}
~F15::
{
    RecordKey("F15", "down")
}
~F15 Up::
{
    RecordKey("F15", "up")
}
~F16::
{
    RecordKey("F16", "down")
}
~F16 Up::
{
    RecordKey("F16", "up")
}
~F17::
{
    RecordKey("F17", "down")
}
~F17 Up::
{
    RecordKey("F17", "up")
}
~F18::
{
    RecordKey("F18", "down")
}
~F18 Up::
{
    RecordKey("F18", "up")
}
~F19::
{
    RecordKey("F19", "down")
}
~F19 Up::
{
    RecordKey("F19", "up")
}
~F20::
{
    RecordKey("F20", "down")
}
~F20 Up::
{
    RecordKey("F20", "up")
}
~F21::
{
    RecordKey("F21", "down")
}
~F21 Up::
{
    RecordKey("F21", "up")
}
~F22::
{
    RecordKey("F22", "down")
}
~F22 Up::
{
    RecordKey("F22", "up")
}
~F23::
{
    RecordKey("F23", "down")
}
~F23 Up::
{
    RecordKey("F23", "up")
}
~F24::
{
    RecordKey("F24", "down")
}
~F24 Up::
{
    RecordKey("F24", "up")
}

; 特殊键
~Space::
{
    RecordKey("Space", "down")
}
~Space Up::
{
    RecordKey("Space", "up")
}
~Enter::
{
    RecordKey("Enter", "down")
}
~Enter Up::
{
    RecordKey("Enter", "up")
}
~Backspace::
{
    RecordKey("Backspace", "down")
}
~Backspace Up::
{
    RecordKey("Backspace", "up")
}
~Tab::
{
    RecordKey("Tab", "down")
}
~Tab Up::
{
    RecordKey("Tab", "up")
}
~Escape::
{
    RecordKey("Escape", "down")
}
~Escape Up::
{
    RecordKey("Escape", "up")
}
~Delete::
{
    RecordKey("Delete", "down")
}
~Delete Up::
{
    RecordKey("Delete", "up")
}
~Insert::
{
    RecordKey("Insert", "down")
}
~Insert Up::
{
    RecordKey("Insert", "up")
}
~Home::
{
    RecordKey("Home", "down")
}
~Home Up::
{
    RecordKey("Home", "up")
}
~End::
{
    RecordKey("End", "down")
}
~End Up::
{
    RecordKey("End", "up")
}
~PgUp::
{
    RecordKey("PgUp", "down")
}
~PgUp Up::
{
    RecordKey("PgUp", "up")
}
~PgDn::
{
    RecordKey("PgDn", "down")
}
~PgDn Up::
{
    RecordKey("PgDn", "up")
}

; 修饰键
~LShift::
{
    RecordKey("LShift", "down")
}
~LShift Up::
{
    RecordKey("LShift", "up")
}
~RShift::
{
    RecordKey("RShift", "down")
}
~RShift Up::
{
    RecordKey("RShift", "up")
}
~LCtrl::
{
    RecordKey("LCtrl", "down")
}
~LCtrl Up::
{
    RecordKey("LCtrl", "up")
}
~RCtrl::
{
    RecordKey("RCtrl", "down")
}
~RCtrl Up::
{
    RecordKey("RCtrl", "up")
}
~LAlt::
{
    RecordKey("LAlt", "down")
}
~LAlt Up::
{
    RecordKey("LAlt", "up")
}
~RAlt::
{
    RecordKey("RAlt", "down")
}
~RAlt Up::
{
    RecordKey("RAlt", "up")
}
~LWin::
{
    RecordKey("LWin", "down")
}
~LWin Up::
{
    RecordKey("LWin", "up")
}
~RWin::
{
    RecordKey("RWin", "down")
}
~RWin Up::
{
    RecordKey("RWin", "up")
}

; 符号键
~`::
{
    RecordKey("``", "down")
}
~` Up::
{
    RecordKey("``", "up")
}
~-::
{
    RecordKey("-", "down")
}
~- Up::
{
    RecordKey("-", "up")
}
~=::
{
    RecordKey("=", "down")
}
~= Up::
{
    RecordKey("=", "up")
}
~[::
{
    RecordKey("[", "down")
}
~[ Up::
{
    RecordKey("[", "up")
}
~]::
{
    RecordKey("]", "down")
}
~] Up::
{
    RecordKey("]", "up")
}
~\::
{
    RecordKey("\", "down")
}
~\ Up::
{
    RecordKey("\", "up")
}
~`;::
{
    RecordKey(";")
}
~'::
{
    RecordKey("'", "down")
}
~' Up::
{
    RecordKey("'", "up")
}
~,::
{
    RecordKey(",", "down")
}
~, Up::
{
    RecordKey(",", "up")
}
~.::
{
    RecordKey(".", "down")
}
~. Up::
{
    RecordKey(".", "up")
}
~/::
{
    RecordKey("/", "down")
}
~/ Up::
{
    RecordKey("/", "up")
}

; 锁定键和其他
~CapsLock::
{
    RecordKey("CapsLock", "down")
}
~CapsLock Up::
{
    RecordKey("CapsLock", "up")
}
~NumLock::
{
    RecordKey("NumLock", "down")
}
~NumLock Up::
{
    RecordKey("NumLock", "up")
}
~ScrollLock::
{
    RecordKey("ScrollLock", "down")
}
~ScrollLock Up::
{
    RecordKey("ScrollLock", "up")
}
~Pause::
{
    RecordKey("Pause", "down")
}
~Pause Up::
{
    RecordKey("Pause", "up")
}
~PrintScreen::
{
    RecordKey("PrintScreen", "down")
}
~PrintScreen Up::
{
    RecordKey("PrintScreen", "up")
}
~AppsKey::
{
    RecordKey("AppsKey", "down")
}
~AppsKey Up::
{
    RecordKey("AppsKey", "up")
}

; 小键盘 (NumLock 开启)
~NumpadDiv::
{
    RecordKey("NumpadDiv", "down")
}
~NumpadDiv Up::
{
    RecordKey("NumpadDiv", "up")
}
~NumpadMult::
{
    RecordKey("NumpadMult", "down")
}
~NumpadMult Up::
{
    RecordKey("NumpadMult", "up")
}
~NumpadSub::
{
    RecordKey("NumpadSub", "down")
}
~NumpadSub Up::
{
    RecordKey("NumpadSub", "up")
}
~NumpadAdd::
{
    RecordKey("NumpadAdd", "down")
}
~NumpadAdd Up::
{
    RecordKey("NumpadAdd", "up")
}
~NumpadEnter::
{
    RecordKey("NumpadEnter", "down")
}
~NumpadEnter Up::
{
    RecordKey("NumpadEnter", "up")
}
~NumpadDot::
{
    RecordKey("NumpadDot", "down")
}
~NumpadDot Up::
{
    RecordKey("NumpadDot", "up")
}
~Numpad0::
{
    RecordKey("Numpad0", "down")
}
~Numpad0 Up::
{
    RecordKey("Numpad0", "up")
}
~Numpad1::
{
    RecordKey("Numpad1", "down")
}
~Numpad1 Up::
{
    RecordKey("Numpad1", "up")
}
~Numpad2::
{
    RecordKey("Numpad2", "down")
}
~Numpad2 Up::
{
    RecordKey("Numpad2", "up")
}
~Numpad3::
{
    RecordKey("Numpad3", "down")
}
~Numpad3 Up::
{
    RecordKey("Numpad3", "up")
}
~Numpad4::
{
    RecordKey("Numpad4", "down")
}
~Numpad4 Up::
{
    RecordKey("Numpad4", "up")
}
~Numpad5::
{
    RecordKey("Numpad5", "down")
}
~Numpad5 Up::
{
    RecordKey("Numpad5", "up")
}
~Numpad6::
{
    RecordKey("Numpad6", "down")
}
~Numpad6 Up::
{
    RecordKey("Numpad6", "up")
}
~Numpad7::
{
    RecordKey("Numpad7", "down")
}
~Numpad7 Up::
{
    RecordKey("Numpad7", "up")
}
~Numpad8::
{
    RecordKey("Numpad8", "down")
}
~Numpad8 Up::
{
    RecordKey("Numpad8", "up")
}
~Numpad9::
{
    RecordKey("Numpad9", "down")
}
~Numpad9 Up::
{
    RecordKey("Numpad9", "up")
}

; 小键盘 (NumLock 关闭)
~NumpadIns::
{
    RecordKey("NumpadIns", "down")
}
~NumpadIns Up::
{
    RecordKey("NumpadIns", "up")
}
~NumpadEnd::
{
    RecordKey("NumpadEnd", "down")
}
~NumpadEnd Up::
{
    RecordKey("NumpadEnd", "up")
}
~NumpadDown::
{
    RecordKey("NumpadDown", "down")
}
~NumpadDown Up::
{
    RecordKey("NumpadDown", "up")
}
~NumpadPgDn::
{
    RecordKey("NumpadPgDn", "down")
}
~NumpadPgDn Up::
{
    RecordKey("NumpadPgDn", "up")
}
~NumpadLeft::
{
    RecordKey("NumpadLeft", "down")
}
~NumpadLeft Up::
{
    RecordKey("NumpadLeft", "up")
}
~NumpadClear::
{
    RecordKey("NumpadClear", "down")
}
~NumpadClear Up::
{
    RecordKey("NumpadClear", "up")
}
~NumpadRight::
{
    RecordKey("NumpadRight", "down")
}
~NumpadRight Up::
{
    RecordKey("NumpadRight", "up")
}
~NumpadHome::
{
    RecordKey("NumpadHome", "down")
}
~NumpadHome Up::
{
    RecordKey("NumpadHome", "up")
}
~NumpadUp::
{
    RecordKey("NumpadUp", "down")
}
~NumpadUp Up::
{
    RecordKey("NumpadUp", "up")
}
~NumpadPgUp::
{
    RecordKey("NumpadPgUp", "down")
}
~NumpadPgUp Up::
{
    RecordKey("NumpadPgUp", "up")
}
~NumpadDel::
{
    RecordKey("NumpadDel", "down")
}
~NumpadDel Up::
{
    RecordKey("NumpadDel", "up")
}

; ===============================================
; 鼠标钩子 - 记录鼠标操作
; ===============================================
~LButton::
{
    AddLog("鼠标按下: Mouse-L")
}

~LButton Up::
{
    AddLog("鼠标抬起: Mouse-L")
}

~RButton::
{
    AddLog("鼠标按下: Mouse-R")
}

~RButton Up::
{
    AddLog("鼠标抬起: Mouse-R")
}

~MButton::
{
    AddLog("鼠标按下: Mouse-M")
}

~MButton Up::
{
    AddLog("鼠标抬起: Mouse-M")
}

~XButton1::
{
    AddLog("鼠标按下: Mouse-X1")
}

~XButton1 Up::
{
    AddLog("鼠标抬起: Mouse-X1")
}

~XButton2::
{
    AddLog("鼠标按下: Mouse-X2")
}

~XButton2 Up::
{
    AddLog("鼠标抬起: Mouse-X2")
}

~WheelUp::
{
    if !GetKeyState("LShift")
        AddLog("鼠标操作: Mouse-WheelUp")
}

~WheelDown::
{
    if !GetKeyState("LShift")
        AddLog("鼠标操作: Mouse-WheelDown")
}

~WheelLeft::
{
    AddLog("鼠标操作: Mouse-WheelLeft")
}

~WheelRight::
{
    AddLog("鼠标操作: Mouse-WheelRight")
}

; ===============================================
; 初始化
; ===============================================
; 加载配置
LoadConfig()

; 创建窗口
CreateLogWindow()
AddLog("=== 按键记录器已启动 ===")
AddLog("提示: 将鼠标悬停在窗口上使用快捷键")

; 如果配置文件存在，显示加载信息
if FileExist(ConfigFile)
    AddLog("已加载配置: " . ConfigFile)
else
    AddLog("使用默认配置（Ctrl+S保存当前配置）")

; 防止脚本退出
Persistent()
