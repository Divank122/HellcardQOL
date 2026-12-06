; Local game-copy extension for Hellcard 1.1.260204 (32-bit).
; The installer links these routines into the copy at preferred VA 0x10c9000.
; Local labels and game calls are relative, so Windows ASLR remains supported.
victory:
 test eax,eax
 jz unchanged
 mov eax,[esi+0x11c]
 cmp eax,35
 jge unchanged
 add eax,6
 cmp eax,35
 jle target_ready
 mov eax,35
target_ready:
 push ebp
 mov ebp,esp
 push eax
 push ebx
 push edi
 xor ebx,ebx
 call get_table
count_points:
 cmp byte ptr [edi],0
 je refill
 call has_option
 jnz count_next
 movzx eax,byte ptr [edi]
 add ebx,eax
count_next:
 call advance
 jmp count_points
refill:
 call get_table
refill_loop:
 cmp ebx,[ebp-4]
 jg finished
 cmp byte ptr [edi],0
 je finished
 call has_option
 jz refill_next
 call grant
 movzx eax,byte ptr [edi]
 add ebx,eax
refill_next:
 call advance
 jmp refill_loop
finished:
 pop edi
 pop ebx
 pop eax
 pop ebp
 test eax,eax
 ret
unchanged:
 xor eax,eax
 ret

; Before serializing an entirely new profile, seed it before its first write.
write_hook:
 pushad
 mov ecx,[esp+0x44]
 mov eax,[ecx]
 call dword ptr [eax+0x18]
 test al,al
 jnz write_done
 mov eax,[edi+0x98]
 cmp eax,[edi+0x9c]
 jne write_done
 lea esi,[edi-0x78]
 call seed
write_done:
 popad
 lea eax,[esp+0x24]
 mov ecx,edi
 ret

; Version 9 already has its starter options. Apply just the level floor
; to these profiles as well, including saves from older QOL builds.
read_hook:
 test dl,dl
 jz read_done
 pushad
 mov esi,[esp+0x30]
 sub esi,0x78
 cmp byte ptr [esp+0x44],9
 jae existing_profile
 call seed
 jmp read_complete
existing_profile:
 call ensure_floor
read_complete:
 popad
read_done:
 pop edi
 pop esi
 mov al,dl
 pop ebx
 jmp 0x993e1d

seed:
 push ebx
 push edi
 mov ebx,6
 call get_table
seed_loop:
 cmp byte ptr [edi],0
 je set_floor
 call has_option
 jz seed_next
 call grant
 dec ebx
 jz set_floor
seed_next:
 call advance
 jmp seed_loop
set_floor:
 pop edi
 pop ebx
ensure_floor:
 mov byte ptr [esi+0x16c],1
 ; Highest selectable torment is one above the highest completed level.
 cmp dword ptr [esi+0x11c],5
 jge floor_done
 mov eax,5
 call target_ready
 mov [esi+0x11c],eax
 mov byte ptr [esi+0x170],1
floor_done:
 ret

; [esi+110h,114h) is the game's vector of 24-byte MSVC strings.
; Returns ZF=1 if the current table entry is already present.
has_option:
 mov ecx,[esi+0x110]
find_name:
 cmp ecx,[esi+0x114]
 je absent
 mov edx,ecx
 cmp dword ptr [ecx+20],15
 jbe short_string
 mov edx,[ecx]
short_string:
 push ecx
 lea ecx,[edi+2]
compare_name:
 mov al,[edx]
 cmp al,[ecx]
 jne different
 inc ecx
 inc edx
 test al,al
 jne compare_name
 pop ecx
 ret
different:
 pop ecx
 add ecx,24
 jmp find_name
absent:
 or eax,1
 ret
grant:
 lea eax,[edi+2]
 sub esp,24
 mov ecx,esp
 push eax
 call 0x5004ad
 lea ecx,[esi+0xcc]
 call 0x979ba0
 ret
advance:
 movzx eax,byte ptr [edi+1]
 lea edi,[edi+eax+3]
 ret
get_table:
 call get_pc
get_pc:
 pop edi
 add edi,table-get_pc
 ret
; Scale the class unlock credit, keeping ECX as the original run score
; for the caller's separate score counter.
award_class_xp:
 mov ecx,[esp+12]
 imul eax,ecx,6
 add [edi+4],eax
 ret

; The unlock sequence derives the starting XP from the newly saved total.
class_xp_bar_start:
 imul eax,dword ptr [ebp+0x10],6
 neg eax
 add eax,ecx
 ret
table:
