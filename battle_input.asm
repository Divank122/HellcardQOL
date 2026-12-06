; Dungeon camera input is polled once per update. Read the same native key
; states as camera movement. The outline gate itself is draw-only.
battle_input:
 jmp process_keys
 jmp outline_monster
 jmp recenter

state_address:
 call state_pc
state_pc:
 pop ebx
 .set state_delta, 0x10ca000-state_pc
 add ebx, state_delta
 ret

process_keys:
 pushad
 mov esi, eax
 call state_address
 cmp byte ptr [ebx+49], 0
 jne check_keys
 mov byte ptr [ebx+49], 1
 push 3                          ; OPEN_EXISTING
 call open_marker
 cmp eax, -1
 je check_keys
 push eax
 call dword ptr [ebx+0xd700c4-0x10ca000]
 mov byte ptr [ebx+48], 1
check_keys:
 xor edx, edx
 cmp byte ptr [esi+0x1f0], 0
 jne single_key
 mov dl, [esi+0xea]               ; Alt, left Alt, right Alt
 or dl, [esi+0x17c]
 or dl, [esi+0x17d]
 and dl, 1
 jz single_key
 mov al, [esi+0xe8]               ; Shift, left Shift, right Shift
 or al, [esi+0x178]
 or al, [esi+0x179]
 test al, 1
 jz single_key
 cmp byte ptr [ebx+50], 0
 jne persistent_only
 mov byte ptr [ebx+50], 1
 cmp byte ptr [ebx+48], 0
 jne unpin
 push 4                          ; OPEN_ALWAYS
 call open_marker
 cmp eax, -1
 je persistent_only
 push eax
 call dword ptr [ebx+0xd700c4-0x10ca000]
 mov byte ptr [ebx+48], 1
 jmp persistent_only
unpin:
 lea eax, [ebx+64]
 push eax
 call dword ptr [ebx+0xd70104-0x10ca000]
 test eax, eax
 jz persistent_only
 mov byte ptr [ebx+48], 0
persistent_only:
 xor edx, edx
 jmp apply_highlight
single_key:
 mov byte ptr [ebx+50], 0
apply_highlight:
 or dl, [ebx+48]
 mov [ebx+51], dl
 popad
 test byte ptr [eax+0xf8], 2      ; native Space press check
 ret

open_marker:
 mov ecx, [esp+4]
 push 0
 push 0x80
 push ecx
 push 0
 push 7
 push 0
 lea eax, [ebx+64]
 push eax
 call dword ptr [ebx+0xd700d4-0x10ca000]
 ret 4

outline_monster:
 push ebx
 call state_address
 cmp byte ptr [ebx+51], 0
 pop ebx
 je original_outline
 ; Skip the same inactive visual states as the hover test.
 mov eax, [ecx+0x4c]
 sub eax, 6
 cmp eax, 3
 jbe original_outline
 mov byte ptr [esp+8], 1
original_outline:
 jmp 0xa15f10

recenter:
 mov byte ptr [esi+0x50], 0
 push ebx
 call state_address
 cmp dword ptr [ebx+32], 0
 pop ebx
 jle stock_return
 ; Drop pending pan offsets and constrain the player target in this frame.
 mov dword ptr [esi+0x54], 0
 mov dword ptr [esi+0x58], 0
 jmp 0x94f545
stock_return:
 jmp 0x94f63a

; Called only when the character is not under the cursor. The native outline
; setter takes (dungeon, enabled) and also updates the character's attachments.
outline_character:
 push ebx
 call state_address
 mov al, [ebx+51]
 pop ebx
 mov [esp+8], al
 jmp 0x989440
