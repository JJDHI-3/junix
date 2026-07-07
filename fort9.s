" fort9.s - Fortran Compiler Pass 3 (Assembly Code Generator)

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
       lrss 9
       and o177
       dac cmd_id

       lac cmd_id
       sad d10
       jmp gen_math
       sad d11
       jmp gen_branch
       sad d12
       jmp gen_clear
       jmp read_ir

gen_math:
       lac d0
       sys write; op_lac; 2
       lac d0
       sys read; param_l; 1
       lac param_l
       sys write; param_l; 1
       lac d1
       sys write; nl; 1

       lac d1
       sys write; op_tad; 2
       lac d0
       sys read; param_r; 1
       lac param_r
       sys write; param_r; 1
       lac d1
       sys write; nl; 1
       jmp read_ir

gen_branch:
       lac d1
       sys write; op_cma; 2
       lac d1
       sys write; nl; 1
       jmp read_ir

gen_clear:
       lac d1
       sys write; op_dzm; 2
       lac d1
       sys write; nl; 1
       jmp read_ir

finish:
       lac d1
       sys write; footer; 4
       sys exit

" Data Section
d0: 0
d1: 1
d10: 10
d11: 11
d12: 12
o177: 0177

ir_cmd: 0
cmd_id: 0
param_l: 0
param_r: 0
nl: 012000

header:
       0056040 " . 
       0075040 " = 
       064060  " 40
       062066  " 96
       012012  " \n\n

footer:
       0163171 " sy
       0163040 " s 
       0145170 " ex
       0151164 " it
       012012  " \n\n

op_lac: 0154141; 0143040
op_tad: 0164141; 0144040
op_cma: 0143155; 0141040
op_dzm: 0144172; 0155040
