; Dungeon camera update. ESI is the camera, EDI the battlefield, EAX input.
; Only the battlefield projection changes. Drawing and picking both read it.
camera_start:
 jmp update_zoom
 jmp center_wide_axes

zoom_state:
 call zoom_pc
zoom_pc:
 pop ecx
 .set zoom_delta, 0x10ca020-zoom_pc
 add ecx, zoom_delta
 ret

update_zoom:
 push ecx
 push edx
 call zoom_state
 mov edx, [edi+0x158]
 cmp [ecx+4], edi
 jne capture_scale
 cmp [ecx+12], edx
 je scale_ready
capture_scale:
 mov [ecx+4], edi
 mov [ecx+8], edx
scale_ready:
 cmp byte ptr [eax+0x1f0], 0
 jne apply_zoom
 test byte ptr [eax+0xfc], 2       ; Home pressed
 jz check_wheel
 mov dword ptr [ecx], 0
 jmp apply_zoom
check_wheel:
 cvttss2si edx, [eax+0x1e8]       ; native wheel delta for this frame
 test edx, edx
 jz apply_zoom
 neg edx
 add edx, [ecx]
 cmp edx, -2
 jge upper_limit
 mov edx, -2
upper_limit:
 cmp edx, 5
 jle store_step
 mov edx, 5
store_step:
 mov [ecx], edx
apply_zoom:
 movss xmm0, [ecx+8]             ; stock scale, independent of screen density
 mov edx, [ecx]
 test edx, edx
 jz write_scale
 cvtsi2ss xmm1, edx
 mov edx, 0x3e000000              ; one eighth per step
 movd xmm2, edx
 mulss xmm1, xmm2
 cmp dword ptr [ecx], 0
 jg fit_room
 movaps xmm3, xmm0
 mulss xmm3, xmm1
 subss xmm0, xmm3
 jmp write_scale
fit_room:
 ; Convert the current screen rectangle to the room's projected coordinates.
 ; Reserve 6% horizontal margin and 26% vertical space for the hand and HUD.
 movss xmm2, [esi+0x38]
 subss xmm2, [esi+0x30]
 movss xmm3, [esi+0x3c]
 subss xmm3, [esi+0x34]
 xorps xmm6, xmm6
 comiss xmm2, xmm6
 jbe write_scale
 comiss xmm3, xmm6
 jbe write_scale
 movss xmm4, [edi+0x140]
 subss xmm4, [edi+0x138]
 movss xmm5, [edi+0x144]
 subss xmm5, [edi+0x13c]
 comiss xmm4, xmm6
 jbe write_scale
 comiss xmm5, xmm6
 jbe write_scale
 divss xmm4, xmm2
 divss xmm5, xmm3
 mov edx, 0x3f70a3d7
 movd xmm2, edx
 mulss xmm4, xmm2
 mov edx, 0x3f3d70a4
 movd xmm2, edx
 mulss xmm5, xmm2
 minss xmm4, xmm5
 movss xmm3, [edi+0x154]
 comiss xmm3, xmm6
 jbe write_scale
 divss xmm4, xmm3
 mov edx, 0x3f600000              ; even small rooms get a wider view
 movd xmm2, edx
 mulss xmm2, xmm0
 minss xmm4, xmm2
 subss xmm4, xmm0
 mulss xmm4, xmm1
 addss xmm0, xmm4
write_scale:
 movss [edi+0x158], xmm0
 movss [ecx+12], xmm0
 pop edx
 pop ecx
 mov dl, [eax+0xdc]               ; displaced native middle-button read
 ret

; Clamp an absolute target, including the space-bar target, using the actual
; projection. The stock clamp infers movement from last frame's camera center.
center_wide_axes:
 push ecx
 call zoom_state
 cmp dword ptr [ecx], 0
 pop ecx
 jle stock_clamp
 movss xmm0, [edi+0x154]
 mulss xmm0, [edi+0x158]
 xorps xmm3, xmm3
 comiss xmm0, xmm3
 jbe stock_clamp
 mov eax, [esp+4]
 mov edx, 0x3f000000
 movd xmm5, edx
 movss xmm1, [edi+0x140]
 subss xmm1, [edi+0x138]
 divss xmm1, xmm0
 mulss xmm1, xmm5
 movss xmm2, [esi+0x30]
 addss xmm2, xmm1
 movss xmm3, [esi+0x38]
 subss xmm3, xmm1
 movss xmm4, [esp+8]
 comiss xmm3, xmm2
 jb center_x
 maxss xmm4, xmm2
 minss xmm4, xmm3
 jmp store_x
center_x:
 addss xmm2, xmm3
 mulss xmm2, xmm5
 movaps xmm4, xmm2
store_x:
 movss [eax], xmm4
 movss xmm1, [edi+0x144]
 subss xmm1, [edi+0x13c]
 divss xmm1, xmm0
 mulss xmm1, xmm5
 movss xmm2, [esi+0x34]
 addss xmm2, xmm1
 movss xmm3, [esi+0x3c]
 subss xmm3, xmm1
 movss xmm6, [edi+0xd8]
 movss xmm4, [esp+12]
 comiss xmm3, xmm2
 jb centered_y
 mulss xmm2, xmm6
 mulss xmm3, xmm6
 maxss xmm4, xmm2
 minss xmm4, xmm3
 jmp store_y
centered_y:
 ; Shift the centered room upward by at most the empty margin below it.
 movaps xmm4, xmm2
 subss xmm4, xmm3
 mulss xmm4, xmm5
 mov edx, 0x3e4ccccd
 movd xmm0, edx
 mulss xmm1, xmm0
 minss xmm4, xmm1
 addss xmm2, xmm3
 mulss xmm2, xmm5
 addss xmm4, xmm2
 mulss xmm4, xmm6
store_y:
 movss [eax+4], xmm4
 ret 0x1c
stock_clamp:
 jmp 0x94fab0
