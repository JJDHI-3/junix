" fort9.s -- junix
" phase 2 adds: '*' and '/' codegen.  Neither this machine's
" instruction set nor this assembler shows any hardware multiply
" or divide, so both are synthesized as a runtime loop in the
" GENERATED program: repeated addition for '*', repeated
" subtraction (quotient only, truncating) for '/'.  Both operands
" are reduced to sign-and-magnitude first by a single shared
" absneg subroutine (emitted once, called from every '*'/'/' site)
" so that negative operands are handled correctly without needing
" a fresh sign-handling block at each site - only the loop itself
" needs a pair of per-site labels, numbered by mulsite_count /
" divsite_count so they stay unique across the whole output file.

. = 4096

start:
       lac d1
       sys write; header; 5

read_ir:
       lac d0
       sys read; ir_cmd; 1
       spa
       jmp finish
       sna
       jmp finish

       lac ir_cmd
       sad ir_op
       jmp gen_op
       lac ir_cmd
       sad ir_store
       jmp gen_store
       lac ir_cmd
       sad ir_label
       jmp gen_label
       lac ir_cmd
       sad ir_goto
       jmp gen_goto
       lac ir_cmd
       sad ir_arif
       jmp gen_arif
       lac ir_cmd
       sad ir_dostart
       jmp gen_dostart
       lac ir_cmd
       sad ir_doend
       jmp gen_doend
       jmp read_ir

" --- ir_label: lbl_w.  Defines an assembler label "Lnnnn:" at this
"     point in the output, so GOTO/IF targets naming this Fortran
"     statement number resolve here.  Forward references (a GOTO
"     or IF appearing textually before the label it names) are not
"     fort9's concern - fort9 just emits the reference and the
"     definition as plain text wherever each occurs; resolving a
"     label used before it's defined is ordinary two-pass assembler
"     work, done downstream by as, exactly as it already is for
"     vN/tN/cN operands referenced before their own declarations
"     (which live in the footer, always emitted last).
gen_label:
       lac d0
       sys read; lbl_w; 1
       lac o114
       dac ddpfx
       lac lbl_w
       dac dd_val
       jms emit_decimal
       lac d1
       sys write; colonsp; 1
       lac d1
       sys write; nl; 1
       jmp read_ir

" --- ir_goto: lbl_w.  Unconditional jump to a statement number.
gen_goto:
       lac d0
       sys read; lbl_w; 1
       lac d1
       sys write; op_jmp; 2
       lac o114
       dac ddpfx
       lac lbl_w
       dac dd_val
       jms emit_decimal
       lac d1
       sys write; nl; 1
       jmp read_ir

" --- ir_arif: e_kind, e_val, l1, l2, l3 (arithmetic IF).  Loads
"     the controlling expression once, then three sign tests route
"     to L1 (expr<0), L2 (expr==0), or L3 (expr>0).  arifsite_count
"     numbers the one internal label this needs per site (to tell
"     "expr>=0, still need the zero/positive split" apart from the
"     negative case, which branches straight to L1 without needing
"     a label of its own).
gen_arif:
       lac d0
       sys read; if_ekind_w; 1
       lac d0
       sys read; if_eval_w; 1
       lac d0
       sys read; if_l1_w; 1
       lac d0
       sys read; if_l2_w; 1
       lac d0
       sys read; if_l3_w; 1

       lac d1
       sys write; op_lac; 2
       lac if_ekind_w
       dac opd_kind
       lac if_eval_w
       dac opd_val
       jms resolve_operand
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_sma; 2
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_jmp; 2
       lac o141
       dac ddpfx
       lac arifsite_count
       dac dd_val
       jms emit_decimal
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_jmp; 2
       lac o114
       dac ddpfx
       lac if_l1_w
       dac dd_val
       jms emit_decimal
       lac d1
       sys write; nl; 1

       lac o141
       dac ddpfx
       lac arifsite_count
       dac dd_val
       jms emit_decimal
       lac d1
       sys write; colonsp; 1
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_sza; 2
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_jmp; 2
       lac o114
       dac ddpfx
       lac if_l3_w
       dac dd_val
       jms emit_decimal
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_jmp; 2
       lac o114
       dac ddpfx
       lac if_l2_w
       dac dd_val
       jms emit_decimal
       lac d1
       sys write; nl; 1

       isz arifsite_count
       jmp read_ir

