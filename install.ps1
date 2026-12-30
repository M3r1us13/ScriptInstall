# Windows Toolkit - Dark WinForms
# Compatibil cu Windows PowerShell 5.1 si PowerShell 7

param([switch]$ElevatedRetry)

$ErrorActionPreference = 'Continue'

# ==============================
# Auto-elevare drepturi Administrator (UAC)
# ==============================
$scriptUrl = 'https://bit.ly/get-ps1'
$currentIdentity = [Security.Principal.WindowsIdentity]::GetCurrent()
$currentPrincipal = [Security.Principal.WindowsPrincipal]::new($currentIdentity)

if (-not $currentPrincipal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    if ($ElevatedRetry -or $global:WindowsToolkitElevationAttempted -eq $true) {
        Write-Host 'Elevarea la drepturi de Administrator a esuat dupa relansare. Scriptul se opreste pentru a evita o bucla UAC.' -ForegroundColor Red
        if ([string]::IsNullOrWhiteSpace($PSCommandPath)) {
            return
        }
        exit 1
    }

    $psExecutable = if ($PSVersionTable.PSEdition -eq 'Core') {
        Join-Path -Path $PSHOME -ChildPath 'pwsh.exe'
    }
    else {
        Join-Path -Path $PSHOME -ChildPath 'powershell.exe'
    }

    Write-Host 'Se solicita permisiunea de Administrator (UAC)...'

    if (-not [string]::IsNullOrWhiteSpace($PSCommandPath)) {
        try {
            Start-Process `
                -FilePath $psExecutable `
                -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"{0}"' -f $PSCommandPath), '-ElevatedRetry') `
                -Verb RunAs `
                -WindowStyle Hidden `
                -ErrorAction Stop | Out-Null
        }
        catch {
            Write-Host 'Elevarea la drepturi de Administrator a fost anulata sau a esuat.' -ForegroundColor Yellow
            Start-Sleep -Seconds 2
            exit 1
        }
        exit 0
    }

    $escapedScriptUrl = $scriptUrl.Replace("'", "''")
    $bootstrapCommand = @'
$ErrorActionPreference = 'Stop'
$global:WindowsToolkitElevationAttempted = $true
try {
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    }
    catch {}
    Invoke-RestMethod -Uri '__SCRIPT_URL__' | Invoke-Expression
}
catch {
    Write-Host ('Eroare la descarcarea scriptului: {0}' -f $_.Exception.Message) -ForegroundColor Red
    Read-Host 'Apasa Enter pentru a inchide'
}
'@
    $bootstrapCommand = $bootstrapCommand.Replace('__SCRIPT_URL__', $escapedScriptUrl)
    $encodedCommand = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($bootstrapCommand))

    try {
        Start-Process `
            -FilePath $psExecutable `
            -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-EncodedCommand', $encodedCommand) `
            -Verb RunAs `
            -WindowStyle Hidden `
            -ErrorAction Stop | Out-Null
        return
    }
    catch {
        Write-Host 'Elevarea la drepturi de Administrator a fost anulata sau a esuat.' -ForegroundColor Yellow
        return
    }
}

# Hide the launcher console while keeping the WinForms application visible.
if ($null -eq ('WindowsToolkitConsoleWindow' -as [type])) {
    Add-Type -TypeDefinition 'using System; using System.Runtime.InteropServices; public static class WindowsToolkitConsoleWindow { [DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow(); [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow); }' -ErrorAction Stop
}
$consoleWindow = [WindowsToolkitConsoleWindow]::GetConsoleWindow()
if ($consoleWindow -ne [IntPtr]::Zero) {
    [void][WindowsToolkitConsoleWindow]::ShowWindow($consoleWindow, 0)
}
try { $Host.UI.RawUI.WindowTitle = 'Windows Toolkit' } catch { }
# ==============================
# Windows Toolkit GUI
# ==============================

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

[System.Windows.Forms.Application]::EnableVisualStyles()

# ==============================
# Tema Dark si componente UI
# ==============================

$script:Theme = @{
    BgSidebar   = [System.Drawing.ColorTranslator]::FromHtml('#111827')
    BgMain      = [System.Drawing.ColorTranslator]::FromHtml('#1F2937')
    BgCard      = [System.Drawing.ColorTranslator]::FromHtml('#283344')
    BgNavActive = [System.Drawing.ColorTranslator]::FromHtml('#1E293B')
    Border      = [System.Drawing.ColorTranslator]::FromHtml('#334155')
    TextPrimary = [System.Drawing.ColorTranslator]::FromHtml('#F9FAFB')
    TextMuted   = [System.Drawing.ColorTranslator]::FromHtml('#9CA3AF')
    Accent      = [System.Drawing.ColorTranslator]::FromHtml('#2563EB')
    AccentHover = [System.Drawing.ColorTranslator]::FromHtml('#1D4ED8')
    Secondary   = [System.Drawing.ColorTranslator]::FromHtml('#374151')
    SecHover    = [System.Drawing.ColorTranslator]::FromHtml('#4B5563')
    Danger      = [System.Drawing.ColorTranslator]::FromHtml('#B91C1C')
    DangerHover = [System.Drawing.ColorTranslator]::FromHtml('#991B1B')
    DisabledBg  = [System.Drawing.ColorTranslator]::FromHtml('#334155')
    DisabledFg  = [System.Drawing.ColorTranslator]::FromHtml('#6B7280')
}

if ($null -eq ('WindowsToolkitToggleSwitch' -as [type])) {
    Add-Type -ReferencedAssemblies System.Windows.Forms, System.Drawing -TypeDefinition @'
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Windows.Forms;

public sealed class WindowsToolkitToggleSwitch : Control
{
    private bool isChecked;
    private bool isHovered;

    public event EventHandler CheckedChanged;
    public Color OnColor { get; set; }
    public Color OffColor { get; set; }
    public Color HoverColor { get; set; }
    public Color KnobColor { get; set; }

    public bool Checked
    {
        get { return isChecked; }
        set
        {
            if (isChecked == value) return;
            isChecked = value;
            Invalidate();
            EventHandler handler = CheckedChanged;
            if (handler != null) handler(this, EventArgs.Empty);
        }
    }

    public WindowsToolkitToggleSwitch()
    {
        SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer |
            ControlStyles.ResizeRedraw | ControlStyles.UserPaint, true);
        Size = new Size(90, 26);
        Cursor = Cursors.Hand;
        OnColor = Color.DodgerBlue;
        OffColor = Color.Gray;
        HoverColor = Color.SteelBlue;
        KnobColor = Color.White;
    }

    protected override void OnMouseEnter(EventArgs e)
    {
        isHovered = true;
        Invalidate();
        base.OnMouseEnter(e);
    }

    protected override void OnMouseLeave(EventArgs e)
    {
        isHovered = false;
        Invalidate();
        base.OnMouseLeave(e);
    }

    protected override void OnClick(EventArgs e)
    {
        if (Enabled) Checked = !Checked;
        base.OnClick(e);
    }

    protected override void OnPaint(PaintEventArgs e)
    {
        base.OnPaint(e);
        e.Graphics.SmoothingMode = SmoothingMode.AntiAlias;
        int trackHeight = Math.Min(20, Height - 4);
        int trackWidth = Math.Min(42, Width - 4);
        int x = (Width - trackWidth) / 2;
        int y = (Height - trackHeight) / 2;
        Rectangle track = new Rectangle(x, y, trackWidth, trackHeight);
        Color fill = !Enabled ? SystemColors.ControlDark :
            (isHovered ? HoverColor : (isChecked ? OnColor : OffColor));

        using (GraphicsPath path = new GraphicsPath())
        using (SolidBrush trackBrush = new SolidBrush(fill))
        using (SolidBrush knobBrush = new SolidBrush(KnobColor))
        {
            int diameter = trackHeight;
            path.AddArc(track.X, track.Y, diameter, diameter, 90, 180);
            path.AddArc(track.Right - diameter, track.Y, diameter, diameter, 270, 180);
            path.CloseFigure();
            e.Graphics.FillPath(trackBrush, path);
            int knobX = isChecked ? track.Right - diameter : track.X;
            int inset = 3;
            e.Graphics.FillEllipse(knobBrush,
                new Rectangle(knobX + inset, track.Y + inset, diameter - inset * 2, diameter - inset * 2));
        }
        TextRenderer.DrawText(e.Graphics, isChecked ? "ON" : "OFF", Font,
            new Rectangle(track.Right + 5, 0, Math.Max(0, Width - track.Right - 5), Height),
            Enabled ? ForeColor : SystemColors.GrayText,
            TextFormatFlags.Left | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding);
    }
}
'@ -ErrorAction Stop
}

function New-ToggleSwitch {
    param(
        [bool]$Checked = $false,
        [bool]$Enabled = $true
    )

    $toggle = New-Object WindowsToolkitToggleSwitch
    $toggle.OnColor = $script:Theme.Accent
    $toggle.OffColor = $script:Theme.Secondary
    $toggle.HoverColor = $script:Theme.AccentHover
    $toggle.KnobColor = $script:Theme.TextPrimary
    $toggle.ForeColor = $script:Theme.TextPrimary
    $toggle.Enabled = $Enabled
    $toggle.Checked = $Checked
    return $toggle
}

$script:FontBody = New-Object System.Drawing.Font('Segoe UI', 9.5)
$script:FontBold = New-Object System.Drawing.Font('Segoe UI', 9.5, [System.Drawing.FontStyle]::Bold)
$script:FontCard = New-Object System.Drawing.Font('Segoe UI', 10, [System.Drawing.FontStyle]::Bold)
$script:FontTitle = New-Object System.Drawing.Font('Segoe UI', 15, [System.Drawing.FontStyle]::Bold)
$script:FontSmall = New-Object System.Drawing.Font('Segoe UI', 8.5)

function Enable-DarkTitleBar {
    param([Parameter(Mandatory = $true)][System.Windows.Forms.Form]$TargetForm)

    if ($null -eq ('WindowsToolkitDwm' -as [type])) {
        Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class WindowsToolkitDwm {
    [DllImport("dwmapi.dll")]
    public static extern int DwmSetWindowAttribute(IntPtr hwnd, int attr, ref int attrValue, int attrSize);
}
'@ -ErrorAction SilentlyContinue
    }

    $TargetForm.Add_HandleCreated({
        if ($null -eq ('WindowsToolkitDwm' -as [type])) {
            return
        }
        $useDark = 1
        [void][WindowsToolkitDwm]::DwmSetWindowAttribute($this.Handle, 20, [ref]$useDark, 4)
        [void][WindowsToolkitDwm]::DwmSetWindowAttribute($this.Handle, 19, [ref]$useDark, 4)
        $roundPreference = 2
        [void][WindowsToolkitDwm]::DwmSetWindowAttribute($this.Handle, 33, [ref]$roundPreference, 4)
    })
}

function New-CardPanel {
    param(
        [Parameter(Mandatory = $true)][string]$Title,
        [int]$X = 0,
        [int]$Y = 0,
        [Parameter(Mandatory = $true)][int]$Width,
        [Parameter(Mandatory = $true)][int]$Height
    )

    $card = New-Object System.Windows.Forms.Panel
    $card.Location = New-Object System.Drawing.Point($X, $Y)
    $card.Size = New-Object System.Drawing.Size($Width, $Height)
    $card.BackColor = $script:Theme.BgCard
    $card.Tag = @{ Title = $Title }
    $card.Add_Paint({
        param($sender, $eventArgs)
        $pen = New-Object System.Drawing.Pen($script:Theme.Border, 1)
        try {
            $eventArgs.Graphics.DrawRectangle($pen, 0, 0, $sender.Width - 1, $sender.Height - 1)
        }
        finally {
            $pen.Dispose()
        }
    })
    $card.Add_Resize({ $this.Invalidate() })

    $header = New-Object System.Windows.Forms.Label
    $header.Text = $Title
    $header.Font = $script:FontCard
    $header.ForeColor = $script:Theme.TextPrimary
    $header.BackColor = $script:Theme.BgCard
    $header.Location = New-Object System.Drawing.Point(14, 9)
    $header.Size = New-Object System.Drawing.Size(($Width - 28), 22)
    $card.Controls.Add($header)

    $divider = New-Object System.Windows.Forms.Panel
    $divider.BackColor = $script:Theme.Border
    $divider.Location = New-Object System.Drawing.Point(14, 34)
    $divider.Size = New-Object System.Drawing.Size(($Width - 28), 1)
    $card.Controls.Add($divider)
    return $card
}

function New-ModernButton {
    param(
        [Parameter(Mandatory = $true)][string]$Text,
        [int]$X = 0,
        [int]$Y = 0,
        [int]$Width = 160,
        [int]$Height = 36,
        [ValidateSet('Primary', 'Secondary', 'Danger', 'Nav')]
        [string]$Variant = 'Secondary'
    )

    $button = New-Object System.Windows.Forms.Button
    $button.Text = $Text
    $button.Location = New-Object System.Drawing.Point($X, $Y)
    $button.Size = New-Object System.Drawing.Size($Width, $Height)
    $button.FlatStyle = 'Flat'
    $button.FlatAppearance.BorderSize = 0
    $button.Cursor = [System.Windows.Forms.Cursors]::Hand
    $button.Font = if ($Variant -in @('Primary', 'Nav')) { $script:FontBold } else { $script:FontBody }

    $colors = switch ($Variant) {
        'Primary' { @{ Bg = $script:Theme.Accent; Hover = $script:Theme.AccentHover; Fg = $script:Theme.TextPrimary } }
        'Danger' { @{ Bg = $script:Theme.Danger; Hover = $script:Theme.DangerHover; Fg = $script:Theme.TextPrimary } }
        'Nav' { @{ Bg = $script:Theme.BgSidebar; Hover = $script:Theme.BgNavActive; Fg = $script:Theme.TextMuted } }
        default { @{ Bg = $script:Theme.Secondary; Hover = $script:Theme.SecHover; Fg = $script:Theme.TextPrimary } }
    }
    $button.BackColor = $colors.Bg
    $button.ForeColor = $colors.Fg
    $button.Tag = @{ Colors = $colors; Active = $false; Variant = $Variant }
    if ($Variant -eq 'Nav') {
        $button.TextAlign = 'MiddleLeft'
        $button.Padding = New-Object System.Windows.Forms.Padding(18, 0, 0, 0)
    }

    $button.Add_MouseEnter({
        if ($this.Enabled -and -not $this.Tag.Active) {
            $this.BackColor = $this.Tag.Colors.Hover
        }
    })
    $button.Add_MouseLeave({
        if ($this.Enabled -and -not $this.Tag.Active) {
            $this.BackColor = $this.Tag.Colors.Bg
        }
    })
    $button.Add_EnabledChanged({
        if ($this.Enabled) {
            $this.BackColor = if ($this.Tag.Active) { $script:Theme.BgNavActive } else { $this.Tag.Colors.Bg }
            $this.ForeColor = $this.Tag.Colors.Fg
        }
        else {
            $this.BackColor = $script:Theme.DisabledBg
            $this.ForeColor = $script:Theme.DisabledFg
        }
    })
    return $button
}

function New-DarkCheckBox {
    param(
        [Parameter(Mandatory = $true)][string]$Text,
        [int]$X,
        [int]$Y,
        [int]$Width = 320
    )

    $checkBox = New-Object System.Windows.Forms.CheckBox
    $checkBox.Text = $Text
    $checkBox.Location = New-Object System.Drawing.Point($X, $Y)
    $checkBox.Size = New-Object System.Drawing.Size($Width, 24)
    $checkBox.Font = $script:FontBody
    $checkBox.ForeColor = $script:Theme.TextPrimary
    $checkBox.BackColor = $script:Theme.BgCard
    $checkBox.UseVisualStyleBackColor = $false
    return $checkBox
}

function Enable-DarkComboBox {
    param([Parameter(Mandatory = $true)][System.Windows.Forms.ComboBox]$Combo)

    $Combo.FlatStyle = 'Flat'
    $Combo.DrawMode = 'OwnerDrawFixed'
    $Combo.ItemHeight = 24
    $Combo.BackColor = $script:Theme.BgMain
    $Combo.ForeColor = $script:Theme.TextPrimary
    $Combo.Add_DrawItem({
        param($sender, $eventArgs)
        if ($eventArgs.Index -lt 0) { return }
        $isSelected = ($eventArgs.State -band [System.Windows.Forms.DrawItemState]::Selected) -ne 0
        $background = if ($isSelected) { $script:Theme.Accent } else { $script:Theme.BgMain }
        $backgroundBrush = New-Object System.Drawing.SolidBrush($background)
        $foregroundBrush = New-Object System.Drawing.SolidBrush($script:Theme.TextPrimary)
        $stringFormat = New-Object System.Drawing.StringFormat
        $stringFormat.LineAlignment = [System.Drawing.StringAlignment]::Center
        try {
            $eventArgs.Graphics.FillRectangle($backgroundBrush, $eventArgs.Bounds)
            $item = $sender.Items[$eventArgs.Index]
            $text = if ($sender.DisplayMember -and $item.PSObject.Properties[$sender.DisplayMember]) {
                [string]$item.($sender.DisplayMember)
            }
            else {
                [string]$item
            }
            $rectangle = New-Object System.Drawing.RectangleF(
                ($eventArgs.Bounds.X + 6),
                $eventArgs.Bounds.Y,
                ($eventArgs.Bounds.Width - 10),
                $eventArgs.Bounds.Height
            )
            $eventArgs.Graphics.DrawString($text, $eventArgs.Font, $foregroundBrush, $rectangle, $stringFormat)
        }
        finally {
            $backgroundBrush.Dispose()
            $foregroundBrush.Dispose()
            $stringFormat.Dispose()
        }
    })
}

function New-FlatProgressBar {
    param([int]$Width = 180, [int]$Height = 6)

    $track = New-Object System.Windows.Forms.Panel
    $track.Size = New-Object System.Drawing.Size($Width, $Height)
    $track.BackColor = $script:Theme.Border
    $fill = New-Object System.Windows.Forms.Panel
    $fill.Size = New-Object System.Drawing.Size(0, $Height)
    $fill.BackColor = $script:Theme.Accent
    $track.Controls.Add($fill)
    $track.Tag = $fill
    return $track
}

function Set-ProgressValue {
    param(
        [int]$Percent,
        [string]$Label = ''
    )

    if ($null -eq $script:progressTrack) { return }
    $clampedPercent = [Math]::Max(0, [Math]::Min(100, $Percent))
    $fill = $script:progressTrack.Tag
    $fill.Left = 0
    $fill.Width = [int]($script:progressTrack.ClientSize.Width * ($clampedPercent / 100.0))
    $fill.Refresh()
    $script:progressTrack.Refresh()
    if ($script:progressLabel) {
        $script:progressLabel.Text = if ($Label) { $Label } else { "Progres: $clampedPercent%" }
        $script:progressLabel.Refresh()
    }
}

function Wait-ForProcessWithProgress {
    param(
        [Parameter(Mandatory = $true)]
        [System.Diagnostics.Process]$Process
    )

    $timer = New-Object System.Windows.Forms.Timer
    $timer.Interval = 45
    $script:progressAnimationPosition = 0
    $timer.Add_Tick({
        $track = $script:progressTrack
        if ($null -eq $track -or $null -eq $track.Tag) { return }

        $fill = $track.Tag
        $fill.Width = [Math]::Min(36, $track.ClientSize.Width)
        $travel = [Math]::Max(0, $track.ClientSize.Width - $fill.Width)
        if ($travel -gt 0) {
            $span = $travel * 2
            $script:progressAnimationPosition = ($script:progressAnimationPosition + 8) % $span
            $fill.Left = if ($script:progressAnimationPosition -le $travel) {
                $script:progressAnimationPosition
            }
            else {
                $span - $script:progressAnimationPosition
            }
        }
        $fill.Refresh()
    })

    $timer.Start()
    try {
        while (-not $Process.HasExited) {
            [System.Windows.Forms.Application]::DoEvents()
            Start-Sleep -Milliseconds 75
        }
        $Process.Refresh()
        return $Process.ExitCode
    }
    finally {
        $timer.Stop()
        $timer.Dispose()
        if ($script:progressTrack -and $script:progressTrack.Tag) {
            $script:progressTrack.Tag.Left = 0
        }
    }
}

function Invoke-WingetProcess {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path,

        [Parameter(Mandatory = $true)]
        [string[]]$Arguments
    )

    $quotedArguments = foreach ($argument in $Arguments) {
        $escapedArgument = [System.Text.RegularExpressions.Regex]::Replace(
            $argument,
            '(\\*)"',
            '$1$1\"'
        )
        $escapedArgument = [System.Text.RegularExpressions.Regex]::Replace(
            $escapedArgument,
            '(\\+)$',
            '$1$1'
        )
        '"{0}"' -f $escapedArgument
    }
    $startInfo = New-Object System.Diagnostics.ProcessStartInfo
    $startInfo.FileName = $Path
    $startInfo.Arguments = $quotedArguments -join ' '
    $startInfo.UseShellExecute = $false
    $startInfo.CreateNoWindow = $true
    $startInfo.RedirectStandardOutput = $true
    $startInfo.RedirectStandardError = $true
    $process = New-Object System.Diagnostics.Process
    $process.StartInfo = $startInfo
    try {
        if (-not $process.Start()) {
            throw "Nu s-a putut porni procesul WinGet: $Path"
        }
        $standardOutputTask = $process.StandardOutput.ReadToEndAsync()
        $standardErrorTask = $process.StandardError.ReadToEndAsync()
        $exitCode = Wait-ForProcessWithProgress -Process $process
        $output = @()
        foreach ($streamText in @(
                $standardOutputTask.GetAwaiter().GetResult()
                $standardErrorTask.GetAwaiter().GetResult()
            )) {
            if (-not [string]::IsNullOrEmpty($streamText)) {
                $output += $streamText -split "`r?`n"
            }
        }

        return [PSCustomObject]@{
            ExitCode = [int]$exitCode
            Output = [string[]]$output
        }
    }
    finally {
        $process.Dispose()
    }
}

function Start-ProgressSequence {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Title,

        [Parameter(Mandatory = $true)]
        [ValidateRange(1, 10000)]
        [int]$Total
    )

    if ($script:progressSequence) {
        throw "Operatiunea '$($script:progressSequence.Title)' are deja un progres activ."
    }

    $script:progressSequence = [PSCustomObject]@{
        Title = $Title
        Total = $Total
        Completed = 0
    }
    Set-ProgressValue -Percent 0 -Label "0/$Total gata - 0%"
}

function Set-ProgressDetail {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Label
    )

    if ($script:progressSequence) {
        $sequence = $script:progressSequence
        $percent = [int][Math]::Floor(($sequence.Completed * 100.0) / $sequence.Total)
        Set-ProgressValue `
            -Percent $percent `
            -Label "$($sequence.Completed)/$($sequence.Total) gata - $percent%"
        if ($script:statusLabel) {
            $script:statusLabel.Text = "Finalizat: $Label"
            $script:statusLabel.Refresh()
        }
    }
    else {
        Set-ProgressValue -Percent 0 -Label 'Progres - 0%'
    }
    if ($script:statusLabel) {
        $script:statusLabel.Text = $Label
        $script:statusLabel.Refresh()
    }
}

function Complete-ProgressStep {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Label
    )

    if (-not $script:progressSequence) { return }
    if ($script:progressSequence.Completed -ge $script:progressSequence.Total) {
        throw 'Progresul a raportat mai multe etape finalizate decat au fost declarate.'
    }

    $script:progressSequence.Completed++
    $sequence = $script:progressSequence
    $percent = [int][Math]::Floor(($sequence.Completed * 100.0) / $sequence.Total)
    Set-ProgressValue `
        -Percent $percent `
        -Label "$($sequence.Completed)/$($sequence.Total) gata - $percent%"
}

function Complete-ProgressSequence {
    if (-not $script:progressSequence) { return }
    if ($script:progressSequence.Completed -ne $script:progressSequence.Total) {
        throw "Secventa '$($script:progressSequence.Title)' s-a incheiat cu $($script:progressSequence.Completed) din $($script:progressSequence.Total) etape raportate."
    }
    Set-ProgressValue -Percent 100 -Label 'Gata - 100%'
    $script:progressSequence = $null
}

function Stop-ProgressSequence {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Label
    )

    if (-not $script:progressSequence) { return }
    $sequence = $script:progressSequence
    $percent = [int][Math]::Floor(($sequence.Completed * 100.0) / $sequence.Total)
    Set-ProgressValue -Percent $percent -Label "Oprit - $percent%"
    $script:progressSequence = $null
    if ($script:statusLabel) {
        $script:statusLabel.Text = $Label
        $script:statusLabel.Refresh()
    }
}

# ==============================
# Afisare status
# ==============================

function Show-Status {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Message
    )

if ($null -ne $script:statusLabel) {
        $script:statusLabel.Text = $Message
        $script:statusLabel.Refresh()
    }
}

# ==============================
# Descarcare fisier
# ==============================

function Invoke-RemoteFileDownload {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Url,

[Parameter(Mandatory = $true)]
        [string]$Destination
    )

    $ownsProgressSequence = $null -eq $script:progressSequence
    if ($ownsProgressSequence) {
Start-ProgressSequence -Title 'Descarcare' -Total 1
    }

