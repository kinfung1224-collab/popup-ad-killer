Add-Type -AssemblyName System.Windows.Forms
$main = New-Object System.Windows.Forms.Form
$main.Text = '主程序窗口-测试'
$main.Width = 700; $main.Height = 480
$t = New-Object System.Windows.Forms.Timer
$t.Interval = 2500
$t.Add_Tick({
  $t.Stop()
  $pop = New-Object System.Windows.Forms.Form
  $pop.Text = '未知内容 ABC123'
  $pop.FormBorderStyle = 'None'
  $pop.Width = 360; $pop.Height = 260
  $pop.TopMost = $true
  $pop.Show()
})
$t.Start()
[System.Windows.Forms.Application]::Run($main)