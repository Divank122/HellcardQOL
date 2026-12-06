; HELLCARD 1.1.260204. Each hook runs on the game's own UI thread.
; The launcher links these entry points at 0x10c9400.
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
 add edx, 0x8df
 push edx
 call 0x836030
 ; Keep the extra sprite collapsed until the first hand validation.
 mov dword ptr [eax+0x40], 0
 mov dword ptr [eax+0x44], 0
 mov byte ptr [eax+0x35], 0
 mov word ptr [eax+0x36], 0x4000
 ; Place the glow after the card background and before text.
 mov dword ptr [eax+0x30], 2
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
 mov word ptr [esi+0x36], 0
 cmp dword ptr [ebp+0xc], 2
 jne resource_ready
 call path_pc
path_pc:
 pop edx
 add edx, 0x88b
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
 ; Same 1.1x final scale as the stock active blue glow.
 mov edi, 0x3f8ccccd
get_child:
 mov ecx, esi
 mov eax, [ecx]
 push 1
 call type_pc
type_pc:
 pop edx
 lea ecx, [edx - 0x14a168]
 push ecx
 lea ecx, [edx + 0x840]
 push ecx
 mov ecx, esi
 call dword ptr [eax+0x30]
 test eax, eax
 jz updated
 ; Bits 0-3 select the extra cost labels. Bit 4 selects the mana label.
 xor ecx, ecx
 test edi, edi
 jz cost_state_ready
 mov cl, [esp+20]
 and cl, 0x1f
cost_state_ready:
 cmp [eax+0x35], cl
 je scale_update
 mov [eax+0x35], cl
 mov byte ptr [esi+0x15c], 0
 mov byte ptr [esi+0x18c], 0
 mov byte ptr [esi+0x1bc], 0
 mov byte ptr [esi+0x1ec], 0
scale_update:
 cmp [eax+0x44], edi
 je updated
 mov [eax+0x44], edi
 test edi, edi
 jz hide_red
 ; Start at the ordinary card size and use the native 0.1 second tween.
 mov dword ptr [eax+0x40], 0x3f800000
 mov dword ptr [eax+0x48], 0x41200000
 mov dword ptr [eax+0x4c], 0
 jmp updated
hide_red:
 mov [eax+0x40], edi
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

; Apply card-wide modulation during drawing only, then restore the stock
; widget colors. The card's geometry and alpha come from the game.
draw_feedback:
 push ebp
 mov ebp, esp
 push ebx
 mov ebx, ecx
 sub esp, 12
 movss [ebp-16], xmm1
 mov eax, [ecx]
 push 1
 call draw_pc
draw_pc:
 pop edx
 lea ecx, [edx - 0x14a20b]
 push ecx
 lea ecx, [edx + 0x79d]
 push ecx
 mov ecx, ebx
 call dword ptr [eax+0x30]
 mov ecx, [ebx+0xcc]
 mov [ebp-8], ecx
 mov ecx, [ebx+0x148]
 mov [ebp-12], ecx
 test eax, eax
 jz draw_card
 cmp dword ptr [eax+0x44], 0
 je draw_card
 ; ABGR modulation gently reduces green and blue, preserving opacity.
 mov ecx, [ebp-8]
 movzx edx, ch
 imul edx, edx, 205
 and edx, 0xff00
 mov ecx, [ebp-8]
 shr ecx, 16
 and ecx, 0xff
 imul ecx, ecx, 199
 and ecx, 0xff00
 shl ecx, 8
 or edx, ecx
 mov ecx, [ebp-8]
 and ecx, 0xff0000ff
 or edx, ecx
 mov [ebx+0xcc], edx
 test byte ptr [eax+0x35], 0x10
 je draw_card
 and dword ptr [ebx+0x148], 0xff000000
 ; The cost text renderer takes RGB with red in the high color byte.
 or dword ptr [ebx+0x148], 0x00ff5050
draw_card:
 push dword ptr [ebp+12]
 push dword ptr [ebp+8]
 call offset_rejected_card
 movss xmm1, [ebp-16]
 mov ecx, ebx
 call stock_drawing
 mov ecx, [ebp-12]
 mov [ebx+0x148], ecx
 mov ecx, [ebp-8]
 mov [ebx+0xcc], ecx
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
 mov edx, [edi]
 push 1
 call extra_pc
extra_pc:
 pop eax
 lea ecx, [eax - 0x14a362]
 push ecx
 lea ecx, [eax + 0x646]
 push ecx
 mov ecx, edi
 call dword ptr [edx+0x30]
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

; Apply a slow, narrow pulse after the stock glow's scale interpolation.
; Bit 14 identifies the QOL attachment, with 14 bits for the phase.
pulse_red_edge:
 test byte ptr [ecx+0x37], 0x40
 jz draw_glow_scale
 cmp dword ptr [ecx+0x44], 0
 je draw_glow_scale
 push edx
 push ebx
 mov edx, 0x46480000
 movd xmm2, edx
 mulss xmm2, xmm3
 cvttss2si edx, xmm2
 movzx ebx, word ptr [ecx+0x36]
 add edx, ebx
 and edx, 0x3fff
 or edx, 0x4000
 mov [ecx+0x36], dx
 and edx, 0x3fff
 sub edx, 0x2000
 mov ebx, edx
 neg edx
 cmovs edx, ebx
 cvtsi2ss xmm2, edx
 mov edx, 0x36400000
 movd xmm0, edx
 mulss xmm2, xmm0
 subss xmm1, xmm2
 pop ebx
 pop edx
draw_glow_scale:
 movss [eax+0x6c], xmm1
 jmp 0x835fec

