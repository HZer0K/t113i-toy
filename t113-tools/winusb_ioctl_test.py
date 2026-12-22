import ctypes, ctypes.wintypes as wt, struct
setupapi = ctypes.WinDLL('setupapi', use_last_error=True)
kernel32 = ctypes.WinDLL('kernel32', use_last_error=True)
winusb = ctypes.WinDLL('winusb', use_last_error=True)

class GUID(ctypes.Structure):
    _fields_=[('Data1', ctypes.c_ulong),('Data2',ctypes.c_ushort),('Data3',ctypes.c_ushort),('Data4',ctypes.c_ubyte*8)]
GUID_DEVINTERFACE_USB_DEVICE = GUID(0xA5DCF10,0x6540,0x11D2,(ctypes.c_ubyte*8)(0x90,0x1F,0x00,0xC0,0x4F,0xB9,0x51,0xED))

class SP_DEVICE_INTERFACE_DATA(ctypes.Structure):
    _fields_=[('cbSize',wt.DWORD),('InterfaceClassGuid',GUID),('Flags',wt.DWORD),('Reserved',ctypes.c_void_p)]

class SP_DEVINFO_DATA(ctypes.Structure):
    _fields_=[('cbSize',wt.DWORD),('ClassGuid',GUID),('DevInst',wt.DWORD),('Reserved',ctypes.c_void_p)]

setupapi.SetupDiGetClassDevsW.argtypes=[ctypes.POINTER(GUID), wt.LPCWSTR, wt.HWND, wt.DWORD]
setupapi.SetupDiGetClassDevsW.restype=ctypes.c_void_p
setupapi.SetupDiEnumDeviceInterfaces.argtypes=[ctypes.c_void_p, ctypes.c_void_p, ctypes.POINTER(GUID), wt.DWORD, ctypes.POINTER(SP_DEVICE_INTERFACE_DATA)]
setupapi.SetupDiEnumDeviceInterfaces.restype=wt.BOOL
setupapi.SetupDiGetDeviceInterfaceDetailW.argtypes=[ctypes.c_void_p, ctypes.POINTER(SP_DEVICE_INTERFACE_DATA), ctypes.c_void_p, wt.DWORD, ctypes.POINTER(wt.DWORD), ctypes.c_void_p]
setupapi.SetupDiGetDeviceInterfaceDetailW.restype=wt.BOOL
setupapi.SetupDiDestroyDeviceInfoList.argtypes=[ctypes.c_void_p]

hdev = setupapi.SetupDiGetClassDevsW(ctypes.byref(GUID_DEVINTERFACE_USB_DEVICE), None, None, 0x02|0x10)
print('hdev', hdev)
path=None; idx=0
while True:
    idd=SP_DEVICE_INTERFACE_DATA(); idd.cbSize=ctypes.sizeof(idd)
    if not setupapi.SetupDiEnumDeviceInterfaces(hdev, None, ctypes.byref(GUID_DEVINTERFACE_USB_DEVICE), idx, ctypes.byref(idd)): break
    req=wt.DWORD(0)
    setupapi.SetupDiGetDeviceInterfaceDetailW(hdev, ctypes.byref(idd), None, 0, ctypes.byref(req), None)
    buf=ctypes.create_string_buffer(req.value)
    # cbSize for x64 UTF16 is 8
    ctypes.memmove(buf, struct.pack('<I', 8), 4)
    if setupapi.SetupDiGetDeviceInterfaceDetailW(hdev, ctypes.byref(idd), buf, req.value, None, None):
        p=ctypes.wstring_at(ctypes.addressof(buf)+4)
        print(idx, p)
        if 'vid_1f3a' in p.lower() and 'pid_efe8' in p.lower(): path=p
    idx+=1