" --- ir_dostart: site, i_kind, i_val, m1_kind, m1_val, m2_kind,
"     m2_val, m3_kind, m3_val.  Sets I=M1, computes the trip count
"     TC = (M2-M1+M3)/M3 by reusing the exact signed-division
"     sequence gen_div uses (absneg + repeated subtraction, its own
"     internal labels distinguished as tv/tg/td-<site> so they
"     can't collide with an unrelated '/' operation's dv/dg/dd-
"     <divsite_count>), skips the loop entirely if TC<=0, otherwise
"     negates TC in place (ready for gen_doend's isz countdown) and
"     falls into the loop body at db<site>.  I/M3's operand
"     descriptors and the site number are pushed onto fort9's own
"     do9 stack so gen_doend - reached later, in matching LIFO
"     order per fort8's own DO stack - can regenerate the increment
"     without needing them repeated in the ir_doend record.
gen_dostart:
       lac d0
       sys read; do_site_w; 1
       lac d0
       sys read; do_ikind_w; 1
       lac d0
       sys read; do_ival_w; 1
       lac d0
       sys read; do_m1kind_w; 1
       lac d0
       sys read; do_m1val_w; 1
       lac d0
       sys read; do_m2kind_w; 1
       lac d0
       sys read; do_m2val_w; 1
       lac d0
       sys read; do_m3kind_w; 1
       lac d0
       sys read; do_m3val_w; 1

       " I = M1 "
       lac d1
       sys write; op_lac; 2
       lac do_m1kind_w
       dac opd_kind
       lac do_m1val_w
       dac opd_val
       jms resolve_operand
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_dac; 2
       lac do_ikind_w
       dac opd_kind
       lac do_ival_w
       dac opd_val
       jms resolve_operand
       lac d1
       sys write; nl; 1

       " mL = M2 - I   (I is still M1 here) "
       lac d1
       sys write; op_lac; 2
       lac do_m2kind_w
       dac opd_kind
       lac do_m2val_w
       dac opd_val
       jms resolve_operand
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_dac; 2
       lac d1
       sys write; ml_ref; 1
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_lac; 2
       lac do_ikind_w
       dac opd_kind
       lac do_ival_w
       dac opd_val
       jms resolve_operand
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_cma; 2
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_tad; 2
       lac d1
       sys write; k1ref; 1
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_tad; 2
       lac d1
       sys write; ml_ref; 1
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_dac; 2
       lac d1
       sys write; ml_ref; 1
       lac d1
       sys write; nl; 1

       " mL = mL + M3   (numerator = M2 - M1 + M3) "
       lac d1
       sys write; op_lac; 2
       lac d1
       sys write; ml_ref; 1
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_tad; 2
       lac do_m3kind_w
       dac opd_kind
       lac do_m3val_w
       dac opd_val
       jms resolve_operand
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_dac; 2
       lac d1
       sys write; ml_ref; 1
       lac d1
       sys write; nl; 1

       " mR = M3 (the denominator) "
       lac d1
       sys write; op_lac; 2
       lac do_m3kind_w
       dac opd_kind
       lac do_m3val_w
       dac opd_val
       jms resolve_operand
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_dac; 2
       lac d1
       sys write; mr_ref; 1
       lac d1
       sys write; nl; 1

       " signed divide mL/mR -> dquot (the trip count), same pattern
       "  as gen_div, with its own tv/tg/td-<site> labels. "
       lac d1
       sys write; op_dzm; 2
       lac d1
       sys write; mulneg_ref; 3
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_lac; 2
       lac d1
       sys write; ml_ref; 1
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_dac; 2
       lac d1
       sys write; mula_ref; 2
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_jms; 2
       lac d1
       sys write; absneg_ref; 3
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_lac; 2
       lac d1
       sys write; mula_ref; 2
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_dac; 2
       lac d1
       sys write; ml_ref; 1
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_lac; 2
       lac d1
       sys write; mr_ref; 1
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_dac; 2
       lac d1
       sys write; mula_ref; 2
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_jms; 2
       lac d1
       sys write; absneg_ref; 3
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_lac; 2
       lac d1
       sys write; mula_ref; 2
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_dac; 2
       lac d1
       sys write; mr_ref; 1
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_lac; 2
       lac d1
       sys write; mr_ref; 1
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_cma; 2
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_tad; 2
       lac d1
       sys write; k1ref; 1
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_dac; 2
       lac d1
       sys write; dnegr_ref; 3
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_dzm; 2
       lac d1
       sys write; dquot_ref; 3
       lac d1
       sys write; nl; 1

       lac o164
       dac ddpfx
       lac do_site_w
       dac dd_val
       jms emit_decimal
       lac o166
       jms emit_char
       lac d1
       sys write; colonsp; 1
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_lac; 2
       lac d1
       sys write; ml_ref; 1
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_tad; 2
       lac d1
       sys write; dnegr_ref; 3
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_sma; 2
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_jmp; 2
       lac o164
       dac ddpfx
       lac do_site_w
       dac dd_val
       jms emit_decimal
       lac o147
       jms emit_char
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_jmp; 2
       lac o164
       dac ddpfx
       lac do_site_w
       dac dd_val
       jms emit_decimal
       lac o144
       jms emit_char
       lac d1
       sys write; nl; 1

       lac o164
       dac ddpfx
       lac do_site_w
       dac dd_val
       jms emit_decimal
       lac o147
       jms emit_char
       lac d1
       sys write; colonsp; 1
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_dac; 2
       lac d1
       sys write; ml_ref; 1
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_isz; 2
       lac d1
       sys write; dquot_ref; 3
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_jmp; 2
       lac o164
       dac ddpfx
       lac do_site_w
       dac dd_val
       jms emit_decimal
       lac o166
       jms emit_char
       lac d1
       sys write; nl; 1

       lac o164
       dac ddpfx
       lac do_site_w
       dac dd_val
       jms emit_decimal
       lac o144
       jms emit_char
       lac d1
       sys write; colonsp; 1
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_lac; 2
       lac d1
       sys write; mulneg_ref; 3
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_sza; 2
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_jms; 2
       lac d1
       sys write; negqref; 4
       lac d1
       sys write; nl; 1

       " entry test: TC<=0 -> jump straight to de<site> (defined by
       "  gen_doend); TC>0 -> negate TC into dquot ready for the
       "  isz countdown, and fall straight into the loop body. "
       lac d1
       sys write; op_lac; 2
       lac d1
       sys write; dquot_ref; 3
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_tad; 2
       lac d1
       sys write; mk1ref; 2
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_spa; 2
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_jmp; 2
       lac o144
       dac ddpfx
       lac do_site_w
       dac dd_val
       jms emit_decimal
       lac o145
       jms emit_char
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_lac; 2
       lac d1
       sys write; dquot_ref; 3
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_cma; 2
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_tad; 2
       lac d1
       sys write; k1ref; 1
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_dac; 2
       lac d1
       sys write; dquot_ref; 3
       lac d1
       sys write; nl; 1

       lac o144
       dac ddpfx
       lac do_site_w
       dac dd_val
       jms emit_decimal
       lac o142
       jms emit_char
       lac d1
       sys write; colonsp; 1
       lac d1
       sys write; nl; 1

       " remember this loop for gen_doend, LIFO. "
       lac p_do9_ikind
       tad do9top
       dac do9ptr
       lac do_ikind_w
       dac do9ptr i
       lac p_do9_ival
       tad do9top
       dac do9ptr
       lac do_ival_w
       dac do9ptr i
       lac pdo9m3k
       tad do9top
       dac do9ptr
       lac do_m3kind_w
       dac do9ptr i
       lac pdo9m3v
       tad do9top
       dac do9ptr
       lac do_m3val_w
       dac do9ptr i
       lac p_do9_site
       tad do9top
       dac do9ptr
       lac do_site_w
       dac do9ptr i
       lac do9top
       tad d1
       dac do9top

       jmp read_ir

