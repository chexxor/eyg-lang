;; Hand-written LLVM IR runtime for the eyg2llvm spike.
;;
;; This file is the cost side of the measurement. LLVM gives the backend calls,
;; typed memory, libc and a linker. It does not give values, closures, partial
;; application, records, a result type or a garbage collector, so all of that is
;; written here.
;;
;; A value is one 40-byte cell. LLVM has no sum type, so a single struct has to
;; serve every shape; unlike the WebAssembly spike, function pointers and record
;; chains can be stored as real `ptr` fields rather than laundered through i64.
;;
;;   tag 0 integer      a = value
;;   tag 1 string       a = length, b = bytes
;;   tag 2 binary       a = byte count, b = bytes
;;   tag 3 cons         b = head, c = tail
;;   tag 4 tagged       d = label, b = payload
;;   tag 5 closure      b = function, c = environment, d = parameter name
;;   tag 6 partial      b = function, c = captured args, d = switch name
;;   tag 7 vacant       a hole: running it aborts
;;   tag 8 record       b = entry chain (null is the empty record)
;;   tag 9 tail         the end of a list

%V = type { i64, i64, ptr, ptr, ptr }
%E = type { ptr, ptr, ptr }

declare ptr @malloc(i64)
declare i64 @memcpy(ptr, ptr, i64)
declare i32 @printf(ptr, ...)
declare i32 @puts(ptr)
declare i32 @putchar(i32)
declare i64 @strlen(ptr)
declare i64 @snprintf(ptr, i64, ptr, ...)
declare void @exit(i32)

@fmt_s = private global [3 x i8] c"%s\00"
@fmt_int = private global [5 x i8] c"%lld\00"
@fmt_quoted = private global [7 x i8] c"\22%.*s\22\00"
@fmt_plain = private global [5 x i8] c"%.*s\00"
@fmt_var = private global [30 x i8] c"error: variable undefined: %s\00"
@fmt_brace = private global [2 x i8] c"{\00"
@fmt_comma = private global [3 x i8] c", \00"
@fmt_arrow = private global [3 x i8] c": \00"
@fmt_close = private global [2 x i8] c"}\00"
@fmt_bracket = private global [2 x i8] c"[\00"
@fmt_bracket_close = private global [2 x i8] c"]\00"
@fmt_fn = private global [4 x i8] c"fn(\00"
@fmt_fn_end = private global [10 x i8] c") { ... }\00"
@fmt_partial = private global [9 x i8] c"Partial(\00"
@msg_todo = private global [27 x i8] c"error: tried to run a todo\00"
@msg_not_function = private global [22 x i8] c"error: not a function\00"
@msg_not_integer = private global [22 x i8] c"error: not an integer\00"
@msg_not_record = private global [20 x i8] c"error: not a record\00"
@msg_not_list = private global [18 x i8] c"error: not a list\00"
@msg_unsupported = private global [31 x i8] c"error: node not supported here\00"
@msg_no_match = private global [16 x i8] c"error: no match\00"
@msg_missing_field = private global [21 x i8] c"error: missing field\00"
@label_true = private global [5 x i8] c"True\00"
@label_false = private global [6 x i8] c"False\00"
@label_eq = private global [3 x i8] c"Eq\00"
@label_lt = private global [3 x i8] c"Lt\00"
@label_gt = private global [3 x i8] c"Gt\00"
@label_ok = private global [3 x i8] c"Ok\00"
@label_error = private global [6 x i8] c"Error\00"
@label_some = private global [5 x i8] c"Some\00"
@label_none = private global [5 x i8] c"None\00"
@label_head = private global [5 x i8] c"head\00"
@label_tail = private global [5 x i8] c"tail\00"
@empty_record = private global %V { i64 8, i64 0, ptr null, ptr null, ptr null }

define ptr @mk(i64 %tag, i64 %a, ptr %b, ptr %c, ptr %d) {
  %p = call ptr @malloc(i64 40)
  store i64 %tag, ptr %p
  %f1 = getelementptr inbounds %V, ptr %p, i32 0, i32 1
  store i64 %a, ptr %f1
  %f2 = getelementptr inbounds %V, ptr %p, i32 0, i32 2
  store ptr %b, ptr %f2
  %f3 = getelementptr inbounds %V, ptr %p, i32 0, i32 3
  store ptr %c, ptr %f3
  %f4 = getelementptr inbounds %V, ptr %p, i32 0, i32 4
  store ptr %d, ptr %f4
  ret ptr %p
}

