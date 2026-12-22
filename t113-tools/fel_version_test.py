import ctypes, struct
dll = ctypes.CDLL(r"D:/APP/LYNX/app-0.1.0-rc.17-639332700788616839/bin/libusb-1.0.dll")
dll.libusb_strerror.restype = ctypes.c_char_p; dll.libusb_strerror.argtypes=[ctypes.c_int]
def es(rc): return f"{rc} ({dll.libusb_strerror(rc).decode()})"
dll.libusb_init.argtypes=[ctypes.POINTER(ctypes.c_void_p)]
dll.libusb_get_device_list.argtypes=[ctypes.c_void_p, ctypes.POINTER(ctypes.POINTER(ctypes.c_void_p))]
dll.libusb_get_device_list.restype=ctypes.c_ssize_t
dll.libusb_get_device_descriptor.argtypes=[ctypes.c_void_p, ctypes.c_void_p]; dll.libusb_get_device_descriptor.restype=ctypes.c_int
dll.libusb_open.argtypes=[ctypes.c_void_p, ctypes.POINTER(ctypes.c_void_p)]; dll.libusb_open.restype=ctypes.c_int
dll.libusb_claim_interface.argtypes=[ctypes.c_void_p, ctypes.c_int]; dll.libusb_claim_interface.restype=ctypes.c_int
dll.libusb_bulk_transfer.argtypes=[ctypes.c_void_p, ctypes.c_ubyte, ctypes.c_void_p, ctypes.c_int, ctypes.POINTER(ctypes.c_int), ctypes.c_uint]; dll.libusb_bulk_transfer.restype=ctypes.c_int
dll.libusb_close.argtypes=[ctypes.c_void_p]
ctx=ctypes.c_void_p(); dll.libusb_init(ctypes.byref(ctx))
lst=ctypes.POINTER(ctypes.c_void_p)(); n=dll.libusb_get_device_list(ctx, ctypes.byref(lst))
target=None
for i in range(n):
    d=ctypes.cast(lst[i], ctypes.c_void_p); dd=(ctypes.c_ubyte*18)()
    if dll.libusb_get_device_descriptor(d, dd)==0 and dd[8]==0x3a and dd[9]==0x1f and dd[10]==0xe8 and dd[11]==0xef: target=d
h=ctypes.c_void_p(); print("open", es(dll.libusb_open(target, ctypes.byref(h))))
print("claim", es(dll.libusb_claim_interface(h, 0)))
def bulk_out(ep, data, timeout=1000):
    b=ctypes.create_string_buffer(bytes(data), len(data))
    x=ctypes.c_int()
    rc=dll.libusb_bulk_transfer(h, ep, b, len(data), ctypes.byref(x), timeout)
    return rc, bytes(data[:x.value])
def bulk(ep, size, timeout=1000):
    b=ctypes.create_string_buffer(size)
    x=ctypes.c_int()
    rc=dll.libusb_bulk_transfer(h, ep, b, size, ctypes.byref(x), timeout)
    return rc, b.raw[:x.value]
def usb_req(rtype, length):
    return struct.pack('<8sIIHI10s', b'AWUC\x00\x00\x00\x00', length, 0x0c000000, rtype, length, b'\x00'*10)
def recv_resp():
    rc, r = bulk(0x82, 13, 1000)
    print("  resp13:", rc, es(rc), r)
# send FEL version request
req = struct.pack('<IIII', 0x001, 0, 0, 0)
print("send AWUC(0x12) len16")
print(" ", bulk_out(0x01, usb_req(0x12, 16)))
print("send FEL req version")
print(" ", bulk_out(0x01, req))
recv_resp()
print("usb_read 32")
print(" ", bulk_out(0x01, usb_req(0x11, 32)))
rc, ver = bulk(0x82, 32, 1000); print("  version:", rc, es(rc), ver.hex())
recv_resp()
print("read fel status 8")
print(" ", bulk_out(0x01, usb_req(0x11, 8)))
rc, st = bulk(0x82, 8, 1000); print("  status:", rc, es(rc), st.hex())
recv_resp()
dll.libusb_close(h)
