; RUN: llc -mtriple=xtensa -mcpu=esp32 -O2 -verify-machineinstrs < %s \
; RUN:   | FileCheck %s

; Windowed-ABI stack realignment for objects aligned above 16 bytes
; (espressif/llvm-project#140):
; - SP changes only with MOVSP (a plain write leaves the caller's spilled
;   a0-a3 behind in the old base save area);
; - the realignment is computed from SP, not from a7 (an incoming argument
;   until it becomes the frame pointer);
; - align 32 is realigned too (SP is only 16-byte aligned);
; - the frame pointer keeps the incoming SP, so incoming stack arguments
;   are found, and locals are addressed from the realigned SP.

declare void @use(ptr)
declare i32 @take8(i32, i32, i32, i32, i32, i32, i32, i32)

define void @realign64() {
; CHECK-LABEL: realign64:
; CHECK:       entry a1, 160
; CHECK-NEXT:  mov.n a7, a1
; CHECK:       movi.n [[O:a[0-9]+]], 63
; CHECK-NEXT:  add.n [[S:a[0-9]+]], a1, [[O]]
; CHECK-NEXT:  movi [[M:a[0-9]+]], -64
; CHECK-NEXT:  and [[N:a[0-9]+]], [[S]], [[M]]
; CHECK-NEXT:  movsp a1, [[N]]
; CHECK-NOT:   {{add|sub|and|or}}{{(.n)?}} a1,
; CHECK:       addi a10, a1, 0
; CHECK:       callx8
  %buf = alloca [64 x i8], align 64
  call void @use(ptr %buf)
  ret void
}

define void @align32_or() {
; CHECK-LABEL: align32_or:
; CHECK:       movi.n [[M:a[0-9]+]], -32
; CHECK:       movsp a1,
; CHECK:       addi [[B:a[0-9]+]], a1, 0
; CHECK:       callx8
; CHECK:       or a10, [[B]],
  %buf = alloca [64 x i8], align 32
  call void @use(ptr %buf)
  %f = getelementptr inbounds i8, ptr %buf, i32 16
  call void @use(ptr %f)
  ret void
}

define void @align16_no_realign() {
; CHECK-LABEL: align16_no_realign:
; CHECK-NOT:   movsp
; CHECK:       callx8
  %buf = alloca [64 x i8], align 16
  call void @use(ptr %buf)
  ret void
}

; The incoming a7 (sixth argument word) is saved before a7 becomes the
; frame pointer, and not clobbered by the realignment.
define i32 @realign_stack_args(i32 %a, i32 %b, i32 %c, i32 %d, i32 %e, i32 %f, i32 %g, i32 %h) {
; CHECK-LABEL: realign_stack_args:
; CHECK:       entry a1, 160
; CHECK-NEXT:  mov.n a8, a7
; CHECK-NEXT:  mov.n a7, a1
; CHECK-NOT:   a8
; CHECK:       movsp a1,
; CHECK:       callx8
; CHECK-DAG:   l32i {{a[0-9]+}}, a7, 160
; CHECK-DAG:   l32i {{a[0-9]+}}, a7, 164
  %buf = alloca [64 x i8], align 64
  call void @use(ptr %buf)
  %r1 = add i32 %g, %h
  %r = add i32 %r1, %f
  ret i32 %r
}

define void @realign64_fp() "frame-pointer"="all" {
; CHECK-LABEL: realign64_fp:
; CHECK:       entry a1, 160
; CHECK-NEXT:  mov.n a7, a1
; CHECK-NOT:   and {{a[0-9]+}}, a7,
; CHECK:       movsp a1,
  %buf = alloca [64 x i8], align 64
  call void @use(ptr %buf)
  ret void
}

; The call frame is reserved: SP does not move around the call.
define i32 @realign_outgoing(i32 %x) {
; CHECK-LABEL: realign_outgoing:
; CHECK:       movsp a1,
; CHECK-NOT:   movsp
; CHECK:       s32i.n {{a[0-9]+}}, a1, 4
; CHECK:       s32i.n {{a[0-9]+}}, a1, 0
; CHECK:       callx8
; CHECK-NOT:   movsp
; CHECK:       retw
  %buf = alloca [64 x i8], align 64
  call void @use(ptr %buf)
  %r = call i32 @take8(i32 %x, i32 1, i32 2, i32 3, i32 4, i32 5, i32 6, i32 7)
  ret i32 %r
}
