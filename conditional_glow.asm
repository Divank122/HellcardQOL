; HELLCARD 1.1.260204. Link at 0x10cb400. Offsets following the first
; trampoline are consumed by the launcher. All pointers are UI-thread local.
start:
 jmp before_red
entry_offsets:
 .long resource_choice-start, preview-start, damage_total-start
 .long second_pass-start, end_targeting-start, glow_alpha-start, finish_tick-start
 .long arrow_color-start, circle_draw-start, cone_draw-start, annular_cone_draw-start
 .set stock_glow_scale, 0x3f8ccccd

base:
 call pc
pc:
 pop edx
 .set anchor, pc
 sub edx, anchor
 ret
state:
 call base
 mov eax, [edx+0x10ca03c]
 lea eax, [edx+eax+0x10ca000]
 ret

; The stock renderer makes up to two evaluation passes. Observe its final
; target-specific totals inside this one targeting controller's evaluation.
preview:
 pushad
 call state
 mov [eax], esi
 mov word ptr [eax+4], 0        ; rule and whether a qualifying hit was seen
 cmp dword ptr [ecx+0xd0], 11  ; localization key used by the original card
 jne preview_ready
 lea ebx, [ecx+0xc0]
 cmp dword ptr [ecx+0xd4], 15
 jbe key_ready
 mov ebx, [ebx]
key_ready:
 lea ebp, [edx+rules]
next_rule:
 cmp byte ptr [ebp], 0
 je preview_ready
 mov esi, ebx
 mov edi, ebp
 mov ecx, 11
 repe cmpsb
 je found_rule
 add ebp, 12
 jmp next_rule
found_rule:
 mov dl, [ebp+11]
 mov [eax+4], dl
preview_ready:
 popad
 call 0x99fbf0
 pushad
 call state
 mov edi, eax
 mov dword ptr [edi], 0
 xor edx, edx
 test byte ptr [esp+28], 0xff   ; original preview accepted the card
 jz apply
 mov dl, [edi+5]
apply:
 test edx, edx
 jnz have_widget
 cmp [edi+8], esi
 jne applied
have_widget:
 mov ecx, [esi+0x30]
 test ecx, ecx
 jz forget
 mov ecx, [ecx+4]
 test ecx, ecx
 jz forget
 call set_gold
 test eax, eax
 jz forget
 mov [edi+8], esi
 jmp applied
forget:
 mov dword ptr [edi+8], 0
applied:
 popad
 jmp 0x8d8e24

second_pass:
 pushad
 call state
 mov ecx, [eax]
 test ecx, ecx
 jz pass_done
 mov ecx, [ecx+0x38]
 cmp ecx, [ebp+0x10]
 jne pass_done
 mov byte ptr [eax+5], 0
pass_done:
 popad
 jmp 0x83f950

damage_total:
 ; EAX is the native running total for this target, EDI its vector entry.
 mov [esp+0x1c], eax
 pushad
 call state
 mov esi, eax
 cmp byte ptr [esi+4], 0
 je observed
 mov ebp, [esi]
 test ebp, ebp
 jz observed
 mov eax, [ebx+4]
 cmp eax, [ebp+0x38]
 jne observed
 mov ecx, [edi]
 test ecx, ecx
 jz observed
 lea eax, [edx+0xf8ded0]       ; same BCCGMonsterObj conversion as preview
 push eax
 mov eax, [ecx]
 call dword ptr [eax]
 test eax, eax
 jz observed
 mov edi, eax
 call base
 lea ecx, [edx+0xe86cb4]       ; direct-target cards use the aimed monster
 cmp [ebp], ecx
 jne qualifiers
 mov ecx, [ebp+0x40]
 cmp ecx, [ebp+0x44]
 je observed
 cmp [ecx], edi
 jne observed
qualifiers:
 mov dl, [esi+4]
 cmp dl, 83                     ; S: non-summoned only
 jne check_mark
 cmp dword ptr [edi+0xd0c], 0
 jne observed