try {
        $folder = Split-Path `
            -Path $Destination `
            -Parent

if (-not (Test-Path -LiteralPath $folder)) {
            New-Item `
                -Path $folder `
                -ItemType Directory `
                -Force `
                -ErrorAction Stop | Out-Null
        }

        Set-ProgressDetail -Label "Descarcare $([System.IO.Path]::GetFileName($Destination))"
Show-Status `
            -Message "Se descarca $([System.IO.Path]::GetFileName($Destination))..."

$bitsCommand = Get-Command `
            -Name 'Start-BitsTransfer' `
            -ErrorAction SilentlyContinue

if ($null -ne $bitsCommand) {
            try {
                Start-BitsTransfer `
                    -Source $Url `
                    -Destination $Destination `
                    -DisplayName 'Windows Toolkit' `
                    -Description 'Descarcare fisier' `
                    -ErrorAction Stop
            }
            catch {
                Set-ProgressDetail -Label 'Descarcare alternativa'
                Show-Status `
                    -Message 'BITS a esuat. Se foloseste descarcarea alternativa.'

Invoke-WebRequest `
                    -Uri $Url `
                    -OutFile $Destination `
                    -UseBasicParsing `
                    -ErrorAction Stop
            }
        }
        else {
            Invoke-WebRequest `
                -Uri $Url `
                -OutFile $Destination `
                -UseBasicParsing `
                -ErrorAction Stop
        }

if (-not (Test-Path -LiteralPath $Destination)) {
            throw "Fisierul nu a fost gasit dupa descarcare: $Destination"
        }

if ((Get-Item -LiteralPath $Destination -ErrorAction Stop).Length -eq 0) {
            throw "Fisierul descarcat este gol: $Destination"
        }

        if ($ownsProgressSequence) {
            Complete-ProgressStep -Label 'Descarcare terminata'
            Complete-ProgressSequence
        }
        else {
            Set-ProgressDetail -Label "Descarcat: $([System.IO.Path]::GetFileName($Destination))"
        }
Show-Status -Message 'Descarcarea s-a terminat.'
        return $true
    }
    catch {
        if ($ownsProgressSequence) {
            Stop-ProgressSequence -Label 'Descarcarea a esuat'
        }
        else {
            Set-ProgressDetail -Label 'Descarcare esuata'
        }
        Show-Status -Message 'Descarcarea a esuat.'
        throw "Eroare la descarcare: $($_.Exception.Message)"
    }
}

# ==============================
# Creare shortcut pe Desktop (fara dubluri + fallback pe .exe)
# ==============================

function New-DesktopShortcutFromStartMenu {
    param(
        [Parameter(Mandatory = $true)]
        [string]$AppName
    )

    try {
        $appShortcutMap = @{
            'Google Chrome'                       = @{ Patterns = @('Google Chrome'); Exe = @('chrome.exe') }
            'Brave'                               = @{ Patterns = @('Brave'); Exe = @('brave.exe') }
            'Adobe Acrobat Reader'                = @{ Patterns = @('Adobe Acrobat*', 'Acrobat Reader*'); Exe = @('Acrobat.exe', 'AcroRd32.exe') }
            'TeamViewer'                          = @{ Patterns = @('TeamViewer'); Exe = @('TeamViewer.exe') }
            'UltraViewer'                         = @{ Patterns = @('UltraViewer'); Exe = @('UltraViewer_Desktop.exe') }
            'AnyDesk'                             = @{ Patterns = @('AnyDesk'); Exe = @('AnyDesk.exe') }
            'WinRAR'                              = @{ Patterns = @('WinRAR'); Exe = @('WinRAR.exe') }
            'VLC Media Player'                    = @{ Patterns = @('VLC media player', 'VLC'); Exe = @('vlc.exe') }
            '7-Zip'                               = @{ Patterns = @('7-Zip File Manager', '7-Zip'); Exe = @('7zFM.exe') }
            'Spotify'                             = @{ Patterns = @('Spotify'); Exe = @('Spotify.exe') }
            'Notepad++'                           = @{ Patterns = @('Notepad++'); Exe = @('notepad++.exe') }
            'Java 8 x64 (Temurin / AdoptOpenJDK)' = @{ Skip = $true }
            'Google Earth Pro'                    = @{ Patterns = @('Google Earth Pro'); Exe = @('googleearth.exe') }
            'Winamp'                              = @{ Patterns = @('Winamp'); Exe = @('winamp.exe') }
            'Malwarebytes'                        = @{ Patterns = @('Malwarebytes'); Exe = @('Malwarebytes.exe') }
            'Steam'                               = @{ Patterns = @('Steam'); Exe = @('steam.exe') }
            'Hard Disk Sentinel Standard'         = @{ Patterns = @('Hard Disk Sentinel*'); Exe = @('HDSentinel.exe') }
            'CrystalDiskInfo'                     = @{ Patterns = @('CrystalDiskInfo*'); Exe = @('DiskInfo64.exe', 'DiskInfo32.exe') }
            'HWiNFO'                              = @{ Patterns = @('HWiNFO*'); Exe = @('HWiNFO64.exe', 'HWiNFO32.exe') }
            'CPU-Z'                               = @{ Patterns = @('*CPU-Z*'); Exe = @('cpuz.exe') }
            'GPU-Z'                               = @{ Patterns = @('*GPU-Z*'); Exe = @('GPU-Z*.exe') }
            'CrystalDiskMark'                     = @{ Patterns = @('CrystalDiskMark*'); Exe = @('DiskMark64.exe', 'DiskMark32.exe') }
            'Rufus'                               = @{ Patterns = @('Rufus*'); Exe = @('rufus*.exe') }
            'Everything'                          = @{ Patterns = @('Everything'); Exe = @('Everything.exe') }
            'TreeSize Free'                       = @{ Patterns = @('TreeSize Free*'); Exe = @('TreeSizeFree.exe') }
            'Revo Uninstaller'                    = @{ Patterns = @('Revo Uninstaller*'); Exe = @('RevoUnin.exe') }
            'BlueScreenView'                      = @{ Patterns = @('BlueScreenView*'); Exe = @('BlueScreenView.exe') }
            'OCCT Personal Edition'               = @{ Patterns = @('OCCT*'); Exe = @('OCCT.exe') }
            'FurMark 2'                           = @{ Patterns = @('FurMark*'); Exe = @('FurMark.exe', 'FurMark2.exe') }
            'Cinebench R23'                       = @{ Patterns = @('Cinebench*'); Exe = @('Cinebench.exe') }
            'Autoruns'                            = @{ Patterns = @('Autoruns*'); Exe = @('Autoruns*.exe') }
            'Process Explorer'                    = @{ Patterns = @('Process Explorer*'); Exe = @('procexp*.exe') }
            'Malwarebytes AdwCleaner'             = @{ Patterns = @('AdwCleaner*'); Exe = @('adwcleaner*.exe') }
            'Snappy Driver Installer'             = @{ Patterns = @('Snappy Driver Installer*'); Exe = @('SDI*.exe', 'snappy*.exe') }
        }

        $meta = $appShortcutMap[$AppName]
        if ($null -ne $meta -and $meta.Skip) {
            return 'Skipped'
        }

        $searchPatterns = if ($null -ne $meta -and $meta.Patterns) {
            $meta.Patterns
        }
        else {
            @("*$AppName*")
        }

        $exePatterns = if ($null -ne $meta -and $meta.Exe) {
            $meta.Exe
        }
        else {
            @()
        }

        $userDesktop = [Environment]::GetFolderPath('Desktop')
        $publicDesktop = [Environment]::GetFolderPath('CommonDesktopDirectory')

        if ([string]::IsNullOrWhiteSpace($userDesktop)) {
            return 'NotFound'
        }

        $desktopPaths = @($userDesktop, $publicDesktop) |
            Where-Object { -not [string]::IsNullOrWhiteSpace($_) -and (Test-Path -LiteralPath $_) } |
            Select-Object -Unique

        $wshShell = New-Object -ComObject WScript.Shell

        $testShortcutMatch = {
            param($Item)
            foreach ($pattern in $searchPatterns) {
                if ($Item.BaseName -like $pattern) {
                    return $true
                }
            }
            if ($Item.Extension -eq '.lnk' -and $exePatterns.Count -gt 0) {
                try {
                    $lnk = $wshShell.CreateShortcut($Item.FullName)
                    if ($lnk.TargetPath) {
                        $targetLeaf = [System.IO.Path]::GetFileName($lnk.TargetPath)
                        foreach ($exePattern in $exePatterns) {
                            if ($targetLeaf -like $exePattern) {
                                return $true
                            }
                        }
                    }
                }
                catch { }
            }
            return $false
        }

        # 1. Verificam daca shortcut-ul exista deja pe User Desktop sau pe Public Desktop
        $existingDesktopShortcuts = @()
        foreach ($dPath in $desktopPaths) {
            $items = Get-ChildItem -LiteralPath $dPath -File -ErrorAction SilentlyContinue |
                Where-Object { $_.Extension -in @('.lnk', '.url') }
            foreach ($item in $items) {
                if (& $testShortcutMatch $item) {
                    $existingDesktopShortcuts += $item
                }
            }
        }

        # Daca exista dubluri, stergem dublura de pe User Desktop
        if ($existingDesktopShortcuts.Count -gt 1) {
            $publicMatch = $existingDesktopShortcuts | Where-Object { $_.DirectoryName -eq $publicDesktop } | Select-Object -First 1
            $userMatches = @($existingDesktopShortcuts | Where-Object { $_.DirectoryName -eq $userDesktop })

            if ($null -ne $publicMatch -and $userMatches.Count -gt 0) {
                foreach ($dup in $userMatches) {
                    Remove-Item -LiteralPath $dup.FullName -Force -ErrorAction SilentlyContinue
                }
                return 'AlreadyExists'
            }
            elseif ($userMatches.Count -gt 1) {
                for ($idx = 1; $idx -lt $userMatches.Count; $idx++) {
                    Remove-Item -LiteralPath $userMatches[$idx].FullName -Force -ErrorAction SilentlyContinue
                }
                return 'AlreadyExists'
            }
        }

        if ($existingDesktopShortcuts.Count -ge 1) {
            return 'AlreadyExists'
        }

        # 2. Cautam in Start Menu (User + ProgramData)
        $startMenuPaths = @(
            (Join-Path -Path $env:APPDATA -ChildPath 'Microsoft\Windows\Start Menu\Programs'),
            (Join-Path -Path $env:ProgramData -ChildPath 'Microsoft\Windows\Start Menu\Programs')
        ) | Where-Object { Test-Path -LiteralPath $_ }

        $excludedWords = @('*uninstall*', '*dezinstalare*', '*help*', '*manual*', '*readme*', '*website*', '*license*', '*diagnostic*', '*safe mode*', '*reset*')
        $foundStartMenuShortcut = $null

        foreach ($startMenuPath in $startMenuPaths) {
            $allShortcuts = Get-ChildItem -LiteralPath $startMenuPath -Filter '*.lnk' -File -Recurse -ErrorAction SilentlyContinue |
                Where-Object {
                    $name = $_.BaseName
                    $isExcluded = $false
                    foreach ($ex in $excludedWords) {
                        if ($name -like $ex) {
                            $isExcluded = $true
                            break
                        }
                    }
                    -not $isExcluded
                }

            foreach ($item in $allShortcuts) {
                if (& $testShortcutMatch $item) {
                    $foundStartMenuShortcut = $item
                    break
                }
            }

            if ($null -ne $foundStartMenuShortcut) {
                break
            }
        }

        if ($null -ne $foundStartMenuShortcut) {
            $desktopShortcut = Join-Path -Path $userDesktop -ChildPath $foundStartMenuShortcut.Name
            Copy-Item -LiteralPath $foundStartMenuShortcut.FullName -Destination $desktopShortcut -Force -ErrorAction Stop
            return 'Created'
        }

        # 3. Fallback: cautam direct executabilul (.exe) si cream shortcut-ul pe Desktop
        if ($exePatterns.Count -gt 0) {
            $searchRoots = @(
                $env:ProgramFiles,
                ${env:ProgramFiles(x86)},
                (Join-Path -Path $env:LOCALAPPDATA -ChildPath 'Programs'),
                (Join-Path -Path $env:LOCALAPPDATA -ChildPath 'Microsoft\WinGet\Packages')
            ) | Where-Object { -not [string]::IsNullOrWhiteSpace($_) -and (Test-Path -LiteralPath $_) } | Select-Object -Unique

            $foundExe = $null
            foreach ($root in $searchRoots) {
                foreach ($exePattern in $exePatterns) {
                    $foundExe = Get-ChildItem -LiteralPath $root -Filter $exePattern -File -Recurse -Depth 3 -ErrorAction SilentlyContinue |
                        Where-Object { $_.FullName -notmatch 'Uninstall|Updater|CrashReport' } |
                        Select-Object -First 1
                    if ($null -ne $foundExe) {
                        break
                    }
                }
                if ($null -ne $foundExe) {
                    break
                }
            }

            if ($null -ne $foundExe) {
                $safeShortcutName = ($AppName -replace '[\\/:*?"<>|]', '').Trim() + '.lnk'
                $desktopShortcutPath = Join-Path -Path $userDesktop -ChildPath $safeShortcutName
                $newShortcut = $wshShell.CreateShortcut($desktopShortcutPath)
                $newShortcut.TargetPath = $foundExe.FullName
                $newShortcut.WorkingDirectory = $foundExe.DirectoryName
                $newShortcut.IconLocation = "$($foundExe.FullName),0"
                $newShortcut.Save()
                return 'Created'
            }
        }

        return 'NotFound'
    }
    catch {
        throw "Nu s-a putut crea shortcut-ul pentru ${AppName}: $($_.Exception.Message)"
    }
}

# ==============================
# Instalare aplicatie prin winget
# ==============================

function Test-ChocolateyPackageInstalled {
    param(
        [Parameter(Mandatory = $true)]
        [string]$ChocolateyPath,

        [Parameter(Mandatory = $true)]
        [string]$PackageId
    )

    try {
        $output = @(
            & $ChocolateyPath list --local-only --exact $PackageId --limit-output --no-progress 2>&1 |
                ForEach-Object { $_.ToString() }
        )
        $exitCode = $LASTEXITCODE
        $matchedLine = $output | Where-Object {
            $_ -match ('(?im)^' + [Regex]::Escape($PackageId) + '\|')
        } | Select-Object -First 1
        return ($exitCode -eq 0 -and $null -ne $matchedLine)
    }
    catch {
        return $false
    }
}

function Ensure-WingetAvailable {
    $wingetCommand = Get-Command `
        -Name 'winget.exe' `
        -ErrorAction SilentlyContinue

    if ($null -ne $wingetCommand) {
        return $wingetCommand.Source
    }

    $minimumWindowsVersion = [version]'10.0.17763'
    $currentWindowsVersion = [Environment]::OSVersion.Version
    if ($currentWindowsVersion -lt $minimumWindowsVersion) {
        throw "Microsoft App Installer (winget) necesita Windows 10 versiunea 1809 (build 17763) sau mai nou. Acest PC ruleaza Windows build $($currentWindowsVersion.Build)."
    }

    $installerPath = Join-Path `
        -Path ([System.IO.Path]::GetTempPath()) `
        -ChildPath ('WindowsToolkit-AppInstaller_{0}.msixbundle' -f [Guid]::NewGuid().ToString('N'))
    $storeUrl = 'https://apps.microsoft.com/detail/9nblggh4nns1'
    $registrationError = $null

    try {
        Set-ProgressDetail -Label 'Inregistrare Microsoft App Installer'
        Show-Status -Message 'Se configureaza Microsoft App Installer...'

        try {
            Add-AppxPackage `
                -RegisterByFamilyName `
                -MainPackage 'Microsoft.DesktopAppInstaller_8wekyb3d8bbwe' `
                -ErrorAction Stop
        }
        catch {
            $registrationError = $_.Exception.Message
        }

        for ($attempt = 0; $attempt -lt 5; $attempt++) {
            $wingetCommand = Get-Command `
                -Name 'winget.exe' `
                -ErrorAction SilentlyContinue

            if ($null -ne $wingetCommand) {
                return $wingetCommand.Source
            }

            Start-Sleep -Seconds 1
        }

        Invoke-RemoteFileDownload `
            -Url 'https://aka.ms/getwinget' `
            -Destination $installerPath | Out-Null

        Set-ProgressDetail -Label 'Instalare Microsoft App Installer'
        Show-Status -Message 'Se instaleaza Microsoft App Installer...'
        Add-AppxPackage `
            -Path $installerPath `
            -ErrorAction Stop

        for ($attempt = 0; $attempt -lt 10; $attempt++) {
            $wingetCommand = Get-Command `
                -Name 'winget.exe' `
                -ErrorAction SilentlyContinue

            if ($null -ne $wingetCommand) {
                break
            }

            Start-Sleep -Seconds 1
        }

        if ($null -eq $wingetCommand) {
            Add-AppxPackage `
                -RegisterByFamilyName `
                -MainPackage 'Microsoft.DesktopAppInstaller_8wekyb3d8bbwe' `
                -ErrorAction Stop

            for ($attempt = 0; $attempt -lt 5; $attempt++) {
                $wingetCommand = Get-Command `
                    -Name 'winget.exe' `
                    -ErrorAction SilentlyContinue

                if ($null -ne $wingetCommand) {
                    break
                }

                Start-Sleep -Seconds 1
            }
        }

        if ($null -eq $wingetCommand) {
            throw 'App Installer a fost instalat, dar winget nu este disponibil in aceasta sesiune.'
        }

        return $wingetCommand.Source
    }
    catch {
        $details = $_.Exception.Message
        if ($registrationError) {
            $details = "$details`r`nInregistrarea initiala: $registrationError"
        }

        throw "Nu s-a putut instala sau configura automat Microsoft App Installer. $details`r`nInstaleaza-l din Microsoft Store: $storeUrl"
    }
    finally {
        if (Test-Path -LiteralPath $installerPath -PathType Leaf) {
            try {
                Remove-Item `
                    -LiteralPath $installerPath `
                    -Force `
                    -ErrorAction Stop
            }
            catch {
                Write-Warning "Nu s-a putut sterge pachetul temporar $installerPath : $($_.Exception.Message)"
            }
        }
    }
}


