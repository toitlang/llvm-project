; RUN: llc -mtriple=xtensa -mcpu=esp32 -O2 -verify-machineinstrs < %s \
; RUN:   | FileCheck %s

; A byval argument whose size is not a multiple of 4 still occupies whole
; words: the next stack argument is at offset 8 after a 5..7-byte object.

declare i32 @take_after6(i32, i32, i32, i32, i32, ptr byval([6 x i8]) align 2, i16 zeroext)

define i32 @callee_after6(i32 %a, i32 %b, i32 %c, i32 %d, i32 %e, ptr byval([6 x i8]) align 2 %s, i16 zeroext %y) {
; CHECK-LABEL: callee_after6:
; CHECK:       l32i{{(.n)?}} a2, a1, 40
  %r = zext i16 %y to i32
  ret i32 %r
}

define i32 @callee_after7(i32 %a, i32 %b, i32 %c, i32 %d, i32 %e, ptr byval([7 x i8]) align 1 %s, i8 zeroext %y, i16 signext %z) {
; CHECK-LABEL: callee_after7:
; CHECK-DAG:   l32i{{(.n)?}} {{a[0-9]+}}, a1, 40
; CHECK-DAG:   l32i{{(.n)?}} {{a[0-9]+}}, a1, 44
  %y32 = zext i8 %y to i32
  %z32 = sext i16 %z to i32
  %r = add i32 %y32, %z32
  ret i32 %r
}

define i32 @caller_after6(ptr %p, i16 %y) {
; CHECK-LABEL: caller_after6:
; CHECK:       s32i{{(.n)?}} {{a[0-9]+}}, a1, 8
; CHECK:       callx8
  %r = call i32 @take_after6(i32 0, i32 0, i32 0, i32 0, i32 0, ptr byval([6 x i8]) align 2 %p, i16 zeroext %y)
  ret i32 %r
}