define i64 @tag_of(ptr %v) {
  %t = load i64, ptr %v
  ret i64 %t
}

define i64 @number(ptr %v) {
  %tag = load i64, ptr %v
  %is_int = icmp eq i64 %tag, 0
  br i1 %is_int, label %ok, label %bad

ok:
  %f1 = getelementptr inbounds %V, ptr %v, i32 0, i32 1
  %n = load i64, ptr %f1
  ret i64 %n

bad:
  call i32 @printf(ptr @fmt_s, ptr @msg_not_integer)
  call void @exit(i32 1)
  ret i64 0
}

define ptr @field_b(ptr %v) {
  %f2 = getelementptr inbounds %V, ptr %v, i32 0, i32 2
  %p = load ptr, ptr %f2
  ret ptr %p
}

define ptr @field_c(ptr %v) {
  %f3 = getelementptr inbounds %V, ptr %v, i32 0, i32 3
  %p = load ptr, ptr %f3
  ret ptr %p
}

define ptr @field_d(ptr %v) {
  %f4 = getelementptr inbounds %V, ptr %v, i32 0, i32 4
  %p = load ptr, ptr %f4
  ret ptr %p
}

define i64 @field_a(ptr %v) {
  %f1 = getelementptr inbounds %V, ptr %v, i32 0, i32 1
  %p = load i64, ptr %f1
  ret i64 %p
}

define ptr @mkint(i64 %n) {
  %v = call ptr @mk(i64 0, i64 %n, ptr null, ptr null, ptr null)
  ret ptr %v
}

define ptr @mkstring(ptr %p, i64 %n) {
  %v = call ptr @mk(i64 1, i64 %n, ptr %p, ptr null, ptr null)
  ret ptr %v
}

define ptr @mkbinary(ptr %p, i64 %n) {
  %v = call ptr @mk(i64 2, i64 %n, ptr %p, ptr null, ptr null)
  ret ptr %v
}

define ptr @mkcons(ptr %head, ptr %tail) {
  %r1 = call ptr @mk(i64 3, i64 0, ptr %head, ptr %tail, ptr null)
  ret ptr %r1
}

define ptr @mktagged(ptr %label, ptr %value) {
  %r2 = call ptr @mk(i64 4, i64 0, ptr %value, ptr null, ptr %label)
  ret ptr %r2
}

define ptr @mkclosure(ptr %fn, ptr %env, ptr %param) {
  %r3 = call ptr @mk(i64 5, i64 0, ptr %fn, ptr %env, ptr %param)
  ret ptr %r3
}

define ptr @mkpartial(ptr %fn, ptr %captured, ptr %name, i64 %remaining) {
  %r4 = call ptr @mk(i64 6, i64 %remaining, ptr %fn, ptr %captured, ptr %name)
  ret ptr %r4
}

;; An unapplied Tag prints as the bare label, `Ok`, not `Partial(...)`. It
;; applies like any other partial; only the printing differs.
define ptr @mktagpartial(ptr %fn, ptr %captured, ptr %label, i64 %remaining) {
  %r4b = call ptr @mk(i64 10, i64 %remaining, ptr %fn, ptr %captured, ptr %label)
  ret ptr %r4b
}

define ptr @mkvacant() {
  %r5 = call ptr @mk(i64 7, i64 0, ptr null, ptr null, ptr null)
  ret ptr %r5
}

define ptr @mkrecord(ptr %entries) {
  %r6 = call ptr @mk(i64 8, i64 0, ptr %entries, ptr null, ptr null)
  ret ptr %r6
}

define ptr @mktail() {
  %r7 = call ptr @mk(i64 9, i64 0, ptr null, ptr null, ptr null)
  ret ptr %r7
}