" --- ir_doend: site.  Pops this loop's I/M3 descriptors off the
"     do9 stack (pushed by the matching gen_dostart, in guaranteed
"     LIFO correspondence since fort8's own DO stack closes loops
"     the same way - see hlabel in fort8.s), emits I=I+M3,
"     then the isz countdown back to db<site> or, once exhausted,
"     straight through into de<site> - the loop's true exit, also
"     the target of gen_dostart's TC<=0 early-out.
gen_doend:
       lac d0
       sys read; do_site_w; 1

       lac do9top
       tad m1
       dac do9top
       lac p_do9_ikind
       tad do9top
       dac do9ptr
       lac do9ptr i
       dac do_ikind_w
       lac p_do9_ival
       tad do9top
       dac do9ptr
       lac do9ptr i
       dac do_ival_w
       lac pdo9m3k
       tad do9top
       dac do9ptr
       lac do9ptr i
       dac do_m3kind_w
       lac pdo9m3v
       tad do9top
       dac do9ptr
       lac do9ptr i
       dac do_m3val_w

       lac d1
       sys write; op_lac; 2
       lac do_ikind_w
       dac opd_kind
       lac do_ival_w
       dac opd_val
       jms resolve_operand
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_tad; 2
       lac do_m3kind_w
       dac opd_kind
       lac do_m3val_w
       dac opd_val
       jms resolve_operand
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_dac; 2
       lac do_ikind_w
       dac opd_kind
       lac do_ival_w
       dac opd_val
       jms resolve_operand
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_isz; 2
       lac d1
       sys write; dquot_ref; 3
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_jmp; 2
       lac o144
       dac ddpfx
       lac do_site_w
       dac dd_val
       jms emit_decimal
       lac o142
       jms emit_char
       lac d1
       sys write; nl; 1

       lac o144
       dac ddpfx
       lac do_site_w
       dac dd_val
       jms emit_decimal
       lac o145
       jms emit_char
       lac d1
       sys write; colonsp; 1
       lac d1
       sys write; nl; 1

       jmp read_ir

