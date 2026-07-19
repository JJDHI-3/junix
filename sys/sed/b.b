/* Junix B Compiler
 *
 *
 * (C) 2016 Robert Swierczek, GPL3
*/

main() {
  extrn stab, atend, symend;

  while (!atend) {
    symend = stab + 51;   /* rewind past the pre-loaded keyword entries */
    topdef();
    labelend();
  }
}

/* Look up sbuf's text in the symbol table, inserting a fresh entry (with
   class 0, "unclassified") if it isn't already there. Every symbol table
   record is laid out as [class, value, name-bytes..., 0]. */
findsym() {
  extrn stab, sbuf, atend, symend;
  auto ep, tp, rec;

  rec = stab;
  while (rec < symend) {
    ep = rec + 2;
    tp = sbuf;
    while (*ep==*tp) {
      if (!*ep)
        return(rec);
      ep = ep+1;
      tp = tp+1;
    }
    while (*ep)
      ep = ep+1;
    rec = ep+1;
  }
  tp = sbuf;
  if (symend >= stab + 290) {
    errmsg('sf'); /* symbol table full */
    atend = 1;
    return(rec);
  }
  *symend = 0;
  symend[1] = 0;
  symend = symend+2;
  while (*symend = *tp) {
    symend = symend+1;
    tp = tp+1;
  }
  symend = symend+1;
  return(rec);
}

/* Pull the next token out of the input stream. Returns a small integer
   token code; for identifiers/keywords the matching symbol-table record
   is also left in curid, and for numeric/keyword tokens the value is
   left in tokval. */
lex() {
  extrn sbuf, chtab, pushsym, pushch, atend, lineno, curid, tokval;
  auto rdx, ch, cls, tp;

  if (pushsym>=0) {
    ch = pushsym;
    pushsym = -1;
    return(ch);
  }
  if (pushch) {
    ch = pushch;
    pushch = 0;
  } else {
    if (atend)
      return(0);
    ch = read();
  }
scan:
  cls = chtab[ch];

  if (cls==0) { /* end of file */
    atend = 1;
    return(0);
  }

  if (cls==126) { /* space/tab/newline/etc: skip it */
    if (ch=='*n')
      lineno = lineno+1;
    ch = read();
    goto scan;
  }

  if (ch=='=')
    return(match2('=',80,60));

  if (ch=='<')
    return(match2('=',63,62));

  if (ch=='>')
    return(match2('=',65,64));

  if (ch=='!')
    return(match2('=',34,61));

  if (ch=='$') { /* $( and $) are the alternate spellings of { and } */
    if (match2('(',0,1))
      return(2);
    if (match2(')',0,1))
      return(3);
  }
  if (ch=='/') {
    if (match2('**',1,0))
      return(43); /* plain division */
skipcmt:
    ch = read();
skipcmt1:
    if (ch==4) {
      atend = 1;
      errmsg('**/'); /* comment never closed before eof */
      return(0);
    }
    if (ch=='*n')
      lineno = lineno+1;
    if (ch!='**')
      goto skipcmt;
    ch = read();
    if (ch!='/')
      goto skipcmt1;
    ch = read();
    goto scan;
  }
  if (cls==124) { /* digit: 0 prefix means octal, else decimal */
    tokval = 0;
    if (ch=='0')
      rdx = 8;
    else
      rdx = 10;
    while(ch >= '0' & ch <= '9') {
      tokval = tokval*rdx + ch -'0';
      ch = read();
    }
    pushch = ch;
    return(21);
  }
  if (ch=='*'') { /* quote mark opens a character constant */
    charlit();
    return(21);
  }
  if (cls==123) { /* letter: collect an identifier/keyword */
    tp = sbuf;
    while(cls==123 | cls==124) {
      if (tp<sbuf+9)  {
        *tp = ch;
        tp = tp+1;
      }
      cls = chtab[ch = read()];
    }
    *tp = 0;
    pushch = ch;
    curid = findsym();
    if (curid[0]==1) {
      tokval = curid[1];
      return(19); /* reserved word */
    }
    return(20); /* plain identifier */
  }
  if (cls==127) { /* not a character this language understands */
    errmsg('sy');
    ch = read();
    goto scan;
  }
  return(chtab[ch]);
}

/* One-character lookahead helper for two-character tokens: if the next
   input character is 'want', consume it and answer 'hit'; otherwise leave
   it pending and answer 'miss'. */
match2(want,miss,hit) {
  extrn pushch;

  if (!pushch)
    pushch = read();
  if (pushch != want)
    return(miss);
  pushch = 0;
  return(hit);
}

