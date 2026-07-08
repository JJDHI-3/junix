/* stdrt -- junix
 *
 *
 * B standard runtime
*/


/* getchr: fetch character number 'idx' out of packed string 'str'.
 * Convention: even idx -> high 9 bits of the word, odd idx -> low
 * 9 bits. (This split is a fixed hardware/runtime fact about how
 * B packs two characters per 18-bit word -- not a creative choice
 * -- so any correct implementation has to honor it.) */
getchr(str, idx) {
	auto word;

	word = str[idx >> 1];
	if (idx & 1)
		return(word & 0777);
	return((word >> 9) & 0777);
}

/* setchr: store character 'ch' into position 'idx' of packed
 * string 'str', leaving the other half of the word untouched. */
setchr(str, idx, ch) {
	auto word, slot;

	slot = idx >> 1;
	word = str[slot];
	if (idx & 1)
		str[slot] = (word & 0777000) | (ch & 0777);
	else
		str[slot] = (word & 0777) | ((ch & 0777) << 9);
	return(ch);
}

/* putnum: print n in the given base (2..16).
 *
 * Digits are peeled off least-significant-first into a small
 * stack buffer, then walked back-to-front so they come out in
 * the correct left-to-right order -- no recursion needed. The
 * most-negative value is handled by working with its magnitude
 * as a bit pattern (mag stays negative in that one case) and
 * correcting the sign of each digit, rather than by adding a
 * digit offset before negating. */
putnum(n, base) {
	auto stk[16];
	auto top, neg, mag, i, d;

	neg = 0;
	mag = n;
	if (n < 0) {
		neg = 1;
		mag = -n;
	}

	top = 0;
	do {
		d = mag % base;
		if (d < 0)
			d = -d;
		stk[top] = d;
		top = top+1;
		mag = mag / base;
	} while (mag != 0);

	if (neg)
		putchar('-');

	i = top-1;
	while (i >= 0) {
		d = stk[i];
		if (d < 10)
			putchar(d + '0');
		else
			putchar(d - 10 + 'a');
		i = i-1;
	}
}

/* fmtprint: minimal printf-style formatter.
 *
 * Specifiers: %d (decimal), %o (octal), %x (hex), %c (char),
 * %s (packed string), %% (literal percent). An unrecognized
 * specifier is echoed as its bare character rather than being
 * silently dropped, so a typo in a format string is visible in
 * the output instead of vanishing.
 *
 * Extra arguments follow B's usual convention: they sit in
 * consecutive words on the stack right after x1, so walking a
 * pointer forward from &x1 visits them in order. */
fmtprint(fmt, x1,x2,x3,x4,x5,x6,x7,x8,x9) {
	auto argp, arg, pos, ch, k;

	pos = 0;
	argp = &x1;

	while ((ch = getchr(fmt, pos)) != '*e') {
		if (ch != '%') {
			putchar(ch);
			pos = pos+1;
			continue;
		}

		pos = pos+1;
		ch = getchr(fmt, pos);

		if (ch == '%') {
			putchar('%');
			pos = pos+1;
			continue;
		}

		arg = *argp;
		argp = argp+1;

		if (ch == 'd')
			putnum(arg, 10);
		else if (ch == 'o')
			putnum(arg, 8);
		else if (ch == 'x')
			putnum(arg, 16);
		else if (ch == 'c')
			putchar(arg);
		else if (ch == 's') {
			k = 0;
			while ((ch = getchr(arg, k)) != '*e') {
				putchar(ch);
				k = k+1;
			}
		} else
			putchar(ch);

		pos = pos+1;
	}
}
