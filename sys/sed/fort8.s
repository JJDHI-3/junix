" fort8.s -- junix
" phase 2: real expression parsing.  Tokens within a statement are
" fed through a shunting-yard operator-precedence scheme (a value
" stack and an operator stack, both fixed-depth arrays) instead of
" the old strict left-to-right fold, so * and / now bind tighter
" than + and -, and ( ) nest arbitrarily.  A '-' token seen where a
" value is expected (start of an expression, right after '(', or
" right after another operator) is recognized as unary and turned
" into "0 - operand" by pushing a synthetic zero constant first.

. = 4096

start:
read_tok:
       lac d0
       sys read; token; 1
       spa
       jmp flush_and_exit
       sna
       jmp flush_and_exit

       lac token
       sad tok_label
       jmp hlabel
       lac token
       sad tok_num
       jmp got_value
       lac token
       sad tok_var
       jmp got_value
       lac token
       sad tok_op
       jmp hop
       lac token
       sad tok_eol
       jmp parse_end
       lac token
       sad tok_if
       jmp hif
       lac token
       sad tok_goto
       jmp hgoto
       lac token
       sad tok_do
       jmp hdo
       jmp read_tok             " tok_eof: handled above via the short read "

" --- hlabel: a statement number at the head of a line.  Pass
"     it straight through as an ir_label record so fort9 can define
"     an assembler label there for GOTO/IF targets to reach.
hlabel:
       lac d0
       sys read; payload; 1
       lac d1
       sys write; ir_label; 1
       lac payload
       sys write; payload; 1
       dac curlabel

" --- close every DO loop on the stack whose label is this one -
"     ordinarily just the top entry, but nested loops that share a
"     single terminal label (legal in Fortran, e.g. two nested DOs
"     both ending at the same CONTINUE) close together, from the
"     innermost outward, which is exactly the stack's top-down
"     order since DO loops nest properly.
hlchkdo:
       lac dotop
       sza
       jmp hlchktop
       jmp read_tok
hlchktop:
       lac dotop
       tad m1
       dac doidx_tmp
       lac pdostklb
       tad doidx_tmp
       dac doptr
       lac curlabel
       sad doptr i
       jmp hl_close_one
       jmp read_tok
hl_close_one:
       lac pdostksi
       tad doidx_tmp
       dac doptr
       lac doptr i
       dac closesite

       lac d1
       sys write; ir_doend; 1
       lac closesite
       sys write; closesite; 1

       lac doidx_tmp
       dac dotop
       jmp hlchkdo

" --- hgoto: GOTO is always followed by a bare statement
"     number (never an expression), read directly rather than
"     through the value stack.
hgoto:
       lac d0
       sys read; token; 1
       lac d0
       sys read; payload; 1
       lac d1
       sys write; ir_goto; 1
       lac payload
       sys write; payload; 1
       jmp read_tok

" --- hif: only arithmetic IF is implemented so far - "IF
"     (expr) L1,L2,L3", branching to L1/L2/L3 as expr is
"     negative/zero/positive.  Setting in_if lets hrparen
"     notice when the controlling expression's parenthesis has
"     just closed at the top level, and switch to reading the
"     three-label list instead of continuing as an expression.
"     Logical IF ("IF (expr) statement") is not yet implemented -
"     see BUGS in fort8.1.
hif:
       lac d1
       dac in_if
       jmp read_tok

" --- read_iflabels: called once IF's controlling expression is
"     fully reduced and its closing paren consumed.  Reads the
"     three comma-separated statement numbers and emits an
"     ir_arif record, then resets statement state.
read_iflabels:
       jms vpop
       lac pop_kind
       dac if_ekind
       lac pop_val
       dac if_eval

       lac d0
       sys read; token; 1
       lac d0
       sys read; payload; 1
       lac payload
       dac if_l1

       lac d0
       sys read; token; 1       " comma "
       lac d0
       sys read; opdata; 1

       lac d0
       sys read; token; 1
       lac d0
       sys read; payload; 1
       lac payload
       dac if_l2

       lac d0
       sys read; token; 1       " comma "
       lac d0
       sys read; opdata; 1

       lac d0
       sys read; token; 1
       lac d0
       sys read; payload; 1
       lac payload
       dac if_l3

       lac d1
       sys write; ir_arif; 1
       lac if_ekind
       sys write; if_ekind; 1
       lac if_eval
       sys write; if_eval; 1
       lac if_l1
       sys write; if_l1; 1
       lac if_l2
       sys write; if_l2; 1
       lac if_l3
       sys write; if_l3; 1

       dzm vtop
       dzm otop
       dzm next_temp
       dzm in_if
       jmp read_tok

