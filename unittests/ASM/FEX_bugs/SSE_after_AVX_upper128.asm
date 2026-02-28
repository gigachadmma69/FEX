%ifdef CONFIG
{
  "HostFeatures": ["AVX"],
  "RegData": {
    "XMM0":  ["0x4010000000000000", "0x4018000000000000", "0xAAAAAAAAAAAAAAAA", "0xBBBBBBBBBBBBBBBB"],
    "XMM2":  ["0x401C000000000000", "0x4018000000000000", "0x1111111111111111", "0x2222222222222222"],
    "XMM4":  ["0x4024000000000000", "0x4034000000000000", "0x5555555555555555", "0x6666666666666666"],
    "XMM6":  ["0x4008000000000000", "0x0000000000000000", "0x9999999999999999", "0xDDDDDDDDDDDDDDDD"],
    "XMM8":  ["0x4010000000000000", "0x4018000000000000", "0xEEEEEEEEEEEEEEEE", "0xFFFFFFFFFFFFFFFF"],
    "XMM10": ["0x4000000000000000", "0x4030000000000000", "0x7777777777777777", "0x8888888888888888"]
  }
}
%endif

; Regression test for issue #3799.
; Legacy SSE (non-VEX) operations must preserve the upper 128 bits of YMM
; registers. On SVE256 backends, there was a bug where the upper bits were
; incorrectly zeroed because ASIMD zero-extension semantics were applied
; to the full 256-bit register.
;
; This test loads known sentinel values in the upper 128 bits via AVX,
; then performs legacy SSE operations and verifies the sentinels survive.

lea rdx, [rel .data]

; === Test 1: addpd xmm preserves upper 128 ===
vmovapd ymm0, [rdx + 32 * 0]   ; [1.0, 2.0, 0xAAAA..., 0xBBBB...]
vmovapd ymm1, [rdx + 32 * 1]   ; [3.0, 4.0, ...]
addpd xmm0, xmm1               ; lower = [4.0, 6.0], upper = preserved

; === Test 2: subpd xmm preserves upper 128 ===
vmovapd ymm2, [rdx + 32 * 2]   ; [10.0, 8.0, 0x1111..., 0x2222...]
vmovapd ymm3, [rdx + 32 * 3]   ; [3.0, 2.0, ...]
subpd xmm2, xmm3               ; lower = [7.0, 6.0], upper = preserved

; === Test 3: mulpd xmm preserves upper 128 ===
vmovapd ymm4, [rdx + 32 * 4]   ; [2.0, 5.0, 0x5555..., 0x6666...]
vmovapd ymm5, [rdx + 32 * 5]   ; [5.0, 4.0, ...]
mulpd xmm4, xmm5               ; lower = [10.0, 20.0], upper = preserved

; === Test 4: andpd xmm preserves upper 128 ===
vmovapd ymm6, [rdx + 32 * 6]   ; [3.0, 1.0, 0x9999..., 0xDDDD...]
vmovapd ymm7, [rdx + 32 * 7]   ; [all-ones, zero, ...]
andpd xmm6, xmm7               ; lower = [3.0, 0.0], upper = preserved

; === Test 5: addpd xmm with memory operand preserves upper 128 ===
vmovapd ymm8, [rdx + 32 * 8]   ; [1.0, 2.0, 0xEEEE..., 0xFFFF...]
addpd xmm8, [rdx + 32 * 1]     ; lower = [4.0, 6.0], upper = preserved

; === Test 6: divpd xmm preserves upper 128 ===
vmovapd ymm10, [rdx + 32 * 9]  ; [8.0, 16.0, 0x7777..., 0x8888...]
vmovapd ymm11, [rdx + 32 * 10] ; [4.0, 1.0, ...]
divpd xmm10, xmm11             ; lower = [2.0, 16.0], upper = preserved

hlt

align 32
.data:
; Block 0: ymm0 = [1.0, 2.0, sentinel, sentinel]
dq 0x3FF0000000000000  ; 1.0
dq 0x4000000000000000  ; 2.0
dq 0xAAAAAAAAAAAAAAAA
dq 0xBBBBBBBBBBBBBBBB

; Block 1: ymm1 = [3.0, 4.0, don't care, don't care]
dq 0x4008000000000000  ; 3.0
dq 0x4010000000000000  ; 4.0
dq 0x0000000000000000
dq 0x0000000000000000

; Block 2: ymm2 = [10.0, 8.0, sentinel, sentinel]
dq 0x4024000000000000  ; 10.0
dq 0x4020000000000000  ; 8.0
dq 0x1111111111111111
dq 0x2222222222222222

; Block 3: ymm3 = [3.0, 2.0, don't care, don't care]
dq 0x4008000000000000  ; 3.0
dq 0x4000000000000000  ; 2.0
dq 0x0000000000000000
dq 0x0000000000000000

; Block 4: ymm4 = [2.0, 5.0, sentinel, sentinel]
dq 0x4000000000000000  ; 2.0
dq 0x4014000000000000  ; 5.0
dq 0x5555555555555555
dq 0x6666666666666666

; Block 5: ymm5 = [5.0, 4.0, don't care, don't care]
dq 0x4014000000000000  ; 5.0
dq 0x4010000000000000  ; 4.0
dq 0x0000000000000000
dq 0x0000000000000000

; Block 6: ymm6 = [3.0, 1.0, sentinel, sentinel]
dq 0x4008000000000000  ; 3.0
dq 0x3FF0000000000000  ; 1.0
dq 0x9999999999999999
dq 0xDDDDDDDDDDDDDDDD

; Block 7: ymm7 = [all-ones, zero, don't care, don't care]
dq 0xFFFFFFFFFFFFFFFF
dq 0x0000000000000000
dq 0x0000000000000000
dq 0x0000000000000000

; Block 8: ymm8 = [1.0, 2.0, sentinel, sentinel]
dq 0x3FF0000000000000  ; 1.0
dq 0x4000000000000000  ; 2.0
dq 0xEEEEEEEEEEEEEEEE
dq 0xFFFFFFFFFFFFFFFF

; Block 9: ymm10 = [8.0, 16.0, sentinel, sentinel]
dq 0x4020000000000000  ; 8.0
dq 0x4030000000000000  ; 16.0
dq 0x7777777777777777
dq 0x8888888888888888

; Block 10: ymm11 = [4.0, 1.0, don't care, don't care]
dq 0x4010000000000000  ; 4.0
dq 0x3FF0000000000000  ; 1.0
dq 0x0000000000000000
dq 0x0000000000000000
