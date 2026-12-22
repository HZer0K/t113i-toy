import ctypes, struct
dll = ctypes.CDLL(r"D:/APP/LYNX/app-0.1.0-rc.17-639332700788616839/bin/libusb-1.0.dll")
dll.libusb_strerror.restype = ctypes.c_char_p; dll.libusb_strerror.argtypes=[ctypes.c_int]
def es(rc): return f"{rc} ({dll.libusb_strerror(rc).decode()})"
dll.libusb_init.argtypes=[ctypes.POINTER(ctypes.c_void_p)]
dll.libusb_get_device_list.argtypes=[ctypes.c_void_p, ctypes.POINTER(ctypes.POINTER(ctypes.c_void_p))]; dll.libusb_get_device_list.restype=ctypes.c_ssize_t
dll.libusb_get_device_descriptor.argtypes=[ctypes.c_void_p, ctypes.c_void_p]; dll.libusb_get_device_descriptor.restype=ctypes.c_int
dll.libusb_open.argtypes=[ctypes.c_void_p, ctypes.POINTER(ctypes.c_void_p)]; dll.libusb_open.restype=ctypes.c_int
dll.libusb_claim_interface.argtypes=[ctypes.c_void_p, ctypes.c_int]; dll.libusb_claim_interface.restype=ctypes.c_int
dll.libusb_kernel_driver_active.argtypes=[ctypes.c_void_p, ctypes.c_int]; dll.libusb_kernel_driver_active.restype=ctypes.c_int
dll.libusb_detach_kernel_driver.argtypes=[ctypes.c_void_p, ctypes.c_int]; dll.libusb_detach_kernel_driver.restype=ctypes.c_int
dll.libusb_bulk_transfer.argtypes=[ctypes.c_void_p, ctypes.c_ubyte, ctypes.c_void_p, ctypes.c_int, ctypes.POINTER(ctypes.c_int), ctypes.c_uint]; dll.libusb_bulk_transfer.restype=ctypes.c_int
dll.libusb_close.argtypes=[ctypes.c_void_p]
ctx=ctypes.c_void_p(); dll.libusb_init(ctypes.byref(ctx))
lst=ctypes.POINTER(ctypes.c_void_p)(); n=dll.libusb_get_device_list(ctx, ctypes.byref(lst))
target=None
for i in range(n):
    d=ctypes.cast(lst[i], ctypes.c_void_p); dd=(ctypes.c_ubyte*18)()
    if dll.libusb_get_device_descriptor(d, dd)==0 and dd[8]==0x3a and dd[9]==0x1f and dd[10]==0xe8 and dd[11]==0xef: target=d
h=ctypes.c_void_p(); print("open", es(dll.libusb_open(target, ctypes.byref(h))))
r=dll.libusb_kernel_driver_active(h, 0); print("kernel_driver_active", es(r))
if r: print("  detach_kernel_driver", es(dll.libusb_detach_kernel_driver(h, 0)))
print("claim", es(dll.libusb_claim_interface(h, 0)))
def bulk_out(ep, data, timeout=1000):
    if not data: return 0, 0
    b=ctypes.create_string_buffer(bytes(data), len(data)); x=ctypes.c_int()
    rc=dll.libusb_bulk_transfer(h, ep, b, len(data), ctypes.byref(x), timeout); return rc, x.value
def bulk_in(ep, size, timeout=1000):
    b=ctypes.create_string_buffer(size); x=ctypes.c_int()
    rc=dll.libusb_bulk_transfer(h, ep, b, size, ctypes.byref(x), timeout); return rc, b.raw[:x.value], x.value
def send_usb_req(rtype, length):
    cmd_len = length & 0xff
    pkt = struct.pack('<4sIIHBB16s', b'AWUC', 0, length, 0, 0, cmd_len, bytes([rtype])+b'\x00'*15)
    assert len(pkt)==32, len(pkt)
    rc, n = bulk_out(0x01, pkt); print(f"  send_usb_req(type=0x{rtype:x}, len={length}) pkt={pkt.hex()} -> rc={es(rc)} n={n}")
    return rc
def read_resp(tag):
    rc, data, n = bulk_in(0x82, 13); print(f"  read_resp[{tag}] -> rc={es(rc)} n={n} data={data.hex()}")
    return rc
print("== step1: efex verify_device ==")
send_usb_req(0x12, 16)
efex_req = struct.pack('<HHIII', 0x0001, 0, 0, 0, 0)
print("  send efex_req 16:", bulk_out(0x01, efex_req))
read_resp("status1")
print("== step2: read 32-byte device resp ==")
send_usb_req(0x11, 32)
rc, data, n = bulk_in(0x82, 32); print("  devresp:", es(rc), n, data.hex())
read_resp("status2")
print("== step3: read 8-byte efex status ==")
send_usb_req(0x11, 8)
rc, data, n = bulk_in(0x82, 8); print("  efexstatus:", es(rc), n, data.hex())
read_resp("status3")
dll.libusb_close(h)
