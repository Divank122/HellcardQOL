; HELLCARD 1.1.260204. Each hook runs on the game's own UI thread.
; The launcher links these entry points at 0x10c9400.
feedback_start:
 jmp attach_red
 jmp select_resource
 jmp update_red

attach_red:
 mov eax, [ebx]
 mov esi, [eax+0x18]
 push 0x50
 call 0xb29bd2
 add esp, 4
 mov ecx, eax
 push 2
 call attach_pc
attach_pc:
 pop edx
 .set red_name_delta, 0x10c9a00-attach_pc
 add edx, red_name_delta
 push edx
 call 0x836030
 ; This child holds the inactive particle. Only the game's blue_glow
 ; attachment renders a visible highlight, including when it renders red.
 mov dword ptr [eax+0x40], 0
 mov dword ptr [eax+0x44], 0
 mov word ptr [eax+0x35], 0
 mov edx, [eax+0x28]
 test edx, edx
 jz add_child
 mov dword ptr [edx+0x6c], 0
 mov dword ptr [edx+0x70], 0
add_child:
 push 0
 push 0
 push 1
 push eax
 mov ecx, ebx
 call esi
 pop edi
 pop esi
 pop ebx
 mov esp, ebp
 pop ebp
 ret

select_resource:
 cmp dword ptr [ebp+0xc], 2
 jne resource_ready
 call path_pc
path_pc:
 pop edx
 .set red_path_delta, 0x10c9a10-path_pc
 add edx, red_path_delta
 mov [esp], edx
resource_ready:
 mov dword ptr [ecx], 0
 jmp 0x836138

update_red:
 call capture_card_check
 pushfd
 pushad
 ; Zero is the ordinary playable result. The stock glow also tests the
 ; hand interaction flag, so a locked hand shouldn't light up as a group.
 xor edi, edi
 test eax, eax
 jz get_child
 cmp byte ptr [ebx+0x108], 0
 je get_child
 inc edi
get_child:
 mov ecx, esi
 call find_red_glow
 test eax, eax
 jz updated
 mov ebp, eax
 ; Bits 0-3 select the extra cost labels. Bit 4 selects the mana label.
 xor ecx, ecx
 test edi, edi
 jz cost_state_ready
 mov cl, [esp+20]
 and cl, 0x1f
cost_state_ready:
 cmp [eax+0x35], cl
 je select_glow
 mov [eax+0x35], cl
 mov byte ptr [esi+0x15c], 0
 mov byte ptr [esi+0x18c], 0
 mov byte ptr [esi+0x1bc], 0
 mov byte ptr [esi+0x1ec], 0
select_glow:
 mov ecx, edi
 cmp [ebp+0x36], cl
 je updated
 mov ecx, esi
 call find_blue_glow
 test eax, eax
 jz updated
 mov edx, [eax+0x28]
 mov ebx, [ebp+0x28]
 test edx, edx
 jz updated
 test ebx, ebx
 jz updated
 ; Exchange the two owned particle references on the UI thread. The native
 ; attachment retains its transform, draw order and current transition.
 mov ecx, [edx+0x6c]
 mov [ebx+0x6c], ecx
 mov ecx, [edx+0x70]
 mov [ebx+0x70], ecx
 mov dword ptr [edx+0x6c], 0
 mov dword ptr [edx+0x70], 0
 mov [eax+0x28], ebx
 mov [ebp+0x28], edx
 mov ecx, edi
 mov [ebp+0x36], cl
updated:
 popad
 popfd
 ret

; Hook at the native mana comparison. Preserve the original result in EAX
; and annotate the failure for the hand updater in volatile EDX.
mana_result:
 setg al
 xor edx, edx
 test al, al
 jz mana_done
 mov edx, 0x10
 call record_cost
mana_done:
 pop edi
 pop esi
 jmp 0x8041c0

; Temporarily override only the mana digit color during drawing.
draw_feedback:
 push ebp
 mov ebp, esp
 push ebx
 mov ebx, ecx
 sub esp, 12
 movss [ebp-16], xmm1
 call find_red_glow
 mov ecx, [ebx+0x148]
 mov [ebp-12], ecx
 test eax, eax
 jz draw_card
 test byte ptr [eax+0x35], 0x10
 je draw_card
 and dword ptr [ebx+0x148], 0xff000000
 ; The cost text renderer takes RGB with red in the high color byte.
 or dword ptr [ebx+0x148], 0x00ff5050