" --- ir_op: op_char, l_kind, l_val, r_kind, r_val, res_kind, res_val
gen_op:
       lac d0
       sys read; opchar_w; 1
       lac d0
       sys read; lkind_w; 1
       lac d0
       sys read; lval_w; 1
       lac d0
       sys read; rkind_w; 1
       lac d0
       sys read; rval_w; 1
       lac d0
       sys read; reskind_w; 1
       lac d0
       sys read; resval_w; 1

       lac opchar_w
       lrss 9
       and o177
       dac gop_char

       lac gop_char
       sad gochar_minus
       jmp gen_sub
       lac gop_char
       sad gchstar
       jmp gen_mul
       lac gop_char
       sad gchslsh
       jmp gen_div
       jmp gen_add

gen_add:
       lac d1
       sys write; op_lac; 2
       lac lkind_w
       dac opd_kind
       lac lval_w
       dac opd_val
       jms resolve_operand
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_tad; 2
       lac rkind_w
       dac opd_kind
       lac rval_w
       dac opd_val
       jms resolve_operand
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_dac; 2
       lac reskind_w
       dac opd_kind
       lac resval_w
       dac opd_val
       jms resolve_operand
       lac d1
       sys write; nl; 1
       jmp read_ir

gen_sub:
       lac d1
       sys write; op_lac; 2
       lac rkind_w
       dac opd_kind
       lac rval_w
       dac opd_val
       jms resolve_operand
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_cma; 2
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_tad; 2
       lac d1
       sys write; k1ref; 1
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_dac; 2
       lac d1
       sys write; negtmpdecl; 3
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_lac; 2
       lac lkind_w
       dac opd_kind
       lac lval_w
       dac opd_val
       jms resolve_operand
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_tad; 2
       lac d1
       sys write; negtmpdecl; 3
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_dac; 2
       lac reskind_w
       dac opd_kind
       lac resval_w
       dac opd_val
       jms resolve_operand
       lac d1
       sys write; nl; 1
       jmp read_ir

" --- gen_mul: result = |l|*|r|, sign-corrected, via absneg + a
"     repeated-addition loop counted down with isz.  mlN/mdN are
"     this site's unique loop/done labels (N = mulsite_count).
gen_mul:
       lac d1
       sys write; op_dzm; 2
       lac d1
       sys write; mulneg_ref; 3
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_lac; 2
       lac lkind_w
       dac opd_kind
       lac lval_w
       dac opd_val
       jms resolve_operand
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_dac; 2
       lac d1
       sys write; mula_ref; 2
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_jms; 2
       lac d1
       sys write; absneg_ref; 3
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_lac; 2
       lac d1
       sys write; mula_ref; 2
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_dac; 2
       lac d1
       sys write; ml_ref; 1
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_lac; 2
       lac rkind_w
       dac opd_kind
       lac rval_w
       dac opd_val
       jms resolve_operand
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_dac; 2
       lac d1
       sys write; mula_ref; 2
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_jms; 2
       lac d1
       sys write; absneg_ref; 3
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_lac; 2
       lac d1
       sys write; mula_ref; 2
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_dac; 2
       lac d1
       sys write; mr_ref; 1
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_dzm; 2
       lac d1
       sys write; macc_ref; 2
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_lac; 2
       lac d1
       sys write; mr_ref; 1
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_sna; 2
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_jmp; 2
       lac o155
       dac ddpfx
       lac mulsite_count
       dac dd_val
       jms emit_decimal
       lac o144
       jms emit_char
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_lac; 2
       lac d1
       sys write; mr_ref; 1
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_cma; 2
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_tad; 2
       lac d1
       sys write; k1ref; 1
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_dac; 2
       lac d1
       sys write; mcount_ref; 3
       lac d1
       sys write; nl; 1

       lac o155
       dac ddpfx
       lac mulsite_count
       dac dd_val
       jms emit_decimal
       lac o154
       jms emit_char
       lac d1
       sys write; colonsp; 1
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_lac; 2
       lac d1
       sys write; macc_ref; 2
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_tad; 2
       lac d1
       sys write; ml_ref; 1
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_dac; 2
       lac d1
       sys write; macc_ref; 2
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_isz; 2
       lac d1
       sys write; mcount_ref; 3
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_jmp; 2
       lac o155
       dac ddpfx
       lac mulsite_count
       dac dd_val
       jms emit_decimal
       lac o154
       jms emit_char
       lac d1
       sys write; nl; 1

       lac o155
       dac ddpfx
       lac mulsite_count
       dac dd_val
       jms emit_decimal
       lac o144
       jms emit_char
       lac d1
       sys write; colonsp; 1
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_lac; 2
       lac d1
       sys write; mulneg_ref; 3
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_sza; 2
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_jms; 2
       lac d1
       sys write; negacc_ref; 3
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_lac; 2
       lac d1
       sys write; macc_ref; 2
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_dac; 2
       lac reskind_w
       dac opd_kind
       lac resval_w
       dac opd_val
       jms resolve_operand
       lac d1
       sys write; nl; 1

       isz mulsite_count
       jmp read_ir