;; One entry cell is an environment binding, a record field and a captured
;; argument at the same time. That collapse is a property of the language, not
;; of this backend; the WebAssembly spike found the same thing. Labels are
;; interned globals, so comparing them is a pointer comparison.
define ptr @mkentry(ptr %label, ptr %value, ptr %next) {
  %p = call ptr @malloc(i64 24)
  store ptr %next, ptr %p
  %e1 = getelementptr inbounds %E, ptr %p, i32 0, i32 1
  store ptr %label, ptr %e1
  %e2 = getelementptr inbounds %E, ptr %p, i32 0, i32 2
  store ptr %value, ptr %e2
  ret ptr %p
}

define ptr @entry_value(ptr %e) {
  %q = getelementptr inbounds %E, ptr %e, i32 0, i32 2
  %r8 = call ptr @load_ptr(ptr %q)
  ret ptr %r8
}

define ptr @entry_next(ptr %e) {
  %r9 = call ptr @load_ptr(ptr %e)
  ret ptr %r9
}

define ptr @load_ptr(ptr %q) {
  %v = load ptr, ptr %q
  ret ptr %v
}

define ptr @entry_label_ptr(ptr %e) {
  %q = getelementptr inbounds %E, ptr %e, i32 0, i32 1
  %v = load ptr, ptr %q
  ret ptr %v
}

define ptr @lookup(ptr %env, ptr %label) {
  %is_null = icmp eq ptr %env, null
  br i1 %is_null, label %miss, label %check

check:
  %lab = call ptr @entry_label_ptr(ptr %env)
  %hit = icmp eq ptr %lab, %label
  br i1 %hit, label %found, label %recurse

recurse:
  %next = call ptr @entry_next(ptr %env)
  %result = call ptr @lookup(ptr %next, ptr %label)
  ret ptr %result

found:
  %r10 = call ptr @entry_value(ptr %env)
  ret ptr %r10

miss:
  call i32 @printf(ptr @fmt_var, ptr %label)
  call void @exit(i32 1)
  ret ptr null
}

define ptr @record_entries(ptr %v) {
  %tag = call i64 @tag_of(ptr %v)
  %is_record = icmp eq i64 %tag, 8
  br i1 %is_record, label %ok, label %bad

ok:
  %r11 = call ptr @field_b(ptr %v)
  ret ptr %r11

bad:
  call i32 @printf(ptr @fmt_s, ptr @msg_not_record)
  call void @exit(i32 1)
  ret ptr null
}

define ptr @as_list(ptr %v) {
  %tag = call i64 @tag_of(ptr %v)
  %is_cons = icmp eq i64 %tag, 3
  br i1 %is_cons, label %ok, label %check_tail

check_tail:
  %is_tail = icmp eq i64 %tag, 9
  br i1 %is_tail, label %ok, label %bad

ok:
  ret ptr %v

bad:
  call i32 @printf(ptr @fmt_s, ptr @msg_not_list)
  call void @exit(i32 1)
  ret ptr null
}

define ptr @extend_record(ptr %label, ptr %value, ptr %record) {
  %entries = call ptr @record_entries(ptr %record)
  %found = call ptr @find_field(ptr %entries, ptr %label)
  %is_new = icmp eq ptr %found, null
  br i1 %is_new, label %add, label %replace

replace:
  %slot = getelementptr inbounds %E, ptr %found, i32 0, i32 2
  store ptr %value, ptr %slot
  ret ptr %record

add:
  %cell = call ptr @mkentry(ptr %label, ptr %value, ptr %entries)
  %r12 = call ptr @mkrecord(ptr %cell)
  ret ptr %r12
}

define ptr @overwrite_record(ptr %label, ptr %value, ptr %record) {
  %entries = call ptr @record_entries(ptr %record)
  %exists = call ptr @find_field(ptr %entries, ptr %label)
  %present = icmp ne ptr %exists, null
  br i1 %present, label %write, label %missing

write:
  %cell = call ptr @mkentry(ptr %label, ptr %value, ptr %entries)
  %r13 = call ptr @mkrecord(ptr %cell)
  ret ptr %r13

missing:
  call i32 @printf(ptr @fmt_s, ptr @msg_missing_field)
  call void @exit(i32 1)
  ret ptr null
}

