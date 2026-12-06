; Assemble x86 at 0x10c92b0. EDI points to a 40-byte MONITORINFO.
; EBX returns the image-relative anchor. EAX returns zero on lookup failure.
monitor_info:
 call image_anchor
image_anchor:
 pop ebx
 lea eax, [edi+4]
 push eax
 push dword ptr [ebx+0xf6ada0-0x10c92b5]
 call dword ptr [ebx+0xd70428-0x10c92b5]
 test eax, eax
 jz info_done
 lea eax, [edi+4]
 push 2
 push eax
 call dword ptr [ebx+0xd70424-0x10c92b5]
 test eax, eax
 jz info_done
 mov dword ptr [edi], 40
 push edi
 push eax
 call dword ptr [ebx+0xd70480-0x10c92b5]
info_done:
 ret

; The engine copies the requested settings before updating D3D and the window.
; On a secondary display both consumers need the same borderless mode.
copy_settings:
 push 10
 pop ecx
 rep movsd dword ptr es:[edi], dword ptr [esi]
 cmp byte ptr [ebp-0x24], 1
 jne copy_done
 pushad
 sub esp, 40
 mov edi, esp
 call monitor_info
 test eax, eax
 jz copy_cleanup
 test byte ptr [edi+36], 1
 jnz copy_cleanup
 mov byte ptr [ebp-0x24], 2
copy_cleanup:
 add esp, 40
 popad
copy_done:
 ret

; Set the actual presentation dimensions before the engine computes the
; viewport, letterboxing and input scaling for borderless mode.
borderless_render:
 call 0x5b6500
 push ebx
 push edi
 sub esp, 40
 mov edi, esp
 call monitor_info
 test eax, eax
 jz stock_dimensions
 mov eax, [edi+12]
 sub eax, [edi+4]
 mov [ebx+0xf6aebc-0x10c92b5], eax
 mov eax, [edi+16]
 sub eax, [edi+8]
 mov [ebx+0xf6aec0-0x10c92b5], eax
 add esp, 40
 pop edi
 pop ebx
 jmp 0x5b6b14
stock_dimensions:
 add esp, 40
 pop edi
 pop ebx
 jmp 0x5b6ae3

; Pass the monitor's signed desktop origin as well as its dimensions.
borderless_window:
 push ebx
 sub esp, 40
 mov edi, esp
 call monitor_info
 test eax, eax
 jz stock_position
 mov esi, [edi+12]
 sub esi, [edi+4]
 mov edx, [edi+16]
 sub edx, [edi+8]
 push 0x60
 push edx
 push esi
 push dword ptr [edi+8]
 push dword ptr [edi+4]
 push -2
 push dword ptr [ebx+0xf6ada0-0x10c92b5]
 call dword ptr [ebx+0xd7046c-0x10c92b5]
 mov edi, [esp+16]
 sub edi, [esp+8]
 mov eax, esi
 add esp, 40
 pop ebx
 jmp 0x5a1ea3
stock_position:
 add esp, 40
 pop ebx
 push 1
 call ebx
 push 0
 jmp 0x5a1e7f
