; Hellcard 1.1.260204, x86, origin 0x10cba00. The entry jump is also
; called by victory.asm. The launcher appends two UTF-16 paths at paths.
start:
 .byte 0xe9
 .long get_rates-start-5
entries:
 .long bind_menu-start, handle_event-start
 .set rates, 0x10cafe0              ; three byte multipliers
 .set loaded, rates+3
 .set page_open, rates+4

image_base_delta:
 call anchor
anchor:
 pop ebx
 .set linked_anchor, anchor
 sub ebx, linked_anchor
 ret

get_rates:
 pushad
 call image_base_delta
 cmp byte ptr [ebx+loaded], 0
 jne rates_ready
 mov dword ptr [ebx+rates], 0x01010101
 push 0
 push 0x80
 push 3                             ; OPEN_EXISTING
 push 0
 push 1
 push 0x80000000
 lea eax, [ebx+paths+4]
 push eax
 call dword ptr [ebx+0xd700d4]     ; CreateFileW
 cmp eax, -1
 je rates_ready
 mov edi, eax
 push 0
 push 0
 mov esi, esp
 push 0
 lea ecx, [esi+4]
 push ecx
 push 4                             ; reject truncated and oversized records
 push esi
 push edi
 call dword ptr [ebx+0xd700bc]     ; ReadFile
 mov ebp, eax
 push edi
 call dword ptr [ebx+0xd700c4]
 test ebp, ebp
 jz read_done
 cmp dword ptr [esi+4], 3
 jne read_done
 mov ecx, 3
validate:
 mov al, [esi+ecx-1]
 dec al
 cmp al, 5
 ja read_done
 loop validate
 mov ax, [esi]
 mov [ebx+rates], ax
 mov al, [esi+2]
 mov [ebx+rates+2], al
read_done:
 add esp, 8
rates_ready:
 lea eax, [ebx+rates]
 mov [esp+28], eax
 popad
 ret

; Commit all three settings together. The display and the payout code
; see the new values only after the file was successfully replaced.
save_rate:                           ; ECX = row, DL = requested multiplier
 pushad
 mov eax, [ebx+rates]
 push eax
 mov esi, esp
 mov [esi+ecx], dl
 lea edi, [ebx+paths+4]
 add edi, [ebx+paths]
 push 0
 push 0x80
 push 2                             ; CREATE_ALWAYS
 push 0
 push 0
 push 0x40000000
 push edi
 call dword ptr [ebx+0xd700d4]
 cmp eax, -1
 je save_done
 mov ebp, eax
 push 0
 mov edx, esp
 push 0
 push edx
 push 3
 push esi
 push ebp
 call dword ptr [ebx+0xd700c0]
 mov ecx, eax
 pop eax
 cmp eax, 3
 je close_stage
 xor ecx, ecx
close_stage:
 push ecx
 push ebp
 call dword ptr [ebx+0xd700c4]
 pop ecx
 test ecx, ecx
 jz discard
 push 9                             ; REPLACE_EXISTING | WRITE_THROUGH
 lea eax, [ebx+paths+4]
 push eax
 push edi
 call dword ptr [ebx+0xd70294]
 test eax, eax
 jz discard
 mov eax, [esi]
 mov [ebx+rates], eax
 jmp save_done
discard:
 push edi
 call dword ptr [ebx+0xd70104]
save_done:
 add esp, 4
 popad
 ret

; EDI = settings frame, EAX = widget name. Use the same lookup and
; GUIWidget interface as the stock settings binder.
find_widget:
 mov ecx, edi
 mov edx, [ecx]
 push -3
 push 0
 push eax
 call dword ptr [edx+0x30]
 test eax, eax
 jz find_done
 mov ecx, eax
 mov edx, [eax]
 lea eax, [ebx+0xf6ee78]
 push eax
 call dword ptr [edx]
find_done:
 ret

; Called just after the stock menu has bound its own children. Each
; frame rebuild starts on the normal page and serializes fresh positions.
bind_menu:
 pushad
 call image_base_delta
 call get_rates
 mov byte ptr [ebx+page_open], 0
 xor esi, esi
