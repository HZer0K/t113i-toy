import ctypes, sys
dll = ctypes.CDLL(r"D:/APP/LYNX/app-0.1.0-rc.17-639332700788616839/bin/libusb-1.0.dll")
class DevDesc(ctypes.Structure):
    _fields_ = [("bLength",ctypes.c_uint8),("bDescriptorType",ctypes.c_uint8),("bcdUSB",ctypes.c_uint16),
        ("bDeviceClass",ctypes.c_uint8),("bDeviceSubClass",ctypes.c_uint8),("bDeviceProtocol",ctypes.c_uint8),("bMaxPacketSize0",ctypes.c_uint8),
        ("idVendor",ctypes.c_uint16),("idProduct",ctypes.c_uint16),("bcdDevice",ctypes.c_uint16),
        ("iManufacturer",ctypes.c_uint8),("iProduct",ctypes.c_uint8),("iSerialNumber",ctypes.c_uint8),("bNumConfigurations",ctypes.c_uint8)]
def err(ctx, rc):
    dll.libusb_strerror.restype = ctypes.c_char_p
    dll.libusb_strerror.argtypes = [ctypes.c_int]
    s = dll.libusb_strerror(rc)
    return f"{rc} ({s.decode() if s else '?'})"
ctx = ctypes.c_void_p()
rc = dll.libusb_init(ctypes.byref(ctx)); print("init", err(ctx, rc))
lst = ctypes.POINTER(ctypes.c_void_p)()
n = dll.libusb_get_device_list(ctx, ctypes.byref(lst)); print("get_device_list", n)
target = None
for i in range(n):
    d = lst[i]
    addr = ctypes.c_uint8(); bus = ctypes.c_uint8(); port = ctypes.c_uint8()
    dll.libusb_get_bus_number.argtypes=[ctypes.c_void_p]; dll.libusb_get_bus_number.restype=ctypes.c_uint8
    dll.libusb_get_port_number.argtypes=[ctypes.c_void_p]; dll.libusb_get_port_number.restype=ctypes.c_uint8
    desc = DevDesc()
    dll.libusb_get_device_descriptor.argtypes=[ctypes.c_void_p, ctypes.POINTER(DevDesc)]
    r = dll.libusb_get_device_descriptor(d, ctypes.byref(desc))
    b = dll.libusb_get_bus_number(d); p = dll.libusb_get_port_number(d)
    print(f"dev[{i}] bus={b} port={p} vid={desc.idVendor:04x} pid={desc.idProduct:04x} class={desc.bDeviceClass:02x} maxpkt0={desc.bMaxPacketSize0} bcdUSB={desc.bcdUSB:04x} ncfg={desc.bNumConfigurations}")
    if desc.idVendor == 0x1f3a and desc.idProduct == 0xefe8:
        target = d
if not target:
    print("device not found"); sys.exit(1)
h = ctypes.c_void_p()
dll.libusb_open.argtypes=[ctypes.c_void_p, ctypes.POINTER(ctypes.c_void_p)]
rc = dll.libusb_open(target, ctypes.byref(h)); print("open", err(ctx, rc))
if rc != 0: sys.exit(1)
dll.libusb_kernel_driver_active.argtypes=[ctypes.c_void_p, ctypes.c_int]
r = dll.libusb_kernel_driver_active(h, 0); print("kernel_driver_active(0)", err(ctx, r))
dll.libusb_claim_interface.argtypes=[ctypes.c_void_p, ctypes.c_int]
r = dll.libusb_claim_interface(h, 0); print("claim_interface(0)", err(ctx, r))
if r != 0:
    dll.libusb_detach_kernel_driver.argtypes=[ctypes.c_void_p, ctypes.c_int]
    r2 = dll.libusb_detach_kernel_driver(h, 0); print("detach_kernel_driver(0)", err(ctx, r2))
    r = dll.libusb_claim_interface(h, 0); print("claim_interface(0) retry", err(ctx, r))
dll.libusb_close.argtypes=[ctypes.c_void_p]; dll.libusb_close(h)
