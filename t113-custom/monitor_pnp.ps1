$log = "D:\Coding\Agent\Linux\t113-custom\connect_monitor2.log"
Set-Content -Path $log -Value "" -Encoding UTF8
function Snap {
  $usb = Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue |
    Where-Object { $_.InstanceId -like 'USB\VID_1D6B*' -or $_.InstanceId -like 'USB\VID_1F3A*' -or $_.Class -eq 'Ports' -or $_.Class -eq 'USB' -or $_.InstanceId -like 'USB\VID_18D1*' } |
    ForEach-Object { "USB:{0}|{1}|{2}" -f $_.Class, $_.FriendlyName, $_.InstanceId }
  $net = Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object { $_.Status -ne 'Disabled' } | ForEach-Object { "NET:{0}|{1}" -f $_.Name, $_.InterfaceDescription }
  $com = "COM:" + ([System.IO.Ports.SerialPort]::GetPortNames() -join ',')
  @($usb + $net + $com) | Sort-Object
}
$prev = Snap
Add-Content $log ("[INIT " + (Get-Date).ToString('HH:mm:ss') + "] " + ($prev -join ' ;; '))
$end = (Get-Date).AddSeconds(100)
while ((Get-Date) -lt $end) {
  Start-Sleep -Milliseconds 700
  $cur = Snap
  $added = Compare-Object $prev $cur | Where-Object { $_.SideIndicator -eq '=>' } | ForEach-Object { $_.InputObject }
  $removed = Compare-Object $prev $cur | Where-Object { $_.SideIndicator -eq '<=' } | ForEach-Object { $_.InputObject }
  $ts = (Get-Date).ToString('HH:mm:ss.fff')
  if ($added) { Add-Content $log ("[ADD $ts] " + ($added -join ' ;; ')) }
  if ($removed) { Add-Content $log ("[DEL $ts] " + ($removed -join ' ;; ')) }
  $prev = $cur
}
Add-Content $log "[END]"
