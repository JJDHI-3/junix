# ===== Tools =====
AS      = ./third/as7
MKFS    = ./third/mkfs7
A7OUT   = ./third/a7out
BC      = ./third/bc
SIMH    = pdp7
ASARGS  = -f ptr
BINDIR  = bin
# ===== Kernel sources =====
KERNEL = sop.s jun1.s jun2.s jun3.s jun4.s jun5.s jun6.s jun7.s jun8.s
# ===== Userland binaries =====
CMD = init sh ls cat as chmod chown mv cp uname chrm adm dsw rm stat utm chess roff fort7 fort8 fort9 db mail ln
# Declare non-file targets as PHONY
.PHONY: all dirs kernel run clean selfhost
# ===== Default =====
all: dirs $(BC) kernel boot.rim image.fs
# ===== Create bin dir =====
dirs:
	mkdir -p $(BINDIR)
# ===== Kernel build =====
a.out: $(KERNEL)
	$(AS) -f ptr -o a.out $(KERNEL)
	$(AS) -n -f list -o kernel.lst $(KERNEL)
boot.rim: sop.s jun0.s
	$(AS) -f rim -o boot.rim sop.s jun0.s
coldboot.rim: sop.s jun9.s
	$(AS) -f rim -o coldboot.rim sop.s jun9.s
kernel: a.out
# ===== Userland build =====
$(BINDIR)/%: %.s
	$(AS) $(ASARGS) -o $@ $<
# Fixed: Target now matches the actual file generated
$(BC): ./third/b.c
	gcc -Wno-multichar ./third/b.c -o ./third/bc
# Fixed: Added dependencies so b.s rebuilds when compiler or source changes
b.s: b.b $(BC)
	$(BC) b.b b.s
# ===== Multi-file programs =====
$(BINDIR)/ed: ed1.s ed2.s
	$(AS) $(ASARGS) -o $@ $^
$(BINDIR)/dskio: sop.s dskio.s
	$(AS) $(ASARGS) -o $@ $^
$(BINDIR)/dsksav: dsksav.s sop.s dskio.s
	$(AS) $(ASARGS) -o $@ $^
$(BINDIR)/dskres: dskres.s sop.s dskio.s
	$(AS) $(ASARGS) -o $@ $^
$(BINDIR)/ttt: ttt1.s ttt2.s
	$(AS) $(ASARGS) -o $@ $^

$(BINDIR)/st: fop.s st1.s st2.s st3.s st4.s st5.s st6.s st7.s
	$(AS) $(ASARGS) -o $@ $^

# Fixed: bl.s (runtime startup/IO code) must be assembled FIRST -- it holds
# the entry jump and the .read/.write/.flush/.fout routines that b.s calls
# via extrn. Listing it last (as b.s bi.s bl.s) put b.s's code at address 0
# instead of bl.s's startup jump, producing a binary that crashes immediately
# ("Unknown syscall 4097") and never runs far enough to write anything.
$(BINDIR)/b: bl.s b.s bi.s
	$(AS) $(ASARGS) -o $@ $^
# ===== Filesystem =====
image.fs: a.out proto $(BINDIR)/init $(BINDIR)/sh $(BINDIR)/ls $(BINDIR)/cat $(BINDIR)/as $(BINDIR)/chmod $(BINDIR)/chown $(BINDIR)/ed $(BINDIR)/cp $(BINDIR)/mv $(BINDIR)/uname $(BINDIR)/chrm $(BINDIR)/adm $(BINDIR)/dskio $(BINDIR)/dsksav $(BINDIR)/dskres $(BINDIR)/dsw $(BINDIR)/rm $(BINDIR)/stat $(BINDIR)/utm $(BINDIR)/b $(BINDIR)/fort7 $(BINDIR)/fort8 $(BINDIR)/fort9 $(BINDIR)/roff $(BINDIR)/chess $(BINDIR)/db $(BINDIR)/mail $(BINDIR)/ttt $(BINDIR)/st $(BINDIR)/ln
	$(MKFS) -k a.out proto
# ===== Run in SIMH =====
run: all
	clear
	$(SIMH) jun.cfg
# ===== Test user programs =====
test-%: $(BINDIR)/%
	$(A7OUT) $<
# Fixed: added a dedicated self-hosting check. test-% (above) invokes a7out
# with no extra arguments, so the emulated program sees argc==1 and falls
# back to reading stdin / writing stdout -- it never gets an input or output
# filename, so it can never create a b.s file no matter what. Self-hosting
# needs three arguments (the binary, the B source, and the output filename),
# and a7out truncates every argument to 8 characters INCLUDING the extension,
# so the output name here is kept short deliberately.
selfhost: $(BINDIR)/b b.b
	$(A7OUT) $(BINDIR)/b b.b b2.s
	diff b.s b2.s && echo "self-host OK: output matches the bootstrap compile"
# ===== Clean =====
clean:
	rm -rf $(BINDIR)
	rm -f *.out kernel.lst image.fs boot.rim $(BC) b.s b2.s
