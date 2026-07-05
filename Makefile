# ===== Tools =====
AS      = ./third/as7
MKFS    = ./third/mkfs7
A7OUT   = ./third/a7out
SIMH    = pdp7

ASARGS  = -f ptr

BINDIR  = bin

# ===== Kernel sources (your layout) =====
KERNEL = sop.s jun1.s jun2.s jun3.s jun4.s jun5.s jun6.s jun7.s jun8.s

# ===== Userland binaries you currently build =====
CMD = init sh ls cat as chmod chown cp uname chrm adm dsw rm stat utm

# ===== Default =====
all: dirs kernel boot.rim image.fs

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

# ===== Userland build (flat filesystem, root directory only) =====
$(BINDIR)/%: %.s
	$(AS) $(ASARGS) -o $@ $<

# ===== Multi-file programs =====
$(BINDIR)/ed: ed1.s ed2.s
	$(AS) $(ASARGS) -o $@ $^

$(BINDIR)/dskio: sop.s dskio.s
	$(AS) $(ASARGS) -o $@ $^

$(BINDIR)/dsksav: dsksav.s sop.s dskio.s
	$(AS) $(ASARGS) -o $@ $^

$(BINDIR)/dskres: dskres.s sop.s dskio.s
	$(AS) $(ASARGS) -o $@ $^

# ===== Filesystem =====
image.fs: a.out proto $(BINDIR)/init $(BINDIR)/sh $(BINDIR)/ls $(BINDIR)/cat $(BINDIR)/as $(BINDIR)/chmod $(BINDIR)/chown $(BINDIR)/ed $(BINDIR)/cp $(BINDIR)/uname $(BINDIR)/chrm $(BINDIR)/adm $(BINDIR)/dskio $(BINDIR)/dsksav $(BINDIR)/dskres $(BINDIR)/dsw $(BINDIR)/rm $(BINDIR)/stat $(BINDIR)/utm
	$(MKFS) -k a.out proto

# ===== Run in SIMH =====
run: all
	$(SIMH) jun.cfg

# ===== Test user programs =====
test-%: $(BINDIR)/%
	$(A7OUT) $<

# ===== Clean =====
clean:
	rm -rf $(BINDIR)
	rm -f *.out kernel.lst image.fs kernel boot.rim
