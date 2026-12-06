; Hellcard 1.1.260204. Each hook runs on the game's own UI thread.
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
 .set red_name_delta, 0x10c9e30-attach_pc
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
 .set red_path_delta, 0x10c9e40-path_pc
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
 call 0x10cb400                    ; release a conditional gold glow first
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
 push dword ptr [ebp+12]
 push dword ptr [ebp+8]
 movss xmm1, [ebp-16]
 mov ecx, ebx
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
 .set red_key_delta, 0x10c9e30-red_key_pc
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

; Gesture state follows the 8-byte affordability scope on the writable page.
; +8 weak card, +12 input owner (identity only), +16 phase, +20/+24 mouse
; origin (for click slop only), +28 hold time or remaining return time.
.set pressed, 1
.set held, 2
.set latched, 3
.set returning, 4
.set slop_squared, 0x42100000    ; 6 units squared
.set hold_seconds, 0x3e4ccccd    ; native click/hold boundary, 0.2 s
.set return_seconds, 0x3e0f5c29  ; 0.14 s

dispatch_hand_hover:
 ; EAX is the stock highlight, EDI is the stock drag candidate, ESI is
 ; the hand. Preserve the two decisions unless a blocked gesture owns them.
 push eax
 push edi
 push ebx
 mov edi, [esp+0x3c]
 call state_address
 mov ebx, edx
 cmp dword ptr [ebx+8], 0
 je begin_hand_press
 cmp [ebx+12], edi
 jne dispatch_native
 mov edx, [ebx+8]
 mov edx, [edx+4]
 test edx, edx
 jz forget_gesture
 ; A move to a discard pile can precede destruction of the card view.
 mov eax, [esi+0xcc]
check_membership:
 cmp eax, [esi+0xd0]
 je forget_gesture
 cmp [eax], edx
 je owned_card
 add eax, 4
 jmp check_membership
owned_card:
 ; A new native selection (e.g. keyboard) takes precedence.
 mov ecx, [esi+0xf0]
 test ecx, ecx
 jz keep_card
 cmp dword ptr [ecx+4], 0
 jne forget_gesture
keep_card:
 cmp dword ptr [ebx+16], returning
 je track_native_hover
 mov [esp+8], edx
track_native_hover:
 mov dword ptr [esp+4], 0
 cmp byte ptr [edi+0x4c], 0
 je check_red_state
 call clear_native_press
check_red_state:
 cmp dword ptr [ebx+16], returning
 je ease_to_hand
 mov ecx, [esp+8]
 call find_red_glow
 test eax, eax
 jz start_return
 cmp byte ptr [eax+0x36], 0
 je start_return
 jmp update_gesture
begin_hand_press:
 cmp byte ptr [edi+0x4c], 0
 je dispatch_native
 cmp dword ptr [esp+4], 0
 jne dispatch_native
 mov eax, [edi+0x48]
 test eax, eax
 jz dispatch_native
 mov ecx, [eax+4]
 test ecx, ecx
 jz dispatch_native
 call find_red_glow
 test eax, eax
 jz dispatch_native
 cmp byte ptr [eax+0x36], 0
 je dispatch_native
 call mouse_input
 test eax, eax
 jz dispatch_native
 mov ecx, [eax+0x1d8]
 mov [ebx+20], ecx
 mov ecx, [eax+0x1dc]
 mov [ebx+24], ecx
 mov eax, [edi+0x48]
 mov eax, [eax+4]
 mov [esp+8], eax
 push eax
 lea ecx, [ebx+8]
 call 0x5d5900
 mov [ebx+12], edi
 mov dword ptr [ebx+16], pressed
 mov dword ptr [ebx+28], 0
 call clear_native_press
update_gesture:
 call mouse_input
 test eax, eax
 jz start_return
 cmp byte ptr [eax+0x1f0], 0
 jne start_return
 test byte ptr [eax+0xda], 2
 jnz start_return
 mov edx, [ebx+16]
 cmp edx, latched
 jne track_button
 test byte ptr [eax+0xd9], 2
 jnz start_return
 jmp dispatch_native
track_button:
 cmp edx, pressed
 jne check_release
 ; Displacement distinguishes a held drag from a short click. The hand
 ; layout handles follow position, pickup scale and the targeting boundary.
 mov ecx, [eax+0x1d8]
 sub ecx, [ebx+20]
 cvtsi2ss xmm0, ecx
 mov ecx, [eax+0x1dc]
 sub ecx, [ebx+24]
 cvtsi2ss xmm1, ecx
 mulss xmm0, xmm0
 mulss xmm1, xmm1
 addss xmm0, xmm1
 movss xmm3, [ebx+28]
 addss xmm3, [ebp+8]
 movss [ebx+28], xmm3
 mov edx, hold_seconds
 movd xmm4, edx
 comiss xmm3, xmm4
 jae mark_held
 mov edx, slop_squared
 movd xmm4, edx
 comiss xmm0, xmm4
 jb check_release
mark_held:
 mov dword ptr [ebx+16], held
check_release:
 test byte ptr [eax+0xd9], 1
 jnz dispatch_native
 cmp dword ptr [ebx+16], held
 je start_return
 mov dword ptr [ebx+16], latched
 jmp dispatch_native
