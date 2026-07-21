SUM = 0
      DO 10 I = 1, 10
      SQ = I * I
      SUM = SUM + SQ
   10 CONTINUE
      DIFF = SUM - 100
      IF (DIFF) 20, 30, 40
   20 X = 1
      GOTO 50
   30 X = 2
      GOTO 50
   40 X = 3
   50 Y = (SUM + DIFF) * 2 - 1