" --- gen_div: result = |l|/|r| (truncating), sign-corrected, via
"     absneg + a repeated-subtraction loop.  dvN/dgN/ddN are this
"     site's labels (N = divsite_count).  Reuses mulA/mL/mR/mulNEG
"     and the shared absneg subroutine; dquot/dnegr are its own.
gen_div:
       lac d1
       sys write; op_dzm; 2
       lac d1
       sys write; mulneg_ref; 3
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_lac; 2
       lac lkind_w
       dac opd_kind
       lac lval_w
       dac opd_val
       jms resolve_operand
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_dac; 2
       lac d1
       sys write; mula_ref; 2
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_jms; 2
       lac d1
       sys write; absneg_ref; 3
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_lac; 2
       lac d1
       sys write; mula_ref; 2
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_dac; 2
       lac d1
       sys write; ml_ref; 1
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_lac; 2
       lac rkind_w
       dac opd_kind
       lac rval_w
       dac opd_val
       jms resolve_operand
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_dac; 2
       lac d1
       sys write; mula_ref; 2
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_jms; 2
       lac d1
       sys write; absneg_ref; 3
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_lac; 2
       lac d1
       sys write; mula_ref; 2
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_dac; 2
       lac d1
       sys write; mr_ref; 1
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_lac; 2
       lac d1
       sys write; mr_ref; 1
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_cma; 2
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_tad; 2
       lac d1
       sys write; k1ref; 1
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_dac; 2
       lac d1
       sys write; dnegr_ref; 3
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_dzm; 2
       lac d1
       sys write; dquot_ref; 3
       lac d1
       sys write; nl; 1

       lac o144
       dac ddpfx
       lac divsite_count
       dac dd_val
       jms emit_decimal
       lac o166
       jms emit_char
       lac d1
       sys write; colonsp; 1
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_lac; 2
       lac d1
       sys write; ml_ref; 1
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_tad; 2
       lac d1
       sys write; dnegr_ref; 3
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_sma; 2
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_jmp; 2
       lac o144
       dac ddpfx
       lac divsite_count
       dac dd_val
       jms emit_decimal
       lac o147
       jms emit_char
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_jmp; 2
       lac o144
       dac ddpfx
       lac divsite_count
       dac dd_val
       jms emit_decimal
       lac o144
       jms emit_char
       lac d1
       sys write; nl; 1

       lac o144
       dac ddpfx
       lac divsite_count
       dac dd_val
       jms emit_decimal
       lac o147
       jms emit_char
       lac d1
       sys write; colonsp; 1
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_dac; 2
       lac d1
       sys write; ml_ref; 1
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_isz; 2
       lac d1
       sys write; dquot_ref; 3
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_jmp; 2
       lac o144
       dac ddpfx
       lac divsite_count
       dac dd_val
       jms emit_decimal
       lac o166
       jms emit_char
       lac d1
       sys write; nl; 1

       lac o144
       dac ddpfx
       lac divsite_count
       dac dd_val
       jms emit_decimal
       lac o144
       jms emit_char
       lac d1
       sys write; colonsp; 1
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_lac; 2
       lac d1
       sys write; mulneg_ref; 3
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_sza; 2
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_jms; 2
       lac d1
       sys write; negqref; 4
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_lac; 2
       lac d1
       sys write; dquot_ref; 3
       lac d1
       sys write; nl; 1
       lac d1
       sys write; op_dac; 2
       lac reskind_w
       dac opd_kind
       lac resval_w
       dac opd_val
       jms resolve_operand
       lac d1
       sys write; nl; 1

       isz divsite_count
       jmp read_ir

" --- ir_store: t_kind, t_val, s_kind, s_val
gen_store:
       lac d0
       sys read; tkind_w; 1
       lac d0
       sys read; tval_w; 1
       lac d0
       sys read; skind_w; 1
       lac d0
       sys read; sval_w; 1

       lac d1
       sys write; op_lac; 2
       lac skind_w
       dac opd_kind
       lac sval_w
       dac opd_val
       jms resolve_operand
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_dac; 2
       lac tkind_w
       dac opd_kind
       lac tval_w
       dac opd_val
       jms resolve_operand
       lac d1
       sys write; nl; 1
       jmp read_ir