draw_card:
 movss xmm1, [ebp-16]
 mov ecx, ebx
 push dword ptr [ebp+12]
 push dword ptr [ebp+8]
 call stock_drawing
 mov ecx, [ebp-12]
 mov [ebx+0x148], ecx
 add esp, 12
 pop ebx
 pop ebp
 ret 8
stock_drawing:
 push ebx
 mov ebx, esp
 sub esp, 8
 jmp 0x9b5d66

; Mark the native rejection paths for HP and parts costs. These branches
; are reached when the block has expressly suppressed play for a shortage.
hp_cost:
 cmp byte ptr [esi+0x7b], 0
 jne hp_shortage
 jmp 0x6f1f13
hp_shortage:
 lea ecx, [ebp+0x14]
 call 0x55bea0
 xor al, al
 mov edx, 4
 call record_cost
 pop edi
 pop esi
 mov esp, ebp
 pop ebp
 ret 0x2c

parts_cost:
 mov al, bl
 movzx edx, bh
 call record_cost
 pop edi
 pop esi
 pop ebx
 jmp 0x70bcf7

check_screws:
 setge byte ptr [esp+0xf]
 setl byte ptr [esp+0xe]
 push edx
 movzx edx, byte ptr [esp+0x12]
 call record_cost
 pop edx
 jmp 0x70bf95

check_crystals:
 setge al
 setl dl
 shl dl, 1
 or [esp+0xe], dl
 and byte ptr [esp+0xf], al
 jmp 0x70c05d

return_parts_mask:
 movzx edx, byte ptr [esp+6]
 call record_cost
 mov esp, ebp
 pop ebp
 ret 4

save_parts_mask:
 mov bh, dl
 push 0
 push dword ptr [esi+0x38]
 jmp 0x70bcdc

; Signal the shortage on the final digit draw. The cached glyph colors
; have already been resolved when this code runs.
draw_extra_cost:
 push edx
 mov ecx, edi
 call find_red_glow
 mov word ptr [esp+0x1e], 0
 test eax, eax
 jz extra_color_ready
 movzx edx, byte ptr [eax+0x35]
 movzx eax, byte ptr [ebp-0x1b4]
 bt edx, eax
 jnc extra_color_ready
 ; The resource renderer drops the color argument. Carry the signal in
 ; the unused upper half of the final draw's one-byte mode field.
 mov word ptr [esp+0x1e], 0x514f
extra_color_ready:
 mov ecx, [edi+0xcc]
 pop edx
 jmp 0x9b6c22

; Change the cached glyph's foreground modulation immediately before the
; native blit. The outline is submitted in a separate pass.
extra_digit_fill:
 cmp word ptr [edi+0x1a], 0x514f
 jne extra_fill_ready
 mov esi, 0xffff5050
extra_fill_ready:
 push esi
 push edx
 mov [ebp-0x14], esi
 jmp 0x9b436b

; The prototype renderer draws the cached digit separately and supplies
; its own white modulation. Read the same mode tag at that draw call.
proto_digit_fill:
 push -1
 cmp word ptr [ebx+0x22], 0x514f
 jne proto_fill_ready
 mov dword ptr [esp], 0xffff5050
proto_fill_ready:
 push edx
 mov dword ptr [eax], 0
 jmp 0x9ad977

; Cache a colored numeric string for the affected resource label. CUG
; parses the same inline RGB control used by localized card descriptions.
color_extra_glyph:
 push ecx
 push edx
 mov ecx, [esi+0xc]
 call find_red_glow
 test eax, eax
 jz glyph_ready
 movzx edx, byte ptr [eax+0x35]
 mov eax, [esi+8]
 movzx eax, byte ptr [eax]
 bt edx, eax
 jnc glyph_ready
 mov eax, [esi+0x10]
 mov edx, [eax+0x10]
 cmp edx, 1
 jb glyph_ready
 cmp edx, 7
 ja glyph_ready
 cmp dword ptr [eax+0x14], 15
 jbe glyph_text_ready
 mov eax, [eax]
