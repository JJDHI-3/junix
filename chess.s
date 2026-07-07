" chess -- junix

. = 4096

start:
       lac d1
       sys write; welc; 6
       dzm turn       " White starts (turn = 0)

loop:
       jms prbd

       lac d1
       sys write; prmpt; 4

       " clear input buffer storage locations explicitly
       dzm ibuf
       dzm ibuf+1
       dzm ibuf+2
       dzm ibuf+3

       " read 1st char (from-x)
       lac d0
       sys read; rchar; 1
       spa
       jmp done
       sna
       jmp done
       lac rchar
       lrss 9
       and o177
       dac ibuf

       " read 2nd char (from-y)
       lac d0
       sys read; rchar; 1
       lac rchar
       lrss 9
       and o177
       dac ibuf+1

       " read 3rd char (to-x)
       lac d0
       sys read; rchar; 1
       lac rchar
       lrss 9
       and o177
       dac ibuf+2

       " read 4th char (to-y)
       lac d0
       sys read; rchar; 1
       lac rchar
       lrss 9
       and o177
       dac ibuf+3

" aggressive flush loop: eat EVERYTHING until newline, cr, or empty read
floop:
       " check for special string commands
       lac ibuf
       sad o161      " 'q' for quit
       jmp done
       sad o144      " 'd' for draw (draw request)
       jmp done
       
       lac d0
       sys read; rchar; 1
       spa
       jmp gmove      " if error/empty, proceed to move
       sna
       jmp gmove      " if EOF/nothing left, proceed to move
       
       lac rchar
       lrss 9
       and o177
       sad o12
       jmp gmove      " line feed ends input line
       sad o15
       jmp gmove      " carriage return ends input line
       jmp floop

gmove:
       " validate bounds to protect the board state from corrupt inputs
       lac ibuf
       tad m141     " must be >= 0 ('a')
       spa
       jmp loop     " illegal char, ignore move
       dac fx
       
       lac ibuf+2
       tad m141     " must be >= 0 ('a')
       spa
       jmp loop     " illegal char, ignore move
       dac tx

       " PARSE FROM SQUARE
       lac ibuf+1
       tad m060     " subtract '0'
       cma
       tad d1
       tad d8
       alss 3
       tad fx
       dac fidx

       " PARSE TO SQUARE
       lac ibuf+3
       tad m060     " subtract '0'
       cma
       tad d1
       tad d8
       alss 3
       tad tx
       dac tidx

       " secondary safety bounds check on indexes (0 to 63)
       lac fidx
       spa
       jmp loop
       lac tidx
       spa
       jmp loop

       " CALCULATE MEMORY POINTERS
       lac fidx
       and o77
       tad brdptr
       dac fptr
       
       lac tidx
       and o77
       tad brdptr
       dac tptr

       " VALIDATION CHECK 1: FROM SQUARE CANNOT BE EMPTY ('.')
       lac i fptr
       sad o56
       jmp loop     " can't move from an empty square!

       " VALIDATION CHECK 2: TURN SYSTEM ENFORCEMENT
       lac i fptr
       tad m135     " split uppercase (White) vs lowercase (Black)
       spa
       jmp m_white
       jmp m_black

m_white:
       lac turn
       sza          " is it White's turn? (turn == 0)
       jmp loop     " No, it's Black's turn!
       jmp v_target

m_black:
       lac turn
       sad d1       " is it Black's turn? (turn == 1)
       jmp v_target
       jmp loop     " No, it's White's turn!

v_target:
       " VALIDATION CHECK 3: NO SELF-CAPTURES
       lac i tptr
       sad o56
       jmp do_move  " Target is empty, proceed

       lac i fptr
       tad m135
       spa
       jmp t_white
       jmp t_black

t_white:
       lac i tptr
       tad m135
       spa
       jmp loop     " target is White! Illegal.
       jmp do_move

t_black:
       lac i tptr
       tad m135
       sma
       jmp loop     " target is Black! Illegal.
       jmp do_move

do_move:
       lac i fptr
       dac i tptr
       lac o56       " replace old square with '.'
       dac i fptr

       " PAWN PROMOTION
       " Check if moving piece is a White Pawn ('P' = 0120)
       lac i tptr
       sad o120
       jmp chk_w_promo
       
       " Check if moving piece is a Black Pawn ('p' = 0160)
       sad o160
       jmp chk_b_promo
       jmp chg_turn

chk_w_promo:
       " White pawn promotes if index is in the top row (0 to 7)
       lac tidx
       and o70
       sza
       jmp chg_turn  " not row 8
       lac o121      " 'Q' character
       dac i tptr
       jmp chg_turn

chk_b_promo:
       " Black pawn promotes if index is in the bottom row (56 to 63)
       lac tidx
       and o70
       sad o70
       jmp do_b_promo
       jmp chg_turn
do_b_promo:
       lac o161      " 'q' character
       dac i tptr

chg_turn:
       " TOGGLE TURN FLAG
       lac turn
       sza
       jmp set_w    " if turn was 1, make it 0
       lac d1
       dac turn     " else make it 1
       jmp loop
set_w:
       dzm turn
       jmp loop

done:
       lac d1
       sys write; bye; 2
       sys exit

prbd: 0
       dzm bidx
prrow:
       dzm oidx
prcol:
       lac bidx
       tad brdptr
       dac tptr
       lac i tptr
       alss 9
       tad o40
       dac temp
       
       lac oidx
       tad obufptr
       dac tobuf
       lac temp
       dac i tobuf

       isz bidx
       isz oidx
       lac oidx
       sad d8
       jmp prnl
       jmp prcol
prnl:
       lac obufptr
       tad d8
       dac tobuf
       lac o12
       alss 9
       dac i tobuf

       lac d1
       sys write; obuf; 9

       lac bidx
       sad d64
       jmp i prbd
       jmp prrow

" data section

d0: 0
d1: 1
d8: 8
d64: 64
o12: 012
o15: 015
o40: 040
o56: 056
o70: 070
o77: 077
o120: 0120
o121: 0121
o160: 0160
o161: 0161
o177: 0177
m141: -0141
m060: -0060
m135: -0135
o144: 0144

fx: 0
fidx: 0
tx: 0
tidx: 0
fptr: 0
tptr: 0
temp: 0
bidx: 0
oidx: 0
tobuf: 0
turn: 0

rchar: 0
ibuf: 0; 0; 0; 0; 0
obuf: 0; 0; 0; 0; 0; 0; 0; 0; 0

brdptr: board
obufptr: obuf

welc:
       0112165 " Ju
       0156151 " ni
       0170040 " x 
       0103110 " Ch
       0105123 " es
       0123012 " s\n

prmpt:
       012155  " \n m
       0157166 " o v
       0145077 " e ?
       040000  " space \0

bye:
       0142171 " b y
       0145012 " e \n

" initial board layout
board:
       0162; 0156; 0142; 0161; 0153; 0142; 0156; 0162
       0160; 0160; 0160; 0160; 0160; 0160; 0160; 0160
       0056; 0056; 0056; 0056; 0056; 0056; 0056; 0056
       0056; 0056; 0056; 0056; 0056; 0056; 0056; 0056
       0056; 0056; 0056; 0056; 0056; 0056; 0056; 0056
       0056; 0056; 0056; 0056; 0056; 0056; 0056; 0056
       0120; 0120; 0120; 0120; 0120; 0120; 0120; 0120
       0122; 0116; 0102; 0121; 0113; 0102; 0116; 0122
