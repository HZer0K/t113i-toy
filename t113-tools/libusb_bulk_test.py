import ctypes
dll = ctypes.CDLL(r"D:/APP/LYNX/app-0.1.0-rc.17-639332700788616839/bin/libusb-1.0.dll")
dll.libusb_strerror.restype = ctypes.c_char_p; dll.libusb_strerror.argtypes=[ctypes.c_int]
def es(rc): return f"{rc} ({dll.libusb_strerror(rc).decode()})"
class Ep(ctypes.Structure):
    _fields_=[("bLength",ctypes.c_uint8),("bDescriptorType",ctypes.c_uint8),("bEndpointAddress",ctypes.c_uint8),
              ("bmAttributes",ctypes.c_uint8),("wMaxPacketSize",ctypes.c_uint16),("bInterval",ctypes.c_uint8),
              ("bRefresh",ctypes.c_uint8),("bSynchAddress",ctypes.c_uint8),("extra",ctypes.c_void_p),("extralen",ctypes.c_int)]
class IfDesc(ctypes.Structure):
    _fields_=[("bLength",ctypes.c_uint8),("bDescriptorType",ctypes.c_uint8),("bInterfaceNumber",ctypes.c_uint8),
              ("bAlternateSetting",ctypes.c_uint8),("bNumEndpoints",ctypes.c_uint8),("bInterfaceClass",ctypes.c_uint8),
              ("bInterfaceSubClass",ctypes.c_uint8),("bInterfaceProtocol",ctypes.c_uint8),("iInterface",ctypes.c_uint8),
              ("endpoint",ctypes.POINTER(Ep))]
class Iface(ctypes.Structure):
    _fields_=[("altsetting",ctypes.POINTER(IfDesc)),("num_altsetting",ctypes.c_int)]
class Cfg(ctypes.Structure):
    _fields_=[("bLength",ctypes.c_uint8),("bDescriptorType",ctypes.c_uint8),("wTotalLength",ctypes.c_ushort),
              ("bNumInterfaces",ctypes.c_uint8),("bConfigurationValue",ctypes.c_uint8),("iConfiguration",ctypes.c_uint8),
              ("bmAttributes",ctypes.c_uint8),("MaxPower",ctypes.c_uint8),("interface",ctypes.POINTER(Iface)),
              ("extra",ctypes.c_void_p),("extralen",ctypes.c_int)]
ctx=ctypes.c_void_p(); dll.libusb_init(ctypes.byref(ctx))
lst=ctypes.POINTER(ctypes.c_void_p)(); n=dll.libusb_get_device_list(ctx, ctypes.byref(lst))
target=None
for i in range(n):
    d=lst[i]; dd=(ctypes.c_ubyte*18)()
    dll.libusb_get_device_descriptor.argtypes=[ctypes.c_void_p, ctypes.c_void_p]
    if dll.libusb_get_device_descriptor(d, dd)==0 and dd[8]==0x3a and dd[9]==0x1f and dd[10]==0xe8 and dd[11]==0xef:
        target=d
cc=ctypes.POINTER(Cfg)()
dll.libusb_get_active_config_descriptor.argtypes=[ctypes.c_void_p, ctypes.POINTER(ctypes.POINTER(Cfg))]
rc=dll.libusb_get_active_config_descriptor(target, ctypes.byref(cc)); print("get_active_config", es(rc))
if rc==0:
    c=cc.contents; print(f"cfg num_if={c.bNumInterfaces} value={c.bConfigurationValue} attr={c.bmAttributes:02x} maxpower={c.MaxPower}")
    for i in range(c.bNumInterfaces):
        itf=c.interface[i]
        for k in range(itf.num_altsetting):
            it=itf.altsetting[k]; print(f" iface {it.bInterfaceNumber} alt={it.bAlternateSetting} class={it.bInterfaceClass:02x} n_ep={it.bNumEndpoints}")
            for j in range(it.bNumEndpoints):
                ep=it.endpoint[j]; print(f"   ep {ep.bEndpointAddress:02x} attr={ep.bmAttributes:02x} maxpkt={ep.wMaxPacketSize}")
h=ctypes.c_void_p(); rc=dll.libusb_open.argtypes=[ctypes.c_void_p, ctypes.POINTER(ctypes.c_void_p)]; dll.libusb_open.restype=ctypes.c_int; rc=dll.libusb_open(target, ctypes.byref(h)); print("open", es(rc))
rc=dll.libusb_claim_interface(h, 0); print("claim", es(rc))
buf=(ctypes.c_ubyte*64)(); xfer=ctypes.c_int()
dll.libusb_bulk_transfer.argtypes=[ctypes.c_void_p, ctypes.c_ubyte, ctypes.c_void_p, ctypes.c_int, ctypes.POINTER(ctypes.c_int), ctypes.c_uint]
rc=dll.libusb_bulk_transfer(h, 0x82, buf, 64, ctypes.byref(xfer), 300)
print("bulk IN 0x82 (300ms):", es(rc), "transferred", xfer.value)
dll.libusb_close(h)
