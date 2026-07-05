# End User License Agreement (TODO)
## JUNIX v0 Distribution

**Effective Date:** 5th July, 2026
**Distributor:** ETNT, Telebell Systems

---

### 1. Scope of This Agreement

This End User License Agreement ("EULA") governs your use of **this
specific packaged distribution**, referred to herein as "JUNIX v0"
(the "Distribution"), as assembled, modified, and provided by Telebell Systems
from ETNT.

JUNIX v0 is a heavily moddified, locally-maintained copy of the historical UNIX
v0 codebase (originally developed at Bell Labs, c. 1969, principally by
Ken Thompson), together with any tooling, build scripts, documentation,
and modifications added by ETNT.

This EULA applies only to this Distribution as packaged and delivered by
ETNT. It does not grant, and does not attempt to grant, any
ownership, control, or exclusive rights over the underlying historical
source code itself, which may be independently obtained from other public
sources (e.g., The Unix Heritage Society, tuhs.org) under its own
historical status, unaffected by this Agreement. Renaming the
Distribution to "JUNIX" does not change the legal status of the
underlying historical code it contains.

### 2. Provenance, Naming, and Attribution

- The base source code of JUNIX v0 is historical UNIX v0 code originally
  authored by Ken Thompson and the Bell Labs Computing Sciences Research
  Center. Its copyright/public-domain status is discussed in public
  historical records and is not asserted, altered, or superseded by this
  Agreement.
- "JUNIX" is ETNT's own name for this Distribution and is not
  affiliated with, endorsed by, or certified by Bell Labs, Nokia, AT&T,
  The Open Group, or any successor entity. "UNIX" itself is a registered
  trademark of The Open Group; this Distribution does not claim
  UNIX-branded certification.
- Attribution to the original authors (Section 2, first bullet) must be
  preserved in any further redistribution of this Distribution or
  substantial portions of it.

### 3. What Is Licensed Under This EULA

The following elements of JUNIX v0, to the extent authored by
ETNT, are licensed to you under the terms below:
- [ ] All modifications and extensions to the original UNIX v0 source
      tree (kernel, `as.s`, utilities, etc.)
- [ ] Build/bootstrap tooling, scripts, and packaging created by
      [Your Name]
- [ ] Documentation, comments, and annotations added by ETNT
- [ ] The "JUNIX" name, branding, and any associated marks
- [ ] [Anything else original to your project]

The historical portions of the codebase not authored by ETNT
remain subject to their own independent historical status (see Section 1)
and are included here for continuity of the Distribution, not as
ETNT's original work.

### 4. Grant of License

Subject to your compliance with this Agreement, ETNT grants you a
[choose one: perpetual / time-limited], [choose one: non-exclusive /
exclusive], [choose one: royalty-free / paid], non-transferable license to:
- Use the Distribution for [personal / educational / commercial] purposes;
- [Modify the Distribution for your own use — yes/no];
- [Redistribute the Distribution — yes/no, and under what conditions];
- [Use the "JUNIX" name for derivative works — yes/no].

### 5. Restrictions

You may not, except as expressly permitted above:
- Remove or alter the attribution notices required under Section 2;
- Represent the historical portions of the codebase as your own, or
  ETNT's, original authorship;
- Use the "JUNIX" name or ETNT's branding to endorse derivative
  works without permission;
- Imply certification or affiliation with UNIX, The Open Group, Bell
  Labs, or Nokia;
- Redistribute this Distribution, in whole or substantial part, under
  different license terms than those stated here.

### 6. No Warranty

THE DISTRIBUTION IS PROVIDED "AS IS," WITHOUT WARRANTY OF ANY KIND,
EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE, AND
NON-INFRINGEMENT. THIS SOFTWARE RECONSTRUCTS A 1969-ERA OPERATING
SYSTEM FOR HISTORICAL AND EDUCATIONAL PURPOSES; NO GUARANTEE OF
CORRECTNESS, SECURITY, OR FITNESS FOR PRODUCTION USE IS MADE.

### 7. Limitation of Liability

IN NO EVENT SHALL ETNT BE LIABLE FOR ANY DIRECT, INDIRECT,
INCIDENTAL, SPECIAL, OR CONSEQUENTIAL DAMAGES ARISING FROM THE USE OF
THIS DISTRIBUTION, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGES.

### 8. Termination

This license terminates automatically if you breach any term above.
Upon termination, you must cease use and destroy all copies of the
Distribution obtained under this Agreement (this does not extend to
copies of the underlying historical source obtained independently from
other public sources, which are unaffected by this Agreement).

### 9. Governing Law

This Agreement is governed by the laws of Victoria, Australia, without
regard to conflict-of-law principles.

---

**Note:** This is a template, not legal advice. ETNT is not a
lawyer. For a distribution with real stakes (public release, commercial
use, etc.), have an actual IP attorney review Sections 3–5, since what
you can restrict depends on whether the underlying UNIX v0 code turns
out to be public domain (nothing to restrict at the source level) or
still under a permissive license like Caldera's (which already grants
third parties rights this Agreement can't retract).