define ptr @find_field(ptr %entries, ptr %label) {
  %is_null = icmp eq ptr %entries, null
  br i1 %is_null, label %not_found, label %check

check:
  %lab = call ptr @entry_label_ptr(ptr %entries)
  %hit = icmp eq ptr %lab, %label
  br i1 %hit, label %found, label %next

next:
  %n = call ptr @entry_next(ptr %entries)
  %r14 = call ptr @find_field(ptr %n, ptr %label)
  ret ptr %r14

found:
  %r15 = call ptr @entry_value(ptr %entries)
  ret ptr %r15

not_found:
  ret ptr null
}

define ptr @select_field(ptr %label, ptr %record) {
  %entries = call ptr @record_entries(ptr %record)
  %value = call ptr @find_field(ptr %entries, ptr %label)
  %found = icmp ne ptr %value, null
  br i1 %found, label %ok, label %fail

ok:
  ret ptr %value

fail:
  call i32 @printf(ptr @fmt_s, ptr @msg_missing_field)
  call void @exit(i32 1)
  ret ptr null
}

define ptr @cons_onto(ptr %item, ptr %list) {
  %l = call ptr @as_list(ptr %list)
  %r16 = call ptr @mkcons(ptr %item, ptr %l)
  ret ptr %r16
}

define ptr @match_case(ptr %wanted, ptr %branch, ptr %otherwise, ptr %subject) {
  %tag = call i64 @tag_of(ptr %subject)
  %is_tagged = icmp eq i64 %tag, 4
  br i1 %is_tagged, label %compare, label %fallback

compare:
  %name = call ptr @field_d(ptr %subject)
  %same = icmp eq ptr %name, %wanted
  br i1 %same, label %take_branch, label %take_other

take_branch:
  %payload = call ptr @field_b(ptr %subject)
  %r17 = call ptr @apply(ptr %branch, ptr %payload)
  ret ptr %r17

take_other:
  %r18 = call ptr @apply(ptr %otherwise, ptr %subject)
  ret ptr %r18

fallback:
  %r19 = call ptr @apply(ptr %otherwise, ptr %subject)
  ret ptr %r19
}

define ptr @apply(ptr %func, ptr %arg) {
  %tag = call i64 @tag_of(ptr %func)
  %is_closure = icmp eq i64 %tag, 5
  br i1 %is_closure, label %closure, label %partial

closure:
  %f = call ptr @field_b(ptr %func)
  %env = call ptr @field_c(ptr %func)
  %param = call ptr @field_d(ptr %func)
  %pcell = call ptr @mkentry(ptr %param, ptr %arg, ptr %env)
  %r = call ptr %f(ptr %arg, ptr %pcell)
  ret ptr %r

partial:
  %is_partial = icmp eq i64 %tag, 6
  br i1 %is_partial, label %take, label %is_tagpartial

is_tagpartial:
  %is_tp = icmp eq i64 %tag, 10
  br i1 %is_tp, label %take, label %not_function

take:
  %fn = call ptr @field_b(ptr %func)
  %captured = call ptr @field_c(ptr %func)
  %name = call ptr @field_d(ptr %func)
  %remaining = call i64 @field_a(ptr %func)
  %needs_more = icmp ugt i64 %remaining, 1
  br i1 %needs_more, label %capture, label %invoke

capture:
  %cell = call ptr @mkentry(ptr null, ptr %arg, ptr %captured)
  %less = sub i64 %remaining, 1
  %r20 = call ptr @mkpartial(ptr %fn, ptr %cell, ptr %name, i64 %less)
  ret ptr %r20

invoke:
  %r2 = call ptr %fn(ptr %arg, ptr %captured)
  ret ptr %r2

not_function:
  call i32 @printf(ptr @fmt_s, ptr @msg_not_function)
  call void @exit(i32 1)
  ret ptr null
}

;; Perform and Handle are not emitted. See RESULTS.md: unwinding gives escape,
;; not a resumable continuation, which is what Perform/Handle mean.
define ptr @trap_unsupported() {
  call i32 @printf(ptr @fmt_s, ptr @msg_unsupported)
  call void @exit(i32 1)
  ret ptr null
}