bind_next:
 mov eax, [ebx+controls+esi*4]
 add eax, ebx
 call find_widget
 test eax, eax
 jz bind_skip
 mov ecx, eax
 mov edx, [ecx]
 lea eax, [esi+120]
 push eax
 call dword ptr [edx+0x64]
bind_skip:
 inc esi
 cmp esi, 4
 jb bind_next
 call refresh_values
 popad
 mov ecx, [esp+0x3c]
 pop edi
 jmp 0x88b2cc

; The labels carry literal captions. GUIWidget::GetText returns
; the live MSVC string. Its final ASCII digit has a fixed byte length.
refresh_values:
 xor esi, esi
caption_loop:
 mov eax, [ebx+controls+4+esi*4]
 add eax, ebx
 call find_widget
 test eax, eax
 jz caption_label
 movzx ecx, byte ptr [ebx+rates+esi]
 dec ecx
 mov [eax+0xcc], ecx               ; native GUISlider zero-based position
caption_label:
 mov eax, [ebx+labels+esi*4]
 add eax, ebx
 call find_widget
 test eax, eax
 jz caption_next
 mov ecx, eax
 mov edx, [ecx]
 call dword ptr [edx+0x70]
 mov ecx, [eax+16]
 test ecx, ecx
 jz caption_next
 cmp dword ptr [eax+20], 15
 jbe caption_inline
 mov eax, [eax]
caption_inline:
 mov dl, [ebx+rates+esi]
 add dl, 48
 mov [eax+ecx-1], dl
caption_next:
 inc esi
 cmp esi, 3
 jb caption_loop
 ret

; The draw and hit-test traversals both accumulate each parent's local
; X (+38h). Move the three stock groups and the three QOL rows together.
toggle_page:
 xor byte ptr [ebx+page_open], 1
 xor esi, esi
position_next:
 mov eax, [ebx+groups+esi*4]
 add eax, ebx
 call find_widget
 test eax, eax
 jz position_skip
 mov edx, 0x46000000                ; +8192.0
 cmp esi, 3
 jb stock_group
 xor edx, 0x80000000
stock_group:
 cmp byte ptr [ebx+page_open], 1
 je apply_shift
 xor edx, 0x80000000
apply_shift:
 movd xmm0, edx
 addss xmm0, [eax+0x38]
 movss [eax+0x38], xmm0
position_skip:
 inc esi
 cmp esi, 10
 jb position_next
 ret

; Only entered for a native GUI command after the event type check.
handle_event:
 pushad
 call image_base_delta
 mov ecx, [esi+4]
 cmp ecx, 120
 je toggle
 cmp byte ptr [ebx+page_open], 0
 je original
 cmp ecx, 110                        ; native Back
 je toggle
 sub ecx, 121
 cmp ecx, 2
 ja original
 mov ebp, ecx
 mov eax, [ebx+controls+4+ebp*4]
 add eax, ebx
 call find_widget
 test eax, eax
 jz handled
 mov edx, [eax+0xcc]
 cmp edx, 5
 ja refresh
 inc edx
 cmp dl, [ebx+rates+ebp]
 je handled
 mov ecx, ebp
 call save_rate
refresh:
 call refresh_values
 jmp handled
toggle:
 call toggle_page
handled:
 popad
 jmp 0x88aa6e
original:
 popad
 mov eax, [esi+4]
 add eax, -100
 jmp 0x88a6f2

controls:
 .long menu_name, level_name, reward_name, xp_name
groups:
 .long stock_buttons, stock_separators, stock_slider
 .long level_name, reward_name, xp_name
labels:
 .long level_label, reward_label, xp_label
 .long heading_name
heading_name:
 .asciz "QolHeading"
menu_name:
 .asciz "QolMenu"
level_name:
 .asciz "QolLevel"
reward_name:
 .asciz "QolReward"
xp_name:
 .asciz "QolXp"
level_label:
 .asciz "QolLevelLabel"
reward_label:
 .asciz "QolRewardLabel"
xp_label:
 .asciz "QolXpLabel"
stock_buttons:
 .asciz "Buttons"
stock_separators:
 .asciz "Separators"
stock_slider:
 .asciz "CameraSensitivity"
paths:
