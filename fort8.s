" fort8.s - Fortran Compiler Pass 2 (Expression Representation)

. = 4096

start:
read_tok:
       lac d0
       sys read; token; 1
       spa
       jmp complete
       sna
       jmp complete

       lac token
       lrss 9
       and o177
       dac tok_id

       lac tok_id
       sad d1
       jmp parse_val
       sad d2
       jmp parse_val
       sad d3
       jmp parse_stmt
       sad d5
       jmp parse_op
       sad d6
       jmp parse_end
       jmp read_tok

parse_val:
       lac d0
       sys read; valdata; 1
       lac valptr
       dac tptr
       lac valdata
       dac i tptr
       isz valptr
       jmp read_tok

parse_op:
       lac d0
       sys read; opdata; 1
       lac opdata
       lrss 9
       and o177
       sad o052 " '*'
       jmp high_precedence
       
       lac opptr
       dac tptr
       lac opdata
       dac i tptr
       isz opptr
       jmp read_tok

high_precedence:
       lac valptr
       tad m1
       dac tptr
       lac i tptr
       dac r_op
       
       lac tptr
       tad m1
       dac tptr
       lac i tptr
       dac l_op

       lac d10
       sys write; ir_op; 1
       lac l_op
       sys write; l_op; 1
       lac r_op
       sys write; r_op; 1
       
       lac valptr
       tad m2
       dac valptr
       lac valptr
       dac tptr
       lac temp_var
       dac i tptr
       isz valptr
       
       isz temp_var
       jmp read_tok

parse_stmt:
       lac d11
       sys write; ir_state; 1
       jmp read_tok

parse_end:
       lac opptr
       sad opptr_start
       jmp line_done
       
       lac valptr
       tad m1
       dac valptr
       
line_done:
       lac d12
       sys write; ir_end; 1
       lac valptr_start
       dac valptr
       lac opptr_start
       dac opptr
       jmp read_tok

complete:
       sys exit

" Data Section
d0: 0
d1: 1
d2: 2
d3: 3
d5: 5
d6: 6
d10: 10
d11: 11
d12: 12
m1: -1
m2: -2
o052: 0052
o177: 0177

token: 0
tok_id: 0
valdata: 0
opdata: 0
l_op: 0
r_op: 0
tptr: 0

temp_var: 012400
valptr: valstack
opptr: opstack
valptr_start: valstack
opptr_start: opstack

. = 8192
valstack: 0; 0; 0; 0; 0; 0; 0; 0
opstack:  0; 0; 0; 0; 0; 0; 0; 0
ir_op:    002400
ir_state: 002600
ir_end:   003000
