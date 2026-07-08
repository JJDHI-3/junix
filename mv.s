" mv -- junix

" mv file1 file2 [file3 file4 [file5 file6] ...]
"
" Moves (renames) in pairs: file1 to file2, file3 to file4 etc.

   lac 017777			" Skip past argc and save
   tad d1			" argv[0] (our name) into name2
   dac name2			" We will skip past it later

loop:
   lac 017777 i			" Any arguments left?
   sad d4
     sys exit			" 4 words = no args left, exit
   sad d8			" Do we have 2 args?
     jmp unbal			" No, an unbalanced set of arguments
   tad dm8			" Subtract 8 (two args) from the argc
   dac 017777 i			" and save it
   lac name2			
   tad d4
   dac name1			" Advance to the next pair of filenames
   tad d4
   dac name2
   sys rename; name1: 0; name2: 0	" Rename name1 to name2
   spa
     jmp error			" Rename error
   jmp loop			" Loop back to deal with the next arguments

error:				" File error, print out the name1 on
   lac name1			" standard output, fd 1 followed by " ?\n"
   dac 1f
   lac d1			
   sys write; 1:0; 4
   lac d1
   sys write; mes; 1
   lac name2			" Then do the same with name2
   dac 1f
   lac d1
   sys write; 1: 0; 4
   lac d1
   sys write; mes; 2
   jmp loop			" Loop back to deal with the next arguments

mes:
   040000;077012			" String literal: " ?\n"

unbal:				" We had an unbalanced set of arguments
   lac name2			" so print out the name after name2
   tad d4			" on standard output followed by " ?\n"
   dac 1f
   lac d1
   sys write; 1: 0; 4
   lac d1
   sys write; mes; 2
   sys exit

d1: 1				" Numeric constants
d4: 4
d8: 8
dm8: -8
