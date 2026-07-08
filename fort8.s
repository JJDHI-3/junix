" fort8.s -- junix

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
       sad tok_num
       jmp parse_val
       lac token
       sad tok_var
       jmp parse_val
       lac token
       sad tok_op
       jmp parse_op
       lac token
       sad tok_eol
       jmp parse_end
       jmp read_tok		" tok_if, tok_do, tok_eof: no-op, skip

parse_val:
       lac d0
       sys read; valdata; 1

       lac pending_op
       sza
       jmp do_reduce

       lac valdata
       dac accum
       jmp read_tok

do_reduce:
       " Emit: ir_op, op_char(=pending_op as-read), l_op(=accum),
       " r_op(=valdata), result(=new temp word).  Then accum becomes
       " that same temp so later operators in this statement chain
       " correctly, and pending_op is cleared.
       lac d1
       sys write; ir_op; 1
       lac d1
       sys write; pending_op; 1
       lac d1
       sys write; accum; 1
       lac d1
       sys write; valdata; 1

       lac next_temp
       tad o060
       dac tmpdigit
       lac o124
       alss 9
       tad tmpdigit
       dac tempword

       lac d1
       sys write; tempword; 1

       lac tempword
       dac accum
       isz next_temp
       dzm pending_op
       jmp read_tok

parse_op:
       lac d0
       sys read; opdata; 1

       lac opdata
       lrss 9
       and o177
       sad o075			" '='
       jmp do_assign

       lac opdata
       dac pending_op
       jmp read_tok

do_assign:
       lac accum
       dac assign_target
       dzm accum
       jmp read_tok

parse_end:
       lac assign_target
       sza
       jmp do_store
       jmp reset_stmt

do_store:
       lac d1
       sys write; ir_store; 1
       lac d1
       sys write; assign_target; 1
       lac d1
       sys write; accum; 1

reset_stmt:
       dzm accum
       dzm pending_op
       dzm assign_target
       dzm next_temp
       jmp read_tok

complete:
       sys exit

flush_and_exit:
       lac assign_target
       sza
       jmp do_store
       jmp complete

" Data Section
d0: 0
d1: 1
o060: 060
o075: 075
o124: 0124
o177: 0177

token: 0
valdata: 0
opdata: 0
tmpdigit: 0
tempword: 0

accum: 0
pending_op: 0
assign_target: 0
next_temp: 0

" Token tags - must match fort7.s exactly.
tok_num: 0116040		" 'N '
tok_var: 0126040		" 'V '
tok_op:  0120040		" 'P '
tok_eol: 0114040		" 'L '

" IR tags for the stream this pass writes to fort9.
ir_op:    0117040		" 'O '
ir_store: 0123040		" 'S '
