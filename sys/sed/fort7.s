" fort7 -- junix
" phase 1: identifiers up to 6 significant chars (via a symbol
" table), unsigned multi-digit numerals.  IF/DO recognized only
" when the whole gathered identifier is exactly "IF" or "DO".

. = 4096

start:
next_char:
       jms getchar
       dac curr
       sad o4                   " ^D end-of-file sentinel from getchar
       jmp eof

       lac curr
       sad o40                  " space
       jmp next_char
       lac curr
       sad o12                  " newline
       jmp emit_eol

       jms is_digit
       sza
       jmp handle_num
       jms is_alpha
       sza
       jmp handle_ident
       jmp handle_op

handle_num:
       dzm numval
hn_loop:
       lac curr
       tad m060
       dac hn_digit
       lac numval
       alss 1
       dac hn_t2
       lac numval
       alss 3
       tad hn_t2
       tad hn_digit
       dac numval
       jms getchar
       dac curr
       jms is_digit
       sza
       jmp hn_loop
       lac curr
       dac pending
       lac d1
       dac havepend

       lac at_stmt_start
       sza
       jmp hn_label
       lac d1
       sys write; tok_num; 1
       lac numval
       sys write; numval; 1
       dzm at_stmt_start
       jmp next_char
hn_label:
       lac d1
       sys write; tok_label; 1
       lac numval
       sys write; numval; 1
       dzm at_stmt_start
       jmp next_char

handle_ident:
       dzm idlen
       dzm idbuf
       dzm idbuf+1
       dzm idbuf+2
id_loop:
       lac idlen
       tad m06                  " idlen - 6 "
       spa
       jmp id_store
       jmp id_afterstore
id_store:
       jms id_pack
id_afterstore:
       lac idlen
       tad d1
       dac idlen
       jms getchar
       dac curr
       jms is_alnum
       sza
       jmp id_loop
       lac curr
       dac pending
       lac d1
       dac havepend

       lac idlen
       sad d2
       jmp idkwck2
       lac idlen
       sad d4
       jmp idkwck4
       jmp id_var
idkwck2:
       lac idbuf
       sad kw_if
       jmp idemif
       lac idbuf
       sad kw_do
       jmp idemdo
       jmp id_var
idkwck4:
       lac idbuf
       sad kw_goto1
       jmp idkwck4b
       jmp id_var
idkwck4b:
       lac idbuf+1
       sad kw_goto2
       jmp idemgo
       jmp id_var

id_var:
       jms symlookup
       dac symres
       lac d1
       sys write; tok_var; 1
       lac symres
       sys write; symres; 1
       dzm at_stmt_start
       jmp next_char

idemif:
       lac d1
       sys write; tok_if; 1
       dzm at_stmt_start
       jmp next_char
idemdo:
       lac d1
       sys write; tok_do; 1
       dzm at_stmt_start
       jmp next_char
idemgo:
       lac d1
       sys write; tok_goto; 1
       dzm at_stmt_start
       jmp next_char

handle_op:
       lac d1
       sys write; tok_op; 1
       jms emit_val
       dzm at_stmt_start
       jmp next_char

emit_eol:
       lac d1
       sys write; tok_eol; 1
       lac d1
       dac at_stmt_start
       jmp next_char

eof:
       lac d1
       sys write; tok_eof; 1
       sys exit

" --- emit_val: write 'curr' (7-bit ASCII, 0-127) as a (char<<9)
"     packed value word to stdout on fd 1.  Only handle_op (single
"     char punctuation/operators) uses this now; N and V tokens
"     carry raw binary payloads instead (see handle_num, id_var).
emit_val: 0
       lac curr
       alss 9
       tad o40
       dac outval
       lac d1
       sys write; outval; 1
       jmp emit_val i

" --- is_digit / is_alpha / is_alnum: classify 'curr'.  Return
"     nonzero in AC for true, zero for false.  Same range tests
"     as the original one-char lexer, just packaged as callable
"     subroutines so handle_num/handle_ident can share them.
is_digit: 0
       lac curr
       tad m060
       spa
       jmp isd_fail
       lac curr
       tad m072
       sma
       jmp isd_fail
       lac d1
       jmp is_digit i
isd_fail:
       lac d0
       jmp is_digit i

is_alpha: 0
       lac curr
       tad m101
       spa
       jmp isa_lower
       lac curr
       tad m133
       sma
       jmp isa_lower
       lac d1
       jmp is_alpha i
isa_lower:
       lac curr
       tad m141
       spa
       jmp isa_fail
       lac curr
       tad m173
       sma
       jmp isa_fail
       lac d1
       jmp is_alpha i
isa_fail:
       lac d0
       jmp is_alpha i

is_alnum: 0
       jms is_alpha
       sza
       jmp ian_yes
       jms is_digit
       sza
       jmp ian_yes
       lac d0
       jmp is_alnum i
ian_yes:
       lac d1
       jmp is_alnum i

" --- id_pack: pack 'curr' into idbuf at character position idlen
"     (2 chars/word, high half then low half, unused low halves
"     left zero).  Called only while idlen < 6.
id_pack: 0
       lac idlen
       and d1
       sza
       jmp idpklo
       jmp idpkhi