define void @no_match() {
  call i32 @printf(ptr @fmt_s, ptr @msg_no_match)
  call void @exit(i32 1)
  ret void
}

define void @print(ptr %v) {
  %tag = call i64 @tag_of(ptr %v)
  %is_int = icmp eq i64 %tag, 0
  br i1 %is_int, label %p_int, label %p_test_string

p_int:
  %n = call i64 @field_a(ptr %v)
  call i32 @printf(ptr @fmt_int, i64 %n)
  ret void

p_test_string:
  %is_string = icmp eq i64 %tag, 1
  br i1 %is_string, label %p_string, label %p_test_binary

p_string:
  %ptr = call ptr @field_b(ptr %v)
  %len = call i64 @field_a(ptr %v)
  call void @print_escaped(ptr %ptr, i64 %len)
  ret void

p_test_binary:
  %is_binary = icmp eq i64 %tag, 2
  br i1 %is_binary, label %p_binary, label %p_test_cons

p_binary:
  %bp = call ptr @field_b(ptr %v)
  %bl = call i64 @field_a(ptr %v)
  call i32 @printf(ptr @fmt_quoted, i64 %bl, ptr %bp)
  ret void

p_test_cons:
  %is_cons = icmp eq i64 %tag, 3
  br i1 %is_cons, label %p_list, label %p_test_tagged

p_list:
  call i32 @printf(ptr @fmt_s, ptr @fmt_bracket)
  call void @print_items(ptr %v)
  call i32 @printf(ptr @fmt_s, ptr @fmt_bracket_close)
  ret void

p_test_tagged:
  %is_tagged = icmp eq i64 %tag, 4
  br i1 %is_tagged, label %p_tagged, label %p_test_closure

p_tagged:
  %label = call ptr @field_d(ptr %v)
  %label_len = call i64 @strlen(ptr %label)
  call i32 @printf(ptr @fmt_plain, i64 %label_len, ptr %label)
  call i32 @putchar(i32 40)
  %payload = call ptr @field_b(ptr %v)
  call void @print(ptr %payload)
  call i32 @putchar(i32 41)
  ret void

p_test_closure:
  %is_closure = icmp eq i64 %tag, 5
  br i1 %is_closure, label %p_closure, label %p_test_tagpartial_check

p_closure:
  %name = call ptr @field_d(ptr %v)
  %name_len = call i64 @strlen(ptr %name)
  call i32 @printf(ptr @fmt_s, ptr @fmt_fn)
  call i32 @printf(ptr @fmt_plain, i64 %name_len, ptr %name)
  call i32 @printf(ptr @fmt_s, ptr @fmt_fn_end)
  ret void

p_test_tagpartial_check:
  %is_tp2 = icmp eq i64 %tag, 10
  br i1 %is_tp2, label %p_tagpartial, label %p_test_partial

p_test_partial:
  %is_partial = icmp eq i64 %tag, 6
  br i1 %is_partial, label %p_partial, label %p_test_record

p_partial:
  call i32 @printf(ptr @fmt_s, ptr @fmt_partial)
  %kind = call ptr @field_d(ptr %v)
  %kind_len = call i64 @strlen(ptr %kind)
  call i32 @printf(ptr @fmt_plain, i64 %kind_len, ptr %kind)
  %captured = call ptr @field_c(ptr %v)
  call void @print_captured(ptr %captured)
  call i32 @putchar(i32 41)
  ret void

p_tagpartial:
  %l = call ptr @field_d(ptr %v)
  %ll = call i64 @strlen(ptr %l)
  call i32 @printf(ptr @fmt_plain, i64 %ll, ptr %l)
  ret void

p_test_record:
  %is_record = icmp eq i64 %tag, 8
  br i1 %is_record, label %p_record, label %p_test_vacant

p_test_vacant:
  %is_vacant = icmp eq i64 %tag, 7
  br i1 %is_vacant, label %p_vacant, label %p_tail

p_vacant:
  call i32 @printf(ptr @fmt_s, ptr @msg_todo)
  ret void

p_record:
  call i32 @printf(ptr @fmt_s, ptr @fmt_brace)
  %e = call ptr @field_b(ptr %v)
  call void @print_record(ptr %e)
  call i32 @printf(ptr @fmt_s, ptr @fmt_close)
  ret void

p_tail:
  call i32 @printf(ptr @fmt_s, ptr @fmt_bracket)
  call i32 @printf(ptr @fmt_s, ptr @fmt_bracket_close)
  ret void
}