function Install-WingetPackage {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Id,

        [Parameter(Mandatory = $true)]
        [string]$Name,

        [string]$Architecture = '',

        [ref]$FailureReason
    )

    $wingetCommand = Get-Command `
        -Name 'winget.exe' `
        -ErrorAction SilentlyContinue

    if ($null -eq $wingetCommand) {
        $message = 'winget nu este disponibil dupa configurarea Microsoft App Installer.'
        if ($null -ne $FailureReason) {
            $FailureReason.Value = $message
            return $false
        }
        throw $message
    }


    try {
        Set-ProgressDetail -Label "Instalare WinGet: $Name"
        Show-Status -Message "Se instaleaza $Name..."

        $arguments = @(
            'install'
            '--id'
            $Id
            '--exact'
            '--source'
            'winget'
            '--silent'
            '--accept-package-agreements'
            '--accept-source-agreements'
            '--disable-interactivity'
        )

        if ($Architecture) {
            $arguments += @('--architecture', $Architecture)
        }

        $wingetResult = Invoke-WingetProcess `
            -Path $wingetCommand.Source `
            -Arguments $arguments
        $exitCode = $wingetResult.ExitCode
        $output = $wingetResult.Output

        if ($exitCode -ne 0 -and $exitCode -ne 3010) {
            $details = $output -join [Environment]::NewLine
            $message = "Cod winget: $exitCode"
            if (-not [string]::IsNullOrWhiteSpace($details)) {
                $message += "`r`n$details"
            }
            if ($null -ne $FailureReason) {
                $FailureReason.Value = $message
            }
            Show-Status `
                -Message "Instalarea pentru $Name a esuat."

            return $false
        }

        Show-Status `
            -Message "$Name a fost instalat. Se cauta shortcut-ul..."

        Start-Sleep -Seconds 3

        $shortcutResult = 'NotFound'
        $shortcutCreationFailed = $false
        try {
            $shortcutResult = New-DesktopShortcutFromStartMenu `
                -AppName $Name
        }
        catch {
            $shortcutCreationFailed = $true
            Show-Status "$Name a fost instalat, dar shortcut-ul nu a putut fi creat."
            [System.Windows.Forms.MessageBox]::Show(
                $_.Exception.Message,
                'Shortcut - Windows Toolkit',
                [System.Windows.Forms.MessageBoxButtons]::OK,
                [System.Windows.Forms.MessageBoxIcon]::Warning
            ) | Out-Null
        }

        if ($shortcutResult -eq 'Created') {
            Show-Status `
                -Message "$Name a fost instalat si shortcut-ul a fost creat pe Desktop."
        }
        elseif ($shortcutResult -eq 'AlreadyExists') {
            Show-Status `
                -Message "$Name a fost instalat; shortcut-ul exista deja."
        }
        elseif ($shortcutResult -eq 'Skipped') {
            Show-Status `
                -Message "$Name a fost instalat; crearea shortcut-ului nu este necesara."
        }
        elseif (-not $shortcutCreationFailed -and $shortcutResult -eq 'NotFound') {
            Show-Status `
                -Message "$Name a fost instalat, dar shortcut-ul nu a fost gasit."
        }
        elseif (-not $shortcutCreationFailed) {
            throw "Rezultat neasteptat la crearea shortcut-ului pentru $Name : $shortcutResult"
        }

        return $true
    }
    catch {
        Show-Status `
            -Message "Instalarea pentru $Name a esuat."

        if ($null -ne $FailureReason) {
            $FailureReason.Value = $_.Exception.Message
        }
        else {
            [System.Windows.Forms.MessageBox]::Show(
                "Eroare la instalarea aplicatiei ${Name}:`r`n$($_.Exception.Message)",
                'Windows Toolkit - Eroare',
                [System.Windows.Forms.MessageBoxButtons]::OK,
                [System.Windows.Forms.MessageBoxIcon]::Error
            ) | Out-Null
        }

        return $false
    }
}

function Get-ChocolateyPackageIdForWingetId {
    param(
        [Parameter(Mandatory = $true)]
        [string]$WingetId
    )

    $packageIds = @{
        'Google.Chrome' = 'googlechrome'
        'Adobe.Acrobat.Reader.64-bit' = 'adobereader'
        'TeamViewer.TeamViewer' = 'teamviewer'
        'DucFabulous.UltraViewer' = 'ultraviewer'
        'AnyDesk.AnyDesk' = 'anydesk'
        'RARLab.WinRAR' = 'winrar'
        'VideoLAN.VLC' = 'vlc'
        '7zip.7zip' = '7zip'
        'Spotify.Spotify' = 'spotify'
        'Notepad++.Notepad++' = 'notepadplusplus'
        'Google.EarthPro' = 'googleearthpro'
        'Winamp.Winamp' = 'winamp'
        'Malwarebytes.Malwarebytes' = 'malwarebytes'
        'Valve.Steam' = 'steam'
    }

    return $packageIds[$WingetId]
}

function Get-DetectedWindowsBuild {
    $buildNumber = [Environment]::OSVersion.Version.Build
    if ($buildNumber -le 0) {
        throw 'Nu s-a putut detecta build-ul Windows.'
    }
    return [int]$buildNumber
}

function Ensure-ChocolateyAvailable {
    $chocolateyCommand = Get-Command `
        -Name 'choco.exe' `
        -ErrorAction SilentlyContinue
    if ($null -ne $chocolateyCommand) {
        return $chocolateyCommand.Source
    }

    $installerPath = Join-Path `
        -Path ([System.IO.Path]::GetTempPath()) `
        -ChildPath ('WindowsToolkit-Chocolatey_{0}.ps1' -f [Guid]::NewGuid().ToString('N'))
    $installerUrl = 'https://community.chocolatey.org/install.ps1'

    try {
        $previousSecurityProtocol = [Net.ServicePointManager]::SecurityProtocol
        try {
            [Net.ServicePointManager]::SecurityProtocol = `
                $previousSecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
            Invoke-RemoteFileDownload `
                -Url $installerUrl `
                -Destination $installerPath | Out-Null
        }
        finally {
            [Net.ServicePointManager]::SecurityProtocol = $previousSecurityProtocol
        }

        Show-Status -Message 'Se instaleaza managerul Chocolatey...'
        $powershellPath = Join-Path `
            -Path $env:WINDIR `
            -ChildPath 'System32\WindowsPowerShell\v1.0\powershell.exe'
        $startParameters = @{
            FilePath = $powershellPath
            ArgumentList = "-NoProfile -ExecutionPolicy Bypass -File `"$installerPath`""
            PassThru = $true
            WindowStyle = 'Hidden'
            ErrorAction = 'Stop'
        }
        $process = Start-Process @startParameters
        $exitCode = Wait-ForProcessWithProgress -Process $process

        if ($exitCode -ne 0 -and $exitCode -ne 3010) {
            throw "Instalarea Chocolatey a esuat (cod $exitCode)."
        }

        $chocolateyPath = Join-Path `
            -Path $env:ProgramData `
            -ChildPath 'chocolatey\bin\choco.exe'
        if (-not (Test-Path -LiteralPath $chocolateyPath -PathType Leaf)) {
            $chocolateyCommand = Get-Command `
                -Name 'choco.exe' `
                -ErrorAction SilentlyContinue
            if ($null -eq $chocolateyCommand) {
                throw 'Chocolatey a raportat instalarea, dar choco.exe nu este disponibil.'
            }
            $chocolateyPath = $chocolateyCommand.Source
        }

        return $chocolateyPath
    }
    catch {
        throw "Nu s-a putut pregati managerul alternativ Chocolatey. $($_.Exception.Message)"
    }
    finally {
        if (Test-Path -LiteralPath $installerPath -PathType Leaf) {
            Remove-Item -LiteralPath $installerPath -Force -ErrorAction SilentlyContinue
        }
    }
}

function Install-ChocolateyPackages {
    param(
        [Parameter(Mandatory = $true)]
        [PSCustomObject[]]$Apps
    )

    $packageIds = @($Apps | ForEach-Object { $_.ChocolateyId } | Where-Object { $_ })
    if ($packageIds.Count -ne $Apps.Count) {
        throw 'Unele aplicatii selectate nu au un pachet Chocolatey de rezerva.'
    }

    $chocolateyPath = Ensure-ChocolateyAvailable
    $logFolder = Join-Path -Path $env:ProgramData -ChildPath 'chocolatey\logs'
    $logPath = Join-Path `
        -Path $logFolder `
        -ChildPath ('WindowsToolkit-Chocolatey_{0}.log' -f [Guid]::NewGuid().ToString('N'))
    $quotedLogPath = '"' + $logPath + '"'
    $arguments = 'install {0} --yes --no-progress --accept-license --log-file={1}' -f `
        ($packageIds -join ' '), $quotedLogPath
    $startParameters = @{
        FilePath = $chocolateyPath
        ArgumentList = $arguments
        PassThru = $true
        WindowStyle = 'Hidden'
        ErrorAction = 'Stop'
    }

    try {
        Show-Status -Message "Se instaleaza $($Apps.Count) aplicatii prin Chocolatey..."
        $process = Start-Process @startParameters
        $exitCode = Wait-ForProcessWithProgress -Process $process
        Start-Sleep -Milliseconds 500

        $verifiedApps = @()
        $unverifiedApps = @()
        foreach ($app in $Apps) {
            if (Test-ChocolateyPackageInstalled `
                -ChocolateyPath $chocolateyPath `
                -PackageId $app.ChocolateyId) {
                $verifiedApps += $app.Name
            }
            else {
                $unverifiedApps += $app.Name
            }
        }

        if ($exitCode -ne 0 -and $exitCode -ne 3010 -and $unverifiedApps.Count -gt 0) {
            $details = ''
            if (Test-Path -LiteralPath $logPath -PathType Leaf) {
                $details = (Get-Content -LiteralPath $logPath -Tail 30 -ErrorAction SilentlyContinue) -join [Environment]::NewLine
            }
            if ([string]::IsNullOrWhiteSpace($details)) {
                $details = 'Chocolatey nu a furnizat detalii suplimentare.'
            }
            throw "Cod Chocolatey: $exitCode. Nu au putut fi verificate: $($unverifiedApps -join ', ').`r`n$details"
        }

        if ($unverifiedApps.Count -gt 0) {
            throw "Chocolatey nu a confirmat instalarea pentru: $($unverifiedApps -join ', ')."
        }

        return $true
    }
    finally {
        if (Test-Path -LiteralPath $logPath -PathType Leaf) {
            Remove-Item -LiteralPath $logPath -Force -ErrorAction SilentlyContinue
        }
    }
}


function Get-DownloadsFolder {
    $downloadsFolder = [Environment]::GetFolderPath(
        [Environment+SpecialFolder]::UserProfile
    ) | ForEach-Object { Join-Path -Path $_ -ChildPath 'Downloads' }

    $registryFolder = Get-ItemProperty `
        -Path 'Registry::HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders' `
        -Name '{374DE290-123F-4565-9164-39C4925E467B}' `
        -ErrorAction SilentlyContinue

    if ($registryFolder) {
        $resolvedFolder = [Environment]::ExpandEnvironmentVariables(
            $registryFolder.'{374DE290-123F-4565-9164-39C4925E467B}'
        )
        if ($resolvedFolder) {
            $downloadsFolder = $resolvedFolder
        }
    }

    if (-not (Test-Path -LiteralPath $downloadsFolder)) {
        New-Item `
            -Path $downloadsFolder `
            -ItemType Directory `
            -Force `
            -ErrorAction Stop | Out-Null
    }

    return $downloadsFolder
}


function Download-TemurinJre {
    param(
        [Parameter(Mandatory = $true)]
        [string]$JavaVersion,

        [Parameter(Mandatory = $true)]
        [string]$Name
    )

    try {
        Set-ProgressDetail -Label "Cautare installer Java: $Name"
        Show-Status -Message "Se cauta $Name..."
        $apiUrl = 'https://api.adoptium.net/v3/assets/latest/{0}/hotspot?architecture=x64&heap_size=normal&image_type=jre&os=windows' -f $JavaVersion
        $assets = Invoke-RestMethod -Uri $apiUrl -UseBasicParsing -ErrorAction Stop
        $asset = @($assets | Where-Object {
            $_.binary.installer.name -like '*.msi'
        } | Select-Object -First 1)

        if ($asset.Count -eq 0) {
            throw "Nu s-a gasit un installer MSI pentru Java $JavaVersion x64."
        }

        $package = $asset[0].binary.installer
        $downloadsFolder = Get-DownloadsFolder
        $installerPath = Join-Path `
            -Path $downloadsFolder `
            -ChildPath ('Java-{0}-Temurin-x64.msi' -f $JavaVersion)

        Show-Status -Message "Se descarca $Name in Downloads..."
        Invoke-RemoteFileDownload `
            -Url $package.link `
            -Destination $installerPath

        if ($package.checksum) {
            $actualHash = (Get-FileHash -LiteralPath $installerPath -Algorithm SHA256 -ErrorAction Stop).Hash
            if ($actualHash -ne $package.checksum.ToUpperInvariant()) {
                throw 'Checksum-ul installerului Java nu corespunde publicatiei Temurin.'
            }
        }

        Show-Status -Message "$Name a fost descarcat in Downloads."
        Set-ProgressDetail -Label "Instalare Java: $Name"
        $process = Start-Process `
            -FilePath "$env:WINDIR\System32\msiexec.exe" `
            -ArgumentList @('/i', "`"$installerPath`"") `
            -PassThru

        $exitCode = Wait-ForProcessWithProgress -Process $process
        if ($exitCode -ne 0 -and $exitCode -ne 3010) {
            Show-Status -Message "Instalarea pentru $Name a esuat. Cod: $exitCode"
            return $false
        }

        return $true
    }
    catch {
        Show-Status -Message "Descărcarea pentru $Name a esuat."
        [System.Windows.Forms.MessageBox]::Show(
            "Eroare la descărcarea aplicatiei ${Name}:`r`n$($_.Exception.Message)",
            'Windows Toolkit - Eroare',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
        return $false
    }
}


function Download-JarFix {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Url
    )

    $expectedHash = '3A00C5B808954E9DCA76418506EACEC9CB1CB0FD844318A896EBAE787F5EAAE2'

    try {
        $downloadsFolder = Get-DownloadsFolder
        $jarFixPath = Join-Path -Path $downloadsFolder -ChildPath 'JarFix.exe'

        Show-Status -Message 'Se descarca JarFix in Downloads...'
        Invoke-RemoteFileDownload `
            -Url $Url `
            -Destination $jarFixPath

        $actualHash = (Get-FileHash -LiteralPath $jarFixPath -Algorithm SHA256 -ErrorAction Stop).Hash
        if ($actualHash -ne $expectedHash) {
            throw 'Checksum-ul JarFix nu corespunde publicatiei oficiale.'
        }

        Show-Status -Message 'JarFix a fost descarcat in Downloads.'
        Set-ProgressDetail -Label 'Executare JarFix'
        $process = Start-Process `
            -FilePath $jarFixPath `
            -PassThru

        $exitCode = Wait-ForProcessWithProgress -Process $process
        if ($exitCode -ne 0) {
            Show-Status -Message "JarFix s-a terminat cu codul $exitCode."
            return $false
        }

        return $true
    }
    catch {
        Show-Status -Message 'JarFix nu a putut fi descarcat sau executat.'
        [System.Windows.Forms.MessageBox]::Show(
            "Eroare la rularea JarFix:`r`n$($_.Exception.Message)",
            'JarFix - Windows Toolkit',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
        return $false
    }
}


$form = New-Object System.Windows.Forms.Form
$form.Text = 'Windows Toolkit'
$form.Size = New-Object System.Drawing.Size(1020, 680)
$form.MinimumSize = New-Object System.Drawing.Size(940, 620)
$form.StartPosition = 'CenterScreen'
$form.MaximizeBox = $true
$form.FormBorderStyle = 'Sizable'
$form.BackColor = $script:Theme.BgMain
$form.Font = $script:FontBody
Enable-DarkTitleBar -TargetForm $form

$sidebarPanel = New-Object System.Windows.Forms.Panel
$sidebarPanel.Dock = 'Left'
$sidebarPanel.Width = 220
$sidebarPanel.BackColor = $script:Theme.BgSidebar

$contentPanel = New-Object System.Windows.Forms.Panel
$contentPanel.Dock = 'Fill'
$contentPanel.BackColor = $script:Theme.BgMain

$footerPanel = New-Object System.Windows.Forms.Panel
$footerPanel.Dock = 'Bottom'
$footerPanel.Height = 96
$footerPanel.BackColor = $script:Theme.BgSidebar

$footerDivider = New-Object System.Windows.Forms.Panel
$footerDivider.Dock = 'Top'
$footerDivider.Height = 1
$footerDivider.BackColor = $script:Theme.Border
$footerPanel.Controls.Add($footerDivider)

$script:pageHeader = New-Object System.Windows.Forms.Panel
$script:pageHeader.Dock = 'Top'
$script:pageHeader.Height = 70
$script:pageHeader.BackColor = $script:Theme.BgMain

$script:pageTitleLabel = New-Object System.Windows.Forms.Label
$script:pageTitleLabel.Font = $script:FontTitle
$script:pageTitleLabel.ForeColor = $script:Theme.TextPrimary
$script:pageTitleLabel.Location = New-Object System.Drawing.Point(28, 10)
$script:pageTitleLabel.Size = New-Object System.Drawing.Size(700, 28)
$script:pageHeader.Controls.Add($script:pageTitleLabel)

$script:pageSubtitleLabel = New-Object System.Windows.Forms.Label
$script:pageSubtitleLabel.Font = $script:FontSmall
$script:pageSubtitleLabel.ForeColor = $script:Theme.TextMuted
$script:pageSubtitleLabel.Location = New-Object System.Drawing.Point(30, 40)
$script:pageSubtitleLabel.Size = New-Object System.Drawing.Size(740, 20)
$script:pageHeader.Controls.Add($script:pageSubtitleLabel)

$headerDivider = New-Object System.Windows.Forms.Panel
$headerDivider.Dock = 'Bottom'
$headerDivider.Height = 1
$headerDivider.BackColor = $script:Theme.Border
$script:pageHeader.Controls.Add($headerDivider)

$script:pageHost = New-Object System.Windows.Forms.Panel
$script:pageHost.Dock = 'Fill'
$script:pageHost.BackColor = $script:Theme.BgMain
$contentPanel.Controls.Add($script:pageHost)
$contentPanel.Controls.Add($script:pageHeader)

$script:progressSequence = $null
$script:statusLabel = New-Object System.Windows.Forms.Label
$script:statusLabel.Text = 'Ready'
$script:statusLabel.Font = $script:FontSmall
$script:statusLabel.ForeColor = $script:Theme.TextMuted
$script:statusLabel.Location = New-Object System.Drawing.Point(16, 7)
$script:statusLabel.Size = New-Object System.Drawing.Size(740, 24)
$script:statusLabel.AutoEllipsis = $true
$script:statusLabel.TextAlign = [System.Drawing.ContentAlignment]::MiddleLeft
$script:statusLabel.Anchor = 'Top, Left, Right'
$footerPanel.Controls.Add($script:statusLabel)

$script:progressLabel = New-Object System.Windows.Forms.Label
$script:progressLabel.Text = 'Pregatit - 0%'
$script:progressLabel.Font = $script:FontSmall
$script:progressLabel.ForeColor = $script:Theme.TextMuted
$script:progressLabel.Location = New-Object System.Drawing.Point(16, 40)
$script:progressLabel.Size = New-Object System.Drawing.Size(145, 18)
$script:progressLabel.AutoEllipsis = $true
$footerPanel.Controls.Add($script:progressLabel)

$script:progressTrack = New-FlatProgressBar -Width 200 -Height 6
$script:progressTrack.Location = New-Object System.Drawing.Point(16, 66)
$footerPanel.Controls.Add($script:progressTrack)

$script:footerActionHost = New-Object System.Windows.Forms.Panel
$script:footerActionHost.Location = New-Object System.Drawing.Point(390, 42)
$script:footerActionHost.Size = New-Object System.Drawing.Size(620, 50)
$script:footerActionHost.Anchor = 'Top, Right'
$script:footerActionHost.BackColor = $script:Theme.BgSidebar
$footerPanel.Controls.Add($script:footerActionHost)

$script:footerInstallPanel = New-Object System.Windows.Forms.Panel
$script:footerInstallPanel.Dock = 'Fill'
$script:footerInstallPanel.BackColor = $script:Theme.BgSidebar
$script:footerInstallPanel.Visible = $false
$script:footerActionHost.Controls.Add($script:footerInstallPanel)

$script:footerAppServicePanel = New-Object System.Windows.Forms.Panel
$script:footerAppServicePanel.Dock = 'Fill'
$script:footerAppServicePanel.BackColor = $script:Theme.BgSidebar
$script:footerAppServicePanel.Visible = $false
$script:footerActionHost.Controls.Add($script:footerAppServicePanel)

$footerPanel.Add_Resize({
    $script:footerActionHost.Width = [Math]::Max(500, ($this.ClientSize.Width - 390))
    $script:footerActionHost.Left = $this.ClientSize.Width - $script:footerActionHost.Width
    $script:statusLabel.Width = [Math]::Max(145, ($this.ClientSize.Width - 32))
    $progressWidth = [Math]::Max(120, [Math]::Min(240, ($script:footerActionHost.Left - 32)))
    $script:progressTrack.Width = $progressWidth
    $script:progressLabel.Width = [Math]::Min(200, $progressWidth)
})
$form.Controls.Add($contentPanel)
$form.Controls.Add($sidebarPanel)
$form.Controls.Add($footerPanel)

$sidebarTitle = New-Object System.Windows.Forms.Label
$sidebarTitle.Text = 'WINDOWS TOOLKIT'
$sidebarTitle.Font = $script:FontCard
$sidebarTitle.ForeColor = $script:Theme.TextPrimary
$sidebarTitle.Location = New-Object System.Drawing.Point(18, 22)
$sidebarTitle.Size = New-Object System.Drawing.Size(190, 25)
$sidebarPanel.Controls.Add($sidebarTitle)

$sidebarSubtitle = New-Object System.Windows.Forms.Label
$sidebarSubtitle.Text = 'PC maintenance'
$sidebarSubtitle.Font = $script:FontSmall
$sidebarSubtitle.ForeColor = $script:Theme.TextMuted
$sidebarSubtitle.Location = New-Object System.Drawing.Point(18, 48)
$sidebarSubtitle.Size = New-Object System.Drawing.Size(190, 20)
$sidebarPanel.Controls.Add($sidebarSubtitle)

$script:navButtons = @{}
$script:ToolkitPages = @{}
$script:navIndicator = New-Object System.Windows.Forms.Panel
$script:navIndicator.Size = New-Object System.Drawing.Size(3, 42)
$script:navIndicator.BackColor = $script:Theme.Accent
$sidebarPanel.Controls.Add($script:navIndicator)

function New-ToolkitPage {
    param(
        [Parameter(Mandatory = $true)][string]$PageKey,
        [Parameter(Mandatory = $true)][string]$Title,
        [Parameter(Mandatory = $true)][string]$Subtitle
    )

    $page = New-Object System.Windows.Forms.Panel
    $page.Dock = 'Fill'
    $page.AutoScroll = $true
    $page.BackColor = $script:Theme.BgMain
    $page.Visible = $false
    $script:pageHost.Controls.Add($page)
    $script:ToolkitPages[$PageKey] = @{
        Panel = $page
        Title = $Title
        Subtitle = $Subtitle
    }
    return $page
}

function Select-ToolkitPage {
    param([Parameter(Mandatory = $true)][string]$PageKey)

    if (-not $script:ToolkitPages.ContainsKey($PageKey)) {
        throw "Pagina UI necunoscuta: $PageKey."
    }

    foreach ($key in $script:ToolkitPages.Keys) {
        $script:ToolkitPages[$key].Panel.Visible = ($key -eq $PageKey)
    }
    foreach ($key in $script:navButtons.Keys) {
        $button = $script:navButtons[$key]
        $isActive = ($key -eq $PageKey)
        $button.Tag.Active = $isActive
        $button.BackColor = if ($isActive) { $script:Theme.BgNavActive } else { $script:Theme.BgSidebar }
        $button.ForeColor = if ($isActive) { $script:Theme.TextPrimary } else { $script:Theme.TextMuted }
        if ($isActive) {
            $script:navIndicator.Location = New-Object System.Drawing.Point(0, $button.Top)
        }
    }

    $pageInfo = $script:ToolkitPages[$PageKey]
    $script:pageTitleLabel.Text = $pageInfo.Title
    $script:pageSubtitleLabel.Text = $pageInfo.Subtitle
    $script:footerInstallPanel.Visible = ($PageKey -eq 'InstallApps')
    $script:footerAppServicePanel.Visible = ($PageKey -eq 'AppService')
    $script:currentPageKey = $PageKey
    if ($PageKey -eq 'Tweaks') {
        Set-TweaksCardLayout
        Sync-TweaksState
    }
}

$navItems = @(
    [PSCustomObject]@{ Key = 'InstallApps'; Text = 'Install Apps' },
    [PSCustomObject]@{ Key = 'Tweaks'; Text = 'Tweaks' },
    [PSCustomObject]@{ Key = 'Service'; Text = 'Service' },
    [PSCustomObject]@{ Key = 'AppService'; Text = 'App Service' },
    [PSCustomObject]@{ Key = 'WindowsOffice'; Text = 'Windows / Office' }
)
for ($navIndex = 0; $navIndex -lt $navItems.Count; $navIndex++) {
    $navItem = $navItems[$navIndex]
    $navButton = New-ModernButton `
        -Text $navItem.Text `
        -X 16 `
        -Y (92 + ($navIndex * 50)) `
        -Width 188 `
        -Height 42 `
        -Variant 'Nav'
    $navButton.Tag.PageKey = $navItem.Key
    $script:navButtons[$navItem.Key] = $navButton
    $sidebarPanel.Controls.Add($navButton)
    $navButton.Add_Click({
        Select-ToolkitPage -PageKey $this.Tag.PageKey
    })
}
$script:navIndicator.BringToFront()

# 1. Install Apps
$tabApps = New-ToolkitPage `
    -PageKey 'InstallApps' `
    -Title 'Install Apps' `
    -Subtitle 'Alege aplicatiile dorite; descarcarile si instalarile sunt raportate in bara de stare.'

$appList = @(
    [PSCustomObject]@{ Name = 'Google Chrome'; Category = 'Browsere'; Id = 'Google.Chrome'; Architecture = ''; Kind = 'Winget'; Url = ''; Description = 'Browser web pentru site-uri, conturi si aplicatii online.' },
    [PSCustomObject]@{ Name = 'Brave'; Category = 'Browsere'; Id = 'Brave.Brave'; Architecture = ''; Kind = 'Winget'; Url = ''; Description = 'Browser web axat pe confidentialitate, cu blocarea integrata a reclamelor si trackerelor.' },
    [PSCustomObject]@{ Name = 'Adobe Acrobat Reader'; Category = 'Arhivare, PDF & text'; Id = 'Adobe.Acrobat.Reader.64-bit'; Architecture = ''; Kind = 'Winget'; Url = ''; Description = 'Deschide, citeste, semneaza si adnoteaza documente PDF.' },
    [PSCustomObject]@{ Name = 'TeamViewer'; Category = 'Acces la distanta'; Id = 'TeamViewer.TeamViewer'; Architecture = ''; Kind = 'Winget'; Url = ''; Description = 'Acces si asistenta la distanta pentru conectarea la alte calculatoare. Foloseste-l doar cu persoane de incredere.' },
    [PSCustomObject]@{ Name = 'UltraViewer'; Category = 'Acces la distanta'; Id = 'DucFabulous.UltraViewer'; Architecture = ''; Kind = 'Winget'; Url = ''; Description = 'Aplicatie de control si asistenta la distanta pentru calculatoare Windows.' },
    [PSCustomObject]@{ Name = 'AnyDesk'; Category = 'Acces la distanta'; Id = 'AnyDesk.AnyDesk'; Architecture = ''; Kind = 'Winget'; Url = ''; Description = 'Acces la distanta si suport tehnic pentru alte dispozitive. Acorda acces numai persoanelor de incredere.' },
    [PSCustomObject]@{ Name = 'WinRAR'; Category = 'Arhivare, PDF & text'; Id = 'RARLab.WinRAR'; Architecture = ''; Kind = 'Winget'; Url = ''; Description = 'Deschide si creeaza arhive, inclusiv RAR si ZIP.' },
    [PSCustomObject]@{ Name = 'VLC Media Player'; Category = 'Media & gaming'; Id = 'VideoLAN.VLC'; Architecture = ''; Kind = 'Winget'; Url = ''; Description = 'Reda majoritatea formatelor video si audio fara pachete suplimentare de codec-uri.' },
    [PSCustomObject]@{ Name = '7-Zip'; Category = 'Arhivare, PDF & text'; Id = '7zip.7zip'; Architecture = ''; Kind = 'Winget'; Url = ''; Description = 'Arhiveaza si extrage fisiere, inclusiv formate 7z si ZIP.' },
    [PSCustomObject]@{ Name = 'Spotify'; Category = 'Media & gaming'; Id = 'Spotify.Spotify'; Architecture = ''; Kind = 'Winget'; Url = ''; Description = 'Reda muzica, podcasturi si alte continuturi audio online.' },
    [PSCustomObject]@{ Name = 'Notepad++'; Category = 'Arhivare, PDF & text'; Id = 'Notepad++.Notepad++'; Architecture = ''; Kind = 'Winget'; Url = ''; Description = 'Editor de text si cod sursa cu evidentierea sintaxei si functii pentru programare.' },
    [PSCustomObject]@{ Name = 'Java 8 x64 (Temurin JRE)'; Category = 'Java runtime & reparatii'; JavaVersion = '8'; Id = ''; Architecture = 'x64'; Kind = 'JavaDownload'; Url = ''; Description = 'Descarca installerul Java 8 x64 Temurin JRE in Downloads.' },
    [PSCustomObject]@{ Name = 'Java 11 x64 (Temurin JRE)'; Category = 'Java runtime & reparatii'; JavaVersion = '11'; Id = ''; Architecture = 'x64'; Kind = 'JavaDownload'; Url = ''; Description = 'Descarca installerul Java 11 x64 Temurin JRE in Downloads.' },
    [PSCustomObject]@{ Name = 'Java 17 x64 (Temurin JRE)'; Category = 'Java runtime & reparatii'; JavaVersion = '17'; Id = ''; Architecture = 'x64'; Kind = 'JavaDownload'; Url = ''; Description = 'Descarca installerul Java 17 x64 Temurin JRE in Downloads.' },
    [PSCustomObject]@{ Name = 'Java 21 x64 (Temurin JRE)'; Category = 'Java runtime & reparatii'; JavaVersion = '21'; Id = ''; Architecture = 'x64'; Kind = 'JavaDownload'; Url = ''; Description = 'Descarca installerul Java 21 x64 Temurin JRE in Downloads.' },
    [PSCustomObject]@{ Name = 'JarFix'; Category = 'Java runtime & reparatii'; JavaVersion = ''; Id = ''; Architecture = ''; Kind = 'JarFix'; Url = 'https://johann.loefflmann.net/downloads/jarfix.exe'; Description = 'Descarca JarFix in Downloads si repara asocierea fisierelor .jar.' },
    [PSCustomObject]@{ Name = 'Google Earth Pro'; Category = 'Sistem, harti & securitate'; Id = 'Google.EarthPro'; Architecture = ''; Kind = 'Winget'; Url = ''; Description = 'Exploreaza globul cu imagini satelitare, harti si instrumente geografice.' },
    [PSCustomObject]@{ Name = 'Winamp'; Category = 'Media & gaming'; Id = 'Winamp.Winamp'; Architecture = ''; Kind = 'Winget'; Url = ''; Description = 'Player audio pentru colectii muzicale si redare de fisiere locale.' },
    [PSCustomObject]@{ Name = 'Malwarebytes'; Category = 'Sistem, harti & securitate'; Id = 'Malwarebytes.Malwarebytes'; Architecture = ''; Kind = 'Winget'; Url = ''; Description = 'Scaneaza si ajuta la eliminarea malware-ului si a altor programe nedorite.' },
    [PSCustomObject]@{ Name = 'Steam'; Category = 'Media & gaming'; Id = 'Valve.Steam'; Architecture = ''; Kind = 'Winget'; Url = ''; Description = 'Platforma pentru cumpararea, descarcarea si lansarea jocurilor pentru PC.' },
    [PSCustomObject]@{ Name = 'Microsoft App Installer (winget)'; Category = 'Sistem, harti & securitate'; Id = ''; Architecture = ''; Kind = 'AppInstaller'; Url = ''; Description = 'Instaleaza sau configureaza managerul oficial winget necesar pentru instalarea aplicatiilor. Necesita Windows 10 versiunea 1809 (build 17763) sau mai nou.' }
)

$appToolTip = New-Object System.Windows.Forms.ToolTip
$appToolTip.AutoPopDelay = 15000
$appToolTip.InitialDelay = 400
$appToolTip.ReshowDelay = 100
$appToolTip.ShowAlways = $true

$appChecks = @()
$script:appCategoryCards = @()
$script:appChecks = @()

$selectAllAppsButton = New-ModernButton -Text 'Select All' -Width 96 -Height 36 -Variant 'Secondary'
$selectAllAppsButton.Location = New-Object System.Drawing.Point(0, 10)
$script:footerInstallPanel.Controls.Add($selectAllAppsButton)

$appSelectionCountLabel = New-Object System.Windows.Forms.Label
$appSelectionCountLabel.Text = "0 / $($appList.Count) selectate"
$appSelectionCountLabel.Font = $script:FontSmall
$appSelectionCountLabel.ForeColor = $script:Theme.TextMuted
$appSelectionCountLabel.Location = New-Object System.Drawing.Point(106, 18)
$appSelectionCountLabel.Size = New-Object System.Drawing.Size(150, 22)
$script:footerInstallPanel.Controls.Add($appSelectionCountLabel)
$script:appSelectionCountLabel = $appSelectionCountLabel

$installButton = New-ModernButton -Text 'Install Selected' -Width 150 -Height 38 -Variant 'Primary'
$installButton.Top = 9
$installButton.Anchor = 'Top,Right'
$script:footerInstallPanel.Controls.Add($installButton)
$script:footerInstallPanel.Add_Resize({
    $installButton.Left = $this.ClientSize.Width - $installButton.Width - 8
})

function Update-AppSelectionFooter {
    $selectedCount = @($script:appChecks | Where-Object { $_.Checked }).Count
    $script:appSelectionCountLabel.Text = "$selectedCount / $($script:appChecks.Count) selectate"
    $script:appSelectionCountLabel.AccessibleDescription = if ($selectedCount -eq $script:appChecks.Count) {
        'Deselecteaza toate aplicatiile'
    }
    else {
        'Selecteaza toate aplicatiile'
    }
    $selectAllAppsButton.Text = if ($selectedCount -eq $script:appChecks.Count) { 'Deselect All' } else { 'Select All' }
}

$selectAllAppsButton.Add_Click({
    $selectAll = @($script:appChecks | Where-Object { $_.Checked }).Count -lt $script:appChecks.Count
    foreach ($checkBox in $script:appChecks) {
        $checkBox.Checked = $selectAll
    }
    Update-AppSelectionFooter
})

$categoryLayout = @(
    [PSCustomObject]@{ Name = 'Browsere'; Column = 0 },
    [PSCustomObject]@{ Name = 'Media & gaming'; Column = 0 },
    [PSCustomObject]@{ Name = 'Arhivare, PDF & text'; Column = 0 },
    [PSCustomObject]@{ Name = 'Java runtime & reparatii'; Column = 1 },
    [PSCustomObject]@{ Name = 'Acces la distanta'; Column = 1 },
    [PSCustomObject]@{ Name = 'Sistem, harti & securitate'; Column = 1 }
)
$categoryTop = @(15, 15)
foreach ($category in $categoryLayout) {
    $categoryApps = @($appList | Where-Object { $_.Category -eq $category.Name })
    $cardHeight = 50 + ($categoryApps.Count * 30)
    $card = New-CardPanel -Title $category.Name -X 20 -Y $categoryTop[$category.Column] -Width 340 -Height $cardHeight
    $tabApps.Controls.Add($card)

    $categoryChecks = @()
    for ($appIndex = 0; $appIndex -lt $categoryApps.Count; $appIndex++) {
        $app = $categoryApps[$appIndex]
        $check = New-DarkCheckBox -Text $app.Name -X 14 -Y (44 + ($appIndex * 30)) -Width 312
        $check.Tag = $app
        $check.Add_CheckedChanged({ Update-AppSelectionFooter })
        $card.Controls.Add($check)
        $appToolTip.SetToolTip($check, $app.Description)
        $appChecks += $check
        $categoryChecks += $check
    }

    $script:appCategoryCards += [PSCustomObject]@{
        Panel = $card
        Column = $category.Column
        Top = $categoryTop[$category.Column]
        Checks = $categoryChecks
    }
    $categoryTop[$category.Column] += $cardHeight + 12
}
$script:appChecks = $appChecks

function Set-AppCategoryCardLayout {
    $pageWidth = $tabApps.ClientSize.Width
    if ($pageWidth -le 0) {
        $pageWidth = $form.ClientSize.Width - $sidebarPanel.Width
    }
    $cardWidth = [Math]::Max(280, [int][Math]::Floor(($pageWidth - 60) / 2))
    foreach ($cardInfo in $script:appCategoryCards) {
        $cardInfo.Panel.Left = 20 + ($cardInfo.Column * ($cardWidth + 20))
        $cardInfo.Panel.Width = $cardWidth
        $cardInfo.Panel.Controls[0].Width = $cardWidth - 28
        $cardInfo.Panel.Controls[1].Width = $cardWidth - 28
        foreach ($checkBox in $cardInfo.Checks) {
            $checkBox.Width = $cardWidth - 28
        }
    }
}
$tabApps.Add_Resize({ Set-AppCategoryCardLayout })
Set-AppCategoryCardLayout
Update-AppSelectionFooter

$installButton.Add_Click({
    $selected = @(
        $appChecks |
            Where-Object { $_.Checked }
    )

if ($selected.Count -eq 0) {
        [System.Windows.Forms.MessageBox]::Show(
            'Selecteaza cel putin o aplicatie.',
            'Windows Toolkit'
        )
        return
    }

$installButton.Enabled = $false

try {
        $wingetSelected = @(
            $selected |
                Where-Object { $_.Tag.Kind -eq 'Winget' }
        )
        $appInstallerSelected = @(
            $selected |
                Where-Object { $_.Tag.Kind -eq 'AppInstaller' }
        )

        $needsWingetSetup = $wingetSelected.Count -gt 0 -or $appInstallerSelected.Count -gt 0
        $progressTotal = $selected.Count
        if ($needsWingetSetup) { $progressTotal++ }
        Start-ProgressSequence -Title 'Install Apps' -Total $progressTotal

        $wingetReady = $false
        $wingetSetupError = ''
        if ($needsWingetSetup) {
            try {
                Set-ProgressDetail -Label 'Detectare versiune Windows si WinGet'
                $wingetCommand = Get-Command `
                    -Name 'winget.exe' `
                    -ErrorAction SilentlyContinue
                if ($null -ne $wingetCommand) {
                    $wingetReady = $true
                    Complete-ProgressStep -Label 'WinGet existent detectat'
                }
                else {
                    $windowsBuild = Get-DetectedWindowsBuild
                    if ($windowsBuild -lt 17763) {
                        throw "Windows build $windowsBuild nu este compatibil oficial cu WinGet; se va incerca managerul alternativ."
                    }
                    Ensure-WingetAvailable | Out-Null
                    $wingetReady = $true
                    Complete-ProgressStep -Label 'WinGet pregatit'
                }
            }
            catch {
                $wingetSetupError = $_.Exception.Message
                Complete-ProgressStep -Label 'WinGet indisponibil; fallback activ'
            }
        }

        $failedApps = @()
        $fallbackApps = @()
        $fallbackReasons = @{}
        $completedApps = 0
        foreach ($item in $selected) {
            Set-ProgressDetail -Label "$($completedApps + 1)/$($selected.Count): $($item.Tag.Name)"
            $installed = $false
            $queuedForFallback = $false
            $failureReason = ''

            if ($item.Tag.Kind -eq 'AppInstaller') {
                if ($wingetReady) {
                    Show-Status -Message 'Microsoft App Installer (winget) este disponibil.'
                    $installed = $true
                }
                else {
                    $failureReason = if ($wingetSetupError) {
                        $wingetSetupError
                    }
                    else {
                        'WinGet nu este disponibil pe acest sistem.'
                    }
                }
            }
            elseif ($item.Tag.Kind -eq 'JarFix') {
                $installed = Download-JarFix -Url $item.Tag.Url
            }
            elseif ($item.Tag.Kind -eq 'JavaDownload') {
                $installed = Download-TemurinJre `
                    -JavaVersion $item.Tag.JavaVersion `
                    -Name $item.Tag.Name
            }
            else {
                if ($wingetReady) {
                    $wingetFailureReason = ''
                    $installed = Install-WingetPackage `
                        -Id $item.Tag.Id `
                        -Name $item.Tag.Name `
                        -Architecture $item.Tag.Architecture `
                        -FailureReason ([ref]$wingetFailureReason)
                    if (-not $installed) {
                        $failureReason = $wingetFailureReason
                    }
                }
                else {
                    $failureReason = $wingetSetupError
                }

                $chocolateyId = Get-ChocolateyPackageIdForWingetId -WingetId $item.Tag.Id
                if (-not $installed -and $chocolateyId) {
                    $fallbackApps += [PSCustomObject]@{
                        Name = $item.Tag.Name
                        Id = $item.Tag.Id
                        ChocolateyId = $chocolateyId
                    }
                    $fallbackReasons[$item.Tag.Name] = $failureReason
                    $queuedForFallback = $true
                    Show-Status -Message "$($item.Tag.Name): WinGet indisponibil; se va incerca Chocolatey."
                }
            }

            if (-not $installed) {
                if (-not $queuedForFallback) {
                    if (-not $failureReason) {
                        $failureReason = 'Nu s-a gasit un manager compatibil pentru aplicatie.'
                    }
                    $failedApps += "$($item.Tag.Name): $failureReason"
                }
            }
            $completedApps++
            if (-not $queuedForFallback) {
                Complete-ProgressStep -Label $item.Tag.Name
            }
        }

        if ($fallbackApps.Count -gt 0) {
            $fallbackNames = ($fallbackApps | ForEach-Object { $_.Name }) -join ', '
            $fallbackChoice = [System.Windows.Forms.MessageBox]::Show(
                "WinGet nu a putut instala: $fallbackNames.`r`n`r`nSe poate incerca Chocolatey, care instaleaza pachete din depozitul comunitar oficial. Continui?",
                'Windows Toolkit - Instalare alternativa',
                [System.Windows.Forms.MessageBoxButtons]::YesNo,
                [System.Windows.Forms.MessageBoxIcon]::Question
            )

            if ($fallbackChoice -eq [System.Windows.Forms.DialogResult]::Yes) {
                try {
                    Install-ChocolateyPackages -Apps $fallbackApps | Out-Null
                    foreach ($app in $fallbackApps) {
                        try {
                            $shortcutResult = New-DesktopShortcutFromStartMenu -AppName $app.Name
                            if ($shortcutResult -eq 'Created') {
                                Show-Status -Message "$($app.Name) instalat prin Chocolatey; shortcut creat."
                            }
                            elseif ($shortcutResult -eq 'AlreadyExists') {
                                Show-Status -Message "$($app.Name) instalat prin Chocolatey; shortcut-ul exista deja."
                            }
                        }
                        catch {
                            Show-Status -Message "$($app.Name) instalat prin Chocolatey; shortcut-ul nu a putut fi creat."
                        }
                        Complete-ProgressStep -Label $app.Name
                    }
                }
                catch {
                    foreach ($app in $fallbackApps) {
                        $priorFailure = $fallbackReasons[$app.Name]
                        $failedApps += if ($priorFailure) {
                            "$($app.Name): WinGet: $priorFailure; Chocolatey: $($_.Exception.Message)"
                        }
                        else {
                            "$($app.Name): $($_.Exception.Message)"
                        }
                        Complete-ProgressStep -Label $app.Name
                    }
                }
            }
            else {
                foreach ($app in $fallbackApps) {
                    $failedApps += "$($app.Name): instalarea alternativa a fost anulata."
                    Complete-ProgressStep -Label $app.Name
                }
            }
        }

        Complete-ProgressSequence
        if ($failedApps.Count -gt 0) {
            Show-Status "Instalare terminata: $($failedApps.Count) aplicatii esuate."
            [System.Windows.Forms.MessageBox]::Show(
                "Nu s-au putut instala toate aplicatiile:`r`n`r`n$($failedApps -join [Environment]::NewLine)",
                'Windows Toolkit - Rezultat instalare',
                [System.Windows.Forms.MessageBoxButtons]::OK,
                [System.Windows.Forms.MessageBoxIcon]::Warning
            ) | Out-Null
        }
        else {
            Show-Status 'Instalarea aplicatiilor s-a terminat.'
        }
    }
    catch {
        Stop-ProgressSequence -Label 'Instalarea a fost oprita'
        Show-Status 'Instalarea aplicatiilor s-a oprit din cauza unei erori neasteptate.'
        [System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message,
            'Windows Toolkit - Eroare',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
    }
    finally {
        $installButton.Enabled = $true
    }
})

# 2. Tweaks
$tabPerformance = New-ToolkitPage `
    -PageKey 'Tweaks' `
    -Title 'Tweaks' `
    -Subtitle 'Performanta, teme si optiuni pentru Windows.'

$script:isSyncingTweaksUi = $true
$tweakPowerCard = New-CardPanel -Title 'Performanta si alimentare' -X 20 -Y 15 -Width 700 -Height 360
$tweakThemeCard = New-CardPanel -Title 'Tema Windows si aplicatii' -X 20 -Y 385 -Width 700 -Height 310
$tweakMenuCard = New-CardPanel -Title 'Meniu contextual Windows 11' -X 20 -Y 705 -Width 700 -Height 120
$tabPerformance.Controls.Add($tweakPowerCard)
$tabPerformance.Controls.Add($tweakThemeCard)
$tabPerformance.Controls.Add($tweakMenuCard)

# ==================================================
# Tema Windows
# ==================================================

function Set-WindowsTheme {
    param(
        [Parameter(Mandatory = $true)]
        [string]$ThemeName,

        [Parameter(Mandatory = $true)]
        [ValidateRange(0, 1)]
        [int]$AppsUseLightTheme,

        [Parameter(Mandatory = $true)]
        [ValidateRange(0, 1)]
        [int]$SystemUsesLightTheme
    )

    try {
        $darkPath = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'

        New-Item `
            -Path $darkPath `
            -Force `
            -ErrorAction Stop | Out-Null

        $themeSettings = @{
            AppsUseLightTheme    = $AppsUseLightTheme
            SystemUsesLightTheme = $SystemUsesLightTheme
        }
        foreach ($setting in $themeSettings.Keys) {
            New-ItemProperty `
                -Path $darkPath `
                -Name $setting `
                -PropertyType DWord `
                -Value $themeSettings[$setting] `
                -Force `
                -ErrorAction Stop | Out-Null
        }

        $appliedSettings = Get-ItemProperty `
            -LiteralPath $darkPath `
            -Name 'AppsUseLightTheme', 'SystemUsesLightTheme' `
            -ErrorAction Stop
        if ($appliedSettings.AppsUseLightTheme -ne $AppsUseLightTheme -or
            $appliedSettings.SystemUsesLightTheme -ne $SystemUsesLightTheme) {
            throw 'Windows nu a confirmat valorile temei in registru.'
        }

        if ($null -eq ('WindowsToolkitThemeRefresh' -as [type])) {
            Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;

public static class WindowsToolkitThemeRefresh
{
    [DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    public static extern IntPtr SendMessageTimeout(
        IntPtr hWnd,
        uint msg,
        UIntPtr wParam,
        string lParam,
        uint flags,
        uint timeout,
        out UIntPtr result);
}
'@ -ErrorAction Stop
        }

        $messageResult = [UIntPtr]::Zero
        $broadcastResult = [WindowsToolkitThemeRefresh]::SendMessageTimeout(
            [IntPtr]0xffff,
            0x001A,
            [UIntPtr]::Zero,
            'ImmersiveColorSet',
            0x0002,
            5000,
            [ref]$messageResult
        )
        if ($broadcastResult -eq [IntPtr]::Zero) {
            $nativeError = [Runtime.InteropServices.Marshal]::GetLastWin32Error()
            throw "Windows nu a propagat schimbarea temei (cod $nativeError)."
        }

        Show-Status "Tema $ThemeName a fost aplicata. Redeschide aplicatiile care nu si-au actualizat aspectul."
    }
    catch {
        Show-Status "Aplicarea temei $ThemeName a esuat."
        [System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message,
            'Windows Toolkit - Eroare',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
    }
}

function Get-WindowsPersonalizationState {
    $path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
    $properties = Get-ItemProperty -LiteralPath $path -ErrorAction SilentlyContinue
    $values = @{}
    foreach ($name in @('AppsUseLightTheme', 'SystemUsesLightTheme', 'EnableTransparency', 'ColorPrevalence')) {
        $property = if ($properties) { $properties.PSObject.Properties[$name] } else { $null }
        if ($null -ne $property) {
            $values[$name] = [int]$property.Value
        }
        elseif ($name -eq 'EnableTransparency') {
            $values[$name] = 1
        }
        elseif ($name -eq 'ColorPrevalence') {
            $values[$name] = 0
        }
        else {
            $values[$name] = $null
        }
    }
    return $values
}

function Set-WindowsPersonalizationValue {
    param(
        [Parameter(Mandatory = $true)][ValidateSet('EnableTransparency', 'ColorPrevalence')][string]$Name,
        [Parameter(Mandatory = $true)][ValidateRange(0, 1)][int]$Value
    )

    $path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
    New-Item -Path $path -Force -ErrorAction Stop | Out-Null
    New-ItemProperty -LiteralPath $path -Name $Name -PropertyType DWord -Value $Value -Force -ErrorAction Stop | Out-Null
    $written = (Get-ItemProperty -LiteralPath $path -Name $Name -ErrorAction Stop).$Name
    if ([int]$written -ne $Value) {
        throw "Windows nu a confirmat valoarea $Name in registru."
    }

    $state = Get-WindowsPersonalizationState
    $appsValue = if ($null -eq $state.AppsUseLightTheme) { 1 } else { [int]$state.AppsUseLightTheme }
    $systemValue = if ($null -eq $state.SystemUsesLightTheme) { 1 } else { [int]$state.SystemUsesLightTheme }
    Set-WindowsTheme -ThemeName 'Personalizare' -AppsUseLightTheme $appsValue -SystemUsesLightTheme $systemValue
}

function Sync-TweaksThemeState {
    if ($null -eq $script:themeStateLabel) { return }
    $state = Get-WindowsPersonalizationState
    $appsDark = $state.AppsUseLightTheme -eq 0
    $systemDark = $state.SystemUsesLightTheme -eq 0

    if ($null -eq $state.AppsUseLightTheme -or $null -eq $state.SystemUsesLightTheme) {
        $script:themeStateLabel.Text = 'Stare curenta: Implicit (cel putin o valoare nu este configurata)'
        $script:themeMasterStateLabel.Text = 'Implicit'
    }
    elseif ($appsDark -and $systemDark) {
        $script:themeStateLabel.Text = 'Stare curenta: Dark (Sistem & Aplicatii)'
        $script:themeMasterStateLabel.Text = 'Dark'
    }
    elseif (-not $appsDark -and -not $systemDark) {
        $script:themeStateLabel.Text = 'Stare curenta: Light (Sistem & Aplicatii)'
        $script:themeMasterStateLabel.Text = 'Light'
    }
    else {
        $appsLabel = if ($appsDark) { 'Dark' } else { 'Light' }
        $systemLabel = if ($systemDark) { 'Dark' } else { 'Light' }
        $script:themeStateLabel.Text = "Stare curenta: Mixt (Aplicatii: $appsLabel | Windows: $systemLabel)"
        $script:themeMasterStateLabel.Text = 'Mixt'
    }

    $script:isSyncingTweaksUi = $true
    try {
        $script:themeMasterToggle.Checked = ($appsDark -and $systemDark)
        $script:themeAppsToggle.Checked = $appsDark
        $script:themeSystemToggle.Checked = $systemDark
        $script:themeTransparencyToggle.Checked = ($state.EnableTransparency -eq 1)
        $script:themeAccentToggle.Checked = ($state.ColorPrevalence -eq 1)
    }
    finally {
        $script:isSyncingTweaksUi = $false
    }
}

$script:themeStateLabel = New-Object System.Windows.Forms.Label
$script:themeStateLabel.Location = New-Object System.Drawing.Point(14, 40)
$script:themeStateLabel.Size = New-Object System.Drawing.Size(480, 22)
$script:themeStateLabel.Font = $script:FontSmall
$script:themeStateLabel.ForeColor = $script:Theme.TextMuted
$tweakThemeCard.Controls.Add($script:themeStateLabel)

$themeRefreshButton = New-ModernButton -Text 'Reimprospateaza starea' -Width 170 -Height 30 -Variant 'Secondary'
$themeRefreshButton.Location = New-Object System.Drawing.Point(510, 36)
$themeRefreshButton.Add_Click({ Sync-TweaksState })
$tweakThemeCard.Controls.Add($themeRefreshButton)

$script:themeMasterToggle = New-ToggleSwitch
$script:themeMasterToggle.Location = New-Object System.Drawing.Point(16, 76)
$tweakThemeCard.Controls.Add($script:themeMasterToggle)
$themeMasterTitle = New-Object System.Windows.Forms.Label
$themeMasterTitle.Text = 'Mod Intunecat (Tot sistemul)'
$themeMasterTitle.Location = New-Object System.Drawing.Point(116, 73)
$themeMasterTitle.Size = New-Object System.Drawing.Size(400, 20)
$themeMasterTitle.ForeColor = $script:Theme.TextPrimary
$themeMasterTitle.Font = $script:FontBody
$tweakThemeCard.Controls.Add($themeMasterTitle)
$themeMasterDescription = New-Object System.Windows.Forms.Label
$themeMasterDescription.Text = 'Comuta simultan tema Windows si tema aplicatiilor.'
$themeMasterDescription.Location = New-Object System.Drawing.Point(116, 92)
$themeMasterDescription.Size = New-Object System.Drawing.Size(410, 18)
$themeMasterDescription.ForeColor = $script:Theme.TextMuted
$themeMasterDescription.Font = $script:FontSmall
$tweakThemeCard.Controls.Add($themeMasterDescription)
$script:themeMasterStateLabel = New-Object System.Windows.Forms.Label
$script:themeMasterStateLabel.Location = New-Object System.Drawing.Point(510, 80)
$script:themeMasterStateLabel.Size = New-Object System.Drawing.Size(150, 20)
$script:themeMasterStateLabel.ForeColor = $script:Theme.Accent
$tweakThemeCard.Controls.Add($script:themeMasterStateLabel)

$script:themeAppsToggle = New-ToggleSwitch
$script:themeAppsToggle.Location = New-Object System.Drawing.Point(16, 120)
$tweakThemeCard.Controls.Add($script:themeAppsToggle)
$themeAppsTitle = New-Object System.Windows.Forms.Label
$themeAppsTitle.Text = 'Tema Aplicatii (Apps)'
$themeAppsTitle.Location = New-Object System.Drawing.Point(116, 117)
$themeAppsTitle.Size = New-Object System.Drawing.Size(410, 20)
$themeAppsTitle.ForeColor = $script:Theme.TextPrimary
$tweakThemeCard.Controls.Add($themeAppsTitle)
$themeAppsDescription = New-Object System.Windows.Forms.Label
$themeAppsDescription.Text = 'Light (OFF) / Dark (ON) - setarea AppsUseLightTheme.'
$themeAppsDescription.Location = New-Object System.Drawing.Point(116, 136)
$themeAppsDescription.Size = New-Object System.Drawing.Size(460, 18)
$themeAppsDescription.ForeColor = $script:Theme.TextMuted
$themeAppsDescription.Font = $script:FontSmall
$tweakThemeCard.Controls.Add($themeAppsDescription)

$script:themeSystemToggle = New-ToggleSwitch
$script:themeSystemToggle.Location = New-Object System.Drawing.Point(16, 164)
$tweakThemeCard.Controls.Add($script:themeSystemToggle)
$themeSystemTitle = New-Object System.Windows.Forms.Label
$themeSystemTitle.Text = 'Tema Sistem Windows (Taskbar / Start)'
$themeSystemTitle.Location = New-Object System.Drawing.Point(116, 161)
$themeSystemTitle.Size = New-Object System.Drawing.Size(450, 20)
$themeSystemTitle.ForeColor = $script:Theme.TextPrimary
$tweakThemeCard.Controls.Add($themeSystemTitle)
$themeSystemDescription = New-Object System.Windows.Forms.Label
$themeSystemDescription.Text = 'Light (OFF) / Dark (ON) - setarea SystemUsesLightTheme.'
$themeSystemDescription.Location = New-Object System.Drawing.Point(116, 180)
$themeSystemDescription.Size = New-Object System.Drawing.Size(460, 18)
$themeSystemDescription.ForeColor = $script:Theme.TextMuted
$themeSystemDescription.Font = $script:FontSmall
$tweakThemeCard.Controls.Add($themeSystemDescription)

$script:themeTransparencyToggle = New-ToggleSwitch
$script:themeTransparencyToggle.Location = New-Object System.Drawing.Point(16, 208)
$tweakThemeCard.Controls.Add($script:themeTransparencyToggle)
$themeTransparencyTitle = New-Object System.Windows.Forms.Label
$themeTransparencyTitle.Text = 'Efecte de transparenta (Mica / Acrylic)'
$themeTransparencyTitle.Location = New-Object System.Drawing.Point(116, 205)
$themeTransparencyTitle.Size = New-Object System.Drawing.Size(460, 20)
$themeTransparencyTitle.ForeColor = $script:Theme.TextPrimary
$tweakThemeCard.Controls.Add($themeTransparencyTitle)
$themeTransparencyDescription = New-Object System.Windows.Forms.Label
$themeTransparencyDescription.Text = 'Comuta EnableTransparency din setarile de personalizare.'
$themeTransparencyDescription.Location = New-Object System.Drawing.Point(116, 224)
$themeTransparencyDescription.Size = New-Object System.Drawing.Size(460, 18)
$themeTransparencyDescription.ForeColor = $script:Theme.TextMuted
$themeTransparencyDescription.Font = $script:FontSmall
$tweakThemeCard.Controls.Add($themeTransparencyDescription)

$script:themeAccentToggle = New-ToggleSwitch
$script:themeAccentToggle.Location = New-Object System.Drawing.Point(16, 252)
$tweakThemeCard.Controls.Add($script:themeAccentToggle)
$themeAccentTitle = New-Object System.Windows.Forms.Label
$themeAccentTitle.Text = 'Culoare accent pe Start si Taskbar'
$themeAccentTitle.Location = New-Object System.Drawing.Point(116, 249)
$themeAccentTitle.Size = New-Object System.Drawing.Size(460, 20)
$themeAccentTitle.ForeColor = $script:Theme.TextPrimary
$tweakThemeCard.Controls.Add($themeAccentTitle)
$themeAccentDescription = New-Object System.Windows.Forms.Label
$themeAccentDescription.Text = 'Comuta ColorPrevalence din setarile de personalizare.'
$themeAccentDescription.Location = New-Object System.Drawing.Point(116, 268)
$themeAccentDescription.Size = New-Object System.Drawing.Size(460, 18)
$themeAccentDescription.ForeColor = $script:Theme.TextMuted
$themeAccentDescription.Font = $script:FontSmall
$tweakThemeCard.Controls.Add($themeAccentDescription)

$script:themeMasterToggle.Add_CheckedChanged({
    if ($script:isSyncingTweaksUi) { return }
    $value = if ($script:themeMasterToggle.Checked) { 0 } else { 1 }
    Set-WindowsTheme -ThemeName 'Master' -AppsUseLightTheme $value -SystemUsesLightTheme $value
    Sync-TweaksThemeState
})
$script:themeAppsToggle.Add_CheckedChanged({
    if ($script:isSyncingTweaksUi) { return }
    $current = Get-WindowsPersonalizationState
    $appsValue = if ($script:themeAppsToggle.Checked) { 0 } else { 1 }
    $systemValue = if ($null -eq $current.SystemUsesLightTheme) { 1 } else { [int]$current.SystemUsesLightTheme }
    Set-WindowsTheme -ThemeName 'Aplicatii' -AppsUseLightTheme $appsValue -SystemUsesLightTheme $systemValue
    Sync-TweaksThemeState
})
$script:themeSystemToggle.Add_CheckedChanged({
    if ($script:isSyncingTweaksUi) { return }
    $current = Get-WindowsPersonalizationState
    $appsValue = if ($null -eq $current.AppsUseLightTheme) { 1 } else { [int]$current.AppsUseLightTheme }
    $systemValue = if ($script:themeSystemToggle.Checked) { 0 } else { 1 }
    Set-WindowsTheme -ThemeName 'Windows' -AppsUseLightTheme $appsValue -SystemUsesLightTheme $systemValue
    Sync-TweaksThemeState
})
$script:themeTransparencyToggle.Add_CheckedChanged({
    if ($script:isSyncingTweaksUi) { return }
    Set-WindowsPersonalizationValue -Name 'EnableTransparency' -Value ([int]$script:themeTransparencyToggle.Checked)
    Sync-TweaksThemeState
})
$script:themeAccentToggle.Add_CheckedChanged({
    if ($script:isSyncingTweaksUi) { return }
    Set-WindowsPersonalizationValue -Name 'ColorPrevalence' -Value ([int]$script:themeAccentToggle.Checked)
    Sync-TweaksThemeState
})

# ==============================
# Meniu contextual Windows 11
# ==============================

$oldMenuSubKey = 'Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}'
$oldMenuInprocSubKey = "$oldMenuSubKey\InprocServer32"
$windowsBuild = [Environment]::OSVersion.Version.Build

$oldMenuLabel = New-Object System.Windows.Forms.Label
$oldMenuLabel.Text = 'Schimba meniul contextual intre varianta clasica si cea noua.'
$oldMenuLabel.Location = New-Object System.Drawing.Point(14, 43)
$oldMenuLabel.Size = New-Object System.Drawing.Size(660, 22)
$oldMenuLabel.Font = $script:FontSmall
$oldMenuLabel.ForeColor = $script:Theme.TextMuted
$tweakMenuCard.Controls.Add($oldMenuLabel)

$oldMenuInfoLabel = New-Object System.Windows.Forms.Label
$oldMenuInfoLabel.Text = if ($windowsBuild -ge 22000) {
    'Explorer se va reporni. Politicile Windows pot bloca modificarea.'
}
else {
    'Optiunile sunt doar pentru Windows 11; Windows 10 foloseste deja meniul clasic.'
}
$oldMenuInfoLabel.Location = New-Object System.Drawing.Point(14, 64)
$oldMenuInfoLabel.Size = New-Object System.Drawing.Size(660, 24)
$oldMenuInfoLabel.Font = $script:FontSmall
$oldMenuInfoLabel.ForeColor = $script:Theme.TextMuted
$tweakMenuCard.Controls.Add($oldMenuInfoLabel)

function Restart-ExplorerForMenuChange {
    $currentSessionId = (Get-Process -Id $PID -ErrorAction Stop).SessionId
    $explorerProcesses = @(
        Get-Process -Name explorer -ErrorAction SilentlyContinue |
            Where-Object { $_.SessionId -eq $currentSessionId }
    )
    foreach ($explorerProcess in $explorerProcesses) {
        Stop-Process -Id $explorerProcess.Id -Force -ErrorAction Stop
    }

    foreach ($explorerProcess in $explorerProcesses) {
        try {
            Wait-Process -Id $explorerProcess.Id -Timeout 10 -ErrorAction Stop
        }
        catch {
            if (Get-Process -Id $explorerProcess.Id -ErrorAction SilentlyContinue) {
                throw "Explorer (PID $($explorerProcess.Id)) nu s-a inchis."
            }
        }
    }

    if (-not (
        Get-Process -Name explorer -ErrorAction SilentlyContinue |
            Where-Object { $_.SessionId -eq $currentSessionId }
    )) {
        Start-Process -FilePath "$env:WINDIR\explorer.exe" -ErrorAction Stop
    }

    $deadline = (Get-Date).AddSeconds(15)
    while (-not (
        Get-Process -Name explorer -ErrorAction SilentlyContinue |
            Where-Object { $_.SessionId -eq $currentSessionId }
    )) {
        if ((Get-Date) -ge $deadline) {
            throw 'Explorer nu a repornit in intervalul asteptat.'
        }
        Start-Sleep -Milliseconds 250
    }
}

function Set-Windows11ContextMenu {
    param(
        [Parameter(Mandatory = $true)]
        [bool]$UseClassicMenu
    )

    if ($windowsBuild -lt 22000) {
        throw 'Aceasta setare este doar pentru Windows 11. Windows 10 foloseste deja meniul contextual clasic.'
    }

    $registryKey = $null
    try {
        $registryKey = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($oldMenuInprocSubKey, $UseClassicMenu)
        $currentlyClassic = $false
        $hasDefaultValue = $false
        if ($null -ne $registryKey) {
            $hasDefaultValue = $registryKey.GetValueNames() -contains ''
            if ($hasDefaultValue) {
                $defaultValue = $registryKey.GetValue('', $null)
                $currentlyClassic = ($defaultValue -is [string] -and $defaultValue -eq '')
            }
            $registryKey.Close()
            $registryKey = $null
        }

        if ($currentlyClassic -eq $UseClassicMenu) {
            return $false
        }

        if ($UseClassicMenu) {
            if ($hasDefaultValue) {
                throw 'Cheia meniului contextual este folosita deja de alta configuratie. Nu am modificat-o.'
            }

            $registryKey = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey($oldMenuInprocSubKey)
            if ($null -eq $registryKey) {
                throw 'Nu s-a putut crea cheia de registru pentru meniul clasic.'
            }

            $registryKey.SetValue('', '', [Microsoft.Win32.RegistryValueKind]::String)
            $registryKey.Flush()
        }
        else {
            $registryKey = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($oldMenuInprocSubKey, $true)
            if ($null -eq $registryKey) {
                throw 'Nu s-a mai gasit cheia meniului contextual pentru restaurare.'
            }
            $registryKey.DeleteValue('', $false)
            $registryKey.Flush()
            $registryKey.Close()
            $registryKey = $null

            $registryKey = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($oldMenuInprocSubKey, $false)
            $inprocIsEmpty = $null -ne $registryKey -and
                $registryKey.GetValueNames().Length -eq 0 -and
                $registryKey.GetSubKeyNames().Length -eq 0
            if ($null -ne $registryKey) {
                $registryKey.Close()
                $registryKey = $null
            }
            if ($inprocIsEmpty) {
                [Microsoft.Win32.Registry]::CurrentUser.DeleteSubKey($oldMenuInprocSubKey, $false)
            }

            $registryKey = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($oldMenuSubKey, $false)
            $rootIsEmpty = $null -ne $registryKey -and
                $registryKey.GetValueNames().Length -eq 0 -and
                $registryKey.GetSubKeyNames().Length -eq 0
            if ($null -ne $registryKey) {
                $registryKey.Close()
                $registryKey = $null
            }
            if ($rootIsEmpty) {
                [Microsoft.Win32.Registry]::CurrentUser.DeleteSubKey($oldMenuSubKey, $false)
            }
        }

        $registryKey = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($oldMenuInprocSubKey, $false)
        $classicMenuIsSet = $false
        if ($null -ne $registryKey) {
            if ($registryKey.GetValueNames() -contains '') {
                $defaultValue = $registryKey.GetValue('', $null)
                $classicMenuIsSet = ($defaultValue -is [string] -and $defaultValue -eq '')
            }
            $registryKey.Close()
            $registryKey = $null
        }

        if ($classicMenuIsSet -ne $UseClassicMenu) {
            throw 'Verificarea setarii din registru nu a reusit.'
        }

        return $true
    }
    finally {
        if ($null -ne $registryKey) {
            $registryKey.Close()
        }
    }
}

$oldMenuLabel.Text = 'Comuta intre meniul contextual clasic si meniul nou Windows 11.'

function Get-ClassicContextMenuState {
    $key = $null
    try {
        $key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($oldMenuInprocSubKey, $false)
        if ($null -eq $key -or $key.GetValueNames() -notcontains '') {
            return $false
        }
        $defaultValue = $key.GetValue('', $null)
        return ($defaultValue -is [string] -and $defaultValue -eq '')
    }
    finally {
        if ($null -ne $key) { $key.Close() }
    }
}

$script:contextMenuToggle = New-ToggleSwitch -Enabled ($windowsBuild -ge 22000)
$script:contextMenuToggle.Location = New-Object System.Drawing.Point(16, 91)
$tweakMenuCard.Controls.Add($script:contextMenuToggle)
$script:contextMenuStateLabel = New-Object System.Windows.Forms.Label
$script:contextMenuStateLabel.Location = New-Object System.Drawing.Point(116, 91)
$script:contextMenuStateLabel.Size = New-Object System.Drawing.Size(580, 24)
$script:contextMenuStateLabel.ForeColor = $script:Theme.TextMuted
$tweakMenuCard.Controls.Add($script:contextMenuStateLabel)

function Sync-ContextMenuToggle {
    if ($null -eq $script:contextMenuToggle) { return }
    $classic = Get-ClassicContextMenuState
    $script:isSyncingTweaksUi = $true
    try {
        $script:contextMenuToggle.Checked = $classic
        $script:contextMenuToggle.Enabled = ($windowsBuild -ge 22000)
    }
    finally {
        $script:isSyncingTweaksUi = $false
    }
    if ($windowsBuild -lt 22000) {
        $script:contextMenuStateLabel.Text = 'Indisponibil: Windows 10 foloseste deja meniul contextual clasic.'
    }
    elseif ($classic) {
        $script:contextMenuStateLabel.Text = 'Stare curenta: Meniu contextual clasic activ.'
    }
    else {
        $script:contextMenuStateLabel.Text = 'Stare curenta: Meniu contextual nou Windows 11.'
    }
}

$script:contextMenuToggle.Add_CheckedChanged({
    if ($script:isSyncingTweaksUi) { return }
    if ($windowsBuild -lt 22000) {
        Sync-ContextMenuToggle
        return
    }

    $enableClassic = $script:contextMenuToggle.Checked
    $confirmationText = if ($enableClassic) {
        'Se va activa meniul contextual clasic si se va reporni Explorer. Ferestrele File Explorer deschise se pot inchide. Continui?'
    }
    else {
        'Se va restaura meniul contextual nou Windows 11 si se va reporni Explorer. Continui?'
    }
    $confirmation = [System.Windows.Forms.MessageBox]::Show(
        $confirmationText,
        'Confirma schimbarea meniului contextual',
        [System.Windows.Forms.MessageBoxButtons]::YesNo,
        [System.Windows.Forms.MessageBoxIcon]::Question,
        [System.Windows.Forms.MessageBoxDefaultButton]::Button2
    )
    if ($confirmation -ne [System.Windows.Forms.DialogResult]::Yes) {
        Sync-ContextMenuToggle
        return
    }

    try {
        $changed = Set-Windows11ContextMenu -UseClassicMenu $enableClassic
        if ($changed) {
            Restart-ExplorerForMenuChange
        }
        Show-Status $(if ($enableClassic) { 'Meniul contextual clasic este activ.' } else { 'Meniul contextual Windows 11 este activ.' })
    }
    catch {
        [System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message,
            'Windows Toolkit - Eroare',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
    }
    finally {
        Sync-ContextMenuToggle
    }
})




# Performance and system controls share the Tweaks tab.

# ==================================================
# Backup si utilitare pentru setarile de alimentare
# ==================================================

$powerBackupPath = 'HKCU:\Software\WindowsToolkit\PowerBackup'

function Test-HasBattery {
    $batteries = @(
        Get-CimInstance `
            -ClassName Win32_Battery `
            -ErrorAction Stop
    )
    return ($batteries.Count -gt 0)
}

function Get-ActiveSchemeGuid {
    $out = (powercfg /getactivescheme 2>$null) -join ' '
    if ($out -match '([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})') {
        return $Matches[1]
    }
    return $null
}

function Refresh-PowerSettingsPage {
    Sync-TweaksPowerState
}

function Get-PowerTimeouts {
    $map = @{
        Monitor   = @('SUB_VIDEO', 'VIDEOIDLE')
        Standby   = @('SUB_SLEEP', 'STANDBYIDLE')
        Disk      = @('SUB_DISK', 'DISKIDLE')
        Hibernate = @('SUB_SLEEP', 'HIBERNATEIDLE')
    }

$result = @{}

foreach ($key in $map.Keys) {
        $out = (& powercfg /q SCHEME_CURRENT $map[$key][0] $map[$key][1] 2>$null) -join ' '
        if ($LASTEXITCODE -ne 0) {
            throw "Nu s-au putut citi valorile de alimentare pentru $key (cod $LASTEXITCODE)."
        }

        if ($out -notmatch 'AC.*?(0x[0-9a-fA-F]+)') {
            throw "Valoarea AC pentru $key nu a putut fi citita din powercfg."
        }
        $ac = $Matches[1]

        if ($out -notmatch 'DC.*?(0x[0-9a-fA-F]+)') {
            throw "Valoarea DC pentru $key nu a putut fi citita din powercfg."
        }
        $dc = $Matches[1]

        $result[$key] = @($ac, $dc)
    }

return $result
}

function Save-PowerBackup {
    if (Test-Path -LiteralPath $powerBackupPath) {
        $existingBackup = Get-ItemProperty `
            -Path $powerBackupPath `
            -ErrorAction Stop

        $requiredValues = @(
            'ActiveScheme', 'MonitorAC', 'MonitorDC',
            'StandbyAC', 'StandbyDC', 'DiskAC', 'DiskDC',
            'HibernateAC', 'HibernateDC', 'HibernateEnabled'
        )
        $isComplete = $null -ne $existingBackup
        foreach ($name in $requiredValues) {
            if ($null -eq $existingBackup -or
                $null -eq $existingBackup.PSObject.Properties[$name] -or
                $null -eq $existingBackup.PSObject.Properties[$name].Value) {
                $isComplete = $false
                break
            }
        }

        if ($isComplete) {
            return
        }

        Remove-Item `
            -LiteralPath $powerBackupPath `
            -Recurse `
            -Force `
            -ErrorAction Stop
    }

    New-Item `
        -Path $powerBackupPath `
        -Force `
        -ErrorAction Stop | Out-Null

    $scheme = Get-ActiveSchemeGuid
    if (-not $scheme) {
        throw 'Nu s-a putut salva planul de alimentare activ.'
    }
    Set-ItemProperty `
        -Path $powerBackupPath `
        -Name 'ActiveScheme' `
        -Value $scheme `
        -ErrorAction Stop

    $timeouts = Get-PowerTimeouts

    $backupValues = @{
        MonitorAC   = $timeouts.Monitor[0]
        MonitorDC   = $timeouts.Monitor[1]
        StandbyAC   = $timeouts.Standby[0]
        StandbyDC   = $timeouts.Standby[1]
        DiskAC      = $timeouts.Disk[0]
        DiskDC      = $timeouts.Disk[1]
        HibernateAC = $timeouts.Hibernate[0]
        HibernateDC = $timeouts.Hibernate[1]
    }
    $hibernateState = Get-ItemProperty `
        -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' `
        -Name 'HibernateEnabled' `
        -ErrorAction SilentlyContinue
    $backupValues.HibernateEnabled = if ($null -ne $hibernateState) { [int]$hibernateState.HibernateEnabled } else { 0 }

    foreach ($name in $backupValues.Keys) {
        Set-ItemProperty `
            -Path $powerBackupPath `
            -Name $name `
            -Value $backupValues[$name] `
            -ErrorAction Stop
    }
}

function Set-PowerTimeouts {
    param([hashtable]$Minutes)

    $settings = @(
        [PSCustomObject]@{ Name = 'monitor-timeout-ac'; Value = $Minutes.Monitor[0] }
        [PSCustomObject]@{ Name = 'monitor-timeout-dc'; Value = $Minutes.Monitor[1] }
        [PSCustomObject]@{ Name = 'standby-timeout-ac'; Value = $Minutes.Standby[0] }
        [PSCustomObject]@{ Name = 'standby-timeout-dc'; Value = $Minutes.Standby[1] }
        [PSCustomObject]@{ Name = 'disk-timeout-ac'; Value = $Minutes.Disk[0] }
        [PSCustomObject]@{ Name = 'disk-timeout-dc'; Value = $Minutes.Disk[1] }
        [PSCustomObject]@{ Name = 'hibernate-timeout-ac'; Value = $Minutes.Hibernate[0] }
        [PSCustomObject]@{ Name = 'hibernate-timeout-dc'; Value = $Minutes.Hibernate[1] }
    )

    foreach ($setting in $settings) {
        & powercfg /change $setting.Name $setting.Value | Out-Null
        if ($LASTEXITCODE -ne 0) {
            throw "powercfg nu a putut modifica setarea $($setting.Name) (cod $LASTEXITCODE)."
        }
    }
}

function Restore-PowerTimeoutValues {
    param(
        [Parameter(Mandatory = $true)]
        [psobject]$Backup
    )

    $settings = @(
        [PSCustomObject]@{ Name = 'Monitor'; Subgroup = 'SUB_VIDEO'; Setting = 'VIDEOIDLE' }
        [PSCustomObject]@{ Name = 'Standby'; Subgroup = 'SUB_SLEEP'; Setting = 'STANDBYIDLE' }
        [PSCustomObject]@{ Name = 'Disk'; Subgroup = 'SUB_DISK'; Setting = 'DISKIDLE' }
        [PSCustomObject]@{ Name = 'Hibernate'; Subgroup = 'SUB_SLEEP'; Setting = 'HIBERNATEIDLE' }
    )

    foreach ($setting in $settings) {
        foreach ($powerType in @('AC', 'DC')) {
            $propertyName = '{0}{1}' -f $setting.Name, $powerType
            $rawValue = [string]$Backup.$propertyName
            if ($rawValue -notmatch '^0x[0-9a-fA-F]{1,8}$') {
                throw "Valoarea salvata pentru $propertyName nu este valida."
            }

            $seconds = [Convert]::ToUInt64($rawValue.Substring(2), 16)
            $command = if ($powerType -eq 'AC') { '/setacvalueindex' } else { '/setdcvalueindex' }
            & powercfg $command $Backup.ActiveScheme $setting.Subgroup $setting.Setting $seconds | Out-Null
            if ($LASTEXITCODE -ne 0) {
                throw "Nu s-a putut restaura valoarea $propertyName (cod $LASTEXITCODE)."
            }
        }
    }

    & powercfg /setactive $Backup.ActiveScheme | Out-Null
    if ($LASTEXITCODE -ne 0) {
        throw "Nu s-au putut aplica setarile de alimentare restaurate (cod $LASTEXITCODE)."
    }
}

function Get-Or-Create-UltimateScheme {
    if (Test-Path $powerBackupPath) {
        $existing = (Get-ItemProperty -Path $powerBackupPath -ErrorAction Stop).UltimateGuid
        if ($existing) { return $existing }
    }

$ultimateSource = 'e9a42b02-d5df-448d-aa00-03f14749eb61'
    $dupOut = (powercfg /duplicatescheme $ultimateSource 2>$null) -join ' '
if ($LASTEXITCODE -ne 0) {
    throw "Nu s-a putut crea planul Ultimate Performance (cod $LASTEXITCODE)."
}

if ($dupOut -match '([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})') {
        $guid = $Matches[1]

if (Test-Path $powerBackupPath) {
            Set-ItemProperty -Path $powerBackupPath -Name 'UltimateGuid' -Value $guid
        }

return $guid
    }

return $null
}

function Restore-PowerBackup {
    if (-not (Test-Path -LiteralPath $powerBackupPath)) { return $false }

    $props = Get-ItemProperty `
        -Path $powerBackupPath `
        -ErrorAction Stop

    if (-not $props.ActiveScheme) {
        throw 'Backup-ul nu contine planul de alimentare initial.'
    }

Restore-PowerTimeoutValues -Backup $props

$hibernateCommand = if ([int]$props.HibernateEnabled -eq 0) { 'off' } else { 'on' }
& powercfg /hibernate $hibernateCommand | Out-Null
if ($LASTEXITCODE -ne 0) {
    throw "Nu s-a putut restaura starea hibernarii (cod $LASTEXITCODE)."
}

    if ($props.UltimateGuid -and $props.UltimateGuid -ne $props.ActiveScheme) {
        & powercfg /delete $props.UltimateGuid | Out-Null
        if ($LASTEXITCODE -ne 0) {
            throw "Setarile au fost restaurate, dar planul Ultimate creat de toolkit nu a putut fi sters (cod $LASTEXITCODE)."
        }
    }

    Remove-Item `
        -LiteralPath $powerBackupPath `
        -Recurse `
        -Force `
        -ErrorAction Stop

    return $true
}

# ==================================================
# Maximum Performance
# ==================================================

$maxButton = New-ModernButton -Text 'Maximum Performance' -Width 210 -Height 34 -Variant 'Secondary'
$maxButton.Location = New-Object System.Drawing.Point(14, 102)
$tweakPowerCard.Controls.Add($maxButton)

$maxButton.Add_Click({
    try {
        Show-Status 'Se aplica performanta maxima...'

Save-PowerBackup

$ultimate = Get-Or-Create-UltimateScheme

if ($ultimate) {
            & powercfg /setactive $ultimate | Out-Null
    $activePerformancePlan = 'Ultimate Performance'
}
else {
    & powercfg /setactive SCHEME_MIN | Out-Null
    $activePerformancePlan = 'High Performance'
}

        if ($LASTEXITCODE -ne 0) {
            throw "Nu s-a putut activa planul de performanta (cod $LASTEXITCODE)."
        }

if (Test-HasBattery) {
            Set-PowerTimeouts @{
                Monitor   = @(0, 5)
                Standby   = @(0, 15)
                Disk      = @(0, 10)
                Hibernate = @(0, 180)
            }

Show-Status "$activePerformancePlan este activ. La priza nu se opreste ecranul sau PC-ul; pe baterie, oprirea automata ramane activa."
        }
        else {
            Set-PowerTimeouts @{
                Monitor   = @(0, 0)
                Standby   = @(0, 0)
                Disk      = @(0, 0)
                Hibernate = @(0, 0)
            }

Show-Status "$activePerformancePlan este activ. Oprirea automata a ecranului si a PC-ului este dezactivata."
        }

        Refresh-PowerSettingsPage
    }
    catch {
        Show-Status 'Activarea performantei maxime a esuat.'

[System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message,
            'Windows Toolkit - Eroare'
        )
    }
})

# ==================================================
# Recommended Settings (Balanced)
# ==================================================

$balancedButton = New-ModernButton -Text 'Recommended Settings' -Width 210 -Height 34 -Variant 'Secondary'
$balancedButton.Location = New-Object System.Drawing.Point(236, 102)
$tweakPowerCard.Controls.Add($balancedButton)

$balancedButton.Add_Click({
    try {
        Show-Status 'Se aplica setarile recomandate...'

Save-PowerBackup

        & powercfg /setactive SCHEME_BALANCED | Out-Null
        if ($LASTEXITCODE -ne 0) {
            throw "Nu s-a putut activa planul Balanced (cod $LASTEXITCODE)."
        }

if (Test-HasBattery) {
            Set-PowerTimeouts @{
                Monitor   = @(10, 5)
                Standby   = @(30, 15)
                Disk      = @(20, 10)
                Hibernate = @(360, 180)
            }
        }
        else {
            Set-PowerTimeouts @{
                Monitor   = @(10, 10)
                Standby   = @(30, 30)
                Disk      = @(20, 20)
                Hibernate = @(360, 360)
            }
        }

        Refresh-PowerSettingsPage
        Show-Status 'Planul Balanced si setarile recomandate au fost activate. Rezumatul alimentarii a fost actualizat.'
    }
    catch {
        Show-Status 'Activarea planului Balanced a esuat.'

[System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message,
            'Windows Toolkit - Eroare'
        )
    }
})

# ==================================================
# Never turn off while plugged in
# ==================================================

# ==================================================
# Restore Initial Settings
# ==================================================

$restorePowerButton = New-ModernButton -Text 'Restore Initial Settings' -Width 210 -Height 34 -Variant 'Secondary'
$restorePowerButton.Location = New-Object System.Drawing.Point(236, 144)
$tweakPowerCard.Controls.Add($restorePowerButton)

$restorePowerButton.Add_Click({
    try {
        Show-Status 'Se restaureaza setarile initiale...'

$restored = Restore-PowerBackup

if ($restored) {
            Refresh-PowerSettingsPage
            Show-Status 'Setarile initiale au fost restaurate. Rezumatul alimentarii a fost actualizat.'
        }
        else {
            [System.Windows.Forms.MessageBox]::Show(
                'Nu exista setari salvate. Nu ai folosit inca Maximum Performance sau Recommended Settings.',
                'Windows Toolkit'
            )

Show-Status 'Nu exista setari salvate de restaurat.'
        }
    }
    catch {
        Show-Status 'Restaurarea setarilor initiale a esuat.'

[System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message,
            'Windows Toolkit - Eroare'
        )
    }
})

$powerSaverButton = New-ModernButton -Text 'Power Saver' -Width 220 -Height 34 -Variant 'Secondary'
$powerSaverButton.Location = New-Object System.Drawing.Point(458, 102)
$tweakPowerCard.Controls.Add($powerSaverButton)

$powerSaverButton.Add_Click({
    try {
        Show-Status 'Se aplica profilul Power Saver...'
        Save-PowerBackup
        & powercfg /setactive SCHEME_MAX | Out-Null
        if ($LASTEXITCODE -ne 0) {
            throw "Nu s-a putut activa planul Power Saver (cod $LASTEXITCODE)."
        }

        if (Test-HasBattery) {
            Set-PowerTimeouts @{
                Monitor   = @(10, 5)
                Standby   = @(30, 15)
                Disk      = @(20, 10)
                Hibernate = @(180, 60)
            }
        }
        else {
            Set-PowerTimeouts @{
                Monitor   = @(10, 10)
                Standby   = @(30, 30)
                Disk      = @(20, 20)
                Hibernate = @(180, 180)
            }
        }

        Refresh-PowerSettingsPage
        Show-Status 'Profilul Power Saver este activ. Poti restaura setarile initiale din aceasta pagina.'
    }
    catch {
        Show-Status 'Aplicarea profilului Power Saver a esuat.'
        [System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message,
            'Windows Toolkit - Eroare',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
    }
})

function Get-PowerPlanInfo {
    $output = (& powercfg.exe /getactivescheme 2>&1) -join ' '
    if ($LASTEXITCODE -ne 0) {
        throw "Nu s-a putut citi planul de alimentare activ (cod $LASTEXITCODE)."
    }
    $guid = $null
    $name = 'Necunoscut'
    if ($output -match '([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})') {
        $guid = $Matches[1]
    }
    if ($output -match '\(([^()]*)\)\s*$') {
        $name = $Matches[1].Trim()
    }
    return [PSCustomObject]@{ Guid = $guid; Name = $name; Output = $output }
}

function Convert-PowerValueToMinutes {
    param([Parameter(Mandatory = $true)][string]$Value)
    if ($Value -notmatch '^0x([0-9a-fA-F]{1,8})$') {
        throw "Valoarea powercfg nu este valida: $Value"
    }
    return [int][Math]::Round(([Convert]::ToUInt64($Matches[1], 16) / 60.0), 0)
}

function Get-HibernationEnabled {
    $state = Get-ItemProperty `
        -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' `
        -Name 'HibernateEnabled' `
        -ErrorAction SilentlyContinue
    if ($null -eq $state) { return $false }
    return ([int]$state.HibernateEnabled -ne 0)
}

function New-PowerTimeoutSelector {
    param(
        [Parameter(Mandatory = $true)][string]$Label,
        [Parameter(Mandatory = $true)][int]$X
    )
    $caption = New-Object System.Windows.Forms.Label
    $caption.Text = $Label
    $caption.Location = New-Object System.Drawing.Point($X, 248)
    $caption.Size = New-Object System.Drawing.Size(116, 18)
    $caption.ForeColor = $script:Theme.TextMuted
    $caption.Font = $script:FontSmall
    $tweakPowerCard.Controls.Add($caption)

    $combo = New-Object System.Windows.Forms.ComboBox
    $combo.Location = New-Object System.Drawing.Point($X, 267)
    $combo.Size = New-Object System.Drawing.Size(116, 28)
    $combo.DropDownStyle = [System.Windows.Forms.ComboBoxStyle]::DropDownList
    $combo.BackColor = $script:Theme.BgSidebar
    $combo.ForeColor = $script:Theme.TextPrimary
    $combo.Font = $script:FontSmall
    $combo.DisplayMember = 'Label'
    foreach ($option in @(
        [PSCustomObject]@{ Label = '1 min'; Minutes = 1 },
        [PSCustomObject]@{ Label = '5 min'; Minutes = 5 },
        [PSCustomObject]@{ Label = '10 min'; Minutes = 10 },
        [PSCustomObject]@{ Label = '15 min'; Minutes = 15 },
        [PSCustomObject]@{ Label = '30 min'; Minutes = 30 },
        [PSCustomObject]@{ Label = '60 min'; Minutes = 60 },
        [PSCustomObject]@{ Label = 'Niciodata'; Minutes = 0 }
    )) {
        [void]$combo.Items.Add($option)
    }
    $tweakPowerCard.Controls.Add($combo)
    return [PSCustomObject]@{ Label = $caption; Combo = $combo }
}

$maxButton.Text = 'Maximum Performance'
$balancedButton.Text = 'Recommended (Balanced)'
$powerSaverButton.Text = 'Power Saver'
$restorePowerButton.Text = 'Restore Initial Settings'
$restorePowerButton.Location = New-Object System.Drawing.Point(14, 316)
$restorePowerButton.Size = New-Object System.Drawing.Size(190, 30)

$script:powerPlanSummaryLabel = New-Object System.Windows.Forms.Label
$script:powerPlanSummaryLabel.Location = New-Object System.Drawing.Point(14, 42)
$script:powerPlanSummaryLabel.Size = New-Object System.Drawing.Size(660, 34)
$script:powerPlanSummaryLabel.ForeColor = $script:Theme.TextPrimary
$script:powerPlanSummaryLabel.Font = $script:FontSmall
$script:powerPlanSummaryLabel.AutoEllipsis = $true
$tweakPowerCard.Controls.Add($script:powerPlanSummaryLabel)

$profileLabel = New-Object System.Windows.Forms.Label
$profileLabel.Text = 'Profil de alimentare'
$profileLabel.Location = New-Object System.Drawing.Point(14, 82)
$profileLabel.Size = New-Object System.Drawing.Size(300, 18)
$profileLabel.ForeColor = $script:Theme.TextMuted
$profileLabel.Font = $script:FontSmall
$tweakPowerCard.Controls.Add($profileLabel)
$maxButton.Location = New-Object System.Drawing.Point(14, 101)
$maxButton.Size = New-Object System.Drawing.Size(210, 34)
$balancedButton.Location = New-Object System.Drawing.Point(237, 101)
$balancedButton.Size = New-Object System.Drawing.Size(210, 34)
$powerSaverButton.Location = New-Object System.Drawing.Point(460, 101)
$powerSaverButton.Size = New-Object System.Drawing.Size(210, 34)

$script:neverAcToggle = New-ToggleSwitch
$script:neverAcToggle.Location = New-Object System.Drawing.Point(16, 148)
$tweakPowerCard.Controls.Add($script:neverAcToggle)
$neverAcTitle = New-Object System.Windows.Forms.Label
$neverAcTitle.Text = 'Niciodata Sleep / Ecran oprit la priza (AC)'
$neverAcTitle.Location = New-Object System.Drawing.Point(116, 145)
$neverAcTitle.Size = New-Object System.Drawing.Size(570, 20)
$neverAcTitle.ForeColor = $script:Theme.TextPrimary
$tweakPowerCard.Controls.Add($neverAcTitle)
$neverAcDescription = New-Object System.Windows.Forms.Label
$neverAcDescription.Text = 'ON seteaza Ecran si Sleep la 0; OFF restaureaza backup-ul sau valorile Balanced.'
$neverAcDescription.Location = New-Object System.Drawing.Point(116, 164)
$neverAcDescription.Size = New-Object System.Drawing.Size(580, 18)
$neverAcDescription.ForeColor = $script:Theme.TextMuted
$neverAcDescription.Font = $script:FontSmall
$tweakPowerCard.Controls.Add($neverAcDescription)

$script:hibernateToggle = New-ToggleSwitch
$script:hibernateToggle.Location = New-Object System.Drawing.Point(16, 190)
$tweakPowerCard.Controls.Add($script:hibernateToggle)
$hibernateTitle = New-Object System.Windows.Forms.Label
$hibernateTitle.Text = 'Hibernare activata'
$hibernateTitle.Location = New-Object System.Drawing.Point(116, 187)
$hibernateTitle.Size = New-Object System.Drawing.Size(570, 20)
$hibernateTitle.ForeColor = $script:Theme.TextPrimary
$tweakPowerCard.Controls.Add($hibernateTitle)
$hibernateDescription = New-Object System.Windows.Forms.Label
$hibernateDescription.Text = 'Starea este citita din registru si verificata dupa powercfg /hibernate.'
$hibernateDescription.Location = New-Object System.Drawing.Point(116, 206)
$hibernateDescription.Size = New-Object System.Drawing.Size(580, 18)
$hibernateDescription.ForeColor = $script:Theme.TextMuted
$hibernateDescription.Font = $script:FontSmall
$tweakPowerCard.Controls.Add($hibernateDescription)

$fineTuneLabel = New-Object System.Windows.Forms.Label
$fineTuneLabel.Text = 'Reglaj fin pentru oprirea ecranului si Sleep'
$fineTuneLabel.Location = New-Object System.Drawing.Point(14, 229)
$fineTuneLabel.Size = New-Object System.Drawing.Size(480, 18)
$fineTuneLabel.ForeColor = $script:Theme.TextMuted
$fineTuneLabel.Font = $script:FontSmall
$tweakPowerCard.Controls.Add($fineTuneLabel)
$script:monitorAcSelector = New-PowerTimeoutSelector -Label 'Ecran (AC)' -X 14
$script:sleepAcSelector = New-PowerTimeoutSelector -Label 'Sleep (AC)' -X 143
$script:monitorDcSelector = New-PowerTimeoutSelector -Label 'Ecran (DC)' -X 272
$script:sleepDcSelector = New-PowerTimeoutSelector -Label 'Sleep (DC)' -X 401
$script:applyTimeoutsButton = New-ModernButton -Text 'Aplica' -Width 100 -Height 30 -Variant 'Primary'
$script:applyTimeoutsButton.Location = New-Object System.Drawing.Point(540, 265)
$tweakPowerCard.Controls.Add($script:applyTimeoutsButton)

$openPowerSettingsButton = New-ModernButton -Text 'Deschide setari alimentare Windows' -Width 260 -Height 30 -Variant 'Secondary'
$openPowerSettingsButton.Location = New-Object System.Drawing.Point(220, 316)
$openPowerSettingsButton.Add_Click({
    Start-Process -FilePath 'ms-settings:powersleep' -ErrorAction Stop
})
$tweakPowerCard.Controls.Add($openPowerSettingsButton)

function Set-PowerSelectorValue {
    param(
        [Parameter(Mandatory = $true)][System.Windows.Forms.ComboBox]$Combo,
        [Parameter(Mandatory = $true)][int]$Minutes
    )
    for ($index = $Combo.Items.Count - 1; $index -ge 0; $index--) {
        if ($Combo.Items[$index].Label -like 'Curent (*') {
            $Combo.Items.RemoveAt($index)
        }
    }
    $selected = $null
    foreach ($option in $Combo.Items) {
        if ([int]$option.Minutes -eq $Minutes) {
            $selected = $option
            break
        }
    }
    if ($null -eq $selected) {
        $selected = [PSCustomObject]@{ Label = "Curent ($Minutes min)"; Minutes = $Minutes }
        [void]$Combo.Items.Add($selected)
    }
    $Combo.SelectedItem = $selected
}

function Sync-TweaksPowerState {
    param([switch]$SkipBatteryDetection)
    if ($null -eq $script:powerPlanSummaryLabel) { return }
    try {
        if (-not $SkipBatteryDetection) {
            $script:hasBattery = Test-HasBattery
        }
        elseif ($null -eq $script:hasBattery) {
            $script:hasBattery = $false
        }
        $timeouts = Get-PowerTimeouts
        $plan = Get-PowerPlanInfo
        $monitorAc = Convert-PowerValueToMinutes -Value $timeouts.Monitor[0]
        $monitorDc = Convert-PowerValueToMinutes -Value $timeouts.Monitor[1]
        $sleepAc = Convert-PowerValueToMinutes -Value $timeouts.Standby[0]
        $sleepDc = Convert-PowerValueToMinutes -Value $timeouts.Standby[1]
        $screenSummary = if ($monitorAc -eq 0) { 'Niciodata' } else { "$monitorAc min" }
        $sleepSummary = if ($sleepAc -eq 0) { 'Niciodata' } else { "$sleepAc min" }
        $dcScreenSummary = ''
        $dcSleepSummary = ''
        if ($script:hasBattery) {
            $dcScreenSummary = if ($monitorDc -eq 0) { 'Niciodata' } else { "$monitorDc min" }
            $dcSleepSummary = if ($sleepDc -eq 0) { 'Niciodata' } else { "$sleepDc min" }
            $summary = "Plan activ: $($plan.Name) | Ecran: $screenSummary (AC) / $dcScreenSummary (DC) | Sleep: $sleepSummary (AC) / $dcSleepSummary (DC)"
        }
        else {
            $summary = "Plan activ: $($plan.Name) | Ecran: $screenSummary (AC) | Sleep: $sleepSummary (AC)"
        }
        $script:powerPlanSummaryLabel.Text = $summary

        $script:isSyncingTweaksUi = $true
        try {
            $script:neverAcToggle.Checked = ($monitorAc -eq 0 -and $sleepAc -eq 0)
            $script:hibernateToggle.Checked = Get-HibernationEnabled
            Set-PowerSelectorValue -Combo $script:monitorAcSelector.Combo -Minutes $monitorAc
            Set-PowerSelectorValue -Combo $script:sleepAcSelector.Combo -Minutes $sleepAc
            Set-PowerSelectorValue -Combo $script:monitorDcSelector.Combo -Minutes $monitorDc
            Set-PowerSelectorValue -Combo $script:sleepDcSelector.Combo -Minutes $sleepDc
        }
        finally {
            $script:isSyncingTweaksUi = $false
        }

        $script:monitorDcSelector.Label.Visible = $script:hasBattery
        $script:monitorDcSelector.Combo.Visible = $script:hasBattery
        $script:sleepDcSelector.Label.Visible = $script:hasBattery
        $script:sleepDcSelector.Combo.Visible = $script:hasBattery
        $script:restorePowerButton.Enabled = Test-Path -LiteralPath $powerBackupPath

        $guid = [string]$plan.Guid
        $ultimateGuid = ''
        if (Test-Path -LiteralPath $powerBackupPath) {
            $ultimateGuid = [string](Get-ItemProperty -LiteralPath $powerBackupPath -Name UltimateGuid -ErrorAction SilentlyContinue).UltimateGuid
        }
        $activeButton = if ($guid -eq 'a1841308-3541-4fab-bc81-f71556f20b4a') {
            $powerSaverButton
        }
        elseif ($guid -eq '381b4222-f694-41f0-9685-ff5bb260df2e') {
            $balancedButton
        }
        elseif (($ultimateGuid -and $guid -eq $ultimateGuid) -or $guid -eq '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c') {
            $maxButton
        }
        else {
            $null
        }
        foreach ($button in @($maxButton, $balancedButton, $powerSaverButton)) {
            $selected = [object]::ReferenceEquals($button, $activeButton)
            $button.BackColor = if ($selected) { $script:Theme.Accent } else { $script:Theme.Secondary }
            $button.ForeColor = $script:Theme.TextPrimary
        }
    }
    catch {
        $script:powerPlanSummaryLabel.Text = 'Starea alimentarii nu a putut fi citita.'
        Show-Status "Nu s-a putut citi starea alimentarii: $($_.Exception.Message)"
    }
}

function Sync-TweaksState {
    Sync-TweaksThemeState
    Sync-ContextMenuToggle
    if ($script:currentPageKey -eq 'Tweaks') {
        Sync-TweaksPowerState
    }
}

$script:neverAcToggle.Add_CheckedChanged({
    if ($script:isSyncingTweaksUi) { return }
    try {
        if ($script:neverAcToggle.Checked) {
            Save-PowerBackup
        }
        $current = Get-PowerTimeouts
        $monitorAc = Convert-PowerValueToMinutes -Value $current.Monitor[0]
        $monitorDc = Convert-PowerValueToMinutes -Value $current.Monitor[1]
        $sleepAc = Convert-PowerValueToMinutes -Value $current.Standby[0]
        $sleepDc = Convert-PowerValueToMinutes -Value $current.Standby[1]
        $diskAc = Convert-PowerValueToMinutes -Value $current.Disk[0]
        $diskDc = Convert-PowerValueToMinutes -Value $current.Disk[1]
        $hibernateAc = Convert-PowerValueToMinutes -Value $current.Hibernate[0]
        $hibernateDc = Convert-PowerValueToMinutes -Value $current.Hibernate[1]
        if ($script:neverAcToggle.Checked) {
            $monitorAc = 0
            $sleepAc = 0
        }
        else {
            $backup = Get-ItemProperty -LiteralPath $powerBackupPath -ErrorAction SilentlyContinue
            if ($backup -and $backup.MonitorAC -and $backup.StandbyAC) {
                $monitorAc = Convert-PowerValueToMinutes -Value ([string]$backup.MonitorAC)
                $sleepAc = Convert-PowerValueToMinutes -Value ([string]$backup.StandbyAC)
            }
            else {
                $monitorAc = 10
                $sleepAc = 30
            }
        }
        Set-PowerTimeouts -Minutes @{
            Monitor = @($monitorAc, $monitorDc)
            Standby = @($sleepAc, $sleepDc)
            Disk = @($diskAc, $diskDc)
            Hibernate = @($hibernateAc, $hibernateDc)
        }
        Sync-TweaksPowerState
    }
    catch {
        [System.Windows.Forms.MessageBox]::Show($_.Exception.Message, 'Windows Toolkit - Alimentare') | Out-Null
        Sync-TweaksPowerState
    }
})

$script:hibernateToggle.Add_CheckedChanged({
    if ($script:isSyncingTweaksUi) { return }
    try {
        Save-PowerBackup
        $desiredState = if ($script:hibernateToggle.Checked) { 'on' } else { 'off' }
        & powercfg.exe /hibernate $desiredState | Out-Null
        if ($LASTEXITCODE -ne 0) {
            throw "powercfg /hibernate $desiredState a esuat (cod $LASTEXITCODE)."
        }
        if ((Get-HibernationEnabled) -ne $script:hibernateToggle.Checked) {
            throw 'Windows nu a confirmat schimbarea starii hibernarii.'
        }
        Sync-TweaksPowerState
    }
    catch {
        [System.Windows.Forms.MessageBox]::Show($_.Exception.Message, 'Windows Toolkit - Hibernare') | Out-Null
        Sync-TweaksPowerState
    }
})

$script:applyTimeoutsButton.Add_Click({
    try {
        Save-PowerBackup
        $current = Get-PowerTimeouts
        $minutes = @{
            Monitor = @([int]$script:monitorAcSelector.Combo.SelectedItem.Minutes, (Convert-PowerValueToMinutes -Value $current.Monitor[1]))
            Standby = @([int]$script:sleepAcSelector.Combo.SelectedItem.Minutes, (Convert-PowerValueToMinutes -Value $current.Standby[1]))
            Disk = @((Convert-PowerValueToMinutes -Value $current.Disk[0]), (Convert-PowerValueToMinutes -Value $current.Disk[1]))
            Hibernate = @((Convert-PowerValueToMinutes -Value $current.Hibernate[0]), (Convert-PowerValueToMinutes -Value $current.Hibernate[1]))
        }
        if ($script:hasBattery) {
            $minutes.Monitor[1] = [int]$script:monitorDcSelector.Combo.SelectedItem.Minutes
            $minutes.Standby[1] = [int]$script:sleepDcSelector.Combo.SelectedItem.Minutes
        }
        Set-PowerTimeouts -Minutes $minutes
        Show-Status 'Setarile de alimentare au fost aplicate.'
        Sync-TweaksPowerState
    }
    catch {
        [System.Windows.Forms.MessageBox]::Show($_.Exception.Message, 'Windows Toolkit - Alimentare') | Out-Null
    }
})

function Set-TweaksCardLayout {
    if ($null -eq $tabPerformance) { return }
    $availableWidth = [Math]::Max(360, $tabPerformance.ClientSize.Width - 40)
    $tweakPowerCard.Location = New-Object System.Drawing.Point(20, 15)
    $tweakPowerCard.Size = New-Object System.Drawing.Size($availableWidth, 360)
    $tweakThemeCard.Location = New-Object System.Drawing.Point(20, 385)
    $tweakThemeCard.Size = New-Object System.Drawing.Size($availableWidth, 310)
    $tweakMenuCard.Location = New-Object System.Drawing.Point(20, 705)
    $tweakMenuCard.Size = New-Object System.Drawing.Size($availableWidth, 120)

    $summaryWidth = $availableWidth - 42
    $script:powerPlanSummaryLabel.Width = $summaryWidth
    $segmentWidth = [Math]::Max(100, [int][Math]::Floor(($availableWidth - 58) / 3))
    $maxButton.Width = $segmentWidth
    $balancedButton.Width = $segmentWidth
    $powerSaverButton.Width = $segmentWidth
    $maxButton.Left = 14
    $balancedButton.Left = 28 + $segmentWidth
    $powerSaverButton.Left = 42 + (2 * $segmentWidth)
    $neverAcDescription.Width = $availableWidth - 140
    $hibernateDescription.Width = $availableWidth - 140
    $selectorWidth = [Math]::Max(72, [int][Math]::Floor(($availableWidth - 190) / 4))
    $selectors = @($script:monitorAcSelector, $script:sleepAcSelector, $script:monitorDcSelector, $script:sleepDcSelector)
    for ($index = 0; $index -lt $selectors.Count; $index++) {
        $x = 14 + ($index * ($selectorWidth + 8))
        $selectors[$index].Label.Left = $x
        $selectors[$index].Label.Width = $selectorWidth
        $selectors[$index].Combo.Left = $x
        $selectors[$index].Combo.Width = $selectorWidth
    }
    $script:applyTimeoutsButton.Left = $availableWidth - $script:applyTimeoutsButton.Width - 14
    $openPowerSettingsButton.Left = $availableWidth - $openPowerSettingsButton.Width - 14
    $restorePowerButton.Left = 14

    $tweakThemeCard.Controls | Where-Object { $_ -is [System.Windows.Forms.Label] } | ForEach-Object {
        if ($_.Width -gt 150) { $_.Width = $availableWidth - $_.Left - 24 }
    }
    $themeRefreshButton.Left = $availableWidth - $themeRefreshButton.Width - 14
    $script:themeStateLabel.Width = $availableWidth - $themeRefreshButton.Width - 40
    $script:themeMasterStateLabel.Left = $availableWidth - $script:themeMasterStateLabel.Width - 18
    $script:contextMenuStateLabel.Width = $availableWidth - $script:contextMenuStateLabel.Left - 20
}
$tabPerformance.Add_Resize({ Set-TweaksCardLayout })
Set-TweaksCardLayout

$form.Add_Shown({
    Set-TweaksCardLayout
    Sync-TweaksThemeState
    Sync-ContextMenuToggle
    Sync-TweaksPowerState -SkipBatteryDetection
})

# ==================================================
# 3. Service
# ==================================================

$tabService = New-ToolkitPage `
    -PageKey 'Service' `
    -Title 'Service' `
    -Subtitle 'Diagnostic si mentenanta Windows.'

$serviceDiagnosticCard = New-CardPanel -Title 'Verificari si reparare' -X 20 -Y 15 -Width 700 -Height 240
$tabService.Controls.Add($serviceDiagnosticCard)

$serviceInfoLabel = New-Object System.Windows.Forms.Label
$serviceInfoLabel.Text = 'Comenzile ruleaza in fundal; urmareste progresul si rezultatul in jurnalul integrat.'
$serviceInfoLabel.Location = New-Object System.Drawing.Point(14, 42)
$serviceInfoLabel.Size = New-Object System.Drawing.Size(670, 34)
$serviceInfoLabel.Font = $script:FontSmall
$serviceInfoLabel.ForeColor = $script:Theme.TextMuted
$serviceDiagnosticCard.Controls.Add($serviceInfoLabel)

function Start-ServiceCheck {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Title,

        [Parameter(Mandatory = $true)]
        [string]$CommandScript,

        [Parameter(Mandatory = $true)]
        [string]$Confirmation
    )

    if ($script:servicePowerShell) {
        [System.Windows.Forms.MessageBox]::Show(
            'Asteapta terminarea operatiunii active din Service inainte de a porni alta.',
            'Windows Toolkit',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Information
        ) | Out-Null
        return
    }

    $confirmationResult = [System.Windows.Forms.MessageBox]::Show(
        $Confirmation,
        "Windows Toolkit - $Title",
        [System.Windows.Forms.MessageBoxButtons]::YesNo,
        [System.Windows.Forms.MessageBoxIcon]::Question,
        [System.Windows.Forms.MessageBoxDefaultButton]::Button2
    )
    if ($confirmationResult -ne [System.Windows.Forms.DialogResult]::Yes) {
        return
    }

    try {
        $script:serviceAsyncTitle = $Title
        Show-ServiceLogWindow -Title $Title
        $script:serviceLogTextBox.Clear()
        $script:serviceLogTextBox.AppendText("Pornire: $Title`r`n`r`n")
        $script:serviceLogStatusLabel.Text = 'Se executa in fundal...'
        Set-ProgressValue -Percent 0 -Label "$Title - in executie"

        $runner = @'
param([string]$ServiceCommand)
$ErrorActionPreference = 'Stop'
try {
    Invoke-Expression $ServiceCommand *>&1
}
catch {
    Write-Error $_
    throw
}
'@
        $runspace = [System.Management.Automation.Runspaces.RunspaceFactory]::CreateRunspace()
        $runspace.ApartmentState = [System.Threading.ApartmentState]::STA
        $runspace.ThreadOptions = [System.Management.Automation.Runspaces.PSThreadOptions]::ReuseThread
        $runspace.Open()

        $powerShell = [System.Management.Automation.PowerShell]::Create()
        $powerShell.Runspace = $runspace
        $null = $powerShell.AddScript($runner).AddArgument($CommandScript)
        $input = New-Object 'System.Management.Automation.PSDataCollection[System.Management.Automation.PSObject]'
        $input.Complete()
        $output = New-Object 'System.Management.Automation.PSDataCollection[System.Management.Automation.PSObject]'
        $script:servicePowerShell = $powerShell
        $script:serviceRunspace = $runspace
        $script:serviceInput = $input
        $script:serviceOutput = $output
        $script:serviceOutputIndex = 0
        $script:serviceAsyncHandle = $powerShell.BeginInvoke($input, $output)
        $script:serviceLogTimer.Start()
        Show-Status "$Title ruleaza in fundal."
    }
    catch {
        if ($script:servicePowerShell) {
            $script:servicePowerShell.Dispose()
            $script:servicePowerShell = $null
        }
        if ($script:serviceRunspace) {
            $script:serviceRunspace.Dispose()
            $script:serviceRunspace = $null
        }
        if ($script:serviceInput) {
            $script:serviceInput.Dispose()
            $script:serviceInput = $null
        }
        if ($script:serviceOutput) {
            $script:serviceOutput.Dispose()
            $script:serviceOutput = $null
        }
        Set-ProgressValue -Percent 0 -Label "$Title - eroare la pornire"
        Show-Status "Nu s-a putut porni $Title."
        [System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message,
            'Windows Toolkit - Eroare',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
    }
}

function Show-ServiceLogWindow {
    param([Parameter(Mandatory = $true)][string]$Title)

    if ($null -eq $script:serviceLogForm -or $script:serviceLogForm.IsDisposed) {
        $script:serviceLogForm = New-Object System.Windows.Forms.Form
        $script:serviceLogForm.Text = "Windows Toolkit - Jurnal: $Title"
        $script:serviceLogForm.Size = New-Object System.Drawing.Size(820, 520)
        $script:serviceLogForm.MinimumSize = New-Object System.Drawing.Size(620, 360)
        $script:serviceLogForm.StartPosition = 'CenterParent'
        $script:serviceLogForm.BackColor = $script:Theme.BgMain
        $script:serviceLogForm.ForeColor = $script:Theme.TextPrimary
        $script:serviceLogForm.Font = $script:FontBody

        $script:serviceLogStatusLabel = New-Object System.Windows.Forms.Label
        $script:serviceLogStatusLabel.Location = New-Object System.Drawing.Point(16, 14)
        $script:serviceLogStatusLabel.Size = New-Object System.Drawing.Size(600, 24)
        $script:serviceLogStatusLabel.ForeColor = $script:Theme.TextMuted
        $script:serviceLogForm.Controls.Add($script:serviceLogStatusLabel)

        $script:serviceLogTextBox = New-Object System.Windows.Forms.TextBox
        $script:serviceLogTextBox.Location = New-Object System.Drawing.Point(16, 44)
        $script:serviceLogTextBox.Size = New-Object System.Drawing.Size(772, 390)
        $script:serviceLogTextBox.Anchor = 'Top,Bottom,Left,Right'
        $script:serviceLogTextBox.Multiline = $true
        $script:serviceLogTextBox.ReadOnly = $true
        $script:serviceLogTextBox.ScrollBars = 'Both'
        $script:serviceLogTextBox.WordWrap = $false
        $script:serviceLogTextBox.BackColor = $script:Theme.BgSidebar
        $script:serviceLogTextBox.ForeColor = $script:Theme.TextPrimary
        $script:serviceLogTextBox.Font = New-Object System.Drawing.Font('Consolas', 9)
        $script:serviceLogForm.Controls.Add($script:serviceLogTextBox)

        $copyButton = New-ModernButton -Text 'Copiaza jurnalul' -Width 140 -Height 34 -Variant 'Secondary'
        $copyButton.Location = New-Object System.Drawing.Point(16, 448)
        $copyButton.Anchor = 'Bottom,Left'
        $copyButton.Add_Click({
            [System.Windows.Forms.Clipboard]::SetText($script:serviceLogTextBox.Text)
            Show-Status 'Jurnalul a fost copiat.'
        })
        $script:serviceLogForm.Controls.Add($copyButton)

        $closeButton = New-ModernButton -Text 'Inchide' -Width 100 -Height 34 -Variant 'Secondary'
        $closeButton.Location = New-Object System.Drawing.Point(688, 448)
        $closeButton.Anchor = 'Bottom,Right'
        $closeButton.Add_Click({ $script:serviceLogForm.Hide() })
        $script:serviceLogForm.Controls.Add($closeButton)

        $script:serviceLogTimer = New-Object System.Windows.Forms.Timer
        $script:serviceLogTimer.Interval = 150
        $script:serviceLogTimer.Add_Tick({
            if ($null -eq $script:servicePowerShell) { return }
            while ($script:serviceOutputIndex -lt $script:serviceOutput.Count) {
                $entry = $script:serviceOutput[$script:serviceOutputIndex]
                $script:serviceOutputIndex++
                $script:serviceLogTextBox.AppendText(([string]$entry) + [Environment]::NewLine)
                $script:serviceLogTextBox.SelectionStart = $script:serviceLogTextBox.TextLength
                $script:serviceLogTextBox.ScrollToCaret()
                Set-ProgressValue -Percent 50 -Label "$($script:serviceAsyncTitle) - in curs"
            }

            if ($script:serviceAsyncHandle.IsCompleted) {
                try {
                    $null = $script:servicePowerShell.EndInvoke($script:serviceAsyncHandle)
                    while ($script:serviceOutputIndex -lt $script:serviceOutput.Count) {
                        $entry = $script:serviceOutput[$script:serviceOutputIndex]
                        $script:serviceOutputIndex++
                        $script:serviceLogTextBox.AppendText(([string]$entry) + [Environment]::NewLine)
                    }
                    if ($script:servicePowerShell.Streams.Error.Count -gt 0) {
                        foreach ($errorRecord in $script:servicePowerShell.Streams.Error) {
                            $script:serviceLogTextBox.AppendText(('EROARE: {0}' -f $errorRecord) + [Environment]::NewLine)
                        }
                        $script:serviceLogStatusLabel.Text = 'Operatiunea s-a incheiat cu erori.'
                        Show-Status 'Operatiunea Service s-a incheiat cu erori; verifica jurnalul.'
                        Set-ProgressValue -Percent 100 -Label 'Operatiune incheiata cu erori'
                    }
                    else {
                        $script:serviceLogStatusLabel.Text = 'Operatiunea s-a incheiat.'
                        Show-Status 'Operatiunea Service s-a incheiat.'
                        Set-ProgressValue -Percent 100 -Label 'Operatiune incheiata - 100%'
                    }
                }
                catch {
                    $script:serviceLogTextBox.AppendText(('EROARE: {0}' -f $_.Exception.Message) + [Environment]::NewLine)
                    $script:serviceLogStatusLabel.Text = 'Operatiunea s-a incheiat cu erori.'
                    Set-ProgressValue -Percent 100 -Label 'Operatiune Service esuata'
                    Show-Status 'Operatiunea Service a esuat; verifica jurnalul.'
                }
                finally {
                    $script:serviceLogTimer.Stop()
                    $script:servicePowerShell.Dispose()
                    $script:servicePowerShell = $null
                    $script:serviceRunspace.Dispose()
                    $script:serviceRunspace = $null
                    $script:serviceInput.Dispose()
                    $script:serviceInput = $null
                    $script:serviceOutput.Dispose()
                    $script:serviceOutput = $null
                    $script:serviceLogTextBox.SelectionStart = $script:serviceLogTextBox.TextLength
                    $script:serviceLogTextBox.ScrollToCaret()
                }
            }
        })
    }

    $script:serviceLogForm.Text = "Windows Toolkit - Jurnal: $Title"
    if (-not $script:serviceLogForm.Visible) {
        $script:serviceLogForm.Show($form)
    }
    $script:serviceLogForm.BringToFront()
}

$dismButton = New-ModernButton -Text 'Reparare Windows (DISM)' -Width 320 -Height 34 -Variant 'Secondary'
$dismButton.Location = New-Object System.Drawing.Point(14, 82)
$serviceDiagnosticCard.Controls.Add($dismButton)
$dismButton.Add_Click({
    Start-ServiceCheck `
        -Title 'DISM RestoreHealth' `
        -CommandScript '& dism.exe /Online /Cleanup-Image /RestoreHealth; if ($LASTEXITCODE -ne 0) { throw "DISM s-a incheiat cu codul $LASTEXITCODE." }' `
        -Confirmation 'DISM va verifica si repara imaginea Windows folosind Windows Update. Poate dura mult. Continui?'
})

$sfcButton = New-ModernButton -Text 'Verificare fisiere (SFC)' -Width 320 -Height 34 -Variant 'Secondary'
$sfcButton.Location = New-Object System.Drawing.Point(360, 82)
$serviceDiagnosticCard.Controls.Add($sfcButton)
$sfcButton.Add_Click({
    Start-ServiceCheck `
        -Title 'SFC Scannow' `
        -CommandScript '& sfc.exe /scannow; if ($LASTEXITCODE -ne 0) { throw "SFC s-a incheiat cu codul $LASTEXITCODE." }' `
        -Confirmation 'SFC va verifica si incerca sa repare fisierele de sistem Windows. Operatiunea poate dura. Continui?'
})

$diskCheckButton = New-ModernButton -Text 'Verificare disc (CHKDSK)' -Width 320 -Height 34 -Variant 'Secondary'
$diskCheckButton.Location = New-Object System.Drawing.Point(14, 124)
$serviceDiagnosticCard.Controls.Add($diskCheckButton)
$diskCheckButton.Add_Click({
    $systemDriveForCheck = $env:SystemDrive
    $diskCommand = '& chkdsk.exe "{0}" /scan; if ($LASTEXITCODE -ne 0) {{ throw "CHKDSK s-a incheiat cu codul $LASTEXITCODE." }}' -f $systemDriveForCheck
    Start-ServiceCheck `
        -Title 'CHKDSK Scan' `
        -CommandScript $diskCommand `
        -Confirmation "CHKDSK va scana discul $systemDriveForCheck online fara reparare automata sau programare la repornire. Continui?"
})

$windowsUpdateButton = New-ModernButton -Text 'Verificare Windows Update' -Width 320 -Height 34 -Variant 'Secondary'
$windowsUpdateButton.Location = New-Object System.Drawing.Point(360, 124)
$serviceDiagnosticCard.Controls.Add($windowsUpdateButton)
$windowsUpdateButton.Add_Click({
    $updateSearchScript = @'
$session = New-Object -ComObject Microsoft.Update.Session
$searcher = $session.CreateUpdateSearcher()
Write-Host 'Se cauta actualizari disponibile. Aceasta operatiune poate dura...' -ForegroundColor Yellow
$result = $searcher.Search("IsInstalled=0 and Type='Software'")
Write-Host ("Actualizari disponibile: {0}" -f $result.Updates.Count) -ForegroundColor Green
for ($index = 0; $index -lt $result.Updates.Count; $index++) {
    Write-Host ("- {0}" -f $result.Updates.Item($index).Title)
}
'@
    Start-ServiceCheck `
        -Title 'Windows Update' `
        -CommandScript $updateSearchScript `
        -Confirmation 'Se va cauta actualizari Windows disponibile, fara a le instala. Continui?'
})

$wingetListButton = New-ModernButton -Text 'Aplicatii instalate (winget)' -Width 320 -Height 34 -Variant 'Secondary'
$wingetListButton.Location = New-Object System.Drawing.Point(14, 166)
$serviceDiagnosticCard.Controls.Add($wingetListButton)
$wingetListButton.Add_Click({
    $wingetCommand = Get-Command -Name 'winget.exe' -ErrorAction SilentlyContinue
    if ($null -eq $wingetCommand) {
        [System.Windows.Forms.MessageBox]::Show(
            'winget nu este disponibil. Foloseste mai intai Install Apps pentru a configura Microsoft App Installer.',
            'Windows Toolkit',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Warning
        ) | Out-Null
        return
    }

    $wingetListScript = '& winget.exe list --accept-source-agreements; if ($LASTEXITCODE -ne 0) { throw "winget list s-a incheiat cu codul $LASTEXITCODE." }'
    Start-ServiceCheck `
        -Title 'Aplicatii instalate' `
        -CommandScript $wingetListScript `
        -Confirmation 'Se va afisa lista aplicatiilor instalate recunoscute de winget. Continui?'
})

$serviceNoteLabel = New-Object System.Windows.Forms.Label
$serviceNoteLabel.Text = 'Recomandare: ruleaza DISM inainte de SFC daca Windows are probleme.'
$serviceNoteLabel.Location = New-Object System.Drawing.Point(360, 166)
$serviceNoteLabel.Size = New-Object System.Drawing.Size(320, 38)
$serviceNoteLabel.Font = $script:FontSmall
$serviceNoteLabel.ForeColor = $script:Theme.TextMuted
$serviceDiagnosticCard.Controls.Add($serviceNoteLabel)

function Start-ServiceUtility {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Title,

        [Parameter(Mandatory = $true)]
        [string]$FilePath,

        [Parameter(Mandatory = $true)]
        [string]$Confirmation,

        [string[]]$ArgumentList = @(),

        [switch]$RequiresConfirmation
    )

    if ($RequiresConfirmation) {
        $confirmationResult = [System.Windows.Forms.MessageBox]::Show(
            $Confirmation,
            "Windows Toolkit - $Title",
            [System.Windows.Forms.MessageBoxButtons]::YesNo,
            [System.Windows.Forms.MessageBoxIcon]::Question,
            [System.Windows.Forms.MessageBoxDefaultButton]::Button2
        )
        if ($confirmationResult -ne [System.Windows.Forms.DialogResult]::Yes) {
            return
        }
    }

    try {
        $startParameters = @{
            FilePath = $FilePath
            ErrorAction = 'Stop'
        }
        if ($ArgumentList.Count -gt 0) {
            $startParameters.ArgumentList = $ArgumentList
        }
        $startParameters.WindowStyle = 'Normal'
        Start-Process @startParameters | Out-Null
        Show-Status "$Title a fost pornit."
    }
    catch {
        Show-Status "Nu s-a putut porni $Title."
        [System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message,
            'Windows Toolkit - Eroare',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
    }
}

$networkResetScript = @'
& "$env:SystemRoot\System32\ipconfig.exe" /flushdns
if ($LASTEXITCODE -ne 0) { throw "ipconfig /flushdns s-a incheiat cu codul $LASTEXITCODE." }
& "$env:SystemRoot\System32\netsh.exe" winsock reset
if ($LASTEXITCODE -ne 0) { throw "netsh winsock reset s-a incheiat cu codul $LASTEXITCODE." }
& "$env:SystemRoot\System32\netsh.exe" int ip reset
if ($LASTEXITCODE -ne 0) { throw "netsh int ip reset s-a incheiat cu codul $LASTEXITCODE." }
Write-Host 'Resetarea s-a incheiat. Reporneste Windows pentru aplicarea tuturor modificarilor.' -ForegroundColor Yellow
'@

$wifiProfilesScript = @'
$output = & "$env:SystemRoot\System32\netsh.exe" wlan show profiles
if ($LASTEXITCODE -ne 0) { throw "netsh wlan show profiles s-a incheiat cu codul $LASTEXITCODE." }
$profiles = @($output | ForEach-Object {
    if ($_ -match '^\s*[^:]*?(?:profile|profil)[^:]*:\s*(.+?)\s*$') {
        $Matches[1]
    }
})
if ($profiles.Count -eq 0) {
    Write-Host 'Nu au fost gasite profiluri Wi-Fi salvate sau Windows nu a raportat niciun profil.'
}
else {
    Write-Host 'Profiluri Wi-Fi salvate (fara parole):' -ForegroundColor Cyan
    $profiles | ForEach-Object { Write-Host "- $_" }
}
'@

$batteryReportScript = @'
$reportPath = Join-Path $env:TEMP 'battery-report.html'
& "$env:SystemRoot\System32\powercfg.exe" /batteryreport /output $reportPath
if ($LASTEXITCODE -ne 0) { throw "powercfg /batteryreport s-a incheiat cu codul $LASTEXITCODE." }
if (-not (Test-Path -LiteralPath $reportPath -PathType Leaf)) { throw "Raportul nu a fost creat: $reportPath" }
Start-Process -FilePath $reportPath -ErrorAction Stop
Write-Host "Raport baterie: $reportPath" -ForegroundColor Green
'@

$energyReportScript = @'
$reportPath = Join-Path $env:TEMP 'energy-report.html'
& "$env:SystemRoot\System32\powercfg.exe" /energy /duration 60 /output $reportPath
if ($LASTEXITCODE -ne 0) { throw "powercfg /energy s-a incheiat cu codul $LASTEXITCODE." }
if (-not (Test-Path -LiteralPath $reportPath -PathType Leaf)) { throw "Raportul nu a fost creat: $reportPath" }
Start-Process -FilePath $reportPath -ErrorAction Stop
Write-Host "Raport energie: $reportPath" -ForegroundColor Green
'@

$tempCleanupScript = @'
$paths = @($env:TEMP, (Join-Path $env:SystemRoot 'Temp')) | Where-Object { $_ } | Select-Object -Unique
$removed = 0
$failures = New-Object System.Collections.Generic.List[string]
foreach ($path in $paths) {
    if (-not (Test-Path -LiteralPath $path -PathType Container)) { continue }
    try {
        $items = @(Get-ChildItem -LiteralPath $path -Force -ErrorAction Stop)
    }
    catch {
        $failures.Add("$path : $($_.Exception.Message)")
        continue
    }
    foreach ($item in $items) {
        try {
            Remove-Item -LiteralPath $item.FullName -Recurse -Force -ErrorAction Stop
            $removed++
        }
        catch {
            $failures.Add("$($item.FullName) : $($_.Exception.Message)")
        }
    }
}
Write-Host "Elemente temporare sterse: $removed"
if ($failures.Count -gt 0) {
    Write-Host 'Unele fisiere nu au putut fi sterse (posibil folosite de Windows sau de aplicatii):' -ForegroundColor Yellow
    $failures | ForEach-Object { Write-Host "- $_" -ForegroundColor Yellow }
}
'@

$windowsUpdateResetScript = @'
$serviceNames = @('wuauserv', 'bits')
$runningServices = @()
$softwareDistribution = Join-Path $env:SystemRoot 'SoftwareDistribution'
$backupName = 'SoftwareDistribution.toolkit-{0}' -f (Get-Date -Format 'yyyyMMdd-HHmmss')
$backupPath = Join-Path $env:SystemRoot $backupName
try {
    foreach ($name in $serviceNames) {
        $service = Get-Service -Name $name -ErrorAction Stop
        if ($service.Status -eq 'Running') {
            $runningServices += $name
            Stop-Service -Name $name -Force -ErrorAction Stop
        }
    }
    if (Test-Path -LiteralPath $softwareDistribution -PathType Container) {
        Rename-Item -LiteralPath $softwareDistribution -NewName $backupName -ErrorAction Stop
        Write-Host "Cache-ul Windows Update a fost mutat in: $backupPath" -ForegroundColor Green
    }
    else {
        Write-Host 'Folderul SoftwareDistribution nu exista; nu a fost nevoie de redenumire.'
    }
}
finally {
    $startFailures = New-Object System.Collections.Generic.List[string]
    foreach ($name in $runningServices) {
        try {
            Start-Service -Name $name -ErrorAction Stop
        }
        catch {
            $startFailures.Add("$name : $($_.Exception.Message)")
        }
    }
    if ($startFailures.Count -gt 0) {
        throw "Nu au putut fi repornite toate serviciile: $($startFailures -join '; ')"
    }
}
'@

$componentCleanupScript = @'
& "$env:SystemRoot\System32\dism.exe" /Online /Cleanup-Image /StartComponentCleanup
if ($LASTEXITCODE -ne 0) { throw "DISM StartComponentCleanup s-a incheiat cu codul $LASTEXITCODE." }
'@

$restorePointScript = @'
Checkpoint-Computer -Description 'Toolkit Backup' -RestorePointType 'MODIFY_SETTINGS' -ErrorAction Stop
Write-Host 'Punctul de restaurare a fost creat.' -ForegroundColor Green
'@

$serviceActionGroups = @(
    [PSCustomObject]@{
        Title = 'Retea si Internet'
        Actions = @(
            [PSCustomObject]@{ Name = 'Resetare retea && DNS'; Title = 'Resetare retea & DNS'; CommandScript = $networkResetScript; Confirmation = 'Se vor reseta cache-ul DNS, Winsock si configuratia TCP/IP. Conexiunile VPN si unele configurari de retea pot necesita refacere; este recomandata repornirea Windows. Continui?' }
            [PSCustomObject]@{ Name = 'Profiluri Wi-Fi (fara parole)'; Title = 'Profiluri Wi-Fi salvate'; CommandScript = $wifiProfilesScript; Confirmation = 'Se va afisa lista profilurilor Wi-Fi salvate pe acest PC, fara parole. Continui?' }
        )
    }
    [PSCustomObject]@{
        Title = 'Baterie si energie'
        Actions = @(
            [PSCustomObject]@{ Name = 'Raport baterie'; Title = 'Raport baterie'; CommandScript = $batteryReportScript; Confirmation = 'Se va genera raportul bateriei in folderul temporar si se va deschide in browser. Continui?' }
            [PSCustomObject]@{ Name = 'Raport energie (60 sec.)'; Title = 'Raport energie'; CommandScript = $energyReportScript; Confirmation = 'Windows va monitoriza sistemul timp de 60 de secunde si va genera un raport HTML. Salveaza-ti lucrul inainte. Continui?' }
        )
    }
    [PSCustomObject]@{
        Title = 'Curatare si reparare sistem'
        Actions = @(
            [PSCustomObject]@{ Name = 'Curatare fisiere temporare'; Title = 'Curatare fisiere temporare'; CommandScript = $tempCleanupScript; Confirmation = 'Se vor sterge continuturile folderelor temporare ale utilizatorului si Windows. Fisierele folosite vor fi pastrate si raportate. Continui?' }
            [PSCustomObject]@{ Name = 'Resetare Windows Update'; Title = 'Resetare Windows Update'; CommandScript = $windowsUpdateResetScript; Confirmation = 'Serviciile Windows Update si BITS aflate in executie vor fi oprite temporar, iar cache-ul SoftwareDistribution va fi redenumit. Windows il va recrea; backup-ul ramane pe disc. Continui?' }
            [PSCustomObject]@{ Name = 'Curatare componente DISM'; Title = 'Curatare componente DISM'; CommandScript = $componentCleanupScript; Confirmation = 'DISM va elimina versiunile inlocuite ale componentelor Windows. Dupa curatare, unele actualizari vechi nu vor mai putea fi dezinstalate. Continui?' }
        )
    }
    [PSCustomObject]@{
        Title = 'Mentenanta rapida'
        Actions = @(
            [PSCustomObject]@{ Name = 'Creare punct restaurare'; Title = 'Punct de restaurare'; CommandScript = $restorePointScript; Confirmation = 'Se va incerca crearea punctului de restaurare „Toolkit Backup”. Este necesar ca System Protection sa fie activata; Windows poate limita crearea la un punct la 24 de ore. Continui?' }
            [PSCustomObject]@{ Name = 'Testare memorie la restart'; Title = 'Windows Memory Diagnostic'; LaunchPath = 'mdsched.exe'; RequiresConfirmation = $true; Confirmation = 'Windows Memory Diagnostic va oferi optiuni pentru testarea memoriei la urmatoarea repornire. Salveaza-ti lucrul inainte. Continui?' }
            [PSCustomObject]@{ Name = 'Device Manager'; Title = 'Device Manager'; LaunchPath = 'devmgmt.msc'; Confirmation = 'Se va deschide Device Manager. Continui?' }
            [PSCustomObject]@{ Name = 'Disk Management'; Title = 'Disk Management'; LaunchPath = 'diskmgmt.msc'; Confirmation = 'Se va deschide Disk Management. Nu modifica partitii sau volume daca nu esti sigur de efecte. Continui?' }
            [PSCustomObject]@{ Name = 'Event Viewer'; Title = 'Event Viewer'; LaunchPath = 'eventvwr.msc'; Confirmation = 'Se va deschide Event Viewer. Continui?' }
            [PSCustomObject]@{ Name = 'Curatare Disk (C:)'; Title = 'Curatare Disk'; LaunchPath = 'cleanmgr.exe'; LaunchArguments = @('/d', 'C:'); RequiresConfirmation = $true; Confirmation = 'Se va deschide Disk Cleanup pentru unitatea C:. Verifica optiunile inainte de stergere. Continui?' }
        )
    }
)

$serviceGroupColumnTops = @(270, 270)
$serviceGroupIndex = 0
foreach ($groupDefinition in $serviceActionGroups) {
    $column = $serviceGroupIndex % 2
    $groupHeight = 50 + ($groupDefinition.Actions.Count * 38)
    $card = New-CardPanel `
        -Title $groupDefinition.Title `
        -X (20 + ($column * 360)) `
        -Y $serviceGroupColumnTops[$column] `
        -Width 340 `
        -Height $groupHeight
    $tabService.Controls.Add($card)

    for ($actionIndex = 0; $actionIndex -lt $groupDefinition.Actions.Count; $actionIndex++) {
        $action = $groupDefinition.Actions[$actionIndex]
        $buttonAction = $action
        $actionLabel = $buttonAction.Name
        $button = New-ModernButton -Text $actionLabel -Width 312 -Height 32 -Variant 'Secondary'
        $button.Location = New-Object System.Drawing.Point(14, (44 + ($actionIndex * 38)))
        $card.Controls.Add($button)
        $appToolTip.SetToolTip($button, $buttonAction.Confirmation)
        $button.Add_Click({
            $selectedAction = $buttonAction
            if ($selectedAction.CommandScript) {
                Start-ServiceCheck `
                    -Title $selectedAction.Title `
                    -CommandScript $selectedAction.CommandScript `
                    -Confirmation $selectedAction.Confirmation
            }
            else {
                $launchArguments = @()
                if ($selectedAction.LaunchArguments) {
                    $launchArguments = $selectedAction.LaunchArguments
                }
                Start-ServiceUtility `
                    -Title $selectedAction.Title `
                    -FilePath $selectedAction.LaunchPath `
                    -Confirmation $selectedAction.Confirmation `
                    -ArgumentList $launchArguments `
                    -RequiresConfirmation:($selectedAction.RequiresConfirmation -eq $true)
            }
        }.GetNewClosure())
    }
    $serviceGroupColumnTops[$column] += $groupHeight + 12
    $serviceGroupIndex++
}

$tabAppService = New-ToolkitPage `
    -PageKey 'AppService' `
    -Title 'App Service' `
    -Subtitle 'Instaleaza, actualizeaza, repara sau elimina aplicatii.'

$appServiceInfo = New-Object System.Windows.Forms.Label
$appServiceInfo.Text = 'Selecteaza aplicatiile dorite; actiunile din bara de jos se aplica numai selectiei.'
$appServiceInfo.Location = New-Object System.Drawing.Point(20, 14)
$appServiceInfo.Size = New-Object System.Drawing.Size(480, 28)
$appServiceInfo.Font = $script:FontSmall
$appServiceInfo.ForeColor = $script:Theme.TextMuted
$tabAppService.Controls.Add($appServiceInfo)

$appServiceNote = New-Object System.Windows.Forms.Label
$appServiceNote.Text = 'Treci cu mouse-ul peste o aplicatie pentru a vedea ce face.'
$appServiceNote.Location = New-Object System.Drawing.Point(20, 45)
$appServiceNote.Size = New-Object System.Drawing.Size(680, 38)
$appServiceNote.Font = $script:FontSmall
$appServiceNote.ForeColor = $script:Theme.TextPrimary
$appServiceNote.BackColor = $script:Theme.BgCard
$tabAppService.Controls.Add($appServiceNote)

$serviceAppList = @(
    [PSCustomObject]@{ Name = 'Hard Disk Sentinel Standard'; Id = 'JanosMathe.HardDiskSentinel.Standard'; Architecture = ''; CleanupPaths = @('Hard Disk Sentinel', 'HDSentinel'); Description = 'Monitorizeaza sanatatea si performanta HDD-urilor si SSD-urilor folosind date SMART si teste de diagnostic. Versiunea Standard este shareware.' },
    [PSCustomObject]@{ Name = 'CrystalDiskInfo'; Id = 'CrystalDewWorld.CrystalDiskInfo'; Architecture = ''; CleanupPaths = @('CrystalDiskInfo', 'Crystal Dew World\CrystalDiskInfo'); Description = 'Afiseaza starea de sanatate, temperatura si informatiile SMART ale HDD-urilor si SSD-urilor.' },
    [PSCustomObject]@{ Name = 'HWiNFO'; Id = 'REALiX.HWiNFO'; Architecture = ''; CleanupPaths = @('HWiNFO64', 'HWiNFO'); Description = 'Afiseaza informatii detaliate despre componente si senzori, inclusiv temperaturi, tensiuni si turatii.' },
    [PSCustomObject]@{ Name = 'CPU-Z'; Id = 'CPUID.CPU-Z'; Architecture = ''; CleanupPaths = @('CPU-Z', 'CPUID\CPU-Z'); Description = 'Identifica procesorul, placa de baza si memoria RAM; poate afisa frecvente si temporizari.' },
    [PSCustomObject]@{ Name = 'GPU-Z'; Id = ''; Architecture = ''; CleanupPaths = @('GPU-Z', 'TechPowerUp\GPU-Z'); Kind = 'DownloadPage'; Url = 'https://www.techpowerup.com/download/techpowerup-gpu-z/'; Description = 'Pagina oficiala de descarcare GPU-Z. Linkul automat din winget nu mai functioneaza; descarca versiunea curenta de pe pagina oficiala.' },
    [PSCustomObject]@{ Name = 'CrystalDiskMark'; Id = 'CrystalDewWorld.CrystalDiskMark'; Architecture = ''; CleanupPaths = @('CrystalDiskMark', 'Crystal Dew World\CrystalDiskMark'); Description = 'Masuratori de viteza pentru HDD-uri si SSD-uri. Testele pot solicita discul; evita-le pe dispozitive cu probleme sau date nesalvate.' },
    [PSCustomObject]@{ Name = 'Rufus'; Id = 'Rufus.Rufus'; Architecture = ''; CleanupPaths = @('Rufus'); Description = 'Creeaza stick-uri USB bootabile pentru instalarea sau recuperarea sistemelor. Scrierea imaginii sterge continutul stick-ului selectat.' },
    [PSCustomObject]@{ Name = 'Everything'; Id = 'voidtools.Everything'; Architecture = ''; CleanupPaths = @('Everything', 'voidtools\Everything'); Description = 'Cauta rapid fisiere si foldere dupa nume pe volumele NTFS indexate.' },
    [PSCustomObject]@{ Name = 'TreeSize Free'; Id = 'JAMSoftware.TreeSize.Free'; Architecture = ''; CleanupPaths = @('TreeSize Free', 'JAM Software\TreeSize Free'); Description = 'Analizeaza utilizarea spatiului pe disc si arata folderele si fisierele care ocupa cel mai mult.' },
    [PSCustomObject]@{ Name = 'Revo Uninstaller'; Id = 'RevoUninstaller.RevoUninstaller'; Architecture = ''; CleanupPaths = @('Revo Uninstaller', 'VS Revo Group\Revo Uninstaller'); Description = 'Dezinstaleaza aplicatii si poate cauta fisiere si intrari de registru ramase dupa dezinstalare.' },
    [PSCustomObject]@{ Name = 'BlueScreenView'; Id = 'NirSoft.BlueScreenView'; Architecture = ''; CleanupPaths = @('BlueScreenView'); Kind = 'Winget'; Url = ''; Description = 'Citeste fisierele crash dump si afiseaza ora, codul de eroare si driverul implicat intr-un BSOD.' },
    [PSCustomObject]@{ Name = 'OCCT Personal Edition'; Id = 'OCBase.OCCT.Personal'; Architecture = ''; CleanupPaths = @('OCCT'); Kind = 'Winget'; Url = ''; Description = 'Teste de stres pentru CPU, GPU, RAM si sursa de alimentare, cu monitorizare in timp real.' },
    [PSCustomObject]@{ Name = 'MemTest86+'; Id = ''; Architecture = ''; CleanupPaths = @('MemTest86+', 'MemTest86Plus'); Kind = 'DownloadPage'; Url = 'https://www.memtest.org/'; Description = 'Utilitar bootabil pentru diagnosticarea erorilor fizice ale memoriei RAM. Se descarca o imagine ISO sau ZIP.' },
    [PSCustomObject]@{ Name = 'FurMark 2'; Id = 'Geeks3D.FurMark.2'; Architecture = ''; CleanupPaths = @('FurMark 2', 'Geeks3D\FurMark2'); Kind = 'Winget'; Url = ''; Description = 'Testeaza stabilitatea, temperatura si viteza placii video sub sarcina extrema.' },
    [PSCustomObject]@{ Name = 'Cinebench R23'; Id = 'Maxon.CinebenchR23'; Architecture = ''; CleanupPaths = @('Cinebench R23', 'MAXON\Cinebench R23'); Kind = 'Winget'; Url = ''; Description = 'Masoara performanta procesorului la un singur fir si la toate firele disponibile.' },
    [PSCustomObject]@{ Name = 'Autoruns'; Id = 'Microsoft.Sysinternals.Autoruns'; Architecture = ''; CleanupPaths = @('Autoruns'); Kind = 'Winget'; Url = ''; Description = 'Afiseaza programele, serviciile, extensiile si driverele care pornesc automat cu Windows.' },
    [PSCustomObject]@{ Name = 'Process Explorer'; Id = 'Microsoft.Sysinternals.ProcessExplorer'; Architecture = ''; CleanupPaths = @('Process Explorer'); Kind = 'Winget'; Url = ''; Description = 'Monitorizeaza procesele si identificarea DLL-urilor, handle-urilor si resurselor blocate.' },
    [PSCustomObject]@{ Name = 'Malwarebytes AdwCleaner'; Id = 'Malwarebytes.AdwCleaner'; Architecture = ''; CleanupPaths = @('AdwCleaner', 'Malwarebytes\AdwCleaner'); Kind = 'Winget'; Url = ''; Description = 'Scaneaza si indeparteaza adware-ul, bloatware-ul si programele nedorite din sistem.' },
    [PSCustomObject]@{ Name = 'Snappy Driver Installer'; Id = 'samlab-ws.SnappyDriverInstaller'; Architecture = ''; CleanupPaths = @('Snappy Driver Installer', 'SDI'); Kind = 'Winget'; Url = ''; Description = 'Descarca driverele lipsa sau depasite si le poate instala si fara o conexiune permanenta la internet.' },
    [PSCustomObject]@{ Name = 'Ultimate Windows Tweaker'; Id = ''; Architecture = ''; CleanupPaths = @('Ultimate Windows Tweaker'); Kind = 'DownloadPage'; Url = 'https://www.thewindowsclub.com/downloads/UWT5.zip'; Description = 'Pachet ZIP portabil descarcat direct de la publicatia oficiala; nu necesita instalare. Creeaza un punct de restaurare inainte de a aplica modificari.' },
    [PSCustomObject]@{ Name = 'Rescuezilla'; Id = ''; Architecture = ''; CleanupPaths = @('Rescuezilla'); Kind = 'DownloadPage'; Url = 'https://rescuezilla.com/download.html'; Description = 'Imagine bootabila pentru backup, clonare de discuri si recuperare de date. Se ruleaza de pe un stick USB.' },
    [PSCustomObject]@{ Name = 'Clonezilla'; Id = ''; Architecture = ''; CleanupPaths = @('Clonezilla'); Kind = 'DownloadPage'; Url = 'https://clonezilla.org/downloads.php'; Description = 'Clonare open-source pe parti utilizate sau sector cu sector, cu interfață text. Se ruleaza de pe USB/CD.' }
)
$serviceAppChecks = @()
$serviceCategoryMap = @{
    'Monitorizare hardware' = @('Hard Disk Sentinel Standard', 'CrystalDiskInfo', 'HWiNFO', 'CPU-Z', 'GPU-Z', 'CrystalDiskMark')
    'Diagnostic & recuperare' = @('Rufus', 'Revo Uninstaller', 'BlueScreenView', 'MemTest86+', 'Rescuezilla', 'Clonezilla')
    'Benchmark & stres' = @('OCCT Personal Edition', 'FurMark 2', 'Cinebench R23')
    'Utilitare de sistem' = @('Everything', 'TreeSize Free', 'Autoruns', 'Process Explorer', 'Malwarebytes AdwCleaner', 'Snappy Driver Installer', 'Ultimate Windows Tweaker')
}
foreach ($serviceCategory in $serviceCategoryMap.Keys) {
    foreach ($serviceApp in $serviceAppList) {
        if ($serviceCategoryMap[$serviceCategory] -contains $serviceApp.Name) {
            $serviceApp | Add-Member -NotePropertyName Category -NotePropertyValue $serviceCategory
        }
    }
}

$serviceSelectAllButton = New-ModernButton -Text 'Select All' -Width 96 -Height 34 -Variant 'Secondary'
$serviceSelectAllButton.Location = New-Object System.Drawing.Point(510, 10)
$serviceSelectAllButton.Width = 90
$tabAppService.Controls.Add($serviceSelectAllButton)
$serviceSelectionCountLabel = New-Object System.Windows.Forms.Label
$serviceSelectionCountLabel.Text = "0 / $($serviceAppList.Count) selectate"
$serviceSelectionCountLabel.Font = $script:FontSmall
$serviceSelectionCountLabel.ForeColor = $script:Theme.TextMuted
$serviceSelectionCountLabel.Location = New-Object System.Drawing.Point(606, 17)
$serviceSelectionCountLabel.Size = New-Object System.Drawing.Size(98, 22)
$tabAppService.Controls.Add($serviceSelectionCountLabel)

$script:serviceAppCategoryCards = @()
$serviceCategoryLayout = @(
    [PSCustomObject]@{ Name = 'Monitorizare hardware'; Column = 0 },
    [PSCustomObject]@{ Name = 'Benchmark & stres'; Column = 0 },
    [PSCustomObject]@{ Name = 'Diagnostic & recuperare'; Column = 1 },
    [PSCustomObject]@{ Name = 'Utilitare de sistem'; Column = 1 }
)
$serviceCategoryTop = @(98, 98)
foreach ($category in $serviceCategoryLayout) {
    $categoryApps = @($serviceAppList | Where-Object { $_.Category -eq $category.Name })
    $cardHeight = 50 + ($categoryApps.Count * 30)
    $card = New-CardPanel -Title $category.Name -X 20 -Y $serviceCategoryTop[$category.Column] -Width 340 -Height $cardHeight
    $tabAppService.Controls.Add($card)

    $categoryChecks = @()
    for ($appIndex = 0; $appIndex -lt $categoryApps.Count; $appIndex++) {
        $app = $categoryApps[$appIndex]
        $check = New-DarkCheckBox -Text $app.Name -X 14 -Y (44 + ($appIndex * 30)) -Width 312
        $check.Tag = $app
        $card.Controls.Add($check)
        $appToolTip.SetToolTip($check, $app.Description)
        $descriptionLabel = $appServiceNote
        $description = $app.Description
        $check.Add_MouseEnter({
            $descriptionLabel.Text = $description
        }.GetNewClosure())
        $check.Add_MouseLeave({
            $descriptionLabel.Text = 'Treci cu mouse-ul peste o aplicatie pentru a vedea ce face.'
        }.GetNewClosure())
        $serviceAppChecks += $check
        $categoryChecks += $check
    }

    $script:serviceAppCategoryCards += [PSCustomObject]@{
        Panel = $card
        Column = $category.Column
        Top = $serviceCategoryTop[$category.Column]
        Checks = $categoryChecks
    }
    $serviceCategoryTop[$category.Column] += $cardHeight + 12
}
$script:serviceAppChecks = $serviceAppChecks

function Update-ServiceAppSelectionFooter {
    $selectedCount = @($script:serviceAppChecks | Where-Object { $_.Checked }).Count
    $serviceSelectionCountLabel.Text = "$selectedCount / $($script:serviceAppChecks.Count) selectate"
    $serviceSelectAllButton.Text = if ($selectedCount -eq $script:serviceAppChecks.Count) { 'Deselect All' } else { 'Select All' }
}

foreach ($checkBox in $serviceAppChecks) {
    $checkBox.Add_CheckedChanged({ Update-ServiceAppSelectionFooter })
}
$serviceSelectAllButton.Add_Click({
    $selectAll = @($script:serviceAppChecks | Where-Object { $_.Checked }).Count -lt $script:serviceAppChecks.Count
    foreach ($checkBox in $script:serviceAppChecks) {
        $checkBox.Checked = $selectAll
    }
    Update-ServiceAppSelectionFooter
})

function Set-ServiceAppCategoryCardLayout {
    $pageWidth = $tabAppService.ClientSize.Width
    if ($pageWidth -le 0) {
        $pageWidth = $form.ClientSize.Width - $sidebarPanel.Width
    }
    $cardWidth = [Math]::Max(280, [int][Math]::Floor(($pageWidth - 60) / 2))
    foreach ($cardInfo in $script:serviceAppCategoryCards) {
        $cardInfo.Panel.Left = 20 + ($cardInfo.Column * ($cardWidth + 20))
        $cardInfo.Panel.Width = $cardWidth
        $cardInfo.Panel.Controls[0].Width = $cardWidth - 28
        $cardInfo.Panel.Controls[1].Width = $cardWidth - 28
        foreach ($checkBox in $cardInfo.Checks) {
            $checkBox.Width = $cardWidth - 28
        }
    }
}
$tabAppService.Add_Resize({ Set-ServiceAppCategoryCardLayout })
Set-ServiceAppCategoryCardLayout
Update-ServiceAppSelectionFooter

function Get-ServiceAppCleanupAliases {
    param(
        [Parameter(Mandatory = $true)]
        [psobject]$App
    )

    $aliases = @($App.Name)
    foreach ($relativePath in @($App.CleanupPaths)) {
        $leaf = Split-Path -Path $relativePath -Leaf
        if ($leaf) {
            $aliases += $leaf
        }
    }

    return @($aliases | Where-Object { $_ } | Select-Object -Unique)
}

function Test-ServiceAppNameMatchesAlias {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Name,

        [Parameter(Mandatory = $true)]
        [string]$Alias
    )

    if ($Name.Equals($Alias, [System.StringComparison]::OrdinalIgnoreCase)) {
        return $true
    }
    if (-not $Name.StartsWith($Alias, [System.StringComparison]::OrdinalIgnoreCase)) {
        return $false
    }

    $suffix = $Name.Substring($Alias.Length)
    return $suffix -match '^\s*(\(|v?\d|x(?:86|64)(?:\b|$))'
}

function Get-ServiceAppCleanupCandidates {
    param(
        [Parameter(Mandatory = $true)]
        [psobject]$App
    )

    $userProfile = [Environment]::GetFolderPath([Environment+SpecialFolder]::UserProfile)
    $roots = @(
        $env:ProgramFiles
        ${env:ProgramFiles(x86)}
        $env:ProgramData
        $env:LOCALAPPDATA
        $env:APPDATA
        (Join-Path -Path $userProfile -ChildPath 'AppData\LocalLow')
    ) | Where-Object { -not [string]::IsNullOrWhiteSpace($_) } | Select-Object -Unique

    $candidates = @()
    foreach ($root in $roots) {
        $rootPath = [System.IO.Path]::GetFullPath($root).TrimEnd('\')
        $relativePaths = @($App.CleanupPaths) + (Get-ServiceAppCleanupAliases -App $App)
        foreach ($relativePath in ($relativePaths | Select-Object -Unique)) {
            if ([System.IO.Path]::IsPathRooted($relativePath) -or
                $relativePath -match '(^|[\\/])\.\.?([\\/]|$)') {
                continue
            }

            $candidatePath = [System.IO.Path]::GetFullPath(
                (Join-Path -Path $rootPath -ChildPath $relativePath)
            )
            if (-not $candidatePath.StartsWith(
                ($rootPath + '\'),
                [System.StringComparison]::OrdinalIgnoreCase
            )) {
                continue
            }

            if (-not (Test-Path -LiteralPath $candidatePath -PathType Container)) {
                continue
            }

            $directory = Get-Item -LiteralPath $candidatePath -Force -ErrorAction Stop
            if (($directory.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
                continue
            }

            $candidates += [PSCustomObject]@{
                AppName = $App.Name
                Kind = 'Folder'
                Path = $candidatePath
            }
        }
    }

    return @($candidates | Sort-Object Path -Unique)
}

function Get-ServiceAppRegistryCleanupCandidates {
    param(
        [Parameter(Mandatory = $true)]
        [psobject]$App
    )

    $aliases = Get-ServiceAppCleanupAliases -App $App
    $softwareRoots = @(
        'Registry::HKEY_CURRENT_USER\Software'
        'Registry::HKEY_LOCAL_MACHINE\SOFTWARE'
        'Registry::HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node'
    )
    $uninstallRoots = @(
        'Registry::HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Uninstall'
        'Registry::HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall'
        'Registry::HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall'
    )
    $candidates = @()

    foreach ($root in $softwareRoots) {
        if (-not (Test-Path -LiteralPath $root -PathType Container)) {
            continue
        }

        $relativePaths = @($App.CleanupPaths) + $aliases
        foreach ($relativePath in ($relativePaths | Select-Object -Unique)) {
            if ([System.IO.Path]::IsPathRooted($relativePath) -or
                $relativePath -match '(^|[\\/])\.\.?([\\/]|$)') {
                continue
            }

            $candidatePath = Join-Path -Path $root -ChildPath $relativePath
            if (Test-Path -LiteralPath $candidatePath -PathType Container) {
                $candidates += [PSCustomObject]@{
                    AppName = $App.Name
                    Kind = 'Registry'
                    Path = $candidatePath
                }
            }
        }
    }

    foreach ($root in $uninstallRoots) {
        if (-not (Test-Path -LiteralPath $root -PathType Container)) {
            continue
        }

        foreach ($entry in (Get-ChildItem -LiteralPath $root -ErrorAction Stop)) {
            $properties = Get-ItemProperty -LiteralPath $entry.PSPath -ErrorAction Stop
            $displayName = [string]$properties.DisplayName
            if (-not $displayName) {
                continue
            }

            $matchesApp = $false
            foreach ($alias in $aliases) {
                if (Test-ServiceAppNameMatchesAlias -Name $displayName -Alias $alias) {
                    $matchesApp = $true
                    break
                }
            }

            if ($matchesApp) {
                $candidates += [PSCustomObject]@{
                    AppName = $App.Name
                    Kind = 'Registry'
                    Path = $entry.PSPath
                }
            }
        }
    }

    return @($candidates | Sort-Object Path -Unique)
}

function Get-ServiceAppShortcutCleanupCandidates {
    param(
        [Parameter(Mandatory = $true)]
        [psobject]$App
    )

    $shortcutRoots = @(
        [Environment]::GetFolderPath([Environment+SpecialFolder]::DesktopDirectory)
        (Join-Path -Path $env:PUBLIC -ChildPath 'Desktop')
        (Join-Path -Path $env:APPDATA -ChildPath 'Microsoft\Windows\Start Menu\Programs')
        (Join-Path -Path $env:ProgramData -ChildPath 'Microsoft\Windows\Start Menu\Programs')
    ) | Where-Object { -not [string]::IsNullOrWhiteSpace($_) } | Select-Object -Unique
    $aliases = Get-ServiceAppCleanupAliases -App $App
    $candidates = @()

    foreach ($root in $shortcutRoots) {
        if (-not (Test-Path -LiteralPath $root -PathType Container)) {
            continue
        }

        foreach ($shortcut in (Get-ChildItem -LiteralPath $root -Filter '*.lnk' -File -Recurse -Force -ErrorAction Stop)) {
            $matchesApp = $false
            foreach ($alias in $aliases) {
                if (Test-ServiceAppNameMatchesAlias -Name $shortcut.BaseName -Alias $alias) {
                    $matchesApp = $true
                    break
                }
            }

            if ($matchesApp -and
                (($shortcut.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -eq 0)) {
                $candidates += [PSCustomObject]@{
                    AppName = $App.Name
                    Kind = 'Shortcut'
                    Path = $shortcut.FullName
                }
            }
        }
    }

    return @($candidates | Sort-Object Path -Unique)
}

function Invoke-AppServiceWingetQuery {
    param(
        [Parameter(Mandatory = $true)]
        [string[]]$Arguments,

        [Parameter(Mandatory = $true)]
        [string]$Operation
    )

    $wingetPath = Ensure-WingetAvailable
    Set-ProgressDetail -Label $Operation
    Show-Status "$Operation..."
    $wingetResult = Invoke-WingetProcess -Path $wingetPath -Arguments $Arguments
    $output = $wingetResult.Output
    $exitCode = $wingetResult.ExitCode
    $details = $output -join [Environment]::NewLine

    if ($exitCode -ne 0) {
        throw "$Operation a esuat. Cod winget: $exitCode.`r`n$details"
    }
    if ($details -match '(?i)failed in attempting to update the source|failed to update source|failed when searching source') {
        throw "$Operation nu a putut verifica sursele winget. Reincearca dupa ce verifici conexiunea la internet.`r`n$details"
    }

    return [PSCustomObject]@{
        Output = [string[]]$output
    }
}

function Test-AppServiceWingetOutputContainsId {
    param(
        [Parameter(Mandatory = $true)]
        [string[]]$Output,

        [Parameter(Mandatory = $true)]
        [string]$Id
    )

    $pattern = '(?i)(?<![A-Za-z0-9_.-])' + [regex]::Escape($Id) + '(?![A-Za-z0-9_.-])'
    foreach ($line in $Output) {
        if ($line -match $pattern) {
            return $true
        }
    }

    return $false
}

function Get-ServiceAppWingetPackageCleanupCandidates {
    param(
        [Parameter(Mandatory = $true)]
        [psobject]$App
    )

    if ([string]::IsNullOrWhiteSpace($App.Id) -or
        [string]::IsNullOrWhiteSpace($env:LOCALAPPDATA)) {
        return @()
    }

    $packagesRoot = Join-Path `
        -Path $env:LOCALAPPDATA `
        -ChildPath 'Microsoft\WinGet\Packages'
    if (-not (Test-Path -LiteralPath $packagesRoot -PathType Container)) {
        return @()
    }

    $packagePrefix = $App.Id + '_'
    $candidates = @()
    foreach ($directory in (Get-ChildItem -LiteralPath $packagesRoot -Directory -Force -ErrorAction Stop)) {
        if (-not $directory.Name.StartsWith(
            $packagePrefix,
            [System.StringComparison]::OrdinalIgnoreCase
        )) {
            continue
        }
        if (($directory.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
            continue
        }

        $candidates += [PSCustomObject]@{
            AppName = $App.Name
            Kind = 'WinGet package'
            Path = $directory.FullName
        }
    }

    return @($candidates | Sort-Object Path -Unique)
}

function Get-AppServiceWingetSnapshot {
    $installedQuery = Invoke-AppServiceWingetQuery `
        -Arguments @('list', '--source', 'winget', '--accept-source-agreements', '--disable-interactivity') `
        -Operation 'Se verifica aplicatiile instalate'
    $upgradeQuery = Invoke-AppServiceWingetQuery `
        -Arguments @('list', '--upgrade-available', '--source', 'winget', '--accept-source-agreements', '--disable-interactivity') `
        -Operation 'Se verifica actualizarile disponibile'

    return [PSCustomObject]@{
        InstalledOutput = [string[]]$installedQuery.Output
        UpgradeOutput = [string[]]$upgradeQuery.Output
    }
}

function Remove-ServiceAppRemnants {
    param(
        [Parameter(Mandatory = $true)]
        [psobject]$App
    )

    $candidates = @()
    $failures = @()
    try {
        $candidates += @(Get-ServiceAppCleanupCandidates -App $App)
    }
    catch {
        $failures += "Folderele pentru $($App.Name): $($_.Exception.Message)"
    }
    try {
        $candidates += @(Get-ServiceAppWingetPackageCleanupCandidates -App $App)
    }
    catch {
        $failures += "Pachetul WinGet pentru $($App.Name): $($_.Exception.Message)"
    }
    try {
        $candidates += @(Get-ServiceAppRegistryCleanupCandidates -App $App)
    }
    catch {
        $failures += "Registry pentru $($App.Name): $($_.Exception.Message)"
    }
    try {
        $candidates += @(Get-ServiceAppShortcutCleanupCandidates -App $App)
    }
    catch {
        $failures += "Shortcut-urile pentru $($App.Name): $($_.Exception.Message)"
    }

    $removed = @()
    foreach ($candidate in ($candidates | Sort-Object Path -Unique)) {
        if (-not (Test-Path -LiteralPath $candidate.Path)) {
            continue
        }

        try {
            if ($candidate.Kind -in @('Folder', 'WinGet package') -and
                -not (Test-ServiceAppCleanupFolderSafe -Path $candidate.Path)) {
                throw 'Folderul contine un junction sau link simbolic; stergerea recursiva a fost oprita.'
            }

            Remove-Item `
                -LiteralPath $candidate.Path `
                -Recurse `
                -Force `
                -ErrorAction Stop

            if (Test-Path -LiteralPath $candidate.Path) {
                throw 'Calea exista in continuare dupa stergere.'
            }
            $removed += "$($candidate.Kind): $($candidate.Path)"
        }
        catch {
            $failures += "Nu s-a putut sterge $($candidate.Path): $($_.Exception.Message)"
        }
    }

    return [PSCustomObject]@{
        Removed = [string[]]$removed
        Failures = [string[]]$failures
    }
}

function Test-ServiceAppCleanupFolderSafe {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path
    )

    $pending = New-Object 'System.Collections.Generic.Stack[string]'
    $pending.Push($Path)
    while ($pending.Count -gt 0) {
        $currentPath = $pending.Pop()
        foreach ($item in (Get-ChildItem -LiteralPath $currentPath -Force -ErrorAction Stop)) {
            if (($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
                return $false
            }
            if ($item.PSIsContainer) {
                $pending.Push($item.FullName)
            }
        }
    }

    return $true
}

function Invoke-AppServiceWinget {
    param(
        [Parameter(Mandatory = $true)]
        [string[]]$Arguments,

        [Parameter(Mandatory = $true)]
        [string]$Operation
    )

    $wingetPath = Ensure-WingetAvailable

    Set-ProgressDetail -Label $Operation
    Show-Status "$Operation..."
    $wingetResult = Invoke-WingetProcess -Path $wingetPath -Arguments $Arguments
    $output = $wingetResult.Output
    $exitCode = $wingetResult.ExitCode

    if ($exitCode -ne 0 -and $exitCode -ne 3010) {
        $details = $output -join [Environment]::NewLine
        throw "$Operation a esuat. Cod winget: $exitCode.`r`n$details"
    }
    return $exitCode
}

function Get-SelectedServiceApps {
    return @(
        $serviceAppChecks |
            Where-Object { $_.Checked } |
            ForEach-Object { $_.Tag }
    )
}

$appServiceInstallButton = New-ModernButton -Text 'Install' -Width 90 -Height 38 -Variant 'Primary'
$appServiceInstallButton.Location = New-Object System.Drawing.Point(0, 9)
$script:footerAppServicePanel.Controls.Add($appServiceInstallButton)

function Set-AppServiceActionsEnabled {
    param(
        [Parameter(Mandatory = $true)]
        [bool]$Enabled
    )

    foreach ($button in @(
        $script:appServiceInstallButton
        $script:appServiceCheckUpdatesButton
        $script:appServiceUpdateAllButton
        $script:appServiceRepairButton
        $script:appServiceUninstallButton
    )) {
        if ($null -ne $button) {
            $button.Enabled = $Enabled
        }
    }
}

$appServiceInstallButton.Add_Click({
    $selectedApps = @(Get-SelectedServiceApps)
    if ($selectedApps.Count -eq 0) {
        [System.Windows.Forms.MessageBox]::Show(
            'Selecteaza cel putin o aplicatie.',
            'App Service'
        ) | Out-Null
        return
    }

    Set-AppServiceActionsEnabled -Enabled $false
    $installedApps = @()
    $openedLinks = @()
    $failed = @()
    try {
        Start-ProgressSequence -Title 'App Service - Install' -Total $selectedApps.Count
        $wingetApps = @($selectedApps | Where-Object { $_.Kind -ne 'DownloadPage' })
        $wingetReady = $true
        if ($wingetApps.Count -gt 0) {
            try {
                Set-ProgressDetail -Label 'Verificare WinGet'
                Ensure-WingetAvailable | Out-Null
            }
            catch {
                $wingetReady = $false
                foreach ($app in $wingetApps) {
                    $failed += "$($app.Name): $($_.Exception.Message)"
                }
            }
        }

        $completedCount = 0
        foreach ($app in $selectedApps) {
            Set-ProgressDetail -Label "$($completedCount + 1)/$($selectedApps.Count): $($app.Name)"
            if ($app.Kind -eq 'DownloadPage') {
                try {
                    Start-Process -FilePath $app.Url -ErrorAction Stop
                    $openedLinks += $app.Name
                }
                catch {
                    $failed += "$($app.Name): $($_.Exception.Message)"
                }
                $completedCount++
                Complete-ProgressStep -Label $app.Name
                continue
            }
            if (-not $wingetReady) {
                $completedCount++
                Complete-ProgressStep -Label "$($app.Name) - omisa, WinGet indisponibil"
                continue
            }

            try {
                $failureReason = $null
                if (Install-WingetPackage `
                    -Id $app.Id `
                    -Name $app.Name `
                    -Architecture $app.Architecture `
                    -FailureReason ([ref]$failureReason)) {
                    $installedApps += $app.Name
                }
                else {
                    $failed += "$($app.Name): $failureReason"
                }
            }
            catch {
                $failed += "$($app.Name): $($_.Exception.Message)"
            }
            $completedCount++
            Complete-ProgressStep -Label $app.Name
        }

        Complete-ProgressSequence
        $report = @()
        if ($installedApps.Count -gt 0) {
            $report += "Instalate:`r`n$($installedApps -join [Environment]::NewLine)"
        }
        if ($openedLinks.Count -gt 0) {
            $report += "Linkuri oficiale deschise (nu reprezinta instalare automata):`r`n$($openedLinks -join [Environment]::NewLine)"
        }
        if ($failed.Count -gt 0) {
            $report += "Esuate:`r`n$($failed -join [Environment]::NewLine)"
        }

        Show-Status "Install: $($installedApps.Count) instalate, $($openedLinks.Count) linkuri deschise, $($failed.Count) esuate."
        [System.Windows.Forms.MessageBox]::Show(
            ($report -join "`r`n`r`n"),
            'App Service - Rezultatul instalarii',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            $(if ($failed.Count -gt 0) {
                    [System.Windows.Forms.MessageBoxIcon]::Warning
                }
                else {
                    [System.Windows.Forms.MessageBoxIcon]::Information
                })
        ) | Out-Null
    }
    finally {
        Stop-ProgressSequence -Label 'Operatiunea s-a oprit'
        Set-AppServiceActionsEnabled -Enabled $true
    }
})

$appServiceCheckUpdatesButton = New-ModernButton -Text 'Check Updates' -Width 100 -Height 38 -Variant 'Secondary'
$appServiceCheckUpdatesButton.Location = New-Object System.Drawing.Point(95, 9)
$script:footerAppServicePanel.Controls.Add($appServiceCheckUpdatesButton)
$appServiceCheckUpdatesButton.Add_Click({
    $selectedApps = @(Get-SelectedServiceApps)
    if ($selectedApps.Count -eq 0) {
        [System.Windows.Forms.MessageBox]::Show(
            'Selecteaza aplicatiile pentru care vrei sa verifici actualizarile.',
            'App Service'
        ) | Out-Null
        return
    }

    Set-AppServiceActionsEnabled -Enabled $false
    try {
        $wingetApps = @($selectedApps | Where-Object { $_.Kind -ne 'DownloadPage' })
        $progressTotal = $selectedApps.Count
        if ($wingetApps.Count -gt 0) { $progressTotal += 2 }
        Start-ProgressSequence -Title 'App Service - Verificare actualizari' -Total $progressTotal
        $results = @()
        $updatesAvailable = 0
        foreach ($app in @($selectedApps | Where-Object { $_.Kind -eq 'DownloadPage' })) {
            Set-ProgressDetail -Label "Verificare manuala: $($app.Name)"
            $results += "$($app.Name): gestionare manuala; nu poate fi verificata prin winget."
            Complete-ProgressStep -Label "$($app.Name) - manual"
        }

        if ($wingetApps.Count -gt 0) {
            Set-ProgressDetail -Label 'Citire lista aplicatiilor instalate si actualizarilor'
            $snapshot = Get-AppServiceWingetSnapshot
            Complete-ProgressStep -Label 'Lista aplicatiilor instalate'
            Complete-ProgressStep -Label 'Lista actualizarilor disponibile'
            foreach ($app in $wingetApps) {
                Set-ProgressDetail -Label "Verificare: $($app.Name)"
                if (-not (Test-AppServiceWingetOutputContainsId -Output $snapshot.InstalledOutput -Id $app.Id)) {
                    if (@(Get-ServiceAppWingetPackageCleanupCandidates -App $app).Count -gt 0) {
                        $results += "$($app.Name): winget nu recunoaste instalarea, dar exista un folder ramas al pachetului. Foloseste Uninstall pentru curatare, apoi Install."
                    }
                    else {
                        $results += "$($app.Name): nu este instalata sau nu este recunoscuta de winget."
                    }
                }
                elseif (Test-AppServiceWingetOutputContainsId -Output $snapshot.UpgradeOutput -Id $app.Id) {
                    $results += "$($app.Name): exista o actualizare."
                    $updatesAvailable++
                }
                else {
                    $results += "$($app.Name): este la zi."
                }
                Complete-ProgressStep -Label $app.Name
            }
        }

        Complete-ProgressSequence
        Show-Status "Check Updates: $updatesAvailable actualizari disponibile pentru selectia curenta."
        [System.Windows.Forms.MessageBox]::Show(
            ($results -join [Environment]::NewLine),
            'App Service - Actualizari pentru selectia curenta',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Information
        ) | Out-Null
    }
    catch {
        Stop-ProgressSequence -Label 'Verificarea actualizarilor a esuat'
        Show-Status 'Verificarea actualizarilor a esuat.'
        [System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message,
            'App Service - Eroare',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
    }
    finally {
        Stop-ProgressSequence -Label 'Operatiunea s-a oprit'
        Set-AppServiceActionsEnabled -Enabled $true
    }
})

$appServiceUpdateAllButton = New-ModernButton -Text 'Update All' -Width 95 -Height 38 -Variant 'Secondary'
$appServiceUpdateAllButton.Location = New-Object System.Drawing.Point(200, 9)
$script:footerAppServicePanel.Controls.Add($appServiceUpdateAllButton)
$appServiceUpdateAllButton.Add_Click({
    $selectedApps = @(Get-SelectedServiceApps)
    if ($selectedApps.Count -eq 0) {
        [System.Windows.Forms.MessageBox]::Show(
            'Selecteaza aplicatiile pe care vrei sa le actualizezi.',
            'App Service'
        ) | Out-Null
        return
    }

    $confirmation = [System.Windows.Forms.MessageBox]::Show(
        "Se vor actualiza numai aplicatiile winget bifate. Aplicatiile descarcate manual nu pot fi actualizate de acest buton.`r`n`r`n$((@($selectedApps | ForEach-Object { $_.Name }) -join ', '))`r`n`r`nContinui?",
        'Confirma actualizarea selectiei',
        [System.Windows.Forms.MessageBoxButtons]::YesNo,
        [System.Windows.Forms.MessageBoxIcon]::Warning,
        [System.Windows.Forms.MessageBoxDefaultButton]::Button2
    )
    if ($confirmation -ne [System.Windows.Forms.DialogResult]::Yes) {
        return
    }

    Set-AppServiceActionsEnabled -Enabled $false
    try {
        $wingetApps = @($selectedApps | Where-Object { $_.Kind -ne 'DownloadPage' })
        $progressTotal = $selectedApps.Count
        if ($wingetApps.Count -gt 0) { $progressTotal += 2 }
        Start-ProgressSequence -Title 'App Service - Actualizare' -Total $progressTotal
        $results = @()
        $failed = @()
        $updated = 0
        foreach ($app in @($selectedApps | Where-Object { $_.Kind -eq 'DownloadPage' })) {
            Set-ProgressDetail -Label "Omitere manuala: $($app.Name)"
            $results += "$($app.Name): descarcare/manual; omisa."
            Complete-ProgressStep -Label "$($app.Name) - manual"
        }

        if ($wingetApps.Count -gt 0) {
            Set-ProgressDetail -Label 'Citire lista instalata si actualizari'
            $snapshot = Get-AppServiceWingetSnapshot
            Complete-ProgressStep -Label 'Lista aplicatiilor instalate'
            Complete-ProgressStep -Label 'Lista actualizarilor disponibile'
            foreach ($app in $wingetApps) {
                Set-ProgressDetail -Label "Verificare actualizare: $($app.Name)"
                if (-not (Test-AppServiceWingetOutputContainsId -Output $snapshot.InstalledOutput -Id $app.Id)) {
                    if (@(Get-ServiceAppWingetPackageCleanupCandidates -App $app).Count -gt 0) {
                        $results += "$($app.Name): winget nu recunoaste instalarea, dar exista un folder ramas al pachetului. Foloseste Uninstall pentru curatare, apoi Install."
                    }
                    else {
                        $results += "$($app.Name): nu este instalata sau nu este recunoscuta de winget."
                    }
                    Complete-ProgressStep -Label "$($app.Name) - neinstalata"
                    continue
                }
                if (-not (Test-AppServiceWingetOutputContainsId -Output $snapshot.UpgradeOutput -Id $app.Id)) {
                    $results += "$($app.Name): este deja la zi."
                    Complete-ProgressStep -Label "$($app.Name) - la zi"
                    continue
                }

                try {
                    $exitCode = Invoke-AppServiceWinget `
                        -Arguments @('upgrade', '--id', $app.Id, '--exact', '--source', 'winget', '--silent', '--accept-source-agreements', '--accept-package-agreements', '--disable-interactivity') `
                        -Operation "Se actualizeaza $($app.Name)"
                    $updated++
                    $restartNote = if ($exitCode -eq 3010) { ' (este necesara repornirea)' } else { '' }
                    $results += "$($app.Name): actualizata$restartNote."
                }
                catch {
                    $message = "$($app.Name): $($_.Exception.Message)"
                    $failed += $message
                    $results += $message
                }
                Complete-ProgressStep -Label $app.Name
            }
        }

        Complete-ProgressSequence
        Show-Status "Update Selected: $updated actualizate, $($failed.Count) esuate."
        [System.Windows.Forms.MessageBox]::Show(
            ($results -join [Environment]::NewLine),
            'App Service - Rezultatul actualizarii',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            $(if ($failed.Count -gt 0) {
                    [System.Windows.Forms.MessageBoxIcon]::Warning
                }
                else {
                    [System.Windows.Forms.MessageBoxIcon]::Information
                })
        ) | Out-Null
    }
    catch {
        Stop-ProgressSequence -Label 'Actualizarea a esuat'
        Show-Status 'Actualizarea selectiei a esuat.'
        [System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message,
            'App Service - Eroare',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
    }
    finally {
        Stop-ProgressSequence -Label 'Operatiunea s-a oprit'
        Set-AppServiceActionsEnabled -Enabled $true
    }
})

$appServiceRepairButton = New-ModernButton -Text 'Repair' -Width 80 -Height 38 -Variant 'Secondary'
$appServiceRepairButton.Location = New-Object System.Drawing.Point(300, 9)
$script:footerAppServicePanel.Controls.Add($appServiceRepairButton)
$appServiceRepairButton.Add_Click({
    $selectedApps = @(Get-SelectedServiceApps)
    if ($selectedApps.Count -eq 0) {
        [System.Windows.Forms.MessageBox]::Show(
            'Selecteaza aplicatiile pe care vrei sa incerci repararea.',
            'App Service'
        ) | Out-Null
        return
    }

    $confirmation = [System.Windows.Forms.MessageBox]::Show(
        'Winget poate repara doar instalatoarele care implementeaza aceasta functie. Se incearca repararea numai pentru aplicatiile winget bifate. Continui?',
        'Reparare aplicatii selectate',
        [System.Windows.Forms.MessageBoxButtons]::YesNo,
        [System.Windows.Forms.MessageBoxIcon]::Warning,
        [System.Windows.Forms.MessageBoxDefaultButton]::Button2
    )
    if ($confirmation -ne [System.Windows.Forms.DialogResult]::Yes) {
        return
    }

    Set-AppServiceActionsEnabled -Enabled $false
    try {
        Start-ProgressSequence -Title 'App Service - Reparare' -Total $selectedApps.Count
        $results = @()
        $failed = @()
        $repaired = 0
        $manualOnly = 0
        foreach ($app in $selectedApps) {
            Set-ProgressDetail -Label "$($app.Name)"
            if ($app.Kind -eq 'DownloadPage') {
                $manualOnly++
                $results += "$($app.Name): manual/bootabila; repararea nu este gestionata de winget."
                Complete-ProgressStep -Label "$($app.Name) - manual"
                continue
            }
            if (@(Get-ServiceAppWingetPackageCleanupCandidates -App $app).Count -gt 0) {
                $message = "$($app.Name): winget nu recunoaste instalarea, dar exista un folder ramas al pachetului. Foloseste Uninstall pentru curatare, apoi Install."
                $failed += $message
                $results += $message
                Complete-ProgressStep -Label "$($app.Name) - nerecunoscuta"
                continue
            }
            try {
                $exitCode = Invoke-AppServiceWinget `
                    -Arguments @('repair', '--id', $app.Id, '--exact', '--source', 'winget', '--silent', '--accept-source-agreements', '--accept-package-agreements', '--disable-interactivity') `
                    -Operation "Se repara $($app.Name)"
                $repaired++
                $restartNote = if ($exitCode -eq 3010) { ' (este necesara repornirea)' } else { '' }
                $results += "$($app.Name): reparare terminata$restartNote."
            }
            catch {
                $message = "$($app.Name): $($_.Exception.Message)"
                $failed += $message
                $results += $message
            }
            Complete-ProgressStep -Label $app.Name
        }
        Complete-ProgressSequence
        Show-Status "Repair: $repaired reparate, $manualOnly manuale, $($failed.Count) esuate."
        [System.Windows.Forms.MessageBox]::Show(
            ($results -join [Environment]::NewLine),
            'App Service - Rezultatul repararii',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            $(if ($failed.Count -gt 0) {
                    [System.Windows.Forms.MessageBoxIcon]::Warning
                }
                else {
                    [System.Windows.Forms.MessageBoxIcon]::Information
                })
        ) | Out-Null
    }
    finally {
        Stop-ProgressSequence -Label 'Operatiunea s-a oprit'
        Set-AppServiceActionsEnabled -Enabled $true
    }
})

$appServiceUninstallButton = New-ModernButton -Text 'Uninstall' -Width 95 -Height 38 -Variant 'Danger'
$appServiceUninstallButton.Location = New-Object System.Drawing.Point(385, 9)
$script:footerAppServicePanel.Controls.Add($appServiceUninstallButton)
$appServiceUninstallButton.Add_Click({
    $selectedApps = @(Get-SelectedServiceApps)
    if ($selectedApps.Count -eq 0) {
        [System.Windows.Forms.MessageBox]::Show(
            'Selecteaza aplicatiile pe care vrei sa le dezinstalezi.',
            'App Service'
        ) | Out-Null
        return
    }

    $wingetApps = @($selectedApps | Where-Object { $_.Kind -ne 'DownloadPage' })
    if ($wingetApps.Count -eq 0) {
        [System.Windows.Forms.MessageBox]::Show(
            'Aplicatiile selectate sunt descarcari manuale sau imagini bootabile; nu au fost instalate si nu pot fi dezinstalate de winget.',
            'App Service - Gestionare manuala',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Information
        ) | Out-Null
        return
    }

    $names = ($wingetApps | ForEach-Object { $_.Name }) -join ', '
    $confirmation = [System.Windows.Forms.MessageBox]::Show(
        "Se vor dezinstala aplicatiile winget bifate. Dupa dezinstalare se vor sterge folderele cunoscute ale aplicatiei, setarile/cache-ul specific, shortcut-urile si cheile registry identificate. Setarile personale din aceste foldere se vor pierde; datele comune si folderele din afara cailor cunoscute nu vor fi atinse. Aplicatiile descarcate manual nu vor fi dezinstalate.`r`n`r`nAplicatii winget selectate: $names`r`n`r`nContinui?",
        'Confirma dezinstalarea si curatarea profunda',
        [System.Windows.Forms.MessageBoxButtons]::YesNo,
        [System.Windows.Forms.MessageBoxIcon]::Warning,
        [System.Windows.Forms.MessageBoxDefaultButton]::Button2
    )
    if ($confirmation -ne [System.Windows.Forms.DialogResult]::Yes) {
        return
    }

    Set-AppServiceActionsEnabled -Enabled $false
    try {
        Start-ProgressSequence -Title 'App Service - Dezinstalare' -Total ($selectedApps.Count + $wingetApps.Count)
        $results = @()
        $failed = @()
        $notInstalled = @()
        $uninstalledApps = @()
        $cleanedOrphanApps = @()

        foreach ($app in $selectedApps) {
            Set-ProgressDetail -Label "Dezinstalare: $($app.Name)"
            if ($app.Kind -eq 'DownloadPage') {
                $results += "$($app.Name): descarcare/manuala; dezinstalarea trebuie facuta manual."
                Complete-ProgressStep -Label "$($app.Name) - manual"
                continue
            }

            try {
                Invoke-AppServiceWinget `
                    -Arguments @('uninstall', '--id', $app.Id, '--exact', '--source', 'winget', '--silent', '--purge', '--accept-source-agreements', '--disable-interactivity') `
                    -Operation "Se dezinstaleaza $($app.Name)" | Out-Null
                $uninstalledApps += $app
            }
            catch {
                if ($_.Exception.Message -match '-1978335212|0x8A150014|No installed package found') {
                    $packageFolders = @(Get-ServiceAppWingetPackageCleanupCandidates -App $app)
                    if ($packageFolders.Count -gt 0) {
                        $cleanup = Remove-ServiceAppRemnants -App $app
                        if ($cleanup.Failures.Count -gt 0) {
                            foreach ($failure in $cleanup.Failures) {
                                $failed += $failure
                                $results += $failure
                            }
                            $results += "$($app.Name): winget nu a recunoscut aplicatia; s-au gasit urme in folderul exact al pachetului, dar curatarea a avut erori."
                        }
                        else {
                            $cleanedOrphanApps += $app.Name
                            $results += "$($app.Name): winget nu a recunoscut aplicatia, dar folderul exact al pachetului si urmele cunoscute au fost curatate."
                        }
                    }
                    else {
                        $notInstalled += $app.Name
                        $results += "$($app.Name): nu este instalata sau nu este recunoscuta de winget; nu s-au sters fisiere."
                    }
                }
                else {
                    $message = "$($app.Name): dezinstalarea a esuat. $($_.Exception.Message)"
                    $failed += $message
                    $results += $message
                }
            }
            Complete-ProgressStep -Label $app.Name
        }

        foreach ($app in $wingetApps) {
            Set-ProgressDetail -Label "Curatare urme: $($app.Name)"
            if ($uninstalledApps -contains $app) {
                $cleanup = Remove-ServiceAppRemnants -App $app
                if ($cleanup.Failures.Count -gt 0) {
                    foreach ($failure in $cleanup.Failures) {
                        $failed += $failure
                        $results += $failure
                    }
                }
                $removedCount = $cleanup.Removed.Count
                if ($cleanup.Failures.Count -eq 0) {
                    $results += "$($app.Name): dezinstalata; curatari specifice sterse: $removedCount."
                }
                else {
                    $results += "$($app.Name): dezinstalata; unele urme nu au putut fi sterse ($($cleanup.Failures.Count) erori)."
                }
            }
            Complete-ProgressStep -Label "$($app.Name) - curatare"
        }

        Complete-ProgressSequence
        Show-Status "Uninstall: $($uninstalledApps.Count) dezinstalate, $($cleanedOrphanApps.Count) pachete orfane curatate, $($notInstalled.Count) negasite, $($failed.Count) erori."
        [System.Windows.Forms.MessageBox]::Show(
            ($results -join [Environment]::NewLine),
            'App Service - Rezultatul dezinstalarii',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            $(if ($failed.Count -gt 0 -or $notInstalled.Count -gt 0) {
                    [System.Windows.Forms.MessageBoxIcon]::Warning
                }
                else {
                    [System.Windows.Forms.MessageBoxIcon]::Information
                })
        ) | Out-Null
    }
    catch {
        Stop-ProgressSequence -Label 'Dezinstalarea a esuat'
        Show-Status 'Dezinstalarea selectiei a esuat.'
        [System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message,
            'App Service - Eroare',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
    }
    finally {
        Stop-ProgressSequence -Label 'Operatiunea s-a oprit'
        Set-AppServiceActionsEnabled -Enabled $true
    }
})

$tabActivation = New-ToolkitPage `
    -PageKey 'WindowsOffice' `
    -Title 'Windows / Office' `
    -Subtitle 'Instalare Office si instrumente Windows.'

$activationCard = New-CardPanel -Title 'Windows / Office' -X 20 -Y 15 -Width 700 -Height 175
$tabActivation.Controls.Add($activationCard)

$activationInfo = New-Object System.Windows.Forms.Label
$activationInfo.Text = 'Actiunile de activare necesita licenta valida.'
$activationInfo.Location = New-Object System.Drawing.Point(14, 42)
$activationInfo.Size = New-Object System.Drawing.Size(670, 20)
$activationInfo.Font = $script:FontSmall
$activationInfo.ForeColor = $script:Theme.TextMuted
$activationCard.Controls.Add($activationInfo)

$hwidButton = New-ModernButton -Text 'Activeaza Windows' -Width 320 -Height 34 -Variant 'Secondary'
$hwidButton.Location = New-Object System.Drawing.Point(14, 67)
$activationCard.Controls.Add($hwidButton)

$ohookButton = New-ModernButton -Text 'Activeaza Office' -Width 320 -Height 34 -Variant 'Secondary'
$ohookButton.Location = New-Object System.Drawing.Point(360, 67)
$activationCard.Controls.Add($ohookButton)

$tsforgeButton = New-ModernButton -Text 'Windows + Office' -Width 320 -Height 34 -Variant 'Secondary'
$tsforgeButton.Location = New-Object System.Drawing.Point(14, 109)
$activationCard.Controls.Add($tsforgeButton)

$kmsButton = New-ModernButton -Text 'Activare KMS' -Width 320 -Height 34 -Variant 'Secondary'
$kmsButton.Location = New-Object System.Drawing.Point(360, 109)
$activationCard.Controls.Add($kmsButton)

$officeDownloadCard = New-CardPanel -Title 'Instalare Microsoft Office' -X 20 -Y 205 -Width 700 -Height 145
$tabActivation.Controls.Add($officeDownloadCard)

$officeDownloadLabel = New-Object System.Windows.Forms.Label
$officeDownloadLabel.Text = 'Alege varianta Office dorita'
$officeDownloadLabel.Location = New-Object System.Drawing.Point(14, 42)
$officeDownloadLabel.Size = New-Object System.Drawing.Size(650, 18)
$officeDownloadLabel.Font = $script:FontSmall
$officeDownloadLabel.ForeColor = $script:Theme.TextMuted
$officeDownloadCard.Controls.Add($officeDownloadLabel)

$officeDownloadList = @(
    [PSCustomObject]@{ Name = 'Office LTSC 2024 Professional Plus - x64 (Volume)'; Product = 'ProPlus2024Volume'; Platform = 'x64'; Channel = 'PerpetualVL2024' },
    [PSCustomObject]@{ Name = 'Office LTSC 2024 Standard - x64 (Volume)'; Product = 'Standard2024Volume'; Platform = 'x64'; Channel = 'PerpetualVL2024' },
    [PSCustomObject]@{ Name = 'Office Home & Business 2024 - x64 (Retail)'; Product = 'HomeBusiness2024Retail'; Platform = 'x64'; Channel = 'Current' },
    [PSCustomObject]@{ Name = 'Project 2024 Professional - x64 (Volume)'; Product = 'ProjectPro2024Volume'; Platform = 'x64'; Channel = 'PerpetualVL2024' },
    [PSCustomObject]@{ Name = 'Project 2024 Standard - x64 (Volume)'; Product = 'ProjectStd2024Volume'; Platform = 'x64'; Channel = 'PerpetualVL2024' },
    [PSCustomObject]@{ Name = 'Visio LTSC 2024 Professional - x64 (Volume)'; Product = 'VisioPro2024Volume'; Platform = 'x64'; Channel = 'PerpetualVL2024' },
    [PSCustomObject]@{ Name = 'Visio LTSC 2024 Standard - x64 (Volume)'; Product = 'VisioStd2024Volume'; Platform = 'x64'; Channel = 'PerpetualVL2024' },
    [PSCustomObject]@{ Name = 'Office LTSC 2021 Professional Plus - x64 (Volume)'; Product = 'ProPlus2021Volume'; Platform = 'x64'; Channel = 'PerpetualVL2021' },
    [PSCustomObject]@{ Name = 'Office LTSC 2021 Standard - x64 (Volume)'; Product = 'Standard2021Volume'; Platform = 'x64'; Channel = 'PerpetualVL2021' },
    [PSCustomObject]@{ Name = 'Office Home & Business 2021 - x64 (Retail)'; Product = 'HomeBusiness2021Retail'; Platform = 'x64'; Channel = 'Current' },
    [PSCustomObject]@{ Name = 'Project 2021 Professional - x64 (Volume)'; Product = 'ProjectPro2021Volume'; Platform = 'x64'; Channel = 'PerpetualVL2021' },
    [PSCustomObject]@{ Name = 'Project 2021 Standard - x64 (Volume)'; Product = 'ProjectStd2021Volume'; Platform = 'x64'; Channel = 'PerpetualVL2021' },
    [PSCustomObject]@{ Name = 'Visio LTSC 2021 Professional - x64 (Volume)'; Product = 'VisioPro2021Volume'; Platform = 'x64'; Channel = 'PerpetualVL2021' },
    [PSCustomObject]@{ Name = 'Visio LTSC 2021 Standard - x64 (Volume)'; Product = 'VisioStd2021Volume'; Platform = 'x64'; Channel = 'PerpetualVL2021' },
    [PSCustomObject]@{ Name = 'Microsoft 365 Apps for Enterprise (fara Teams) - x64'; Product = 'O365ProPlusEEANoTeamsRetail'; Platform = 'x64'; Channel = 'Current' },
    [PSCustomObject]@{ Name = 'Microsoft 365 Apps for Enterprise (fara Teams) - x86'; Product = 'O365ProPlusEEANoTeamsRetail'; Platform = 'x86'; Channel = 'Current' },
    [PSCustomObject]@{ Name = 'Microsoft 365 Business Standard - x64'; Product = 'O365BusinessRetail'; Platform = 'x64'; Channel = 'Current' },
    [PSCustomObject]@{ Name = 'Microsoft 365 Family - x64'; Product = 'O365HomePremRetail'; Platform = 'x64'; Channel = 'Current' }
)

function New-OfficeInstallConfiguration {
    param(
        [Parameter(Mandatory = $true)]
        [psobject]$Edition
    )

    $matchingEditions = @(
        $officeDownloadList |
            Where-Object {
                $_.Product -eq $Edition.Product -and
                $_.Platform -eq $Edition.Platform
            }
    )
    if ($matchingEditions.Count -ne 1) {
        throw "Editia Office selectata nu este in lista verificarilor permise: $($Edition.Name)."
    }

    $officeClientEdition = switch ($Edition.Platform) {
        'x64' { '64' }
        'x86' { '32' }
        default { throw "Arhitectura Office nu este acceptata: $($Edition.Platform)." }
    }

    if ($Edition.Product -notmatch '^[A-Za-z0-9]+$') {
        throw 'ID-ul produsului Office contine caractere neasteptate.'
    }
    if (@('PerpetualVL2021', 'PerpetualVL2024', 'Current') -notcontains $Edition.Channel) {
        throw "Canalul de instalare Office nu este acceptat: $($Edition.Channel)."
    }

    [xml]$configuration = @"
<Configuration>
  <Add OfficeClientEdition="$officeClientEdition" Channel="$($Edition.Channel)">
    <Product ID="$($Edition.Product)">
      <Language ID="MatchOS" />
    </Product>
  </Add>
  <Display Level="Full" AcceptEULA="TRUE" />
</Configuration>
"@

    return $configuration
}

function Install-OfficeEdition {
    param(
        [Parameter(Mandatory = $true)]
        [psobject]$Edition
    )

    $workDirectory = Join-Path `
        -Path ([System.IO.Path]::GetTempPath()) `
        -ChildPath ('WindowsToolkit-Office-{0}' -f [Guid]::NewGuid().ToString('N'))
    $extractDirectory = Join-Path -Path $workDirectory -ChildPath 'ODT'
    $bootstrapperPath = Join-Path -Path $workDirectory -ChildPath 'OfficeDeploymentTool.exe'
    $configurationPath = Join-Path -Path $workDirectory -ChildPath 'OfficeConfiguration.xml'
    $odtUrl = 'https://download.microsoft.com/download/6c1eeb25-cf8b-41d9-8d0d-cc1dbc032140/officedeploymenttool_20527-20150.exe'

    try {
        Start-ProgressSequence -Title 'Office - Instalare' -Total 4
        Set-ProgressDetail -Label 'Pregatire configuratie Office'
        $configuration = New-OfficeInstallConfiguration -Edition $Edition
        New-Item -Path $workDirectory -ItemType Directory -ErrorAction Stop | Out-Null
        New-Item -Path $extractDirectory -ItemType Directory -ErrorAction Stop | Out-Null
        $configuration.Save($configurationPath)

        Set-ProgressDetail -Label 'Descarcare Office Deployment Tool'
        Show-Status 'Se descarca Office Deployment Tool de la Microsoft...'
        Invoke-RemoteFileDownload `
            -Url $odtUrl `
            -Destination $bootstrapperPath | Out-Null

        $bootstrapperSignature = Get-AuthenticodeSignature `
            -FilePath $bootstrapperPath `
            -ErrorAction Stop
        if ($bootstrapperSignature.Status -ne [System.Management.Automation.SignatureStatus]::Valid -or
            $bootstrapperSignature.SignerCertificate.Subject -notmatch 'Microsoft Corporation') {
            throw 'Semnatura Office Deployment Tool nu este valida sau nu apartine Microsoft. Fisierul nu va fi rulat.'
        }
        Complete-ProgressStep -Label 'ODT descarcat si verificat'

        Set-ProgressDetail -Label 'Extragere Office Deployment Tool'
        Show-Status 'Se pregateste installerul Office...'
        $extractArguments = '/quiet /extract:"{0}"' -f $extractDirectory
        $extractProcess = Start-Process `
            -FilePath $bootstrapperPath `
            -ArgumentList $extractArguments `
            -Wait `
            -PassThru `
            -WindowStyle Hidden `
            -ErrorAction Stop
        if ($extractProcess.ExitCode -ne 0) {
            throw "Extragerea Office Deployment Tool a esuat (cod $($extractProcess.ExitCode))."
        }

        $setupPath = Join-Path -Path $extractDirectory -ChildPath 'setup.exe'
        if (-not (Test-Path -LiteralPath $setupPath -PathType Leaf)) {
            throw 'Office Deployment Tool nu a extras setup.exe.'
        }

        $setupSignature = Get-AuthenticodeSignature `
            -FilePath $setupPath `
            -ErrorAction Stop
        if ($setupSignature.Status -ne [System.Management.Automation.SignatureStatus]::Valid -or
            $setupSignature.SignerCertificate.Subject -notmatch 'Microsoft Corporation') {
            throw 'Semnatura setup.exe Office nu este valida sau nu apartine Microsoft. Fisierul nu va fi rulat.'
        }
        Complete-ProgressStep -Label 'Installer Office pregatit'

        Set-ProgressDetail -Label "Instalare $($Edition.Name)"
        Show-Status "Se instaleaza $($Edition.Name). Nu inchide aplicatia pana la finalizare..."
        $configurationArguments = '/configure "{0}"' -f $configurationPath
        $installProcess = Start-Process `
            -FilePath $setupPath `
            -ArgumentList $configurationArguments `
            -Wait `
            -PassThru `
            -ErrorAction Stop
        if ($installProcess.ExitCode -ne 0 -and $installProcess.ExitCode -ne 3010) {
            throw "Instalarea Office a esuat (cod ODT $($installProcess.ExitCode)). Verifica jurnalele Office din folderul TEMP."
        }
        Complete-ProgressStep -Label 'Instalare Office'

        Set-ProgressDetail -Label 'Verificare inregistrare Office'
        $registryPaths = @(
            'Registry::HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Office\ClickToRun\Configuration'
            'Registry::HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\Microsoft\Office\ClickToRun\Configuration'
        )
        $productRegistered = $false
        for ($attempt = 0; $attempt -lt 10 -and -not $productRegistered; $attempt++) {
            foreach ($registryPath in $registryPaths) {
                if (-not (Test-Path -LiteralPath $registryPath)) {
                    continue
                }

                $officeConfiguration = Get-ItemProperty `
                    -LiteralPath $registryPath `
                    -ErrorAction Stop
                $installedProducts = @(
                    ([string]$officeConfiguration.ProductReleaseIds -split '[,;]') |
                        ForEach-Object { $_.Trim() }
                )
                if ($installedProducts -contains $Edition.Product) {
                    $productRegistered = $true
                    break
                }
            }

            if (-not $productRegistered) {
                Start-Sleep -Seconds 1
            }
        }

        if (-not $productRegistered) {
            throw "Office Deployment Tool s-a terminat, dar ID-ul $($Edition.Product) nu apare in configuratia Click-to-Run. Verifica jurnalele din folderul TEMP inainte sa incerci din nou."
        }

        Complete-ProgressStep -Label 'Office verificat'
        Complete-ProgressSequence
        return $installProcess.ExitCode
    }
    finally {
        if (Test-Path -LiteralPath $workDirectory -PathType Container) {
            try {
                $workItem = Get-Item -LiteralPath $workDirectory -Force -ErrorAction Stop
                if (($workItem.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
                    throw 'Folderul temporar Office a devenit un link; curatarea automata a fost oprita.'
                }
                Remove-Item `
                    -LiteralPath $workDirectory `
                    -Recurse `
                    -Force `
                    -ErrorAction Stop
            }
            catch {
                [System.Windows.Forms.MessageBox]::Show(
                    "Nu s-a putut curata folderul temporar Office $workDirectory :`r`n$($_.Exception.Message)",
                    'Office - Curatare temporara',
                    [System.Windows.Forms.MessageBoxButtons]::OK,
                    [System.Windows.Forms.MessageBoxIcon]::Warning
                ) | Out-Null
            }
        }
    }
}

$officeEditionCombo = New-Object System.Windows.Forms.ComboBox
$officeEditionCombo.Location = New-Object System.Drawing.Point(14, 65)
$officeEditionCombo.Size = New-Object System.Drawing.Size(470, 32)
$officeEditionCombo.DropDownStyle = 'DropDownList'
$officeEditionCombo.Font = $script:FontBody
foreach ($officeEdition in $officeDownloadList) {
    [void]$officeEditionCombo.Items.Add($officeEdition)
}
$officeEditionCombo.DisplayMember = 'Name'
$defaultOfficeEdition = $officeDownloadList |
    Where-Object { $_.Product -eq 'ProPlus2024Volume' -and $_.Platform -eq 'x64' } |
    Select-Object -First 1
if ($null -eq $defaultOfficeEdition) {
    throw 'Editia implicita Office LTSC 2024 Professional Plus Volume nu este disponibila in lista.'
}
$officeEditionCombo.SelectedItem = $defaultOfficeEdition
Enable-DarkComboBox -Combo $officeEditionCombo
$officeDownloadCard.Controls.Add($officeEditionCombo)

$officeDownloadButton = New-ModernButton -Text 'Instaleaza' -Width 170 -Height 36 -Variant 'Primary'
$officeDownloadButton.Location = New-Object System.Drawing.Point(510, 64)
$officeDownloadCard.Controls.Add($officeDownloadButton)

$officeDownloadInfo = New-Object System.Windows.Forms.Label
$officeDownloadInfo.Text = 'LTSC: Volume • Home & Business: Retail • Microsoft 365: abonament • suport Office 2021 incheiat 14.10.2026'
$officeDownloadInfo.Location = New-Object System.Drawing.Point(14, 105)
$officeDownloadInfo.Size = New-Object System.Drawing.Size(670, 30)
$officeDownloadInfo.Font = $script:FontSmall
$officeDownloadInfo.ForeColor = $script:Theme.TextMuted
$officeDownloadCard.Controls.Add($officeDownloadInfo)

$officeDownloadButton.Add_Click({
    $selectedOffice = $officeEditionCombo.SelectedItem
    if (-not $selectedOffice) {
        [System.Windows.Forms.MessageBox]::Show(
            'Selecteaza o editie Office.',
            'Windows Toolkit'
        ) | Out-Null
        return
    }

    $licenseRequirement = if ($selectedOffice.Channel -like 'PerpetualVL*') {
        'Este necesara o licenta Volume valida pentru activare.'
    }
    elseif ($selectedOffice.Product -match '^HomeBusiness\d{4}Retail$') {
        'Este necesara licenta Office Home & Business corespunzatoare pentru activare.'
    }
    else {
        'Este necesar un abonament Microsoft 365 valid pentru activare.'
    }
    $confirmation = [System.Windows.Forms.MessageBox]::Show(
        "Se va instala $($selectedOffice.Name). Operatiunea poate dura si poate modifica o editie Click-to-Run existenta. $licenseRequirement Continui?",
        'Confirma instalarea Microsoft Office',
        [System.Windows.Forms.MessageBoxButtons]::YesNo,
        [System.Windows.Forms.MessageBoxIcon]::Question,
        [System.Windows.Forms.MessageBoxDefaultButton]::Button2
    )
    if ($confirmation -ne [System.Windows.Forms.DialogResult]::Yes) {
        return
    }

    $officeDownloadButton.Enabled = $false
    try {
        $exitCode = Install-OfficeEdition -Edition $selectedOffice
        $restartNote = if ($exitCode -eq 3010) { ' Este necesara repornirea Windows.' } else { '' }
        Show-Status "$($selectedOffice.Name) instalat si confirmat in configuratia Office.$restartNote"
        [System.Windows.Forms.MessageBox]::Show(
            "$($selectedOffice.Name) a fost instalat si confirmat.$restartNote",
            'Windows Toolkit - Office instalat',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Information
        ) | Out-Null
    }
    catch {
        Stop-ProgressSequence -Label 'Instalarea Office a esuat'
        Show-Status "Instalarea $($selectedOffice.Name) a esuat."
        [System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message,
            'Windows Toolkit - Instalare Office esuata',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
    }
    finally {
        Stop-ProgressSequence -Label 'Operatiunea s-a oprit'
        $officeDownloadButton.Enabled = $true
    }
})

function Invoke-MasActivation {
    param(
        [Parameter(Mandatory = $true)]
        [ValidateSet('HWID', 'Ohook', 'TSforge', 'OnlineKMS')]
        [string]$Method
    )

    $activationArguments = @{
        HWID     = '/HWID'
        Ohook    = '/Ohook'
        TSforge  = '/Z-WindowsESUOffice'
        OnlineKMS = '/K-WindowsOffice'
    }
    $urls = @(
        'https://raw.githubusercontent.com/massgravel/Microsoft-Activation-Scripts/05c4f881efec946c0040cdd552d1afa9a519704b/MAS/All-In-One-Version-KL/MAS_AIO.cmd',
        'https://dev.azure.com/massgrave/Microsoft-Activation-Scripts/_apis/git/repositories/Microsoft-Activation-Scripts/items?path=/MAS/All-In-One-Version-KL/MAS_AIO.cmd&versionType=Commit&version=05c4f881efec946c0040cdd552d1afa9a519704b',
        'https://git.activated.win/Microsoft-Activation-Scripts/plain/MAS/All-In-One-Version-KL/MAS_AIO.cmd?id=05c4f881efec946c0040cdd552d1afa9a519704b'
    )
    $expectedHash = '850F979665FB93999ACAE93F4790C1FF8ED2041532060B7966A121C2D29A0BFA'
    $filePath = $null
    $downloadErrors = @()

    try {
        Show-Status "Se descarca scriptul pentru $Method..."
        $response = $null

        foreach ($url in $urls | Sort-Object { Get-Random }) {
            try {
                $response = Invoke-RestMethod -Uri $url -ErrorAction Stop
                if ($response) {
                    break
                }
            }
            catch {
                $downloadErrors += $_
            }
        }

        if (-not $response) {
            $errorDetails = ($downloadErrors | ForEach-Object { $_.Exception.Message }) -join [Environment]::NewLine
            throw "Nu s-a putut descarca scriptul MAS de la niciuna dintre surse. $errorDetails"
        }

        $stream = New-Object IO.MemoryStream
        $writer = New-Object IO.StreamWriter $stream
        $sha256 = [Security.Cryptography.SHA256]::Create()
        try {
            $writer.Write($response)
            $writer.Flush()
            $stream.Position = 0
            $hash = [BitConverter]::ToString(
                $sha256.ComputeHash($stream)
            ) -replace '-'
        }
        finally {
            $sha256.Dispose()
            $writer.Dispose()
            $stream.Dispose()
        }

        if ($hash -ne $expectedHash) {
            throw "Verificarea SHA-256 a esuat. Scriptul nu va fi executat. Hash primit: $hash"
        }

        $fileName = 'MAS_{0}.cmd' -f [Guid]::NewGuid().Guid
        $filePath = Join-Path -Path "$env:SystemRoot\Temp" -ChildPath $fileName
        [System.IO.File]::WriteAllText(
            $filePath,
            "@::: $([Guid]::NewGuid().Guid)`r`n$response",
            [System.Text.Encoding]::Default
        )

        if (-not (Test-Path -LiteralPath $filePath -PathType Leaf)) {
            throw 'Fisierul MAS nu a fost creat in folderul temporar.'
        }

        Show-Status "Ruleaza $Method intr-o fereastra Command Prompt dedicata..."
        $script:statusLabel.Refresh()
        $form.Hide()

        $commandLine = '""{0}" -el -qedit {1}"' -f $filePath, $activationArguments[$Method]
        $process = Start-Process `
            -FilePath "$env:SystemRoot\System32\cmd.exe" `
            -ArgumentList "/d /c $commandLine" `
            -Wait `
            -PassThru `
            -WindowStyle Normal `
            -ErrorAction Stop
        $exitCode = $process.ExitCode

        if ($exitCode -ne 0) {
            throw "MAS s-a incheiat cu codul de iesire $exitCode."
        }

        Show-Status "Comanda $Method s-a incheiat (cod 0). Verifica starea activarii in Windows sau Office."
    }
    catch {
        Show-Status "Operatiunea $Method a esuat."
        [System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message,
            'Windows Toolkit - Eroare',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
    }
    finally {
        if ($filePath -and (Test-Path -LiteralPath $filePath -PathType Leaf)) {
            try {
                Remove-Item -LiteralPath $filePath -Force -ErrorAction Stop
            }
            catch {
                [System.Windows.Forms.MessageBox]::Show(
                    "Nu s-a putut sterge fisierul temporar ${filePath}:`r`n$($_.Exception.Message)",
                    'Windows Toolkit - Eroare',
                    [System.Windows.Forms.MessageBoxButtons]::OK,
                    [System.Windows.Forms.MessageBoxIcon]::Error
                ) | Out-Null
            }
        }

        if (-not $form.Visible) {
            $form.Show()
            $form.Activate()
        }
    }
}

$hwidButton.Add_Click({ Invoke-MasActivation -Method 'HWID' })
$ohookButton.Add_Click({ Invoke-MasActivation -Method 'Ohook' })
$tsforgeButton.Add_Click({ Invoke-MasActivation -Method 'TSforge' })
$kmsButton.Add_Click({ Invoke-MasActivation -Method 'OnlineKMS' })

$form.PerformLayout()
$footerActionHost.Width = [Math]::Max(500, ($footerPanel.ClientSize.Width - 390))
$footerActionHost.Left = $footerPanel.ClientSize.Width - $footerActionHost.Width
$statusLabel.Width = [Math]::Max(145, ($footerPanel.ClientSize.Width - 32))
$progressWidth = [Math]::Max(120, [Math]::Min(240, ($footerActionHost.Left - 32)))
$progressTrack.Width = $progressWidth
$progressLabel.Width = [Math]::Min(200, $progressWidth)
$installButton.Left = $footerInstallPanel.ClientSize.Width - $installButton.Width - 8
Set-ProgressValue -Percent 0 -Label 'Pregatit - 0%'
Set-AppCategoryCardLayout
Set-ServiceAppCategoryCardLayout
Select-ToolkitPage -PageKey 'InstallApps'

$form.ShowDialog() | Out-Null