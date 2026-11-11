; RUN: llc -mtriple=xtensa -mcpu=esp32 -O2 -verify-machineinstrs < %s \
; RUN:   | FileCheck %s
; RUN: llc -mtriple=xtensa -mcpu=esp32s3 -O1 -verify-machineinstrs < %s \
; RUN:   | FileCheck %s

; Parts of an address that lives in a literal must be computed from the
; address (L32R, then a shift or mask), not loaded from memory at the
; address: a narrowed load from a literal used to select as L8UI/L16UI/L16SI
; based on the literal's value (espressif/llvm-project#139).

@g = external global [8 x i8]

define i32 @low_byte() {
; CHECK-LABEL: low_byte:
; CHECK:       l32r [[A:a[0-9]+]], .LCPI0_0
; CHECK-NOT:   l8ui
; CHECK:       and a2, [[A]], {{a[0-9]+}}
  %p = ptrtoint ptr @g to i32
  %r = and i32 %p, 255
  ret i32 %r
}

define i32 @byte1() {
; CHECK-LABEL: byte1:
; CHECK:       l32r [[A:a[0-9]+]], .LCPI1_0
; CHECK-NOT:   l8ui
; CHECK:       srli {{a[0-9]+}}, [[A]], 8
  %p = ptrtoint ptr @g to i32
  %s = lshr i32 %p, 8
  %r = and i32 %s, 255
  ret i32 %r
}

define i32 @hi16() {
; CHECK-LABEL: hi16:
; CHECK:       l32r [[A:a[0-9]+]], .LCPI2_0
; CHECK-NEXT:  extui a2, [[A]], 16, 16
  %p = ptrtoint ptr @g to i32
  %r = lshr i32 %p, 16
  ret i32 %r
}

define i32 @shi16() {
; CHECK-LABEL: shi16:
; CHECK:       l32r [[A:a[0-9]+]], .LCPI3_0
; CHECK-NEXT:  srai a2, [[A]], 16
  %p = ptrtoint ptr @g to i32
  %r = ashr i32 %p, 16
  ret i32 %r
}

define void @store_hi16(ptr %d) {
; CHECK-LABEL: store_hi16:
; CHECK:       l32r [[A:a[0-9]+]], .LCPI4_0
; CHECK-NEXT:  extui [[B:a[0-9]+]], [[A]], 16, 16
; CHECK-NEXT:  s16i [[B]], a2, 0
  %p = ptrtoint ptr @g to i32
  %s = lshr i32 %p, 16
  %t = trunc i32 %s to i16
  store i16 %t, ptr %d
  ret void
}

define i32 @cmp_top() {
; CHECK-LABEL: cmp_top:
; CHECK:       l32r [[A:a[0-9]+]], .LCPI5_0
; CHECK-NEXT:  extui {{a[0-9]+}}, [[A]], 24, 8
  %p = ptrtoint ptr @g to i32
  %s = lshr i32 %p, 24
  %c = icmp eq i32 %s, 63
  %r = zext i1 %c to i32
  ret i32 %r
}

define i32 @fn_low() {
; CHECK-LABEL: fn_low:
; CHECK:       l32r [[A:a[0-9]+]], .LCPI6_0
; CHECK-NOT:   l8ui
; CHECK:       and a2, [[A]], {{a[0-9]+}}
  %p = ptrtoint ptr @low_byte to i32
  %r = and i32 %p, 255
  ret i32 %r
}

define i32 @blockaddr_low() {
; CHECK-LABEL: blockaddr_low:
; CHECK:       l32r [[A:a[0-9]+]], .LCPI7_0
; CHECK-NOT:   l8ui
; CHECK:       and a2, [[A]], {{a[0-9]+}}
entry:
  br label %bb
bb:
  %p = ptrtoint ptr blockaddress(@blockaddr_low, %bb) to i32
  %r = and i32 %p, 255
  ret i32 %r
}

; A real byte load from the global is still a byte load.
define i32 @load_byte1() {
; CHECK-LABEL: load_byte1:
; CHECK:       l32r [[A:a[0-9]+]], .LCPI8_0
; CHECK-NEXT:  l8ui a2, [[A]], 1
  %q = getelementptr inbounds i8, ptr @g, i32 1
  %v = load i8, ptr %q
  %r = zext i8 %v to i32
  ret i32 %r
}

; The low byte of a 32-bit immediate from the literal pool.
define i32 @imm_low(i32 %x) {
; CHECK-LABEL: imm_low:
; CHECK:       l32r [[A:a[0-9]+]], .LCPI9_0
; CHECK:       and {{a[0-9]+}}, a2, [[A]]
  %m = and i32 %x, 305419896
  ret i32 %m
}