;; The interpreter prints strings with C-style escapes. LLVM has no equivalent,
;; so the escaping is written here byte by byte.
define void @print_escaped(ptr %p, i64 %n) {
  call i32 @putchar(i32 34)
  call void @escape_loop(ptr %p, i64 0, i64 %n)
  call i32 @putchar(i32 34)
  ret void
}

define void @escape_loop(ptr %p, i64 %i, i64 %n) {
  %done = icmp eq i64 %i, %n
  br i1 %done, label %e_end, label %e_body

e_body:
  %slot = getelementptr i8, ptr %p, i64 %i
  %b = load i8, ptr %slot
  %is_quote = icmp eq i8 %b, 34
  br i1 %is_quote, label %e_quote, label %e_test_backslash

e_quote:
  call i32 @putchar(i32 92)
  call i32 @putchar(i32 34)
  br label %e_next

e_test_backslash:
  %is_backslash = icmp eq i8 %b, 92
  br i1 %is_backslash, label %e_backslash, label %e_test_newline

e_backslash:
  call i32 @putchar(i32 92)
  call i32 @putchar(i32 92)
  br label %e_next

e_test_newline:
  %is_newline = icmp eq i8 %b, 10
  br i1 %is_newline, label %e_newline, label %e_test_cr

e_newline:
  call i32 @putchar(i32 92)
  call i32 @putchar(i32 110)
  br label %e_next

e_test_cr:
  %is_cr = icmp eq i8 %b, 13
  br i1 %is_cr, label %e_cr, label %e_plain

e_cr:
  call i32 @putchar(i32 92)
  call i32 @putchar(i32 114)
  br label %e_next

e_plain:
  %c = zext i8 %b to i32
  call i32 @putchar(i32 %c)
  br label %e_next

e_next:
  %i2 = add i64 %i, 1
  call void @escape_loop(ptr %p, i64 %i2, i64 %n)
  ret void

e_end:
  ret void
}

define void @print_items(ptr %v) {
  %head = call ptr @field_b(ptr %v)
  call void @print(ptr %head)
  %tail = call ptr @field_c(ptr %v)
  %tail_tag = call i64 @tag_of(ptr %tail)
  %is_empty = icmp eq i64 %tail_tag, 9
  br i1 %is_empty, label %i_end, label %i_more

i_more:
  call i32 @printf(ptr @fmt_s, ptr @fmt_comma)
  call void @print_items(ptr %tail)
  ret void

i_end:
  ret void
}

define void @print_record(ptr %e) {
  %is_null = icmp eq ptr %e, null
  br i1 %is_null, label %r_end, label %r_item

r_item:
  %lab = call ptr @entry_label_ptr(ptr %e)
  %lab_len = call i64 @strlen(ptr %lab)
  call i32 @printf(ptr @fmt_plain, i64 %lab_len, ptr %lab)
  call i32 @printf(ptr @fmt_s, ptr @fmt_arrow)
  %value = call ptr @entry_value(ptr %e)
  call void @print(ptr %value)
  %next = call ptr @entry_next(ptr %e)
  %has_next = icmp ne ptr %next, null
  br i1 %has_next, label %r_more, label %r_end

r_more:
  call i32 @printf(ptr @fmt_s, ptr @fmt_comma)
  call void @print_record(ptr %next)
  ret void

r_end:
  ret void
}

define void @print_captured(ptr %e) {
  %is_null = icmp eq ptr %e, null
  br i1 %is_null, label %c_end, label %c_item

c_item:
  %next = call ptr @entry_next(ptr %e)
  call void @print_captured(ptr %next)
  call i32 @printf(ptr @fmt_s, ptr @fmt_comma)
  %value = call ptr @entry_value(ptr %e)
  call void @print(ptr %value)
  ret void

c_end:
  ret void
}

