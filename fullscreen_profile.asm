; x86, origin 0x10cb000. The launcher reads these section-relative entries.
entries:
 .long hit_test-entries, remember_display-entries, startup_mode-entries
 .long startup_geometry-entries, startup_position-entries

; EBX = image relocation delta; ESI = display state in the mod's data page.
; State: RECT, saved mode (DWORD), device name (32 WCHARs), file path.
addresses:
 call pc
pc:
 pop ebx
 .set anchor, pc
 sub ebx, anchor
 mov esi, [ebx+0x10ca034]
 lea esi, [ebx+esi+0x10ca000]
 ret

; WindowFromPoint already confirmed the HWND using desktop coordinates.
; The original viewport containment check takes client coordinates.
hit_test:
 push ebx
 push esi
 push ecx
 call addresses
 lea eax, [esp+16]
 push eax
 push dword ptr [ebx+0xf6ada0]
 call dword ptr [ebx+0xd703fc]
 pop ecx
 pop esi
 pop ebx
 test eax, eax
 jz hit_failed
 jmp 0x59d230
hit_failed:
 xor eax, eax
 ret 8

; EAX = desired access, ECX = creation disposition.
open_record:
 push 0
 push 0x80
 push ecx
 push 0
 push 1
 push eax
 lea eax, [esi+84]
 cmp ecx, 2
 jne have_path
 add eax, [ebx+0x10ca038]    ; staging path follows the final path
have_path:
 push eax
 call dword ptr [ebx+0xd700d4]
 ret

; Both orderly shutdown paths log before destroying the game HWND.
remember_display:
 pushad
 call addresses
 sub esp, 104
 mov edi, esp
 lea eax, [edi+4]
 push eax
 push dword ptr [ebx+0xf6ada0]
 call dword ptr [ebx+0xd70428]
 test eax, eax
 jz save_done
 mov eax, [ebx+0xf6ad34]
 test eax, eax
 jz save_done
 movzx eax, byte ptr [eax+0x88]
 test eax, eax
 jz forget_display
 cmp eax, 2
 ja save_done
 mov [esi+16], eax
 push 2
 lea eax, [edi+4]
 push eax
 call dword ptr [ebx+0xd70424]
 mov dword ptr [edi], 104
 push edi
 push eax
 call dword ptr [ebx+0xd70480]
 test eax, eax
 jz save_done
 lea edi, [esi+20]
 lea esi, [esp+40]
 mov ecx, 32
copy_name:
 lodsw
 stosw
 test ax, ax
 loopne copy_name
 xor eax, eax
 rep stosw
 call addresses
 mov eax, 0x40000000
 mov ecx, 2
 call open_record
 cmp eax, -1
 je save_done
 mov edi, eax
 mov dword ptr [esp], 0
 push 0
 lea eax, [esp+4]
 push eax
 push 68
 lea eax, [esi+16]
 push eax
 push edi
 call dword ptr [ebx+0xd700c0]
 mov ebp, eax
 push edi
 call dword ptr [ebx+0xd700c4]
 lea edi, [esi+84]
 mov edx, [ebx+0x10ca038]
 add edx, edi
 test ebp, ebp
 jz discard_stage
 cmp dword ptr [esp], 68
 jne discard_stage
 push 1
 push edi
 push edx
 call dword ptr [ebx+0xd70294]
 test eax, eax
 jnz save_done
 mov edx, [ebx+0x10ca038]
 add edx, edi
discard_stage:
 push edx
 call dword ptr [ebx+0xd70104]
 jmp save_done
forget_display:
 lea eax, [esi+84]
 push eax
 call dword ptr [ebx+0xd70104]
save_done:
 add esp, 104
 popad
 jmp 0x528de9

; Resolve the recorded device using live monitor bounds in the game's DPI
; context. Zero mode/RECT means window creation should use stock defaults.
startup_mode:
 pushad
 call addresses
 xor eax, eax
 mov [esi], eax
 mov [esi+8], eax
 mov [esi+16], eax
 mov eax, 0x80000000
 mov ecx, 3
 call open_record
 cmp eax, -1
 je restore_done
 mov edi, eax
 push 0
 mov edx, esp
 push 0
 push edx
 push 68
 lea ecx, [esi+16]
 push ecx
 push eax
 call dword ptr [ebx+0xd700bc]
 pop ebp
 push edi
 call dword ptr [ebx+0xd700c4]
 cmp ebp, 68
 jne invalid_record
 mov eax, [esi+16]
 dec eax
 cmp eax, 1
 ja invalid_record
 cmp word ptr [esi+82], 0
 jne invalid_record
 lea eax, [ebx+user32_name]
 push eax
 call dword ptr [ebx+0xd701e0]
 test eax, eax
 jz invalid_record
 lea ecx, [ebx+enum_name]
 push ecx
 push eax
 call dword ptr [ebx+0xd700a8]
 test eax, eax
 jz invalid_record
 push esi
 lea ecx, [ebx+match_display]
 push ecx
 push 0
 push 0
 call eax
 mov eax, [esi+8]
 cmp eax, [esi]
 jle invalid_record
 mov eax, [esi+16]
 mov ecx, [esp+16]             ; original EBX = active settings
 mov [ecx+0x18], al
 jmp restore_done
invalid_record:
 mov dword ptr [esi+16], 0
restore_done:
 popad
 mov al, [ebx+0x18]
 cmp al, 1
 jmp 0x5a1b1f

match_display:
 push ebp
 mov ebp, esp
 push ebx
 push esi
 push edi
 sub esp, 104
 call addresses
 mov edi, esp
 mov dword ptr [edi], 104
 push edi
 push dword ptr [ebp+8]
 call dword ptr [ebx+0xd70480]
 test eax, eax
 jz keep_searching
 lea edi, [esp+40]
 add esi, 20
 mov ecx, 32
compare_name:
 lodsw
 scasw
 jne keep_searching
 test ax, ax
 loopne compare_name
 mov edi, [ebp+20]
 lea esi, [esp+4]
 mov ecx, 4
 rep movsd dword ptr es:[edi], dword ptr [esi]
 test byte ptr [esp+36], 1
 jnz matched
 mov dword ptr [edi], 2       ; use borderless on a secondary display
matched:
 xor eax, eax
 jmp callback_done
keep_searching:
 mov eax, 1
callback_done:
 add esp, 104
 pop edi
 pop esi
 pop ebx
 pop ebp
 ret 16

; EDI/EBX are width/height, and the two original stack locals are X/Y.
startup_geometry:
 push ebx
 push esi
 call addresses
 cmp dword ptr [esi+16], 2
 jne stock_geometry
 mov eax, [esi]
 mov [esp+0x24], eax
 mov edi, [esi+8]
 sub edi, eax
 mov eax, [esi+4]
 mov [esp+0x20], eax
 mov ecx, [esi+12]
 sub ecx, eax
 mov [esp+4], ecx
stock_geometry:
 pop esi
 pop ebx
 mov eax, [esp+0x14]
 lea ecx, [esp+0x60]
 jmp 0x5a1bff

; The original post-create borderless call would reposition at (0,0).
; A restored window was already created at its complete monitor bounds.
startup_position:
 cmp byte ptr [eax+0x18], 2
 jne creation_done
 push ebx
 push esi
 call addresses
 cmp dword ptr [esi+16], 2
 pop esi
 pop ebx
 jne 0x5a1c8e
creation_done:
 jmp 0x5a1ccc

user32_name:
 .asciz "user32.dll"
enum_name:
 .asciz "EnumDisplayMonitors"