glyph_text_ready:
 mov dword ptr [ebp-0x30], 0x66665e5c
 mov dword ptr [ebp-0x2c], 0x30353035
 mov ecx, [eax]
 mov [ebp-0x28], ecx
 mov ecx, [eax+4]
 mov [ebp-0x24], ecx
 mov byte ptr [ebp+edx-0x28], 0
 add edx, 8
 mov [ebp-0x20], edx
 mov dword ptr [ebp-0x1c], 15
 lea eax, [ebp-0x30]
 mov [esp+8], eax
glyph_ready:
 pop edx
 pop ecx
 mov eax, [esi+0xc]
 push dword ptr [eax+0xcc]
 jmp 0x9b953d

; Keep the shortage mask in the caller's scope. Intermediate native
; callbacks may overwrite EDX on their way back to the hand updater.
capture_card_check:
 push esi
 push edi
 mov edi, ecx
 call state_address
 mov esi, edx
 push dword ptr [esi]
 push dword ptr [esi+4]
 mov edx, dword ptr fs:[0x24]
 mov [esi], edx
 mov dword ptr [esi+4], 0
 call 0x803f10
 test eax, eax
 jz restore_check_scope
 ; Check the combine block that supplies the displayed resource labels
 ; directly when a different native path returned the rejection.
 test byte ptr [esi+4], 3
 jne restore_check_scope
 push eax
 call check_displayed_parts
 pop eax
restore_check_scope:
 mov edx, [esi+4]
 pop dword ptr [esi+4]
 pop dword ptr [esi]
 pop edi
 pop esi
 ret

check_displayed_parts:
 mov ecx, [edi+0x24]
 test ecx, ecx
 jz displayed_parts_done
 mov eax, [ecx]
 push 0
 call combine_pc
combine_pc:
 pop edx
 .set combine_type_delta, 0xf75350-combine_pc
 add edx, combine_type_delta
 push edx
 push 0
 call dword ptr [eax+0x30]
 test eax, eax
 jz displayed_parts_done
 mov ecx, eax
 mov eax, [ecx]
 call cast_pc
cast_pc:
 pop edx
 .set cast_type_delta, 0xf75350-cast_pc
 add edx, cast_type_delta
 push edx
 call dword ptr [eax]
 test eax, eax
 jz displayed_parts_done
 mov ecx, eax
 push edi
 call 0x70bec0
displayed_parts_done:
 ret

record_cost:
 pushfd
 push ecx
 push edx
 call state_address
 mov ecx, dword ptr fs:[0x24]
 cmp ecx, [edx]
 jne record_done
 mov ecx, [esp]
 or [edx+4], ecx
record_done:
 pop edx
 pop ecx
 popfd
 ret

state_address:
 call state_pc
state_pc:
 pop edx
 .set state_delta, 0x10ca000-state_pc
 add edx, state_delta
 ret

; The native hand update already recorded the real playability result.
; Use its highlighted shadow and foreground scales when red is selected.
blocked_hand_glow:
 push ecx
 call find_red_glow
 pop ecx
 xor edx, edx
 test eax, eax
 jz hand_glow_off
 cmp byte ptr [eax+0x36], 0
 je hand_glow_off
 jmp 0x834bc0
hand_glow_off:
 jmp 0x834d20

find_blue_glow:
 call blue_key_pc
blue_key_pc:
 pop edx
 .set blue_key_delta, 0xe0bd00-blue_key_pc
 add edx, blue_key_delta
 jmp find_glow
find_red_glow:
 call red_key_pc
red_key_pc:
 pop edx
 .set red_key_delta, 0x10c9a00-red_key_pc
 add edx, red_key_delta
find_glow:
 push 1
 call glow_type_pc
glow_type_pc:
 pop eax
 .set glow_type_delta, 0xf7f358-glow_type_pc
 add eax, glow_type_delta
 push eax
 push edx
 mov eax, [ecx]
 call dword ptr [eax+0x30]
 ret
