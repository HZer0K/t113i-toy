#!/bin/bash
K=/home/hxk/project/T113/100ASK_T113s3-PRO_TinaSDK5/kernel/linux-5.4/drivers/usb/sunxi_usb
echo "=== grep usb_port_type usage"
grep -rn "usb_port_type" "$K" | head -30
echo "=== grep sunxi_usb_device_enable calls"
grep -rn "sunxi_usb_device_enable\|sunxi_usb_device_disable" "$K" | head -20
echo "=== manager: device mode logic"
grep -rn "USB_PORT_TYPE_DEVICE\|USB_PORT_TYPE_OTG\|usb_port_type ==\|port_type" "$K/manager" "$K/include" | head -40
echo "=== usb_detect_type"
grep -rn "USB_DETECT_TYPE" "$K/include" | head
echo "=== charger_mode / is_enable"
grep -rn "sunxi_udc_is_enable" "$K" | head