" --- resolve_operand: given opd_kind (0=const,1=var,2=temp) and
"     opd_val, write the text of the operand it refers to.
resolve_operand: 0
       lac opd_kind
       sad d0
       jmp ro_const
       lac opd_kind
       sad d1
       jmp ro_var
       jmp ro_temp

ro_const:
       lac p_constvals
       tad constcount
       dac cvptr
       lac opd_val
       dac cvptr i
       lac o143
       dac ddpfx
       lac constcount
       dac dd_val
       jms emit_decimal
       isz constcount
       jmp resolve_operand i

ro_var:
       lac maxvarseen
       cma
       tad d1
       tad opd_val
       sma
       jmp ro_var_setmax
       jmp ro_var_nomax
ro_var_setmax:
       lac opd_val
       dac maxvarseen
ro_var_nomax:
       lac o166
       dac ddpfx
       lac opd_val
       dac dd_val
       jms emit_decimal
       jmp resolve_operand i

ro_temp:
       lac maxtempseen
       cma
       tad d1
       tad opd_val
       sma
       jmp rotpsmax
       jmp rotpnmax
rotpsmax:
       lac opd_val
       dac maxtempseen
rotpnmax:
       lac o164
       dac ddpfx
       lac opd_val
       dac dd_val
       jms emit_decimal
       jmp resolve_operand i

" --- divide10: dn_val / 10 by repeated subtraction (fort9's own
"     internal use, for emitting decimal label text - unrelated to
"     gen_div, which emits code for the COMPILED program to do
"     division at run time).
divide10: 0
       dzm dn_q
dv_loop:
       lac dn_val
       tad dn_m10
       sma
       jmp dv_subtract
       jmp dv_done
dv_subtract:
       dac dn_val
       isz dn_q
       jmp dv_loop
dv_done:
       lac dn_val
       dac dn_r
       jmp divide10 i

" --- emit_decimal: write ASCII text of ddpfx (a char, or 0 for
"     none) followed by the decimal digits of dd_val, each char its
"     own single-word sys write (low half left zero => no separator
"     appears between characters).
emit_decimal: 0
       dzm ddtop
       lac dd_val
       dac dn_val
dd_split:
       jms divide10
       lac p_ddstack
       tad ddtop
       dac ddptr
       lac dn_r
       dac ddptr i
       isz ddtop
       lac dn_q
       sza
       jmp dd_more
       jmp ddpfxchk
dd_more:
       lac dn_q
       dac dn_val
       jmp dd_split

ddpfxchk:
       lac ddpfx
       sza
       jms dd_write_prefix
dd_emitloop:
       lac ddtop
       sza
       jmp dd_pop
       jmp emit_decimal i
dd_pop:
       lac ddtop
       tad m1
       dac ddtop
       lac p_ddstack
       tad ddtop
       dac ddptr
       lac ddptr i
       tad o060
       alss 9
       dac ddoutw
       lac d1
       sys write; ddoutw; 1
       jmp dd_emitloop

dd_write_prefix: 0
       lac ddpfx
       alss 9
       dac ddoutw
       lac d1
       sys write; ddoutw; 1
       jmp dd_write_prefix i

" --- emit_char: write the single character in AC, packed with a
"     zero low half (no trailing separator), as one sys write.
"     Used for the trailing role letter on a mul/div site label
"     (e.g. the 'l'/'d' of "ml7"/"md7"), where emit_decimal's own
"     prefix slot is already used for the stem's first letter.
emit_char: 0
       dac ec_char
       lac ec_char
       alss 9
       dac ddoutw
       lac d1
       sys write; ddoutw; 1
       jmp emit_char i

" --- finish: footer, k1, absneg/negacc/negquot subroutines (always
"     emitted, whether or not this program used * or /, matching
"     the original design's habit of over-declaring rather than
"     tracking usage - see BUGS), vN/tN/cN declarations, mul/div
"     scratch cells, negtmp.
finish:
       lac d1
       sys write; footer; 5

       lac d1
       sys write; k1decl; 3
       lac d1
       sys write; mk1decl; 4

       lac d1
       sys write; absneg_text; 94
       lac d1
       sys write; negacc_text; 26
       lac d1
       sys write; negqtxt; 28

       lac maxvarseen
       tad d1
       sna
       jmp fintemps
       jmp finvgo
finvgo:
       lac maxvarseen
       tad d1
       cma
       tad d1
       dac negvarbound
       dzm loopn
