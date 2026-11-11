; RUN: not --crash llc -mtriple=xtensa -mcpu=esp32 -O2 < %s -o /dev/null 2>&1 \
; RUN:   | FileCheck %s

; A realigned windowed frame addresses its locals from the realigned SP,
; which a variable-sized object would move: refuse instead of miscompiling.

; CHECK: LLVM ERROR: Xtensa: a stack object aligned above 16 bytes in a function with variable-sized objects is not supported

declare void @use(ptr)

define void @realign_vla(i32 %n) {
  %buf = alloca [64 x i8], align 64
  %v = alloca i8, i32 %n
  call void @use(ptr %buf)
  call void @use(ptr %v)
  ret void
}
