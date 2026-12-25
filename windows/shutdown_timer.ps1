Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$useShadow = $true
try {
    Add-Type -TypeDefinition @'
using System.Windows.Forms;
public class ShadowForm : Form {
    protected override CreateParams CreateParams {
        get { CreateParams cp = base.CreateParams; cp.ClassStyle |= 0x20000; return cp; }
    }
}
'@ -ReferencedAssemblies System.Windows.Forms, System.Drawing
}
catch {
    $useShadow = $false
}

Add-Type -Namespace Win32 -Name Native -MemberDefinition @'
[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
[DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
[DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr hWnd);
[DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
[DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hWnd, IntPtr lpdwProcessId);
[DllImport("user32.dll")] public static extern bool AttachThreadInput(uint idAttach, uint idAttachTo, bool fAttach);
[DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
[DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr hWnd, int nIndex);
[DllImport("user32.dll")] public static extern int SetWindowLong(IntPtr hWnd, int nIndex, int dwNewLong);
[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
[DllImport("user32.dll")] public static extern IntPtr GetDC(IntPtr hWnd);
[DllImport("user32.dll")] public static extern int ReleaseDC(IntPtr hWnd, IntPtr hDC);
[DllImport("gdi32.dll")] public static extern int GetDeviceCaps(IntPtr hdc, int nIndex);
'@

# 按真实像素渲染，否则系统缩放（125%/150%）时整窗会被位图拉伸发虚
[Win32.Native]::SetProcessDPIAware() | Out-Null
$dc = [Win32.Native]::GetDC([IntPtr]::Zero)
$script:dpi = [Win32.Native]::GetDeviceCaps($dc, 88)
[Win32.Native]::ReleaseDC([IntPtr]::Zero, $dc) | Out-Null
$script:S = $script:dpi / 96.0

# 所有布局尺寸按 96 DPI 设计，这里统一换算成当前 DPI 的像素
function Px {
    param([double]$v)
    return [int][Math]::Round($v * $script:S)
}

# 字号用磅值，本身已随 DPI 放大，不需要再乘缩放系数

[System.Windows.Forms.Application]::EnableVisualStyles()

function Get-ErrorText {
    param([int]$Code)
    switch ($Code) {
        0 { '成功' }
        5 { '拒绝访问：当前账户没有设置关机的权限' }
        1116 { '当前没有待取消的关机计划' }
        1190 { '系统里已存在一个关机计划，请先取消再设置' }
        default { "未知错误（错误码 $Code）" }
    }
}

function New-RoundedPath {
    param([single]$w, [single]$h, [single]$r)
    $d = $r * 2
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $path.AddArc(0, 0, $d, $d, 180, 90)
    $path.AddArc($w - $d, 0, $d, $d, 270, 90)
    $path.AddArc($w - $d, $h - $d, $d, $d, 0, 90)
    $path.AddArc(0, $h - $d, $d, $d, 90, 90)
    $path.CloseFigure()
    return $path
}

function New-FlatButton {
    param(
        [string]$text,
        [int]$x,
        [int]$y,
        [int]$w,
        [int]$h,
        [string]$back,
        [string]$hover,
        [string]$fore,
        [single]$fontSize = 10,
        [int]$radius = 10,
        [switch]$bold
    )
    $btn = New-Object System.Windows.Forms.Button
    $btn.Text = $text
    $btn.Location = New-Object System.Drawing.Point((Px $x), (Px $y))
    $btn.Size = New-Object System.Drawing.Size((Px $w), (Px $h))
    $btn.FlatStyle = 'Flat'
    $btn.FlatAppearance.BorderSize = 0
    $btn.FlatAppearance.MouseOverBackColor = [System.Drawing.ColorTranslator]::FromHtml($hover)
    $btn.FlatAppearance.MouseDownBackColor = [System.Drawing.ColorTranslator]::FromHtml($hover)
    $btn.BackColor = [System.Drawing.ColorTranslator]::FromHtml($back)
    $btn.ForeColor = [System.Drawing.ColorTranslator]::FromHtml($fore)
    $btn.Cursor = [System.Windows.Forms.Cursors]::Hand
    if ($bold) {
        $btn.Font = New-Object System.Drawing.Font('Microsoft YaHei UI', $fontSize, [System.Drawing.FontStyle]::Bold)
    }
    else {
        $btn.Font = New-Object System.Drawing.Font('Microsoft YaHei UI', $fontSize)
    }
    $btn.Region = New-Object System.Drawing.Region (New-RoundedPath (Px $w) (Px $h) (Px $radius))
    return $btn
}

$cBg = '#FFFCF3'
$cTitle = '#3B3327'
$cSub = '#9C9382'
$cAccentBtn = '#D9B44A'
$cAccentBtnHover = '#CDA53A'
$cAccentBtnText = '#3B3327'
$cGreen = '#5F8F3E'
$cGreenSoft = '#EAF2DC'
$cGreenSoftHover = '#DFEBC9'
$cSoft = '#F4EFE1'
$cSoftHover = '#E9E2CE'
$cSoftText = '#5A5245'
$cInput = '#F8F4E9'
$cStep = '#EFE9D8'
$cStepHover = '#E0D8C2'

if ($useShadow) {
    $form = New-Object ShadowForm
}
else {
    $form = New-Object System.Windows.Forms.Form
}
$form.Text = '定时关机'
# 布局尺寸已按 DPI 手动换算，关闭 WinForms 的自动缩放，避免二次放大
$form.AutoScaleMode = [System.Windows.Forms.AutoScaleMode]::None
$form.ClientSize = New-Object System.Drawing.Size((Px 360), (Px 376))
$form.StartPosition = 'CenterScreen'
$form.FormBorderStyle = 'None'
$form.BackColor = [System.Drawing.ColorTranslator]::FromHtml($cBg)
$form.Font = New-Object System.Drawing.Font('Microsoft YaHei UI', 9)
$form.Region = New-Object System.Drawing.Region (New-RoundedPath $form.ClientSize.Width $form.ClientSize.Height (Px 16))

$lblTitle = New-Object System.Windows.Forms.Label
$lblTitle.Text = '定时关机'
$lblTitle.Location = New-Object System.Drawing.Point((Px 24), (Px 20))
$lblTitle.AutoSize = $true
$lblTitle.ForeColor = [System.Drawing.ColorTranslator]::FromHtml($cTitle)
$lblTitle.Font = New-Object System.Drawing.Font('Microsoft YaHei UI', 13, [System.Drawing.FontStyle]::Bold)
$form.Controls.Add($lblTitle)

$lblSub = New-Object System.Windows.Forms.Label
$lblSub.Text = '选择常用时长，或手动输入'
$lblSub.Location = New-Object System.Drawing.Point((Px 24), (Px 50))
$lblSub.AutoSize = $true
$lblSub.ForeColor = [System.Drawing.ColorTranslator]::FromHtml($cSub)
$lblSub.Font = New-Object System.Drawing.Font('Microsoft YaHei UI', 9)
$form.Controls.Add($lblSub)

$lblClock = New-Object System.Windows.Forms.Label
$lblClock.Text = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
$lblClock.Location = New-Object System.Drawing.Point((Px 24), (Px 68))
$lblClock.Size = New-Object System.Drawing.Size((Px 312), (Px 40))
$lblClock.TextAlign = 'MiddleCenter'
$lblClock.ForeColor = [System.Drawing.ColorTranslator]::FromHtml($cSub)
$lblClock.Font = New-Object System.Drawing.Font('Microsoft YaHei UI', 21, [System.Drawing.FontStyle]::Bold)
$form.Controls.Add($lblClock)

$btnMin = New-FlatButton -text '—' -x 276 -y 16 -w 30 -h 30 -back $cBg -hover $cSoft -fore '#B8AE98' -fontSize 9 -radius 15
$form.Controls.Add($btnMin)

$btnClose = New-FlatButton -text '✕' -x 312 -y 16 -w 30 -h 30 -back $cBg -hover $cSoft -fore '#B8AE98' -fontSize 9 -radius 15
$form.Controls.Add($btnClose)

$cChipSelected = $cGreenSoft
$cChipSelectedHover = $cGreenSoftHover
$script:chips = @()
$script:selectedChip = $null

function Update-ChipStyle {
    foreach ($chip in $script:chips) {
        if ($chip -eq $script:selectedChip -and $chip.Enabled) {
            $chip.BackColor = [System.Drawing.ColorTranslator]::FromHtml($cChipSelected)
            $chip.ForeColor = [System.Drawing.ColorTranslator]::FromHtml($cGreen)
            $chip.FlatAppearance.MouseOverBackColor = [System.Drawing.ColorTranslator]::FromHtml($cChipSelectedHover)
        }
        else {
            $chip.BackColor = [System.Drawing.ColorTranslator]::FromHtml($cSoft)
            $chip.ForeColor = [System.Drawing.ColorTranslator]::FromHtml($cSoftText)
            $chip.FlatAppearance.MouseOverBackColor = [System.Drawing.ColorTranslator]::FromHtml($cSoftHover)
        }
    }
}

function Get-StepperValue {
    param($Stepper)
    $v = 0
    if (-not [int]::TryParse($Stepper.Box.Text, [ref]$v)) { $v = 0 }
    if ($v -lt 0) { $v = 0 }
    if ($v -gt $Stepper.Max) { $v = $Stepper.Max }
    return $v
}

function Set-StepperValue {
    param($Stepper, [int]$Value)
    if ($Value -lt 0) { $Value = 0 }
    if ($Value -gt $Stepper.Max) { $Value = $Stepper.Max }
    $Stepper.Box.Text = [string]$Value
}

function Set-StepperEnabled {
    param($Stepper, [bool]$State)
    $Stepper.Box.Enabled = $State
    $Stepper.Minus.Enabled = $State
    $Stepper.Plus.Enabled = $State
}

# 步进：到达上限后回到 0，到达 0 之后再减回到上限（循环滚动）
function Step-StepperValue {
    param($Stepper, [int]$Delta)
    $v = (Get-StepperValue -Stepper $Stepper) + $Delta
    if ($v -lt 0) { $v = $Stepper.Max }
    if ($v -gt $Stepper.Max) { $v = 0 }
    Set-StepperValue -Stepper $Stepper -Value $v
}

# 长按 +/- 连续步进：先等 400ms，之后每 80ms 走一格
$script:repeatStepper = $null
$script:repeatDelta = 0
$script:repeatFirst = $true

$script:repeatTimer = New-Object System.Windows.Forms.Timer
$script:repeatTimer.Interval = 400
$script:repeatTimer.Add_Tick({
    if ($null -eq $script:repeatStepper) { return }
    if ($script:repeatFirst) {
        $script:repeatFirst = $false
        $script:repeatTimer.Interval = 80
    }
    Step-StepperValue -Stepper $script:repeatStepper -Delta $script:repeatDelta
})

function Start-StepperRepeat {
    param($Stepper, [int]$Delta)
    $script:repeatStepper = $Stepper
    $script:repeatDelta = $Delta
    $script:repeatFirst = $true
    $script:repeatTimer.Interval = 400
    Step-StepperValue -Stepper $Stepper -Delta $Delta
    $script:repeatTimer.Start()
}

function Stop-StepperRepeat {
    $script:repeatTimer.Stop()
    $script:repeatStepper = $null
}

function New-Stepper {
    param([int]$x, [int]$max, [string]$unit, [int]$value)

    $panel = New-Object System.Windows.Forms.Panel
    $panel.Location = New-Object System.Drawing.Point((Px $x), (Px 150))
    $panel.Size = New-Object System.Drawing.Size((Px 152), (Px 52))
    $panel.BackColor = [System.Drawing.ColorTranslator]::FromHtml($cInput)
    $panel.Region = New-Object System.Drawing.Region (New-RoundedPath (Px 152) (Px 52) (Px 14))

    $minus = New-FlatButton -text '−' -x 6 -y 11 -w 32 -h 32 -back $cStep -hover $cStepHover -fore $cSoftText -fontSize 12 -radius 16 -bold
    $plus = New-FlatButton -text '+' -x 84 -y 11 -w 32 -h 32 -back $cStep -hover $cStepHover -fore $cSoftText -fontSize 12 -radius 16 -bold

    $box = New-Object System.Windows.Forms.TextBox
    $box.Location = New-Object System.Drawing.Point((Px 40), (Px 15))
    $box.Size = New-Object System.Drawing.Size((Px 42), (Px 24))
    $box.BorderStyle = 'None'
    $box.TextAlign = 'Center'
    $box.BackColor = [System.Drawing.ColorTranslator]::FromHtml($cInput)
    $box.ForeColor = [System.Drawing.ColorTranslator]::FromHtml($cTitle)
    $box.Font = New-Object System.Drawing.Font('Microsoft YaHei UI', 13, [System.Drawing.FontStyle]::Bold)
    $box.Text = [string]$value

    $lblUnit = New-Object System.Windows.Forms.Label
    $lblUnit.Text = $unit
    $lblUnit.Location = New-Object System.Drawing.Point((Px 118), (Px 18))
    $lblUnit.AutoSize = $true
    $lblUnit.ForeColor = [System.Drawing.ColorTranslator]::FromHtml($cSub)
    $lblUnit.Font = New-Object System.Drawing.Font('Microsoft YaHei UI', 8)

    $panel.Controls.Add($minus)
    $panel.Controls.Add($box)
    $panel.Controls.Add($plus)
    $panel.Controls.Add($lblUnit)

    $stepper = @{ Panel = $panel; Box = $box; Minus = $minus; Plus = $plus; Max = $max }
    $minus.Tag = $stepper
    $plus.Tag = $stepper
    $box.Tag = $stepper

    $minus.Add_MouseDown({
        Start-StepperRepeat -Stepper $this.Tag -Delta -1
    })
    $minus.Add_MouseUp({ Stop-StepperRepeat })
    $minus.Add_MouseLeave({ Stop-StepperRepeat })
    $plus.Add_MouseDown({
        Start-StepperRepeat -Stepper $this.Tag -Delta 1
    })
    $plus.Add_MouseUp({ Stop-StepperRepeat })
    $plus.Add_MouseLeave({ Stop-StepperRepeat })
    $box.Add_KeyPress({
        if (-not [char]::IsDigit($_.KeyChar) -and $_.KeyChar -ne [char]8) { $_.Handled = $true }
    })
    $box.Add_Leave({
        $s = $this.Tag
        Set-StepperValue -Stepper $s -Value (Get-StepperValue -Stepper $s)
    })

    return $stepper
}

$presets = @(
    @{ Text = '10 分钟'; Minutes = 10 },
    @{ Text = '20 分钟'; Minutes = 20 },
    @{ Text = '30 分钟'; Minutes = 30 },
    @{ Text = '1 小时'; Minutes = 60 }
)

$chipX = 24
foreach ($preset in $presets) {
    $chip = New-FlatButton -text $preset.Text -x $chipX -y 112 -w 72 -h 32 -back $cSoft -hover $cSoftHover -fore $cSoftText -fontSize 9 -radius 16
    $chip.Tag = $preset.Minutes
    $form.Controls.Add($chip)
    $script:chips += $chip
    $chip.Add_Click({
        $minutes = [int]$this.Tag
        Set-StepperValue -Stepper $hourStep -Value ([int][Math]::Floor($minutes / 60))
        Set-StepperValue -Stepper $minuteStep -Value ($minutes % 60)
        $script:selectedChip = $this
        Update-ChipStyle
    })
    $chipX += 80
}

$hourStep = New-Stepper -x 24 -max 24 -unit '小时' -value 0
$minuteStep = New-Stepper -x 184 -max 60 -unit '分钟' -value 30
$form.Controls.Add($hourStep.Panel)
$form.Controls.Add($minuteStep.Panel)

$hourStep.Box.Add_TextChanged({ $script:selectedChip = $null; Update-ChipStyle })
$minuteStep.Box.Add_TextChanged({ $script:selectedChip = $null; Update-ChipStyle })

$script:selectedChip = ($script:chips | Where-Object { $_.Tag -eq 30 } | Select-Object -First 1)
Update-ChipStyle

$btnStart = New-FlatButton -text '开始定时关机' -x 24 -y 210 -w 312 -h 46 -back $cAccentBtn -hover $cAccentBtnHover -fore $cAccentBtnText -fontSize 11 -radius 12 -bold
$form.Controls.Add($btnStart)

$btnCancel = New-FlatButton -text '取消关机' -x 24 -y 264 -w 312 -h 40 -back $cSoft -hover $cSoftHover -fore $cSoftText -fontSize 10 -radius 12
$btnCancel.Enabled = $false
$form.Controls.Add($btnCancel)

$lblStatus = New-Object System.Windows.Forms.Label
$lblStatus.Text = '未设置倒计时'
$lblStatus.Location = New-Object System.Drawing.Point((Px 24), (Px 318))
$lblStatus.Size = New-Object System.Drawing.Size((Px 312), (Px 22))
$lblStatus.TextAlign = 'MiddleCenter'
$lblStatus.ForeColor = [System.Drawing.ColorTranslator]::FromHtml($cSub)
$lblStatus.Font = New-Object System.Drawing.Font('Microsoft YaHei UI', 10)
$form.Controls.Add($lblStatus)

function Show-Error {
    param([string]$Summary, [string]$Detail)
    $lblStatus.Text = $Summary
    $lblStatus.ForeColor = [System.Drawing.ColorTranslator]::FromHtml('#C0503F')
    $text = "$Summary`n$Detail"
    [System.Windows.Forms.MessageBox]::Show($text, '定时关机', [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error) | Out-Null
}

$lblNote = New-Object System.Windows.Forms.Label
$lblNote.Text = '到点后系统将直接关闭，请提前保存工作'
$lblNote.Location = New-Object System.Drawing.Point((Px 24), (Px 342))
$lblNote.Size = New-Object System.Drawing.Size((Px 312), (Px 18))
$lblNote.TextAlign = 'MiddleCenter'
$lblNote.ForeColor = [System.Drawing.ColorTranslator]::FromHtml('#B8AE98')
$lblNote.Font = New-Object System.Drawing.Font('Microsoft YaHei UI', 8)
$form.Controls.Add($lblNote)

$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 1000
$script:deadline = $null

# 系统时间每秒刷新
$clockTimer = New-Object System.Windows.Forms.Timer
$clockTimer.Interval = 1000
$clockTimer.Add_Tick({ $lblClock.Text = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss') })
$clockTimer.Start()

function Update-Status {
    $left = [int][Math]::Ceiling(($script:deadline - (Get-Date)).TotalSeconds)
    if ($left -lt 0) { $left = 0 }
    $h = [Math]::Floor($left / 3600)
    $m = [Math]::Floor(($left % 3600) / 60)
    $s = $left % 60
    $lblStatus.Text = '距离关机还有 {0:00}:{1:00}:{2:00}' -f $h, $m, $s
    $lblStatus.ForeColor = [System.Drawing.ColorTranslator]::FromHtml($cGreen)
}

$btnStart.Add_Click({
    try {
        $hours = Get-StepperValue -Stepper $hourStep
        $minutes = Get-StepperValue -Stepper $minuteStep
        Set-StepperValue -Stepper $hourStep -Value $hours
        Set-StepperValue -Stepper $minuteStep -Value $minutes

        $seconds = $hours * 3600 + $minutes * 60
        if ($seconds -le 0) {
            $lblStatus.Text = '请先设置时长'
            $lblStatus.ForeColor = [System.Drawing.ColorTranslator]::FromHtml('#C0503F')
            [System.Windows.Forms.MessageBox]::Show('请先设置一个大于 0 的时长。', '定时关机') | Out-Null
            return
        }

        & shutdown.exe /s /t $seconds /c '定时关机任务' 2>&1 | Out-Null
        $code = $LASTEXITCODE
        if ($code -ne 0) {
            Show-Error '设置失败' ("shutdown.exe 返回 " + $code + "：" + (Get-ErrorText $code))
            return
        }

        $script:deadline = (Get-Date).AddSeconds($seconds)
        Update-Status
        $timer.Start()

        $btnStart.Enabled = $false
        Set-StepperEnabled -Stepper $hourStep -State $false
        Set-StepperEnabled -Stepper $minuteStep -State $false
        $btnCancel.Enabled = $true
        foreach ($chip in $script:chips) { $chip.Enabled = $false }
        Update-ChipStyle
    }
    catch {
        Show-Error '设置时发生异常' $_.Exception.Message
    }
})

$btnCancel.Add_Click({
    try {
        & shutdown.exe /a 2>&1 | Out-Null
        $code = $LASTEXITCODE
        $timer.Stop()

        if ($code -eq 0) {
            $lblStatus.Text = '已取消关机'
            $lblStatus.ForeColor = [System.Drawing.ColorTranslator]::FromHtml($cSub)
        }
        elseif ($code -eq 1116) {
            $lblStatus.Text = '当前没有待取消的关机'
            $lblStatus.ForeColor = [System.Drawing.ColorTranslator]::FromHtml($cSub)
        }
        else {
            Show-Error '取消失败' ("shutdown.exe 返回 " + $code + "：" + (Get-ErrorText $code))
        }

        $btnStart.Enabled = $true
        Set-StepperEnabled -Stepper $hourStep -State $true
        Set-StepperEnabled -Stepper $minuteStep -State $true
        $btnCancel.Enabled = $false
        foreach ($chip in $script:chips) { $chip.Enabled = $true }
        Update-ChipStyle
    }
    catch {
        Show-Error '取消时发生异常' $_.Exception.Message
    }
})

$btnMin.Add_Click({
    $form.WindowState = 'Minimized'
})

$btnClose.Add_Click({ $form.Close() })

$timer.Add_Tick({
    if ((Get-Date) -ge $script:deadline) {
        $timer.Stop()
        $lblStatus.Text = '正在关机...'
        return
    }
    Update-Status
})

$form.Add_FormClosing({
    param($sender, $eventArgs)
    if ($timer.Enabled) {
        $answer = [System.Windows.Forms.MessageBox]::Show(
            "倒计时还在进行中。`n关闭窗口会取消本次关机，确定吗？",
            '定时关机',
            [System.Windows.Forms.MessageBoxButtons]::YesNo,
            [System.Windows.Forms.MessageBoxIcon]::Question)
        if ($answer -ne [System.Windows.Forms.DialogResult]::Yes) {
            $eventArgs.Cancel = $true
        }
        else {
            & shutdown.exe /a | Out-Null
        }
    }
})

$dragTargets = @($form, $lblTitle, $lblSub, $lblClock)
foreach ($target in $dragTargets) {
    $target.Add_MouseDown({
        $script:dragging = $true
        $script:dragCursor = [System.Windows.Forms.Cursor]::Position
        $script:dragFormLoc = $form.Location
    })
    $target.Add_MouseMove({
        if ($script:dragging) {
            $cur = [System.Windows.Forms.Cursor]::Position
            $form.Location = New-Object System.Drawing.Point(
                ($script:dragFormLoc.X + $cur.X - $script:dragCursor.X),
                ($script:dragFormLoc.Y + $cur.Y - $script:dragCursor.Y))
        }
    })
    $target.Add_MouseUp({ $script:dragging = $false })
}

# 以隐藏方式启动时，系统会把第一个窗口也隐藏，需要主动显示并置前
$showTimer = New-Object System.Windows.Forms.Timer
$showTimer.Interval = 200
$showTimer.Add_Tick({
    $showTimer.Stop()
    $handle = $form.Handle
    # 无边框窗口默认没有最小化框风格，任务栏图标点击不会最小化，这里补上 WS_MINIMIZEBOX
    $style = [Win32.Native]::GetWindowLong($handle, -16)
    [Win32.Native]::SetWindowLong($handle, -16, ($style -bor 0x20000)) | Out-Null
    [Win32.Native]::ShowWindow($handle, 5) | Out-Null
    $fgHandle = [Win32.Native]::GetForegroundWindow()
    $fgThread = 0
    $myThread = [Win32.Native]::GetCurrentThreadId()
    if ($fgHandle -ne [IntPtr]::Zero) {
        $fgThread = [Win32.Native]::GetWindowThreadProcessId($fgHandle, [IntPtr]::Zero)
    }
    $attached = $false
    if ($fgThread -ne 0 -and $fgThread -ne $myThread) {
        $attached = [Win32.Native]::AttachThreadInput($fgThread, $myThread, $true)
    }
    [Win32.Native]::BringWindowToTop($handle) | Out-Null
    [Win32.Native]::SetForegroundWindow($handle) | Out-Null
    if ($attached) {
        [Win32.Native]::AttachThreadInput($fgThread, $myThread, $false) | Out-Null
    }
    $form.TopMost = $true
    $form.TopMost = $false
    $form.Activate()
})
$showTimer.Start()

[void]$form.ShowDialog()