finvloop:
       lac o166
       dac ddpfx
       lac loopn
       dac dd_val
       jms emit_decimal
       lac d1
       sys write; colonsp; 1
       lac d1
       sys write; zerosp; 1
       lac d1
       sys write; nl; 1
       lac loopn
       tad d1
       dac loopn
       lac loopn
       tad negvarbound
       sma
       jmp fintemps
       jmp finvloop

fintemps:
       lac maxtempseen
       tad d1
       sna
       jmp finconst
       jmp fintgo
fintgo:
       lac maxtempseen
       tad d1
       cma
       tad d1
       dac negtempbound
       dzm loopn
fintloop:
       lac o164
       dac ddpfx
       lac loopn
       dac dd_val
       jms emit_decimal
       lac d1
       sys write; colonsp; 1
       lac d1
       sys write; zerosp; 1
       lac d1
       sys write; nl; 1
       lac loopn
       tad d1
       dac loopn
       lac loopn
       tad negtempbound
       sma
       jmp finconst
       jmp fintloop

finconst:
       dzm loopn
finclp:
       lac loopn
       sad constcount
       jmp fin_scratch
       jmp fincbody
fincbody:
       lac p_constvals
       tad loopn
       dac cvptr
       lac o143
       dac ddpfx
       lac loopn
       dac dd_val
       jms emit_decimal
       lac d1
       sys write; colonsp; 1
       dzm ddpfx
       lac cvptr i
       dac dd_val
       jms emit_decimal
       lac d1
       sys write; nl; 1
       lac loopn
       tad d1
       dac loopn
       jmp finclp

fin_scratch:
       lac d1
       sys write; mulscratch_decl; 33
       lac d1
       sys write; negtmpdecl; 5
       sys exit

" Data Section
d0: 0
d1: 1
d2: 2
o40: 040
o055: 055
o060: 060
o114: 0114                      " 'L' "
o141: 0141                      " 'a' "
o142: 0142                      " 'b' "
o143: 0143                      " 'c' "
o144: 0144                      " 'd' "
o145: 0145                      " 'e' "
o147: 0147                      " 'g' "
o154: 0154                      " 'l' "
o155: 0155                      " 'm' "
o164: 0164                      " 't' "
o166: 0166                      " 'v' "
o177: 0177
m1: -1

lbl_w: 0
if_ekind_w: 0
if_eval_w: 0
if_l1_w: 0
if_l2_w: 0
if_l3_w: 0
arifsite_count: 0

do_site_w: 0
do_ikind_w: 0
do_ival_w: 0
do_m1kind_w: 0
do_m1val_w: 0
do_m2kind_w: 0
do_m2val_w: 0
do_m3kind_w: 0
do_m3val_w: 0

" fort9's own DO stack - mirrors fort8's, holding whatever
" gen_doend needs that isn't carried in the (deliberately small)
" ir_doend record; see gen_dostart/gen_doend.
do9max: 010
do9_ikind:  .=.+010
do9_ival:   .=.+010
do9_m3kind: .=.+010
do9_m3val:  .=.+010
do9_site:   .=.+010
p_do9_ikind:  do9_ikind
p_do9_ival:   do9_ival
pdo9m3k: do9_m3kind
pdo9m3v:  do9_m3val
p_do9_site:   do9_site
do9top: 0
do9ptr: 0

ir_cmd: 0
opchar_w: 0
gop_char: 0
lkind_w: 0
lval_w: 0
rkind_w: 0
rval_w: 0
reskind_w: 0
resval_w: 0
tkind_w: 0
tval_w: 0
skind_w: 0
sval_w: 0

gochar_minus: 055
gchstar:  052
gchslsh: 057

opd_kind: 0
opd_val: 0

mulsite_count: 0
divsite_count: 0

maxvarseen: -1
negvarbound: 0
maxtempseen: -1
negtempbound: 0
loopn: 0

constmax: 0200
constvals: .=.+0200
p_constvals: constvals
constcount: 0
cvptr: 0

dn_val: 0
dn_q: 0
dn_r: 0
dn_m10: -012
ddpfx: 0
dd_val: 0
ddtop: 0
ddstack: .=.+06
p_ddstack: ddstack
ddptr: 0
ddoutw: 0
ec_char: 0

nl: 012000

" IR tags - must match fort8.s exactly.
ir_op:    0117040               " 'O '
ir_store: 0123040               " 'S '
ir_label:   0102040             " 'B ' "
ir_goto:    0112040             " 'J ' "
ir_arif:    0101040             " 'A ' "
ir_dostart: 0104123             " 'DS' "
ir_doend:   0104105             " 'DE' "

header:
       0056040 " .
       0075040 " =
       064060  " 40
       071066  " 96
       012012  " \n\n

footer:
       0163171 " sy
       0163040 " s
       0145170 " ex
       0151164 " it
       012012  " \n\n

