format PE console 4.0
entry start
include '../Fasm/INCLUDE/win32a.inc'

section '.text' code readable executable

start:
        invoke GetStdHandle, -11        ; STD_OUTPUT_HANDLE
        invoke WriteFile, eax, msg, msg_len, bytes, 0
        invoke ExitProcess, 0

section '.data' data readable writeable

msg db 'HARAON_PACKED_OK_32', 10
msg_len = $ - msg
bytes dd ?

section '.idata' import data readable writeable

library kernel,'KERNEL32.DLL'
import kernel,\
       GetStdHandle,'GetStdHandle',\
       WriteFile,'WriteFile',\
       ExitProcess,'ExitProcess'
