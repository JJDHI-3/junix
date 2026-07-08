" fort7 -- junix

. = 4096

start:
next_char:
       jms getchar
       dac curr
       sad o4			" ^D end-of-file sentinel from getchar
       jmp eof

       lac curr
       sad o40			" space
       jmp next_char
       lac curr
       sad o12			" newline
       jmp emit_eol

       " digit test: '0' (060) .. '9' (071) inclusive
       lac curr
       tad m060
       spa			" skip if curr >= '0'
       jmp check_alpha
       lac curr
       tad m072			" curr - ('9'+1)
       sma			" skip if curr < '9'+1, i.e. curr <= '9'
       jmp check_alpha
       jmp handle_num

check_alpha:
       " uppercase test: 'A' (101) .. 'Z' (132) inclusive
       lac curr
       tad m101
       spa			" skip if curr >= 'A'
       jmp check_lower
       lac curr
       tad m133			" curr - ('Z'+1)
       sma			" skip if curr < 'Z'+1
       jmp check_lower
       jmp handle_ident

check_lower:
       " lowercase test: 'a' (141) .. 'z' (172) inclusive
       lac curr
       tad m141
       spa			" skip if curr >= 'a'
       jmp handle_op
       lac curr
       tad m173			" curr - ('z'+1)
       sma			" skip if curr < 'z'+1
       jmp handle_op
       jmp handle_ident

handle_num:
       lac d1
       sys write; tok_num; 1
       jms emit_val
       jmp next_char

handle_ident:
       lac curr
       sad o111			" 'I'
       jmp match_if
       lac curr
       sad o104			" 'D'
       jmp match_do

       lac d1
       sys write; tok_var; 1
       jms emit_val
       jmp next_char

match_if:
       jms getchar
       dac lookahead
       sad o4
       jmp if_notkw
       lac lookahead
       sad o106			" 'F'
       jmp emit_if
if_notkw:
       lac d1
       sys write; tok_var; 1
       lac o111
       dac curr
       jms emit_val
       lac lookahead
       dac pending
       lac d1
       dac havepend
       jmp next_char

emit_if:
       lac d1
       sys write; tok_if; 1
       jmp next_char

match_do:
       jms getchar
       dac lookahead
       sad o4
       jmp do_notkw
       lac lookahead
       sad o117			" 'O'
       jmp emit_do
do_notkw:
       lac d1
       sys write; tok_var; 1
       lac o104
       dac curr
       jms emit_val
       lac lookahead
       dac pending
       lac d1
       dac havepend
       jmp next_char

emit_do:
       lac d1
       sys write; tok_do; 1
       jmp next_char

handle_op:
       lac d1
       sys write; tok_op; 1
       jms emit_val
       jmp next_char

emit_eol:
       lac d1
       sys write; tok_eol; 1
       jmp next_char

eof:
       lac d1
       sys write; tok_eof; 1
       sys exit

" --- emit_val: write 'curr' (7-bit ASCII, 0-127) as a (char<<9)
"     packed value word to stdout on fd 1.
emit_val: 0
       lac curr
       alss 9
       tad o40
       dac outval
       lac d1
       sys write; outval; 1
       jmp emit_val i

" --- getchar: return the next raw 7-bit ASCII source character in AC.
"     Honors a single pushed-back character (havepend/pending), used
"     by the IF/DO keyword lookahead when the lookahead char turns out
"     to belong to the NEXT token.  Returns o4 (^D) at true end of
"     input.  Input is read from fd 0, 64 words at a time, with two
"     7-bit ASCII characters packed per 18-bit word (the standard
"     Unix v0 text file convention): this exactly mirrors the getc
"     routine used by /bin/cat, adapted to always read from fd 0.
getchar: 0
       lac havepend
       sza
       jmp usepend
       jmp fetchbuf
usepend:
       dzm havepend
       lac pending
       jmp getchar i

fetchbuf:
       lac ipt
       sad eipt
       jmp refill
       dac gcptr
       add o400000		" toggle high bit; every 2nd call this
       dac ipt			"  end-around-carries the address by 1
       ral			" link <- the toggle bit we just set
       lac gcptr i		" fetch the (still 2-packed) word
       szl			" skip (no shift) if link==0 -> low half
       lrss 9			" link!=0 -> want the high half
       and o177
       sna			" got a real (nonzero) character?
       jmp fetchbuf		" no: it was a NUL pad byte, retry
       jmp getchar i
refill:
       lac d0
       sys read; iipt+1; 64
       sna
       jmp iseof
       tad iipt
       dac eipt
       lac iipt
       dac ipt
       jmp fetchbuf
iseof:
       lac o4
       jmp getchar i

" Data Section
d0: 0
d1: 1
o4: 4
o12: 012
o40: 040
o111: 0111
o104: 0104
o106: 0106
o117: 0117
o177: 0177
m060: -0060
m072: -0072
m101: -0101
m133: -0133
m141: -0141
m173: -0173

curr: 0
outval: 0
lookahead: 0
pending: 0
havepend: 0
gcptr: 0

" Input character buffer (2 ASCII chars packed per word), same layout
" as the standard cat.s getc buffer.
ipt: 0
eipt: 0
iipt: .+1; .=.+64
o400000: 0400000		" msb toggle bit (see cat.s getc)

" Token tag words. Each is 2 printable ASCII characters packed
" (char<<9)|char2, so that the write/read syscalls (which pack/unpack
" exactly 2 ASCII bytes per word) always round-trip them intact -
" a raw binary tag like N*128 does NOT survive that trip reliably,
" since sys write only emits a byte for each half that is a printable
" (1-126) value.
tok_num: 0116040		" 'N '
tok_var: 0126040		" 'V '
tok_if:  0106040		" 'F '
tok_do:  0104040		" 'D '
tok_op:  0120040		" 'P '
tok_eol: 0114040		" 'L '
tok_eof: 0105040		" 'E '