check_mark:
 cmp dl, 77                     ; M: marked only
 jne check_block
 cmp dword ptr [edi+0xd08], 0
 je observed
check_block:
 cmp dword ptr [edi+0xcf0], 0
 jle observed
 cmp dl, 66                     ; B: bonus against a monster with block
 jne compare_hp
 cmp dword ptr [edi+0xcf4], 0
 jg satisfied
 jmp observed
compare_hp:
 mov eax, [esp+28]
 mov ecx, [esp+32+0x14]         ; BCCGDamageCardBlock
 cmp byte ptr [ecx+0x51], 0     ; ignores block
 jne compare_total
 sub eax, [edi+0xcf4]
compare_total:
 cmp eax, [edi+0xcf0]
 setge al
 cmp dl, 78                     ; N: the aimed monster survives
 jne check_kill
 xor al, 1
 mov [esi+5], al
 jmp observed
check_kill:
 test al, al
 jz observed
satisfied:
 mov byte ptr [esi+5], 1
observed:
 popad
 movzx eax, dl
 jmp 0x8decb2

; Return any lent particle before the targeting controller releases the card.
end_targeting:
 call clear_controller
 mov eax, [esi+0x5c]
 test eax, eax
 jmp 0x8d8c87

finish_tick:
 cmp byte ptr [esi+0x98], 0
 je tick_done
 call clear_controller
tick_done:
 cmp byte ptr [esi+0x99], 0
 jmp 0x8d8e33

clear_controller:
 pushad
 call state
 cmp [eax+8], esi
 jne release_widget
 mov dword ptr [eax+8], 0
release_widget:
 mov ecx, [esi+0x30]
 test ecx, ecx
 jz cleanup_done
 mov ecx, [ecx+4]
 test ecx, ecx
 jz cleanup_done
 xor edx, edx
 call set_gold
cleanup_done:
 popad
 ret

resource_choice:
 mov byte ptr [esi+0x37], 0     ; initialize spare glow state for every color
 cmp dword ptr [ebp+12], 3
 jne stock_resource
 call base
 lea edx, [edx+gold_path]
 mov [esp], edx
 mov dword ptr [ecx], 0
 jmp 0x836138
stock_resource:
 jmp 0x10c9469

before_red:
 ; A playability transition takes precedence over a target prediction.
 push ecx
 xor edx, edx
 call set_gold
 pop ecx
 jmp 0x10c97d7

; ECX=CardWidget, EDX=requested state. The native blue attachment owns the
; visible particle in all three states. The extra child only parks a particle.
set_gold:
 push ebx
 push esi
 push edi
 push ebp
 mov ebx, ecx
 mov ebp, edx
 call 0x10c97d7                 ; find_blue_glow
 mov esi, eax
 test esi, esi
 jz no_gold
 test ebp, ebp
 jz compare_state
 mov ecx, ebx
 call 0x10c97e5                 ; find_red_glow
 test eax, eax
 jz no_gold
 cmp byte ptr [eax+0x36], 0
 je compare_state
 xor ebp, ebp
compare_state:
 movzx eax, byte ptr [esi+0x37]
 cmp eax, ebp
 je done
 call base
 lea edx, [edx+gold_name]
 mov ecx, ebx
 call 0x10c97f1                 ; native typed child lookup
 mov edi, eax
 test edi, edi
 jnz exchange
 test ebp, ebp
 jz no_gold
 push 0x50
 call 0xb29bd2
 add esp, 4
 mov ecx, eax
 call base
 lea edx, [edx+gold_name]
 push 3
 push edx
 call 0x836030
 mov edi, eax
 mov dword ptr [edi+0x40], 0
 mov dword ptr [edi+0x44], 0
 push 0
 push 0
 push 1
 push edi
 mov ecx, ebx
 mov eax, [ebx]
 call dword ptr [eax+0x18]
