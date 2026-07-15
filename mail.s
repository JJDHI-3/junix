" mail -- junix

start:
        -1
        sys intrp

        "sys chdir; spool
        "spa
        "  jmp badfile

        sys open; mailbox; 0
        spa
          jmp badfile
        dac fi

1:
        jms getc
        sad o4
          jmp done
        jms putc
        jmp 1b


badfile:
        lac d1
        sys write; errmsg; errmsgs
        sys exit


done:
        lac noc
        sna
          sys exit
        and d1
        sna cla
          jmp 2f
        jms putc
        jmp done

2:
        lac noc
        rcr
        dac 1f
        lac fo
        sys write; iopt+1; 1:..
        sys exit


errmsg:
        <no>;040;<ma>;<il>;015;012
errmsgs = .-errmsg


mailbox:
        <le>;<af>;<le>;<t7>

spool:
        <sp>;<oo>;154040;040040


getc: 0
        lac ipt
        sad eipt
          jmp 1f
        dac 2f
        add o400000
        dac ipt
        ral
        lac 2f i
        szl
          lrss 9
        and o177
        sna
          jmp getc+1
        jmp getc i

1:
        lac fi
        sys read; iipt+1; 64
        sna
          jmp 1f
        tad iipt
        dac eipt
        lac iipt
        dac ipt
        jmp getc+1

1:
        lac o4
        jmp getc i


putc: 0
        and o177
        dac 2f+1
        lac opt
        dac 2f
        add o400000
        dac opt

        spa
          jmp 1f
        lac 2f i
        xor 2f+1
        jmp 3f

1:
        lac 2f+1
        alss 9

3:
        dac 2f i
        isz noc
        lac noc
        sad d128
          skp
        jmp putc i

        lac fo
        sys write; iopt+1; 64
        lac iopt
        dac opt
        dzm noc
        jmp putc i


2:
        0;0


ipt:
        0

eipt:
        0

iipt:
        .+1; .=.+64

fi:
        0

opt:
        .+2

iopt:
        .+1; .=.+64

noc:
        0

fo:
        1


d1:
        1

o4:
        4

o400000:
        0400000

o177:
        0177

d128:
        128
