import ctypes
dll = ctypes.CDLL(r"D:/APP/LYNX/app-0.1.0-rc.17-639332700788616839/bin/libusb-1.0.dll")
class DevDesc(ctypes.Structure):
    _fields_=[("bLength",ctypes.c_uint8),("bDescriptorType",ctypes.c_uint8),("bcdUSB",ctypes.c_uint16),("bDeviceClass",ctypes.c_uint8),("bDeviceSubClass",ctypes.c_uint8),("bDeviceProtocol",ctypes.c_uint8),("bMaxPacketSize0",ctypes.c_uint8),("idVendor",ctypes.c_uint16),("idProduct",ctypes.c_uint16),("bcdDevice",ctypes.c_uint16),("iManufacturer",ctypes.c_uint8),("iProduct",ctypes.c_uint8),("iSerialNumber",ctypes.c_uint8),("bNumConfigurations",ctypes.c_uint8)]
dll.libusb_init.argtypes=[ctypes.POINTER(ctypes.c_void_p)]
dll.libusb_get_device_list.argtypes=[ctypes.c_void_p, ctypes.POINTER(ctypes.POINTER(ctypes.c_void_p))]; dll.libusb_get_device_list.restype=ctypes.c_ssize_t
dll.libusb_get_device_descriptor.argtypes=[ctypes.c_void_p, ctypes.POINTER(DevDesc)]
for fn,rt in [('libusb_get_bus_number',ctypes.c_uint8),('libusb_get_device_address',ctypes.c_uint8),('libusb_get_port_number',ctypes.c_uint8)]:
    getattr(dll,fn).argtypes=[ctypes.c_void_p]; getattr(dll,fn).restype=rt
dll.libusb_get_port_numbers.argtypes=[ctypes.c_void_p, ctypes.POINTER(ctypes.c_uint8), ctypes.c_int]
ctx=ctypes.c_void_p(); dll.libusb_init(ctypes.byref(ctx))
lst=ctypes.POINTER(ctypes.c_void_p)(); n=dll.libusb_get_device_list(ctx, ctypes.byref(lst))
for i in range(n):
    d=ctypes.cast(lst[i], ctypes.c_void_p); dd=DevDesc(); dll.libusb_get_device_descriptor(d, ctypes.byref(dd))
    arr=(ctypes.c_ubyte*8)(); cnt=dll.libusb_get_port_numbers(d, arr, 8)
    print(f"bus={dll.libusb_get_bus_number(d)} addr={dll.libusb_get_device_address(d)} port={dll.libusb_get_port_number(d)} ports={list(arr[:cnt]) if cnt>0 else []} vid={dd.idVendor:04x} pid={dd.idProduct:04x}")