;; Builtins. Each takes the newest argument and the chain of arguments captured
;; so far, newest first.

define ptr @b_int_add(ptr %y, ptr %cap) {
  %x = call ptr @entry_value(ptr %cap)
  %a = call i64 @number(ptr %x)
  %b = call i64 @number(ptr %y)
  %sum = add i64 %a, %b
  %r21 = call ptr @mkint(i64 %sum)
  ret ptr %r21
}

define ptr @b_int_subtract(ptr %y, ptr %cap) {
  %x = call ptr @entry_value(ptr %cap)
  %a = call i64 @number(ptr %x)
  %b = call i64 @number(ptr %y)
  %diff = sub i64 %a, %b
  %r22 = call ptr @mkint(i64 %diff)
  ret ptr %r22
}

define ptr @b_int_multiply(ptr %y, ptr %cap) {
  %x = call ptr @entry_value(ptr %cap)
  %a = call i64 @number(ptr %x)
  %b = call i64 @number(ptr %y)
  %prod = mul i64 %a, %b
  %r23 = call ptr @mkint(i64 %prod)
  ret ptr %r23
}

define ptr @b_int_divide(ptr %y, ptr %cap) {
  %x = call ptr @entry_value(ptr %cap)
  %a = call i64 @number(ptr %x)
  %b = call i64 @number(ptr %y)
  %zero = icmp eq i64 %b, 0
  br i1 %zero, label %div_zero, label %divide

div_zero:
  %r24 = call ptr @mktagged(ptr @label_error, ptr @empty_record)
  ret ptr %r24

divide:
  %q = sdiv i64 %a, %b
  %rem = srem i64 %a, %b
  %has_remainder = icmp ne i64 %rem, 0
  %negative_a = icmp slt i64 %a, 0
  %negative_b = icmp slt i64 %b, 0
  %opposite = xor i1 %negative_a, %negative_b
  %needs_floor = and i1 %has_remainder, %opposite
  br i1 %needs_floor, label %floor, label %finish

floor:
  %floored = sub i64 %q, 1
  %fl = call ptr @mkint(i64 %floored)
  %r25 = call ptr @mktagged(ptr @label_ok, ptr %fl)
  ret ptr %r25

finish:
  %okv = call ptr @mkint(i64 %q)
  %r26 = call ptr @mktagged(ptr @label_ok, ptr %okv)
  ret ptr %r26
}

define ptr @b_int_absolute(ptr %y, ptr %cap) {
  %a = call i64 @number(ptr %y)
  %neg = icmp slt i64 %a, 0
  br i1 %neg, label %abs_neg, label %abs_pos

abs_neg:
  %negated = sub i64 0, %a
  %r27 = call ptr @mkint(i64 %negated)
  ret ptr %r27

abs_pos:
  %r28 = call ptr @mkint(i64 %a)
  ret ptr %r28
}

define ptr @b_int_compare(ptr %y, ptr %cap) {
  %x = call ptr @entry_value(ptr %cap)
  %a = call i64 @number(ptr %x)
  %b = call i64 @number(ptr %y)
  %lt = icmp slt i64 %a, %b
  br i1 %lt, label %is_lt, label %not_lt

not_lt:
  %gt = icmp sgt i64 %a, %b
  br i1 %gt, label %is_gt, label %is_eq

is_eq:
  %r29 = call ptr @mktagged(ptr @label_eq, ptr @empty_record)
  ret ptr %r29

is_lt:
  %r30 = call ptr @mktagged(ptr @label_lt, ptr @empty_record)
  ret ptr %r30

is_gt:
  %r31 = call ptr @mktagged(ptr @label_gt, ptr @empty_record)
  ret ptr %r31
}

define ptr @b_int_to_string(ptr %y, ptr %cap) {
  %a = call i64 @number(ptr %y)
  %buf = call ptr @malloc(i64 24)
  %n = call i64 @snprintf(ptr %buf, i64 24, ptr @fmt_int, i64 %a)
  %r32 = call ptr @mkstring(ptr %buf, i64 %n)
  ret ptr %r32
}

define ptr @b_string_length(ptr %y, ptr %cap) {
  %n = call i64 @field_a(ptr %y)
  %r33 = call ptr @mkint(i64 %n)
  ret ptr %r33
}