; Cache a colored numeric string for the affected resource label. CUG
; parses the same inline RGB control used by localized card descriptions.
color_extra_glyph:
 push ecx
 push edx
 mov ecx, [esi+0xc]
 mov edx, [ecx]
 push 1
 call glyph_pc
glyph_pc:
 pop eax
 lea ecx, [eax - 0x14a44f]
 push ecx
 lea ecx, [eax + 0x559]
 push ecx
 mov ecx, [esi+0xc]
 call dword ptr [edx+0x30]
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

; The stock blue-off path restores the shadow to full size. Bring it
; inward while the red rim is active, using the stock blue-on shadow size.
red_shadow:
 mov dword ptr [ebp-0xc], 0x3f800000
 pushad
 sub esp, 16
 movups [esp], xmm0
 mov edx, [esi]
 push 1
 call shadow_pc
shadow_pc:
 pop eax
 lea ecx, [eax - 0x14a4e9]
 push ecx
 lea ecx, [eax + 0x4bf]
 push ecx
 mov ecx, esi
 call dword ptr [edx+0x30]
 test eax, eax
 jz shadow_ready
 cmp dword ptr [eax+0x44], 0
 je shadow_ready
 mov dword ptr [ebp-0xc], 0x3f4ccccd
shadow_ready:
 movups xmm0, [esp]
 add esp, 16
 popad
 jmp 0x834dd7

; The stock hand input exits here when a hovered card is unplayable.
; Begin a visual drag only on the original primary-button press.
rejected_card_input:
 cmp byte ptr [eax+0x2b], 0
 je rejected_press
 jmp 0x72b0e1
rejected_press:
 mov eax, [ebp+0xc]
 test byte ptr [eax+0x46], 2
 jz rejected_done
 pushad
 call state_address
 mov esi, edx
 call drag_pc
drag_pc:
 pop ebx
 mov ecx, [ebx - 0x15eb64]
 test ecx, ecx
 jz rejected_restore
 cmp byte ptr [ecx+0x1f0], 0
 jne rejected_restore
 cmp dword ptr [esi+0x20], 0
 jne drag_proc_ready
 lea eax, [ebx + 0x498]
 push eax
 call dword ptr [ebx - 0x3596b8]
 test eax, eax
 jz rejected_restore
 lea ecx, [ebx + 0x4a8]
 push ecx
 push eax
 call dword ptr [ebx - 0x3597f0]
 test eax, eax
 jz rejected_restore
 mov [esi+0x20], eax
 mov ecx, [ebx - 0x15eb64]
drag_proc_ready:
 mov [esi+8], edi
 mov eax, [ecx+0x1d8]
 mov [esi+0xc], eax
 mov eax, [ecx+0x1dc]
 mov [esi+0x10], eax
 mov dword ptr [esi+0x14], 0
 mov dword ptr [esi+0x18], 0
 mov byte ptr [esi+0x1c], 0
 mov byte ptr [ecx+0x1f0], 1
rejected_restore:
 popad
rejected_done:
 jmp 0x72b120

; Shift only the draw coordinates. The gameplay hand and hit targets
; remain owned by the stock input logic.
offset_rejected_card:
 pushad
 call state_address
 mov esi, edx
 cmp [esi+8], ebx
 jne drag_draw_done
 cmp byte ptr [esi+0x1c], 0
 jne ease_drag_back
 push 1
 call dword ptr [esi+0x20]
 test ax, 0x8000
 jz begin_drag_return
 call cursor_pc
cursor_pc:
 pop edx
 mov eax, [edx - 0x15ec05]
 test eax, eax
 jz begin_drag_return
 mov ecx, [eax+0x1d8]
 sub ecx, [esi+0xc]
 mov edx, [eax+0x1dc]
 sub edx, [esi+0x10]
 cvtsi2ss xmm0, ecx
 cvtsi2ss xmm1, edx
 movaps xmm2, xmm0
 mulss xmm2, xmm0
 movaps xmm3, xmm1
 mulss xmm3, xmm1
 addss xmm2, xmm3
 mov eax, 0x46440000
 movd xmm3, eax
 comiss xmm2, xmm3
 ja begin_drag_return
 movss [esi+0x14], xmm0
 movss [esi+0x18], xmm1
 jmp apply_drag_offset
begin_drag_return:
 mov byte ptr [esi+0x1c], 1
ease_drag_back:
 ; Return with exponential easing, using the card's original frame delta.
 movss xmm2, [ebp-16]
 mov eax, 0x41900000
 movd xmm3, eax
 mulss xmm2, xmm3
 mov eax, 0x3f800000
 movd xmm3, eax
 minss xmm2, xmm3
 subss xmm3, xmm2
 movss xmm0, [esi+0x14]
 movss xmm1, [esi+0x18]
 mulss xmm0, xmm3
 mulss xmm1, xmm3
 movss [esi+0x14], xmm0
 movss [esi+0x18], xmm1
 mulss xmm0, xmm0
 mulss xmm1, xmm1
 addss xmm0, xmm1
 mov eax, 0x3f000000
 movd xmm1, eax
 comiss xmm0, xmm1
 ja apply_drag_offset
 mov dword ptr [esi+8], 0
 jmp drag_draw_done
apply_drag_offset:
 movss xmm0, [esp+36]
 addss xmm0, [esi+0x14]
 movss [esp+36], xmm0
 movss xmm1, [esp+40]
 addss xmm1, [esi+0x18]
 movss [esp+40], xmm1
drag_draw_done:
 popad
 ret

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
 sub edx, 0x154715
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
 sub edx, 0x15472f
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
 add edx, 0x548
 ret