op_lac: 0154141; 0143040        " "lac "
op_tad: 0164141; 0144040        " "tad "
op_dac: 0144141; 0143040        " "dac "
op_cma: 0143155; 0141040        " "cma "
op_sza: 0163172; 0141040        " "sza "
op_sna: 0163156; 0141040        " "sna "
op_sma: 0163155; 0141040        " "sma "
op_spa: 0163160; 0141040        " "spa "
op_isz: 0151163; 0172040        " "isz "
op_dzm: 0144172; 0155040        " "dzm "
op_jmp: 0152155; 0160040        " "jmp "
op_jms: 0152155; 0163040        " "jms "

colonsp: 0072040                " ": "
zerosp:  0060040                " "0 "

k1ref:      0153061             " reference to "k1" (see k1decl) "
k1decl:
       0153061 " k1
       0072040 " : 
       0061012 " 1\n

" a -1 constant, needed by gen_dostart's trip-count entry test
" (there being no subtract-immediate instruction to spell "TC-1"
" any more directly than loading a declared -1 and adding it).
mk1ref: 0155153; 061000          " "mk1" "
mk1decl:
       0155153; 061072; 040055; 061012   " "mk1: -1\n" "

" references (as bare label text, no trailing punctuation) to the
" fixed mul/div scratch cells and shared subroutines declared once
" in mulscratch_decl / absneg_text / negacc_text / negqtxt.
mula_ref: 0155165; 0154101                         " mulA "
ml_ref: 0155114                                  " mL "
mr_ref: 0155122                                  " mR "
macc_ref: 0155141; 0143143                         " macc "
mcount_ref: 0155143; 0157165; 0156164                " mcount "
mulneg_ref: 0155165; 0154116; 0105107                " mulNEG "
dnegr_ref: 0144156; 0145147; 0162000                " dnegr "
dquot_ref: 0144161; 0165157; 0164000                " dquot "
absneg_ref: 0141142; 0163156; 0145147                " absneg "
negacc_ref: 0156145; 0147141; 0143143                " negacc "
negqref: 0156145; 0147161; 0165157; 0164000       " negquot "

" absneg: takes mulA, leaves |mulA| in mulA, toggling mulNEG each
" time the operand was negative (so two negative operands cancel).
" Shared by every '*' and '/' site - emitted once regardless of
" how many times it's called, same as negtmp for '-'.
absneg_text:
       0141142; 0163156; 0145147; 072040; 060012; 0154141
       0143040; 0155165; 0154101; 012163; 0160141; 012152
       0155160; 040141; 0156137; 0156145; 0147012; 0152155
       0160040; 0141156; 061012; 0141156; 0137156; 0145147
       072012; 0154141; 0143040; 0155165; 0154101; 012143
       0155141; 012164; 0141144; 040153; 061012; 0144141
       0143040; 0155165; 0154101; 012154; 0141143; 040155
       0165154; 0116105; 0107012; 0163172; 0141012; 0152155
       0160040; 0141156; 0137164; 0157060; 012152; 0155160
       040141; 0156137; 0164157; 061012; 0141156; 0137164
       0157060; 072012; 0144172; 0155040; 0155165; 0154116
       0105107; 012152; 0155160; 040141; 0156061; 012141
       0156137; 0164157; 061072; 012154; 0141143; 040153
       061012; 0144141; 0143040; 0155165; 0154116; 0105107
       012141; 0156061; 072012; 0152155; 0160040; 0141142
       0163156; 0145147; 040151; 012000

negacc_text:
       0156145; 0147141; 0143143; 072040; 060012; 0154141
       0143040; 0155141; 0143143; 012143; 0155141; 012164
       0141144; 040153; 061012; 0144141; 0143040; 0155141
       0143143; 012152; 0155160; 040156; 0145147; 0141143
       0143040; 0151012

negqtxt:
       0156145; 0147161; 0165157; 0164072; 040060; 012154
       0141143; 040144; 0161165; 0157164; 012143; 0155141
       012164; 0141144; 040153; 061012; 0144141; 0143040
       0144161; 0165157; 0164012; 0152155; 0160040; 0156145
       0147161; 0165157; 0164040; 0151012

" fixed scratch cells shared by every '*' and '/' site.
mulscratch_decl:
       0155165; 0154101; 072040; 060012; 0155114; 072040
       060012; 0155122; 072040; 060012; 0155141; 0143143
       072040; 060012; 0155143; 0157165; 0156164; 072040
       060012; 0155165; 0154116; 0105107; 072040; 060012
       0144156; 0145147; 0162072; 040060; 012144; 0161165
       0157164; 072040; 060012

negtmpdecl:
       0156145 " ne
       0147164 " gt
       0155160 " mp
       0072040 " :
       0060012 " 0\n