got_value:
       lac d0
       sys read; payload; 1

       lac token
       sad tok_num
       jmp gv_const
       jmp gv_var
gv_const:
       dzm push_kind
       jmp gv_have
gv_var:
       lac d1
       dac push_kind
gv_have:
       lac payload
       dac push_val
       jms vpush
       dzm expect_value
       jmp read_tok

" --- hop: dispatch on the operator character. "
hop:
       lac d0
       sys read; opdata; 1
       lac opdata
       lrss 9
       and o177
       dac opchar

       lac opchar
       sad ochar_comma
       jmp hcomma
       lac opchar
       sad ochar_equals
       jmp do_assign
       lac opchar
       sad ochar_lparen
       jmp hlparen
       lac opchar
       sad ochar_rparen
       jmp hrparen
       jmp hregop

" --- hcomma: only meaningful while do_state!=0 (parsing a DO
"     statement's M1,M2[,M3] bound list); reduces whatever
"     expression has been accumulated, stashes it as the bound
"     do_state names, and advances to the next bound.  A comma
"     outside a DO's bound list is not otherwise used by this
"     grammar and is silently ignored (no error recovery, as
"     elsewhere in this compiler).
hcomma:
       lac do_state
       sza
       jmp hc_do_reduce
       jmp read_tok
hc_do_reduce:
hcrdloop:
       lac otop
       sza
       jmp hcreduce
       jmp hcstore
hcreduce:
       jms reduce_top
       jmp hcrdloop
hcstore:
       jms vpop
       lac do_state
       sad d1
       jmp hcstorm1
       jmp hcstorm2
hcstorm1:
       lac pop_kind
       dac do_m1kind
       lac pop_val
       dac do_m1val
       lac d2
       dac do_state
       jmp hc_reset
hcstorm2:
       lac pop_kind
       dac do_m2kind
       lac pop_val
       dac do_m2val
       lac d3
       dac do_state
hc_reset:
       dzm vtop
       dzm otop
       lac d1
       dac expect_value
       jmp read_tok

" --- hdo: "DO L I = M1 , M2 [ , M3 ]".  L (the loop-closing
"     statement number) and I (the loop variable) are read
"     directly, bypassing the expression machinery, since neither
"     is ever itself an expression.  M1/M2/M3 are then parsed as
"     ordinary expressions via the normal token loop, with
"     do_state telling hcomma/parse_end which bound is being
"     collected; parse_end's do_state check (see there) finishes
"     the statement once M3 (or its default of 1) is known, emits
"     ir_dostart, and pushes (L, this loop's site number) onto the
"     DO stack so a later matching statement label closes it.
hdo:
       lac d0
       sys read; token; 1       " expect tok_num: closing label L "
       lac d0
       sys read; payload; 1
       lac payload
       dac do_label

       lac d0
       sys read; token; 1       " expect tok_var: loop variable I "
       lac d0
       sys read; payload; 1
       dac do_ival
       lac d1
       dac do_ikind

       lac d0
       sys read; token; 1       " expect tok_op '=' "
       lac d0
       sys read; opdata; 1

       lac d1
       dac do_state
       dzm vtop
       dzm otop
       lac d1
       dac expect_value
       jmp read_tok

do_assign:
       jms vpop
       lac pop_kind
       dac assign_kind
       lac pop_val
       dac assignv
       lac d1
       dac assignvd
       dzm vtop
       dzm otop
       lac d1
       dac expect_value
       jmp read_tok

hlparen:
       lac ochar_lparen
       dac push_char
       jms opush
       lac d1
       dac expect_value
       jmp read_tok

hrparen:
rp_loop:
       lac otop
       sza
       jmp rpcheck
       jmp rp_finish
rpcheck:
       jms opeek
       lac peek_char
       sad ochar_lparen
       jmp rp_pop_lparen
       jmp rp_reduce
rp_reduce:
       jms reduce_top
       jmp rp_loop
rp_pop_lparen:
       jms opop
       lac in_if
       sza
       jmp rpchkif
       jmp rp_finish
rpchkif:
       lac otop
       sza
       jmp rp_finish
       jmp read_iflabels
rp_finish:
       dzm expect_value
       jmp read_tok

" --- hregop: +, -, *, /.  A leading (unary) '-' is
"     turned into a synthetic "0 -" first; then normal precedence
"     climbing: pop-and-reduce while the operator on top of the
"     stack binds at least as tightly as this one (left assoc),
"     stopping at an open paren or an empty stack, then push.
hregop:
       lac opchar
       sad ochar_minus
       jmp hrouchk
       jmp hro_main
hrouchk:
       lac expect_value
       sza
       jmp hro_dounary
       jmp hro_main
hro_dounary:
       dzm push_kind
       dzm push_val
       jms vpush
       dzm expect_value