define ptr @b_string_append(ptr %y, ptr %cap) {
  %x = call ptr @entry_value(ptr %cap)
  %pa = call ptr @field_b(ptr %x)
  %na = call i64 @field_a(ptr %x)
  %pb = call ptr @field_b(ptr %y)
  %nb = call i64 @field_a(ptr %y)
  %total = add i64 %na, %nb
  %out = call ptr @malloc(i64 %total)
  call i64 @memcpy(ptr %out, ptr %pa, i64 %na)
  %offset = getelementptr i8, ptr %out, i64 %na
  call i64 @memcpy(ptr %offset, ptr %pb, i64 %nb)
  %r34 = call ptr @mkstring(ptr %out, i64 %total)
  ret ptr %r34
}

define ptr @b_list_pop(ptr %list, ptr %cap) {
  %tag = call i64 @tag_of(ptr %list)
  %is_cons = icmp eq i64 %tag, 3
  br i1 %is_cons, label %pop_head, label %pop_none

pop_head:
  %head = call ptr @field_b(ptr %list)
  %tail = call ptr @field_c(ptr %list)
  %e2 = call ptr @mkentry(ptr @label_tail, ptr %tail, ptr null)
  %e1 = call ptr @mkentry(ptr @label_head, ptr %head, ptr %e2)
  %rec = call ptr @mkrecord(ptr %e1)
  %r35 = call ptr @mktagged(ptr @label_ok, ptr %rec)
  ret ptr %r35

pop_none:
  %r36 = call ptr @mktagged(ptr @label_error, ptr @empty_record)
  ret ptr %r36
}

define ptr @b_equal(ptr %y, ptr %cap) {
  %x = call ptr @entry_value(ptr %cap)
  %eq = call i1 @struct_equal(ptr %x, ptr %y)
  br i1 %eq, label %eq_true, label %eq_false

eq_true:
  %r37 = call ptr @mktagged(ptr @label_true, ptr @empty_record)
  ret ptr %r37

eq_false:
  %r38 = call ptr @mktagged(ptr @label_false, ptr @empty_record)
  ret ptr %r38
}

define i1 @struct_equal(ptr %a, ptr %b) {
  %ta = call i64 @tag_of(ptr %a)
  %tb = call i64 @tag_of(ptr %b)
  %same_tag = icmp eq i64 %ta, %tb
  br i1 %same_tag, label %compare, label %different

compare:
  %ia = call i64 @field_a(ptr %a)
  %ib = call i64 @field_a(ptr %b)
  %equal_head = icmp eq i64 %ia, %ib
  %is_cons = icmp eq i64 %ta, 3
  br i1 %is_cons, label %compare_tail, label %decide

compare_tail:
  %sa = call ptr @field_c(ptr %a)
  %sb = call ptr @field_c(ptr %b)
  %tail_eq = call i1 @struct_equal(ptr %sa, ptr %sb)
  %both = and i1 %equal_head, %tail_eq
  br i1 %both, label %decide, label %different

decide:
  ret i1 %equal_head

different:
  ret i1 0
}

define ptr @b_list_fold(ptr %func, ptr %cap) {
  %state = call ptr @entry_value(ptr %cap)
  %rest = call ptr @entry_next(ptr %cap)
  %list = call ptr @entry_value(ptr %rest)
  %r39 = call ptr @fold_loop(ptr %list, ptr %state, ptr %func)
  ret ptr %r39
}

define ptr @fold_loop(ptr %list, ptr %state, ptr %func) {
  %tag = call i64 @tag_of(ptr %list)
  %is_cons = icmp eq i64 %tag, 3
  br i1 %is_cons, label %fold_step, label %fold_done

fold_step:
  %head = call ptr @field_b(ptr %list)
  %tail = call ptr @field_c(ptr %list)
  %applied = call ptr @apply(ptr %func, ptr %head)
  %acc = call ptr @apply(ptr %applied, ptr %state)
  %r40 = call ptr @fold_loop(ptr %tail, ptr %acc, ptr %func)
  ret ptr %r40

fold_done:
  ret ptr %state
}