start_return:
 call return_blocked_card
 jmp dispatch_native
ease_to_hand:
 movss xmm0, [ebx+28]
 subss xmm0, [ebp+8]
 xorps xmm2, xmm2
 comiss xmm0, xmm2
 jbe forget_gesture
 movss [ebx+28], xmm0
 jmp dispatch_native
forget_gesture:
 call release_gesture
dispatch_native:
 pop ebx
 pop edi
 ; The remaining stack argument is the chosen highlight. The original
 ; setter pops it. Resume at the unmodified drag setter.
 mov ecx, esi
 mov eax, [ecx]
 call dword ptr [eax+0xa0]
 jmp 0x9aeed3

return_blocked_card:
 mov dword ptr [ebx+16], returning
 mov dword ptr [ebx+28], return_seconds
 jmp announce_blocked_card
clear_native_press:
 ; A cosmetic pickup must never start targeting or play another card on
 ; the second click. Release the controller's native pressed-card handle.
 push 0
 lea ecx, [edi+0x48]
 call 0x5d5900
 ret
mouse_input:
 call input_pc
input_pc:
 pop eax
 .set mouse_delta, 0xf6ad34-input_pc
 mov eax, [eax+mouse_delta]
 ret
release_gesture:
 mov dword ptr [ebx+12], 0
 mov dword ptr [ebx+16], 0
 push 0
 lea ecx, [ebx+8]
 call 0x5d5900
 ret
release_if_owner:
 push ebx
 call state_address
 mov ebx, edx
 cmp [ebx+12], ecx
 jne owner_release_done
 call release_gesture
owner_release_done:
 pop ebx
 ret
hand_input_disabled:
 mov ecx, edi
 call release_if_owner
 jmp 0x9aeede
hand_input_destroyed:
 push ecx
 call release_if_owner
 pop ecx
 jmp 0x543430

; The hand layout asks which card is held before it computes the transition
; into targeting. Expose the cosmetic pickup only to that layout query.
layout_dragged_card:
 call 0x718800
 test eax, eax
 jnz layout_lookup_done
 push edx
 call state_address
 cmp dword ptr [edx+16], pressed
 jb layout_lookup_end
 cmp dword ptr [edx+16], returning
 jae layout_lookup_end
 mov edx, [edx+8]
 test edx, edx
 jz layout_lookup_end
 cmp [edx+4], esi
 jne layout_lookup_end
 mov eax, esi
layout_lookup_end:
 pop edx
layout_lookup_done:
 ret

; AL is the stock result after the hand bounds and departure margin.
; A real selection proceeds to the stock state change and target callbacks.
apply_drag_boundary:
 push edx
 mov edx, [edi+0xf0]
 test edx, edx
 jz blocked_drag_boundary
 cmp dword ptr [edx+4], 0
 je blocked_drag_boundary
 pop edx
 cmp al, byte ptr [edi+0x12c]
 jmp 0x9a5173
blocked_drag_boundary:
 pop edx
 test al, al
 jnz boundary_return
 ; Same local cursor, position target and follow time as the hand's final
 ; dragged-card update. The common held branch sets pickup scale and angle.
 movq xmm0, qword ptr [esp+0x14]
 movq qword ptr [esi+0x2dc], xmm0
 mov dword ptr [esi+0x300], 0x3dcccccd
 jmp 0x9a52c6
boundary_return:
 pushad
 call state_address
 mov ebx, edx
 call return_blocked_card
 popad
 jmp 0x9a52c6

; Send one stock quick-chat line. The game handles local delivery in solo
; play and sends the same line ID to other players in a multiplayer run.
announce_blocked_card:
 mov eax, [ebx+8]
 test eax, eax
 jz announcement_done
 mov ecx, [eax+4]
 test ecx, ecx
 jz announcement_done
 call find_red_glow
 test eax, eax
 jz announcement_done
 cmp byte ptr [eax+0x36], 0
 je announcement_done
 xor edx, edx
 test byte ptr [eax+0x35], 0x10
 jnz line_selected
 ; Keep this cosmetic choice independent of the game's run RNG.
 rdtsc
 xor edx, edx
 mov ecx, 3
 div ecx
 inc edx
line_selected:
 call line_keys_ready
 .asciz "com_011"
 .asciz "com_021"
 .asciz "com_020"
 .asciz "com_019"
line_keys_ready:
 pop eax
 movq xmm0, qword ptr [eax+edx*8]
 call voice_gui_pc
voice_gui_pc:
 pop ecx
 .set voice_gui_delta, 0xf945b4-voice_gui_pc
 mov ecx, [ecx+voice_gui_delta]
 test ecx, ecx
 jz announcement_done
 cmp dword ptr [ecx+0x64], 0
 jz announcement_done
 mov ecx, [ecx+0x8c]
 test ecx, ecx
 jz announcement_done
 ; The communication menu passes a const std::string& to SendVoiceline.
 ; These seven-byte IDs fit in the game's 16-byte inline buffer.
 sub esp, 0x18
 movups xmmword ptr [esp], xmm0
 mov dword ptr [esp+16], 7
 mov dword ptr [esp+20], 15
 mov edx, esp
 push edx
 mov eax, [ecx]
 call dword ptr [eax+0x14]
 add esp, 0x18
announcement_done:
 ret
