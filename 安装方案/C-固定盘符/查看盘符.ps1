Write-Output '当前所有磁盘：'
Get-CimInstance Win32_LogicalDisk | ForEach-Object {
  $t = switch ($_.DriveType) { 2 {'可移动'} 3 {'本地磁盘'} default {'其他'} }
  Write-Output ('  ' + $_.DeviceID + '  ' + $t + '  ' + $_.VolumeName)
}
Write-Output ''
Write-Output '把 U 盘固定成 F: 的做法（需要管理员）：'
Write-Output '  1. 开始菜单搜「磁盘管理」并打开'
Write-Output '  2. 右下找到你的 U 盘（看容量，别选错）'
Write-Output '  3. 右键分区 → 更改驱动器号和路径 → 更改 → 选 F'
Write-Output '  4. 以后插哪个口都是 F:'