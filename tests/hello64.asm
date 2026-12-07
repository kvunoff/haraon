format PE64 console 5.0
entry start
include '../Fasm/INCLUDE/win64a.inc'

section '.text' code readable executable

start:
        sub rsp, 38h
        mov ecx, -11                    ; STD_OUTPUT_HANDLE
        call [GetStdHandle]
        mov rcx, rax
        lea rdx, [msg]
        mov r8d, msg_len
        lea r9, [rsp+20h]
        mov qword [rsp+28h], 0
        call [WriteFile]
        xor ecx, ecx
        call [ExitProcess]

section '.data' data readable writeable

msg db 'HARAON_PACKED_OK_64', 10
msg_len = $ - msg

section '.idata' import data readable writeable

library kernel,'KERNEL32.DLL'
import kernel,\
       GetStdHandle,'GetStdHandle',\
       WriteFile,'WriteFile',\
       ExitProcess,'ExitProcess'