/* Read a 'x' or 'xy' character constant, leaving its packed value in
   tokval. */
charlit() {
  extrn tokval;
  auto ch;

  tokval = 0;
  if ((ch = decesc('*'')) < 0)
    return;
  tokval = ch;
  if ((ch = decesc('*'')) < 0)
    return;
  tokval = tokval * 512 + ch;
  if (decesc('*'') >= 0)
    errmsg('cc'); /* too many characters in the constant */
}

/* Read a "..." string body, emitting one packed data word per pair of
   characters (with a final 2048/… tag marking the terminator), and
   return the word count. */
strlit() {
  auto cnt, ch1, ch2;

  cnt = 1;
collect:
  if ((ch1 = decesc('"')) < 0) {
    emitnum(2048);
    write('*n');
    return(cnt);
  }
  if ((ch2 = decesc('"')) < 0) {
    emitnum(ch1*512+4);
    write('*n');
    return(cnt);
  }
  emitnum(ch1*512+ch2);
  write('*n');
  cnt = cnt+1;
  goto collect;
}

/* Read one character out of a char/string literal body, decoding the
   '*' escapes this dialect uses in place of backslash escapes. Returns
   -1 (without consuming anything further) once 'term' is reached. */
decesc(term) {
  extrn pushch;
  auto ch;

  if ((ch=read())==term)
    return(-1);

  if (ch=='*n' | ch==0 | ch==4) {
    errmsg('cc'); /* literal runs past end of line/file */
    pushch = ch;
    return(-1);
  }

  if (ch=='**') {
    ch=read();

    if (ch=='0')
      return(0);

    if (ch=='e')
      return(4);

    if (ch=='(')
      return('{');

    if (ch==')')
      return('}');

    if (ch=='t')
      return('*t');

    if (ch=='r')
      return('*r');

    if (ch=='n')
      return('*n');
  }
  return(ch);
}

/* Recursive-descent expression compiler. prec caps which operators are
   allowed to bind at this level (used to encode precedence/associativity)
   -- each production emits its own code immediately rather than building
   any intermediate tree. */
cexpr(prec) {
  extrn pushsym, curid, tokval, labelno;
  auto tk;

  tk = lex();

  if (tk==21) { /* numeric literal */
numlit:
    if ((tokval & 017777)==tokval) {
      emit('c',tokval); /* small constant: consop */
      goto more;
    }
    emit('n',5); /* out-of-range constant: litrl */
    emitnum(tokval);
    write('*n');
    goto more;
  }

  if (tk==122) { /* string literal: emit its address as a value */
    write('x ');
    write('.+');
    write('2*n');
    write('t ');
    write('2f');
    write('*n');
    write('.+');
    write('1*n');
    strlit();
    write('2:');
    write('*n');
    goto more;
  }

  if (tk==20) { /* identifier */
    if (*curid==0) { /* first time we've seen this name */
      if ((pushsym=lex())==6) { /* followed by '(' => a function */
        *curid = 6; /* treat as extrn */
      } else {
        *curid = 2; /* an as-yet-undeclared internal name */
        curid[1] = labelno;
        labelno = labelno+1;
      }
    }
    if (*curid==5) /* auto variable: frame-relative */
      emit('a',curid[1]);
    else {
      write('x ');
      if (*curid==6) { /* extrn: refer to it by its source name */
        write('.');
        emitname(curid+2);
      } else { /* internal: refer to it by its generated label */
        write('1f');
        write('+');
        emitnum(curid[1]);
      }
      write('*n');
    }
    goto more;
  }

  if (tk==34) { /* ! */
    cexpr(1);
    emit('u',4); /* unot */
    goto more;
  }

  if (tk==41) { /* unary minus, or fold "- <number>" into one literal */
    pushsym = lex();
    if (pushsym==21) {
      pushsym = -1;
      tokval = -tokval;
      goto numlit;
    }
    cexpr(1);
    emit('u',2); /* umin */
    goto more;
  }

  if (tk==47) { /* & : address-of */
    cexpr(1);
    emit('u',1); /* uadr */
    goto more;
  }

  if (tk==42) { /* * : dereference */
    cexpr(1);
    emit('u',3); /* uind */
    goto more;
  }

  if (tk==6) { /* ( : parenthesized sub-expression */
    pushsym = tk;
    parexpr();
    goto more;
  }
  errmsg('ex'); /* expression expected here */

more:
  tk = lex();

  if (prec>=14 & tk==80) { /* = */
    cexpr(14);
    emit('b',1); /* asg */
    goto more;
  }
  if (prec>=10 & tk==48) { /* | or ^ (this dialect doesn't distinguish) */
    cexpr(9);
    emit('b',2); /* bor */
    goto more;
  }
  if (prec>=8 & tk==47) { /* & */
    cexpr(7);
    emit('b',3); /* band */
    goto more;
  }
  if (prec>=7 & tk>=60 & tk<=61) { /* == != */
    cexpr(6);
    emit('b',tk-56); /* beq bne */
    goto more;
  }
  if (prec>=6 & tk>=62 & tk<=65) { /* <= < >= > */
    cexpr(5);
    emit('b',tk-56); /* ble blt bge bgt */
    goto more;
  }
  if (prec>=4 & tk>=40 & tk<=41) { /* + - */
    cexpr(3);
    emit('b',tk-28); /* badd bmin */
    goto more;
  }
  if (prec>=3 & tk>=42 & tk<=43) { /* * / */
    cexpr(2);
    emit('b',tk-27); /* bmul bdiv */
    goto more;
  }
  if (prec>=3 & tk==44) { /* % */
    cexpr(2);
    emit('b',14); /* bmod */
    goto more;
  }
  if (tk==4) { /* [ : subscript */
    cexpr(15);
    if (lex() != 5)
      errmsg('[]'); /* missing closing ] */
    emit('n',4); /* vector */
    goto more;
  }
  if (tk==6) { /* ( : call */
    tk = lex();
    if (tk==7) /* no arguments */
      emit('n',1); /* mcall */
    else {
      emit('n',2); /* mark: begin an argument list */
      pushsym = tk;
      while (tk!=7) {
        cexpr(15);
        tk = lex();
        if (tk!=7 & tk!=9) { /* neither ')' nor ',' */
          errmsg('ex');
          return;
        }
      }
      emit('n',3); /* call */
    }
    goto more;
  }

  pushsym = tk;
}

/* Compile "( expr )" as used by if/while conditions and by return(...). */
parexpr() {
  if (lex()==6) {
    cexpr(15);
    if (lex()==7)
      return;
  }
  errmsg('()'); /* malformed parenthesized expression */
}

/* Parse one comma-separated run of names after auto/extrn/a parameter
   list, classifying each in the symbol table as it goes. kind selects
   which case we're in: 6 for extrn, 8 for a parameter list, or (for
   auto) the actual byte-count-of-array-marker keyword code. */
decllist(kind) {
  extrn curid, tokval, framesz;
  auto tk;

  while((tk=lex())==20) {
    if (kind==6) { /* extrn: no frame slot to hand out */
      *curid = 6;
      tk = lex();
    } else { /* auto or parameter: gets the next frame slot */
      *curid = 5;
      curid[1] = framesz;
      tk = lex();
      if (kind==5 & tk==21) { /* "auto name size;" reserves an array */
        emit('y',framesz); /* aryop */
        framesz = framesz + tokval;
        tk = lex();
      }
      framesz = framesz+1;
    }
    if (tk!=9) /* not a comma: the list has ended */
      goto done;
  }
done:
  if (tk==1 & kind!=8 | tk==7 & kind==8) /* auto/extrn end in ';', params in ')' */
    return;
syntax:
  errmsg('[]'); /* malformed declaration */
}

/* Parse and compile one top-level definition: a function body, or a
   scalar/vector data definition. */
topdef() {
  extrn pushsym, curid, tokval, framesz;
  auto tk, cnt;

  tk = lex();
  if (tk==0 | tk==1) /* eof, or a stray ';' between definitions */
    return;

  if (tk!=20) /* every definition starts with a name */
    goto syntax;

  curid[0] = 6; /* every top-level name is, by definition, extrn */
  write('.');
  emitname(curid + 2);
  write(':');
  tk=lex();

  if (tk==2 | tk==6) { /* $( or ( : this is a function */
    write('.+');
    write('1*n');
    framesz = 2; /* slots 0,1 are reserved for the return address/link */
    if (tk==6) { /* has a parameter list */
      decllist(8);
      if ((tk=lex())!=2) /* the body must open with $( */
        goto syntax;
    }
    while((tk=lex())==19 & tokval<10) /* leading auto/extrn declarations */
      decllist(tokval);
    pushsym = tk;
    emit('s',framesz); /* setop: reserve the stack frame */
    block();
    emit('n',7); /* retrn */
    return;
  }

  if (tk==41) { /* scalar initialized with a negative constant */
    if (lex()!=21)
      goto syntax;
    emitnum(-tokval);
    write('*n');
    return;
  }

  if (tk==21) { /* scalar initialized with a constant */
    emitnum(tokval);
    write('*n');
    return;
  }

  if (tk==1) { /* bare scalar, no initializer */
    write('0*n');
    return;
  }

  if (tk==4) { /* [ : a vector definition */
    cnt = 0;
    if ((tk=lex())==21) { /* explicit element count */
      cnt = tokval;
      tk = lex();
    }
    if (tk!=5) /* missing closing ] */
      goto syntax;
    write('.+');
    write('1*n');
    if ((tk=lex())==1) /* no initializer list */
      goto done;
    while (tk==21 | tk==41) { /* a list of (possibly negative) constants */
      if (tk==41) {
        if (lex()!=21)
          goto syntax;
        tokval = -tokval;
      }
      emitnum(tokval);
      write('*n');
      cnt = cnt-1;
      if ((tk=lex())==1)
        goto done;
      if (tk!=9)
        goto syntax;
      else
        tk = lex();
    }
    goto syntax;
done:
    if (cnt>0) { /* pad out any remaining, uninitialized elements */
      write('.=');
      write('.+');
      emitnum(cnt);
      write('*n');
    }
    return;
  }

  if (tk==0)
    return;

syntax:
  errmsg('xx'); /* unrecognized top-level definition */
  dostmt();
}

/* Compile a "$( ... $)" run of statements. */
block() {
  extrn pushsym, atend;
  auto tk;

  while (!atend) {
    if ((tk = lex())==3) /* $) closes the block */
      return;
    pushsym = tk;
    dostmt();
  }
  errmsg('$)'); /* block never closed before eof */
}

/* Compile a single statement: a label, a compound block, a keyword
   statement (goto/return/if/while), or an expression-statement. */
dostmt() {
  extrn pushsym, pushch, curid, tokval, labelno, framesz;
  auto tk, l1, l2;

next:
  tk = lex();

  if (tk==0) {
    errmsg('fe'); /* function ended without a closing statement */
    return;
  }

  if (tk==1 | tk==3) /* an empty ';' or the block's closing $) */
    return;

  if (tk==2) { /* nested $( ... $) */
    block();
    return;
  }

  if (tk==19) { /* a reserved word */

    if (tokval==10) { /* goto expr; */
      cexpr(15);
      emit('n',6); /* goto */
      goto semi;
    }

    if (tokval==11) { /* return [(expr)]; */
      if ((pushsym=lex())==6)
        parexpr();
      emit('n',7); /* retrn */
      goto semi;
    }

    if (tokval==12) { /* if (expr) stmt [else stmt] */
      parexpr();
      l1 = labelno;
      labelno = labelno+1;
      brfalse(l1);
      dostmt();
      tk = lex();
      if (tk==19 & tokval==14) { /* else */
        l2 = labelno;
        labelno = labelno+1;
        brjump(l2);
        setlabel(l1);
        dostmt();
        setlabel(l2);
        return;
      }
      pushsym = tk;
      setlabel(l1);
      return;
    }

    if (tokval==13) { /* while (expr) stmt */
      l1 = labelno;
      labelno = labelno+1;
      setlabel(l1);
      parexpr();
      l2 = labelno;
      labelno = labelno+1;
      brfalse(l2);
      dostmt();
      brjump(l1);
      setlabel(l2);
      return;
    }

    errmsg('sx'); /* unhandled reserved word here */
    goto syntax;
  }

  if (tk==20 & pushch==':') { /* "name:" is a label */
    pushch = 0;
    if (!*curid) {
      *curid = 2;
      curid[1] = labelno;
      labelno = labelno+1;
    } else if (*curid != 2) {
      errmsg('rd'); /* name already means something else */
      goto next;
    }
    setlabel(curid[1]);
    goto next;
  }

  pushsym = tk;
  cexpr(15);
  emit('s',framesz); /* setop */

semi:
  tk = lex();
  if (tk==1)
    return;

syntax:
  errmsg('sz'); /* statement didn't end where expected */
  goto next;
}

/* Once a function body is fully compiled, its internal (goto-target and
   auto-variable-address) labels all live at fixed offsets from a single
   anchor point; emit that anchor and the label table now that labelno
   tells us how many entries it needs. */
labelend() {
  extrn labelno;
  auto i;

  if (!labelno)
    return;
  write('1:');
  i = 0;
  while (i < labelno) {
    write('l');
    emitnum(i);
    write('*n');
    i = i+1;
  }
  labelno = 0;
}

/* Emit one "opcode value" line of generated assembly. */
emit(op,val) {
  write(op);
  write(' ');
  emitnum(val);
  write('*n');
}

/* Emit a conditional branch: jump to internal label n if the value on
   top of the (target program's) expression stack is false. */
brfalse(n) {
  write('f '); /* ifop */
  write('1f');
  write('+');
  emitnum(n);
  write('*n');
}

/* Emit an unconditional jump to internal label n. */
brjump(n) {
  write('x ');
  write('1f');
  write('+');
  emitnum(n);
  emit('*nn',6); /* '*n' ends this line, 'n' starts the next: goto */
}

/* Mark the current output position as internal label n's target. */
setlabel(n) {
  write('l');
  emitnum(n);
  write('=.');
  write('*n');
}

/* Recursive decimal-digit printer (no sign handling; see emitnum). */
digits(v) {
  if (v > 9) {
    digits(v / 10);
    v = v % 10;
  }
  write(v + '0');
}

/* Print a signed integer in decimal. */
emitnum(v) {
  if (v < 0) {
    write('-');
    v = -v;
  }
  digits(v);
}

/* Print a NUL-terminated run of characters, such as a symbol's stored
   name, one character at a time. */
emitname(p) {
  while (*p) {
    write(*p);
    p = p+1;
  }
}

/* Report a two-character diagnostic tag plus the current line number.
   Diagnostics are routed to fd 1 regardless of where compiled output is
   currently headed, then the previous destination is restored. Once 20
   diagnostics have fired (or we're already past eof), further errors are
   swallowed and compilation is abandoned. */
errmsg(tag) {
  extrn lineno, atend, curid, errcnt, fout;
  auto saved;

  if (atend | errcnt==20) {
    atend = 1;
    return;
  }
  errcnt = errcnt+1;
  flush();
  saved = fout;
  fout = 1;
  write(tag);
  write(' ');
  if (tag=='rd' | tag=='un') { /* these two tags name the offending symbol */
    emitname(curid + 2);
    write(' ');
  }
  digits(lineno);
  write('*n');
  flush();
  fout = saved;
}

/* storage: the symbol table pre-loaded with this dialect's seven
   reserved words, each stored as [class=1, value, name bytes..., 0]. */

stab[300]
  1, 5,'a','u','t','o', 0 ,
  1, 6,'e','x','t','r','n', 0 ,
  1,10,'g','o','t','o', 0 ,
  1,11,'r','e','t','u','r','n', 0 ,
  1,12,'i','f', 0 ,
  1,13,'w','h','i','l','e', 0 ,
  1,14,'e','l','s','e', 0 ;

/* character class table: 0 = eof, 123 = letter, 124 = digit, 126 = space,
   127 = illegal; everything else is that character's own token code. */
chtab[]
    0,127,127,127,  0,127,127,127,  /* NUL SOH STX ETX EOT ENQ ACK BEL */
  127,126,126,127,127,127,127,127,  /* BS  TAB LF  VT  FF  CR  SO  SI  */
  127,127,127,127,127,127,127,127,  /* DLE DC1 DC2 DC3 DC4 NAK SYN ETB */
  127,127,127,127,127,127,127,127,  /* CAN EM  SUB ESC FS  GS  RS  US  */
  126, 34,122,127,127, 44, 47,121,  /* SPC  !   "   #   $   %   &   '  */
    6,  7, 42, 40,  9, 41,127, 43,  /*  (   )   *   +   ,   -   .   /  */
  124,124,124,124,124,124,124,124,  /*  0   1   2   3   4   5   6   7  */
  124,124,  8,  1, 63, 80, 65, 90,  /*  8   9   :   ;   <   =   >   ?  */
  127,123,123,123,123,123,123,123,  /*  @   A   B   C   D   E   F   G  */
  123,123,123,123,123,123,123,123,  /*  H   I   J   K   L   M   N   O  */
  123,123,123,123,123,123,123,123,  /*  P   Q   R   S   T   U   V   W  */
  123,123,123,  4,127,  5, 48,127,  /*  X   Y   Z   [   \   ]   ^   _  */
  127,123,123,123,123,123,123,123,  /*  `   a   b   c   d   e   f   g  */
  123,123,123,123,123,123,123,123,  /*  h   i   j   k   l   m   n   o  */
  123,123,123,123,123,123,123,123,  /*  p   q   r   s   t   u   v   w  */
  123,123,123,  2, 48,  3,127,127;  /*  x   y   z   {   |   }   ~  DEL */

sbuf[10];
pushsym -1;
pushch;
atend;
lineno 1;
curid;
symend;
tokval;
labelno;
errcnt;
framesz;
