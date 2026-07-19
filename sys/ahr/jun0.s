" jun0 -- paper bootstrap

   iof                   " interrupts off for the duration of the boot
   caf                   " force controller/CPU to known reset state
   dscs                  " clear disk status register

   -4096; dslw            " negative word count: full 4K-word image
                          " (literal value — this is a fixed two's-
                          " complement count required by the word-
                          " count register, not an address)
   cla; dslm              " transfer target begins at core address 0

   lac trk; alss 8        " shift track number into upper address field
   xor rd_op; dsld        " merge read-function opcode; load disk address
   lac go_bit; dsls       " issue start command

poll:
   dssf; jmp poll         " wait for transfer-done flag

   dsrs; spa; hlt         " halt on controller error, else continue
   jmp 0100               " transfer control to loaded system image

rd_op:  0300000           " read-function opcode (address-field low bits)
go_bit: 02000             " start/go command bit
trk:    0                 " target track (0-9 -> physical tracks 180-189;
                          " set before assembling/running)