hro_main:
hro_loop:
       lac otop
       sza
       jmp hrolchk
       jmp hro_push
hrolchk:
       jms opeek
       lac peek_char
       sad ochar_lparen
       jmp hro_push
       jmp hropchk
hropchk:
       lac peek_char
       dac prec_char
       jms precedence
       dac prec_top
       lac opchar
       dac prec_char
       jms precedence
       dac prec_cur
       lac prec_cur
       cma
       tad d1
       tad prec_top
       sma
       jmp hro_reduce
       jmp hro_push
hro_reduce:
       jms reduce_top
       jmp hro_loop
hro_push:
       lac opchar
       dac push_char
       jms opush
       lac d1
       dac expect_value
       jmp read_tok

" --- reduce_top: pop one operator and its two operands, emit an
"     O record, push the resulting temp back onto the value stack.
reduce_top: 0
       jms opop
       lac pop_char
       dac reduce_op
       jms vpop
       lac pop_kind
       dac rk
       lac pop_val
       dac rv
       jms vpop
       lac pop_kind
       dac lk
       lac pop_val
       dac lv

       lac d1
       sys write; ir_op; 1
       lac reduce_op
       sys write; reduce_op; 1
       lac lk
       sys write; lk; 1
       lac lv
       sys write; lv; 1
       lac rk
       sys write; rk; 1
       lac rv
       sys write; rv; 1
       lac d2
       sys write; d2; 1
       lac next_temp
       sys write; next_temp; 1

       lac d2
       dac push_kind
       lac next_temp
       dac push_val
       jms vpush
       lac next_temp
       tad d1
       dac next_temp
       jmp reduce_top i

" --- precedence: '+'/'-' -> 1, '*'/'/' -> 2, anything else -> 0.
precedence: 0
       lac prec_char
       sad ochar_plus
       jmp prec_low
       lac prec_char
       sad ochar_minus
       jmp prec_low
       lac prec_char
       sad ochar_star
       jmp prec_high
       lac prec_char
       sad ochar_slash
       jmp prec_high
       lac d0
       jmp precedence i
prec_low:
       lac d1
       jmp precedence i
prec_high:
       lac d2
       jmp precedence i

" --- vpush/vpop: the (kind,val) value stack. "
vpush: 0
       lac pvskind
       tad vtop
       dac vptr
       lac push_kind
       dac vptr i
       lac pvsval
       tad vtop
       dac vptr
       lac push_val
       dac vptr i
       lac vtop
       tad d1
       dac vtop
       jmp vpush i

vpop: 0
       lac vtop
       tad m1
       dac vtop
       lac pvskind
       tad vtop
       dac vptr
       lac vptr i
       dac pop_kind
       lac pvsval
       tad vtop
       dac vptr
       lac vptr i
       dac pop_val
       jmp vpop i

" --- opush/opop/opeek: the operator-character stack. "
opush: 0
       lac p_ostack
       tad otop
       dac optr
       lac push_char
       dac optr i
       lac otop
       tad d1
       dac otop
       jmp opush i

opop: 0
       lac otop
       tad m1
       dac otop
       lac p_ostack
       tad otop
       dac optr
       lac optr i
       dac pop_char
       jmp opop i

opeek: 0
       lac otop
       tad m1
       dac opidx_tmp
       lac p_ostack
       tad opidx_tmp
       dac optr
       lac optr i
       dac peek_char
       jmp opeek i

" --- parse_end / flush_and_exit: reduce whatever is left on the
"     operator stack, then (if this statement had an assignment)
"     store the single value left on the value stack.
parse_end:
       lac do_state
       sza
       jmp pe_do_finish
       jmp perloop

" --- pe_do_finish: EOL while collecting a DO's bound list.  If
"     something was accumulated since the last comma, that's M3;
"     if the value stack is empty, M3 was omitted and defaults to
"     1, per the language standard.
pe_do_finish:
pedorlp:
       lac otop
       sza
       jmp pedored
       jmp pe_do_store
pedored:
       jms reduce_top
       jmp pedorlp
pe_do_store:
       lac vtop
       sza
       jmp pe_do_havem3
       jmp pe_do_defaultm3
pe_do_havem3:
       jms vpop
       lac pop_kind
       dac do_m3kind
       lac pop_val
       dac do_m3val
       jmp pe_do_emit
pe_do_defaultm3:
       dzm do_m3kind
       lac d1
       dac do_m3val
