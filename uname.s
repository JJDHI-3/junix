" uname.s -- junix
" exercises only the write/exit syscalls

start:
   lac d1		" fd 1; stdout
   sys write; msg; msglen

   sys exit		" done

" message
msg:
   <J U>
   <N I>
   <X 040
   <1 s>
   <t 040
   <E d>
   <i t>
   <i o>
   <n 012

msglen = .-msg

d1: 1
