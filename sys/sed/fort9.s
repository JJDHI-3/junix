" fort9.s -- junix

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
       jmp read_ir

" --- ir_op: op_char, l_op, r_op, result ---
gen_op:
       lac d0
       sys read; opchar_w; 1
       lac d0
       sys read; lop_w; 1
       lac d0
       sys read; rop_w; 1
       lac d0
       sys read; res_w; 1

       lac opchar_w
       lrss 9
       and o177
       sad o055			" '-'
       jmp gen_sub

       " default / '+' : result = l_op + r_op
       lac d1
       sys write; op_lac; 2
       lac lop_w
       jms resolve_operand
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_tad; 2
       lac rop_w
       jms resolve_operand
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_dac; 2
       lac res_w
       jms resolve_operand
       lac d1
       sys write; nl; 1
       jmp read_ir

gen_sub:
       " result = l_op - r_op, via two's complement:
       "   lac r_op; cma; tad k1; dac negtmp
       "   lac l_op; tad negtmp; dac result
       lac d1
       sys write; op_lac; 2
       lac rop_w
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
       lac lop_w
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
       lac res_w
       jms resolve_operand
       lac d1
       sys write; nl; 1
       jmp read_ir

" --- ir_store: target, src ---
gen_store:
       lac d0
       sys read; targ_w; 1
       lac d0
       sys read; src_w; 1

       lac d1
       sys write; op_lac; 2
       lac src_w
       jms resolve_operand
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_dac; 2
       lac targ_w
       jms resolve_operand
       lac d1
       sys write; nl; 1
       jmp read_ir

" --- resolve_operand: given a packed value word in AC, write the
"     text of the operand it refers to (a label reference) to
"     stdout: "kD" for a digit constant, "tD" for a temp, or "v_X"
"     for a Fortran variable.
resolve_operand: 0
       dac resv
       lac resv
       lrss 9
       and o177
       dac resc1
       lac resv
       and o177
       dac resc2

       lac resc1
       sad o124			" 'T' ?
       jmp maybe_temp
       jmp check_digit

maybe_temp:
       lac resc2
       sad o40			" real temp markers never have a
       jmp check_digit		" space as the low byte - that's a
       				" direct value for variable 'T' itself
       lac o164			" 't'
       alss 9
       tad resc2
       dac tmpop
       lac d1
       sys write; tmpop; 1
       jmp resolve_operand i

check_digit:
       lac resc1
       tad m060
       spa			" skip if resc1 >= '0'
       jmp is_var
       lac resc1
       tad m072			" resc1 - ('9'+1)
       sma			" skip if resc1 < '9'+1
       jmp is_var
       lac o153			" 'k'
       alss 9
       tad resc1
       dac tmpop
       lac d1
       sys write; tmpop; 1
       jmp resolve_operand i

is_var:
       lac d1
       sys write; vprefix; 1
       lac resc1
       alss 9
       tad o40
       dac tmpop
       lac d1
       sys write; tmpop; 1
       jmp resolve_operand i

" --- finish: write the fixed "sys exit" footer, then declare every
"     digit constant, temp, and Fortran variable storage location.
finish:
       lac d1
       sys write; footer; 5

       " k0..k9 : "kD: D \n"  (value equal to the digit itself)
       lac o060
       dac loopn
kloop:
       lac o153
       alss 9
       tad loopn
       dac declw1
       lac d1
       sys write; declw1; 1
       lac d1
       sys write; colonsp; 1
       lac loopn
       alss 9
       tad o40
       dac declw3
       lac d1
       sys write; declw3; 1
       lac d1
       sys write; nl; 1

       lac loopn
       tad d1
       dac loopn
       lac loopn
       tad m072
       sma
       jmp tloop_init
       jmp kloop

       " t0..t9 : "tD: 0 \n"  (always initialised to 0)
tloop_init:
       lac o060
       dac loopn
tloop:
       lac o164
       alss 9
       tad loopn
       dac declw1
       lac d1
       sys write; declw1; 1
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
       tad m072
       sma
       jmp vupinit
       jmp tloop

       " v_A..v_Z : "v_X: 0 \n"
vupinit:
       lac o101
       dac loopn
vuploop:
       lac d1
       sys write; vprefix; 1
       lac loopn
       alss 9
       tad o072
       dac declw2
       lac d1
       sys write; declw2; 1
       lac d1
       sys write; sp0sp; 1
       lac d1
       sys write; nl; 1

       lac loopn
       tad d1
       dac loopn
       lac loopn
       tad m133
       sma
       jmp vloinit
       jmp vuploop

       " v_a..v_z : "v_X: 0 \n"
vloinit:
       lac o141
       dac loopn
vloloop:
       lac d1
       sys write; vprefix; 1
       lac loopn
       alss 9
       tad o072
       dac declw2
       lac d1
       sys write; declw2; 1
       lac d1
       sys write; sp0sp; 1
       lac d1
       sys write; nl; 1

       lac loopn
       tad d1
       dac loopn
       lac loopn
       tad m173
       sma
       jmp alldone
       jmp vloloop

alldone:
       " negtmp scratch cell used by subtraction codegen
       lac d1
       sys write; negtmpdecl; 5
       sys exit

" Data Section
d0: 0
d1: 1
o40: 040
o055: 055
o060: 060
o072: 072
o101: 0101
o124: 0124
o141: 0141
o153: 0153
o164: 0164
o177: 0177
m060: -0060
m072: -0072
m133: -0133
m173: -0173

ir_cmd: 0
opchar_w: 0
lop_w: 0
rop_w: 0
res_w: 0
targ_w: 0
src_w: 0
resv: 0
resc1: 0
resc2: 0
tmpop: 0
loopn: 0
declw1: 0
declw2: 0
declw3: 0

nl: 012000

" IR tags - must match fort8.s exactly.
ir_op:    0117040		" 'O '
ir_store: 0123040		" 'S '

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

op_lac: 0154141; 0143040	" "lac "
op_tad: 0164141; 0144040	" "tad "
op_dac: 0144141; 0143040	" "dac "
op_cma: 0143155; 0141040	" "cma "

vprefix: 0166137		" "v_"
colonsp: 0072040		" ": "
zerosp:  0060040		" "0 "
sp0sp:   0040060		" " 0" (leading space before "0", after colonsp gives ": 0")

k1ref:      0153061		" "k1" - reference to the constant declared as k1: 1

" negtmpdecl's first 3 words spell "negtmp" and double as the operand
" reference ("dac negtmp" / "tad negtmp", used with count 3); the
" full 5 words are used (with count 5) to emit the declaration
" "negtmp: 0\n" once, at the very end of the generated program.
negtmpdecl:
       0156145 " ne
       0147164 " gt
       0155160 " mp
       0072040 " :
       0060012 " 0\n
