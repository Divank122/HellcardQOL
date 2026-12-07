; Hellcard 1.1.260204. Linked at 0x10c9000. get_rates returns the three
; validated multipliers in EAX, preserving all other general registers.
entries:
 .long victory-entries, reward_options-entries, award_xp-entries, bar_start-entries
 .set get_rates, 0x10cba00

victory:
 cmp eax, [esi+0x11c]
 jle no_unlock
 push ecx
 push eax
 call get_rates
 movzx ecx, byte ptr [eax]
 pop eax
 cmp ecx, 1
 je victory_ready
 lea eax, [eax+ecx-1]
 cmp eax, 35
 jle victory_ready
 mov eax, 35
victory_ready:
 pop ecx
 jmp 0x94a440
no_unlock:
 jmp 0x94a459

; Stock has already shuffled and filtered the pool. At 1x retain its
; original handling of empty and non-empty results, including the flags.
reward_options:
 push eax
 call get_rates
 movzx eax, byte ptr [eax+1]
 cmp eax, 1
 je stock_options
 cmp ecx, eax
 jbe options_ready
 lea edi, [edx+eax*4]
options_ready:
 pop eax
 jmp 0x97d6b3
stock_options:
 pop eax
 cmp ecx, 1
 jbe 0x97d679
 lea edi, [edx+4]
 jmp 0x97d6b3

award_xp:
 call get_rates
 movzx eax, byte ptr [eax+2]
 mov ecx, [esp+12]
 imul eax, ecx
 add [edi+4], eax
 ret

bar_start:
 call get_rates
 movzx eax, byte ptr [eax+2]
 imul eax, [ebp+0x10]
 neg eax
 add eax, ecx
 ret