pe_do_emit:
       lac d1
       sys write; ir_dostart; 1
       lac dosite_count
       sys write; dosite_count; 1
       lac do_ikind
       sys write; do_ikind; 1
       lac do_ival
       sys write; do_ival; 1
       lac do_m1kind
       sys write; do_m1kind; 1
       lac do_m1val
       sys write; do_m1val; 1
       lac do_m2kind
       sys write; do_m2kind; 1
       lac do_m2val
       sys write; do_m2val; 1
       lac do_m3kind
       sys write; do_m3kind; 1
       lac do_m3val
       sys write; do_m3val; 1

       lac pdostklb
       tad dotop
       dac doptr
       lac do_label
       dac doptr i
       lac pdostksi
       tad dotop
       dac doptr
       lac dosite_count
       dac doptr i
       lac dotop
       tad d1
       dac dotop

       isz dosite_count
       dzm do_state
       dzm vtop
       dzm otop
       lac d1
       dac expect_value
       jmp read_tok

perloop:
       lac otop
       sza
       jmp pereduc
       jmp pe_finish
pereduc:
       jms reduce_top
       jmp perloop
pe_finish:
       lac assignvd
       sza
       jms do_store
       dzm vtop
       dzm otop
       dzm assign_kind
       dzm assignv
       dzm assignvd
       dzm next_temp
       lac d1
       dac expect_value
       jmp read_tok

do_store: 0
       jms vpop
       lac d1
       sys write; ir_store; 1
       lac assign_kind
       sys write; assign_kind; 1
       lac assignv
       sys write; assignv; 1
       lac pop_kind
       sys write; pop_kind; 1
       lac pop_val
       sys write; pop_val; 1
       jmp do_store i

flush_and_exit:
fxrloop:
       lac otop
       sza
       jmp fxreduc
       jmp fx_finish
fxreduc:
       jms reduce_top
       jmp fxrloop
fx_finish:
       lac assignvd
       sza
       jms do_store
       sys exit

" Data Section
d0: 0
d1: 1
d2: 2
d3: 3
m1: -1
o177: 0177

ochar_plus:   053
ochar_minus:  055
ochar_star:   052
ochar_slash:  057
ochar_equals: 075
ochar_lparen: 050
ochar_rparen: 051
ochar_comma:  054

token: 0
payload: 0
opdata: 0
opchar: 0

" value stack: (kind,val) pairs, depth 16.
vstkmax: 020
vstack_kind: .=.+020
vstack_val:  .=.+020
pvskind: vstack_kind
pvsval:  vstack_val
vtop: 0
vptr: 0
push_kind: 0
push_val: 0
pop_kind: 0
pop_val: 0

" operator stack: operator characters, depth 16.
ostkmax: 020
ostack: .=.+020
p_ostack: ostack
otop: 0
optr: 0
opidx_tmp: 0
push_char: 0
pop_char: 0
peek_char: 0

expect_value: 1
prec_char: 0
prec_top: 0
prec_cur: 0

reduce_op: 0
lk: 0
lv: 0
rk: 0
rv: 0

accum_kind: 0
accum_val: 0
assign_kind: 0
assignv: 0
assignvd: 0
next_temp: 0

" set by hif, cleared by read_iflabels; see hrparen.
in_if: 0
if_ekind: 0
if_eval: 0
if_l1: 0
if_l2: 0
if_l3: 0

" DO-statement parsing state: 0 = not in a DO's bound list, 1 =
" collecting M1, 2 = collecting M2, 3 = collecting M3.
do_state: 0
do_label: 0
do_ikind: 0
do_ival: 0
do_m1kind: 0
do_m1val: 0
do_m2kind: 0
do_m2val: 0
do_m3kind: 0
do_m3val: 0
dosite_count: 0

" the DO stack: one (label, site) pair per currently-open loop,
" nesting depth up to domax = 010 (8 decimal).
domax: 010
dostklbl: .=.+010
dostksit:  .=.+010
pdostklb: dostklbl
pdostksi:  dostksit
dotop: 0
doptr: 0
curlabel: 0
doidx_tmp: 0
closesite: 0

" Token tags - must match fort7.s exactly.
tok_num:   0116040               " 'N '
tok_var:   0126040               " 'V '
tok_op:    0120040               " 'P '
tok_eol:   0114040               " 'L '
tok_if:    0106040               " 'F '
tok_do:    0104040               " 'D ' "
tok_goto:  0107040               " 'G ' "
tok_label: 0123040               " 'S ' "

" IR tags for the stream this pass writes to fort9.
ir_op:      0117040             " 'O '
ir_store:   0123040             " 'S '
ir_label:   0102040              " 'B ' "
ir_goto:    0112040              " 'J ' "
ir_arif:    0101040              " 'A ' "
ir_dostart: 0104123              " 'DS' - two-char tag since 'D ' collides with tok_do (different streams, but keeping the letter-per-token-type scheme unambiguous is worth the second character here) "
ir_doend:   0104105              " 'DE' "