exchange:
 mov ecx, [esi+0x28]
 mov edx, [edi+0x28]
 test ecx, ecx
 jz no_gold
 test edx, edx
 jz no_gold
 mov dword ptr [ecx+0x6c], 0
 mov dword ptr [ecx+0x70], 0
 mov [esi+0x28], edx
 mov [edi+0x28], ecx
 mov eax, ebp
 mov [esi+0x37], al
 test eax, eax
 jz done
 mov dword ptr [edx+0x6c], stock_glow_scale
 mov dword ptr [edx+0x70], stock_glow_scale
 jmp done
no_gold:
 xor eax, eax
done:
 pop ebp
 pop edi
 pop esi
 pop ebx
 ret

glow_alpha:
 cmp byte ptr [ecx+0x37], 1
 jne alpha_ready
 push stock_glow_scale
 movss xmm1, [esp]
 add esp, 4
alpha_ready:
 movss [eax+0x6c], xmm1
 jmp 0x835fec

; Keep the native empty-ground color and the alpha of each arrow segment.
arrow_color:
 mov esi, [esp+0x24]
 cmp edx, 0x80
 jne arrow_ready
 push eax
 push edx
 call state
 cmp [eax+8], esi
 pop edx
 pop eax
 jne arrow_ready
 mov dword ptr [esp+0x40], 0xbd
 mov edx, 0x12
arrow_ready:
 mov [esp+0x44], edx
 jmp 0x8dd766

; Recolor the argument to the stock draw call. The native renderer can also
; be used by other effects or remain alive briefly after its sector changes.
circle_draw:
 call tint_circle
 jmp 0x9d58e0
cone_draw:
 call tint_cone
 jmp 0x9d63b0
annular_cone_draw:
 call tint_cone
 jmp 0x9d5e00

tint_circle:
 pushad
 mov ebx, edi
 mov ecx, [edi+0x40]            ; renderer's weak reference to its owner
 jmp tint_outline
tint_cone:
 pushad
 mov ebx, esi
 mov ecx, [esi+0x54]
tint_outline:
 test ecx, ecx
 jz outline_done
 mov ecx, [ecx+4]
 test ecx, ecx
 jz outline_done
 call state
 cmp ecx, [eax+8]               ; the controller currently showing a gold card
 jne outline_done
 mov esi, [ecx]
 lea edi, [edx+0xe84b78]        ; area circle
 mov eax, 0xb0
 cmp esi, edi
 je check_renderer
 lea edi, [edx+0xe62a8c]        ; circle around the aimed monster
 mov eax, 0xb8
 cmp esi, edi
 je check_renderer
 lea edi, [edx+0xe84d60]        ; directional cone
 mov eax, 0xbc
 cmp esi, edi
 je check_renderer
 lea edi, [edx+0xe80f1c]        ; selected battlefield subsector
 mov eax, 0xa8
 cmp esi, edi
 jne outline_done
check_renderer:
 mov ecx, [ecx+eax]
 test ecx, ecx
 jz outline_done
 cmp ebx, [ecx+4]
 jne outline_done
 ; PUSHAD, two return addresses, then the native ARGB argument.
 and dword ptr [esp+40], 0xff000000
 or dword ptr [esp+40], 0xffbd12
outline_done:
 popad
 ret

gold_name:
 .asciz "qol_gold_glow"
gold_path:
 .asciz "effects\\qol_card_gold.cug"
; Each exact stock card ID is followed by its predicate. No localized text
; is scanned during play. K=kill, S=non-summoned kill, M=marked kill,
; N=survival, B=target has block.
rules:
 .ascii "car_018_warKcar_023_warKcar_032_warKcar_084_warS"
 .ascii "car_049_warBcar_066_warBcar_039_rogK"
 .ascii "car_002_magKcar_045_magKcar_048_magNcar_064_magM"
 .ascii "car_072_magKcar_073_magScar_074_magKcar_077_magKcar_078_magK"
 .ascii "car_004_tkrKcar_011_tkrK"
 .ascii "car_001_bruNcar_004_bruKcar_007_bruNcar_009_bruK"
 .ascii "car_011_bruKcar_014_bruNcar_018_bruKcar_020_bruKcar_022_bruKcar_025_bruN"
 .asciz "car_029_bruKcar_030_bruK"