idpkhi:
       lac curr
       alss 9
       dac idtmp
       jms id_wordaddr
       dac idtmp2
       lac idtmp
       dac idtmp2 i
       jmp id_pack i
idpklo:
       jms id_wordaddr
       dac idtmp2
       lac idtmp2 i
       tad curr
       dac idtmp2 i
       jmp id_pack i

id_wordaddr: 0
       lac idlen
       lrss 1
       tad p_idbuf
       jmp id_wordaddr i

" --- symlookup: linear search idbuf (3-word packed name) against
"     the symbol table; insert a new entry if not found.  Returns
"     the variable's index (0-based, assignment order) in AC.
"     Table holds up to symmax entries; overflow is not checked
"     (see BUGS in fort7.1).
symlookup: 0
       dzm symidx
sl_check:
       lac symidx
       sad symcount
       jmp sl_insert
       jmp sl_compare
sl_compare:
       lac symidx
       tad symidx
       tad symidx
       tad p_symnames
       dac slptr0
       lac slptr0
       tad d1
       dac slptr1
       lac slptr0
       tad d2
       dac slptr2

       lac idbuf
       sad slptr0 i
       jmp sl_cmp2
       jmp sl_next
sl_cmp2:
       lac idbuf+1
       sad slptr1 i
       jmp sl_cmp3
       jmp sl_next
sl_cmp3:
       lac idbuf+2
       sad slptr2 i
       jmp sl_found
       jmp sl_next
sl_next:
       lac symidx
       tad d1
       dac symidx
       jmp sl_check

sl_insert:
       lac symcount
       tad symcount
       tad symcount
       tad p_symnames
       dac slptr0
       lac slptr0
       tad d1
       dac slptr1
       lac slptr0
       tad d2
       dac slptr2

       lac idbuf
       dac slptr0 i
       lac idbuf+1
       dac slptr1 i
       lac idbuf+2
       dac slptr2 i

       lac symcount
       dac symres2
       lac symcount
       tad d1
       dac symcount
       lac symres2
       jmp symlookup i

sl_found:
       lac symidx
       jmp symlookup i

" --- getchar: return the next raw 7-bit ASCII source character in AC.
"     Honors a single pushed-back character (havepend/pending),
"     now used generally by handle_num/handle_ident to return the
"     char that ended a number/identifier so it starts the next
"     token.  Returns o4 (^D) at true end of input.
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
       add o400000
       dac ipt
       ral
       lac gcptr i
       szl
       lrss 9
       and o177
       sna
       jmp fetchbuf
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
d2: 2
d4: 4
o4: 4
o12: 012
o40: 040
o177: 0177
m060: -0060
m072: -0072
m06: -06
m101: -0101
m133: -0133
m141: -0141
m173: -0173

" packed 2-char patterns for the reserved words IF and DO, compared
" against idbuf's first word when exactly 2 chars were gathered.
kw_if: 0111106                  " 'I' 'F' "
kw_do: 0104117                  " 'D' 'O' "
" packed patterns for GOTO (4 chars, idbuf's first two words).
kw_goto1: 0107117                " 'G' 'O' "
kw_goto2: 0124117                " 'T' 'O' "

" true only for the very first token of a statement (reset by
" emit_eol, cleared by every token-emitting path); a numeral seen
" while this is true is a statement label, not a numeral constant.
" fort7 has no column-position awareness, so this is the closest
" equivalent of Fortran's columns-1-5 label field it can offer -
" see the BUGS note in fort7.1.
at_stmt_start: 1

curr: 0
pending: 0
havepend: 0
gcptr: 0
outval: 0

numval: 0
hn_digit: 0
hn_t2: 0

idbuf: 0; 0; 0
p_idbuf: idbuf
idlen: 0
idtmp: 0
idtmp2: 0

" symbol table: symmax entries of 3 packed-name words each.
" symmax = 0100 (64 decimal) distinct identifiers per program.
symmax: 0100
symnames: .=.+0300
p_symnames: symnames
symcount: 0
symidx: 0
slptr0: 0
slptr1: 0
slptr2: 0
symres: 0
symres2: 0

" Input character buffer (2 ASCII chars packed per word), same layout
" as the standard cat.s getc buffer.
ipt: 0
eipt: 0
iipt: .+1; .=.+64
o400000: 0400000

" Token tag words, 2 printable ASCII chars packed (char<<9)|char2 so
" they round-trip whole through sys write/read.  N and V tokens are
" followed by ONE raw binary payload word (not ASCII-packed): a
" numeral's value, or a variable's symbol-table index.  P tokens are
" still followed by the ASCII-packed operator character, as before.
tok_num:   0116040              " 'N '
tok_var:   0126040              " 'V '
tok_if:    0106040              " 'F '
tok_do:    0104040              " 'D '
tok_goto:  0107040              " 'G ' "
tok_label: 0123040              " 'S ' - a statement number, not a numeral "
tok_op:    0120040              " 'P '
tok_eol:   0114040              " 'L '
tok_eof:   0105040              " 'E '
