# ===== Tools =====
# third/ is a SIBLING of source/ (../third), not a subdirectory of it.
THIRD   = ../third
AS      = $(THIRD)/as7
MKFS    = $(THIRD)/mkfs7
A7OUT   = $(THIRD)/a7out
BC      = $(THIRD)/bc
SIMH    = pdp7
ASARGS  = -f ptr
BINDIR  = bin

# ===== Source tree layout =====
# jun0.s/jun1.s..jun9.s, jun.rc, maksys.s, trysys.s, op.s, sysmap, and
# sop.s all live in sys/ahr. Userland .s/.b source (as.s, sh.s, ls.s, ...)
# lives in sys/sed.
#
# NOTE: vpath only helps *make* locate prerequisites for dependency
# tracking -- it does NOT rewrite the filenames actually passed into a
# recipe's command line. Since as7 is invoked with literal filenames
# (as7 sop.s jun1.s ...) and looks them up relative to the cwd, every
# name handed to $(AS)/$(BC) below must be a real, explicit path -- vpath
# alone is not enough here.
AHR = ../sys/ahr
SED = ../sys/sed

vpath %.b $(SED)
vpath %.c $(THIRD)

# ===== Kernel sources (explicit paths -- see note above) =====
KERNEL = $(AHR)/sop.s $(AHR)/jun1.s $(AHR)/jun2.s $(AHR)/jun3.s $(AHR)/jun4.s $(AHR)/jun5.s $(AHR)/jun6.s $(AHR)/jun7.s $(AHR)/jun8.s

# ===== Userland binaries (single-file: built via the %.s pattern rule) =====
CMD = init sh ls cat as chmod chown mv cp uname chrm adm dsw rm stat utm chess roff fort7 fort8 fort9 db mail ln rn

# ===== Userland binaries (multi-file: built via dedicated rules below) =====
MULTI = ed dskio dsksav dskres b ttt st

# Declare non-file targets as PHONY
.PHONY: all dirs kernel run clean selfhost stage

# ===== Default =====
all: dirs $(BC) kernel boot.rim image.fs

# ===== Create bin dir =====
dirs:
	mkdir -p $(BINDIR)

# ===== Kernel build =====
# $(KERNEL) resolves each name via vpath: sop.s -> sys/sed, jun*.s -> sys/ahr
a.out: $(KERNEL)
	$(AS) -f ptr -o a.out $(KERNEL)
	$(AS) -n -f list -o kernel.lst $(KERNEL)

boot.rim: $(AHR)/sop.s $(AHR)/jun0.s
	$(AS) -f rim -o boot.rim $(AHR)/sop.s $(AHR)/jun0.s

coldboot.rim: $(AHR)/sop.s $(AHR)/jun9.s
	$(AS) -f rim -o coldboot.rim $(AHR)/sop.s $(AHR)/jun9.s

kernel: a.out

# ===== Userland build (explicit paths -- see vpath note above) =====
$(BINDIR)/%: $(SED)/%.s
	$(AS) $(ASARGS) -o $@ $<

$(BC): b.c
	gcc -Wno-multichar $< -o $(BC)

b.s: b.b $(BC)
	$(BC) $< b.s

# ===== Multi-file programs =====
$(BINDIR)/ed: $(SED)/ed1.s $(SED)/ed2.s
	$(AS) $(ASARGS) -o $@ $^

$(BINDIR)/dskio: $(AHR)/sop.s $(SED)/dskio.s
	$(AS) $(ASARGS) -o $@ $^

$(BINDIR)/dsksav: $(SED)/dsksav.s $(AHR)/sop.s $(SED)/dskio.s
	$(AS) $(ASARGS) -o $@ $^

$(BINDIR)/dskres: $(SED)/dskres.s $(AHR)/sop.s $(SED)/dskio.s
	$(AS) $(ASARGS) -o $@ $^

$(BINDIR)/ttt: $(SED)/ttt1.s $(SED)/ttt2.s
	$(AS) $(ASARGS) -o $@ $^

$(BINDIR)/st: $(SED)/fop.s $(SED)/st1.s $(SED)/st2.s $(SED)/st3.s $(SED)/st4.s $(SED)/st5.s $(SED)/st6.s $(SED)/st7.s
	$(AS) $(ASARGS) -o $@ $^

# bl.s (runtime startup/IO code) must be assembled FIRST -- it holds the
# entry jump and the .read/.write/.flush/.fout routines that b.s calls via
# extrn. Listing it last put b.s's code at address 0 instead of bl.s's
# startup jump, producing a binary that crashes immediately.
$(BINDIR)/b: $(SED)/bl.s b.s $(SED)/bi.s
	$(AS) $(ASARGS) -o $@ $^

# ===== Filesystem =====
# mkfs7 is invoked with `proto`, whose third column names source files
# (op.s, sop.s, jun1.s, ..., ls.s, sh.s, ...) by bare filename. It's not
# documented whether mkfs7 searches a path or expects those files next to
# the tool / in the cwd -- so `stage` copies everything proto could
# possibly reference into ./srcstage before mkfs7 runs, and mkfs7 is run
# from there. If mkfs7 turns out to support its own search path or a -I
# flag, this staging step can be dropped in favor of that.
STAGE = srcstage

stage: dirs
	mkdir -p $(STAGE)/bin
	cp -f $(AHR)/*.s $(AHR)/jun.rc $(AHR)/sysmap $(STAGE)/ 2>/dev/null || true
	cp -f $(SED)/*.s $(SED)/*.b $(STAGE)/ 2>/dev/null || true
	cp -f ../sys/spool/* $(STAGE)/ 2>/dev/null || true
	cp -f ../sys/man/* $(STAGE)/ 2>/dev/null || true
	cp -f ../sys/system/* $(STAGE)/ 2>/dev/null || true
	cp -f $(BINDIR)/* $(STAGE)/bin/ 2>/dev/null || true
	cp -f a.out proto $(STAGE)/

image.fs: a.out proto $(addprefix $(BINDIR)/,$(CMD)) $(addprefix $(BINDIR)/,$(MULTI))
	$(MKFS) -k a.out proto

# ===== Run in SIMH =====
run: all
	clear
	$(SIMH) jun.cfg

# ===== Test user programs =====
test-%: $(BINDIR)/%
	$(A7OUT) $<

# selfhost needs three arguments (the binary, the B source, and the output
# filename), and a7out truncates every argument to 8 characters INCLUDING
# the extension, so the output name here is kept short deliberately.
selfhost: $(BINDIR)/b
	$(A7OUT) $(BINDIR)/b $(SED)/b.b b2.s
	$(BC) $(SED)/b.b b.s
	diff b.s b2.s && echo "self-host OK: output matches the bootstrap compile"

# ===== Clean =====
clean:
	rm -rf $(BINDIR) $(STAGE)
	rm -f *.out kernel.lst image.fs boot.rim coldboot.rim $(BC) b.s b2.s
