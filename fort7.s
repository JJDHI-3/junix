" fort7.s - Fortran Compiler Pass 1 (Lexer and Parser)

. = 4096

start:
next_char:
       lac d0
       sys read; char; 1
       spa
       jmp eof
       sna
       jmp eof

       lac char
       lrss 9
       and o177
       dac curr

       sad o40
       jmp next_char

       sad o12
       jmp emit_eol

       lac curr
       tad m060
       spa
       jmp check_alpha
       lac curr
       tad m071
       sma
       jmp check_alpha
       jmp handle_num

check_alpha:
       lac curr
       tad m101
       spa
       jmp handle_op
       lac curr
       tad m132
       sma
       jmp handle_op
       jmp handle_ident

handle_num:
       lac d1
       sys write; tok_num; 1
       lac curr
       sys write; char; 1
       jmp next_char

handle_ident:
       lac curr
       sad o111 " 'I'
       jmp match_if
       sad o104 " 'D'
       jmp match_do

       lac d2
       sys write; tok_var; 1
       lac curr
       sys write; char; 1
       jmp next_char

match_if:
       lac d0
       sys read; char; 1
       lac char
       lrss 9
       and o177
       sad o106 " 'F'
       jmp emit_if
       lac d2
       sys write; tok_var; 1
       lac o111
       alss 9
       dac temp
       sys write; temp; 1
       lac char
       sys write; char; 1
       jmp next_char

emit_if:
       lac d3
       sys write; tok_if; 1
       jmp next_char

match_do:
       lac d0
       sys read; char; 1
       lac char
       lrss 9
       and o177
       sad o117 " 'O'
       jmp emit_do
       lac d2
       sys write; tok_var; 1
       lac o104
       alss 9
       dac temp
       sys write; temp; 1
       lac char
       sys write; char; 1
       jmp next_char

emit_do:
       lac d4
       sys write; tok_do; 1
       jmp next_char

handle_op:
       lac d5
       sys write; tok_op; 1
       lac curr
       alss 9
       dac temp
       sys write; temp; 1
       jmp next_char

emit_eol:
       lac d6
       sys write; tok_eol; 1
       jmp next_char

eof:
       lac d0
       sys write; tok_eof; 1
       sys exit

" Data Section
d0: 0
d1: 1
d2: 2
d3: 3
d4: 4
d5: 5
d6: 6
o12: 012
o40: 040
o111: 0111
o104: 0104
o106: 0106
o117: 0117
o177: 0177
m060: -0060
m071: -0071
m101: -0101
m132: -0132

char: 0
curr: 0
temp: 0

tok_num: 000200
tok_var: 000400
tok_if:  000600
tok_do:  001000
tok_op:  001200
tok_eol: 001400
tok_eof: 001600