setupapi.SetupDiDestroyDeviceInfoList(hdev)
print('target=',path)
if not path: raise SystemExit(1)
kernel32.CreateFileW.restype=ctypes.c_void_p
kernel32.CreateFileW.argtypes=[wt.LPCWSTR, wt.DWORD, wt.DWORD, ctypes.c_void_p, wt.DWORD, wt.DWORD, ctypes.c_void_p]
h = kernel32.CreateFileW(path, 0x80000000|0x40000000, 3, None, 3, 0, None)
print('handle=', hex(h) if h else None, 'err=', ctypes.get_last_error())
if h and h != -1 and h != 0xFFFFFFFFFFFFFFFF:
    kernel32.DeviceIoControl.argtypes=[ctypes.c_void_p, wt.DWORD, ctypes.c_void_p, wt.DWORD, ctypes.c_void_p, wt.DWORD, ctypes.POINTER(wt.DWORD), ctypes.c_void_p]
    kernel32.DeviceIoControl.restype=wt.BOOL
    for name, fn, method, buf in [('write 0x807', 0x807, 2, b'AWUC'+b'\x00'*28), ('read 0x808', 0x808, 1, None)]:
        code = (0x22<<16) | (0<<14) | (fn<<2) | method
        out=(ctypes.c_ubyte*64)()
        got=wt.DWORD(0)
        if buf is not None:
            inb=ctypes.create_string_buffer(buf, len(buf))
            ok=kernel32.DeviceIoControl(h, code, inb, len(buf), None, 0, ctypes.byref(got), None)
        else:
            ok=kernel32.DeviceIoControl(h, code, None, 0, out, 64, ctypes.byref(got), None)
        e=ctypes.get_last_error()
        print(f'{name} code=0x{code:06x} ok={ok} bytes={got.value} err={e} winerr={ctypes.FormatError(e).strip() if e else ""}')
    # Try WinUSB API on same handle
    class WINUSB_PIPE_INFORMATION(ctypes.Structure):
        _fields_=[('PipeType', ctypes.c_int),('PipeId', ctypes.c_ubyte),('MaximumPacketSize', ctypes.c_ushort),('Interval', ctypes.c_ubyte)]
    class WINUSB_INTERFACE_HANDLE(ctypes.Structure):
        _fields_=[('h', ctypes.c_void_p)]
    wh = ctypes.c_void_p()
    winusb.WinUsb_Initialize.argtypes=[ctypes.c_void_p, ctypes.POINTER(ctypes.c_void_p)]
    winusb.WinUsb_Initialize.restype=wt.BOOL
    ok = winusb.WinUsb_Initialize(h, ctypes.byref(wh))
    print('WinUsb_Initialize', ok, ctypes.get_last_error(), hex(wh.value) if wh.value else None)
    if ok:
        pi = WINUSB_PIPE_INFORMATION()
        winusb.WinUsb_QueryPipe.argtypes=[ctypes.c_void_p, ctypes.c_ubyte, ctypes.c_ubyte, ctypes.POINTER(WINUSB_PIPE_INFORMATION)]
        winusb.WinUsb_QueryPipe.restype=wt.BOOL
        for i in range(4):
            r=winusb.WinUsb_QueryPipe(wh, 0, i, ctypes.byref(pi))
            if r: print('pipe', i, 'type', pi.PipeType, 'id=0x%02x'%pi.PipeId, 'maxpkt', pi.MaximumPacketSize)
        winusb.WinUsb_WritePipe.argtypes=[ctypes.c_void_p, ctypes.c_ubyte, ctypes.c_char_p, wt.ULONG, ctypes.POINTER(wt.ULONG), ctypes.c_void_p]
        winusb.WinUsb_WritePipe.restype=wt.BOOL
        wrote=wt.ULONG(0)
        data=b'AWUC'+b'\x00'*28
        ok=winusb.WinUsb_WritePipe(wh, 0x01, data, len(data), ctypes.byref(wrote), None)
        print('WinUsb_WritePipe(pipe 0x01):', ok, 'wrote', wrote.value, 'err', ctypes.get_last_error())
        winusb.WinUsb_ReadPipe.argtypes=[ctypes.c_void_p, ctypes.c_ubyte, ctypes.c_char_p, wt.ULONG, ctypes.POINTER(wt.ULONG), ctypes.c_void_p]
        winusb.WinUsb_ReadPipe.restype=wt.BOOL
        buf2=ctypes.create_string_buffer(32); rd=wt.ULONG(0)
        ok=winusb.WinUsb_ReadPipe(wh, 0x82, buf2, 32, ctypes.byref(rd), None)
        print('WinUsb_ReadPipe(pipe 0x82):', ok, 'read', rd.value, 'err', ctypes.get_last_error(), buf2.raw[:rd.value].hex())
    kernel32.CloseHandle(h)
