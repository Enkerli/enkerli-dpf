# enkerli-dpf for a piece's top Makefile: DPF at the suite's pin, with the
# suite's fixes (patches/), built with the web view.
#
#   ENKERLI_DPF = enkerli-dpf          # where this checkout is, from the Makefile
#   include $(ENKERLI_DPF)/dpf.mk
#
#   all: dgl plugins gen               # `plugins` is the piece's own target
#   plugins: dgl
#       $(MAKE) all -C plugins/MyPiece
#
# What this gives the piece:
#   DPF             the DPF checkout (enkerli-dpf/dpf), with Makefile.base.mk read
#   patch           applies patches/ to DPF once (and again only if DPF was reset)
#   dgl             DPF's widget library with the web view (after patch)
#   gen             the LV2 .ttl files for what the piece put in bin/ (Linux)
#   dpf-clean       cleans DPF's own build (dgl and the ttl generator)
#
# One enkerli-dpf checkout can serve several pieces (music-suite's Consort and
# GloriArp share plugins/enkerli-dpf): the patches and dgl are built in place,
# once, whichever piece asks first.

ifeq ($(ENKERLI_DPF),)
$(error set ENKERLI_DPF to the enkerli-dpf checkout before including dpf.mk)
endif

ENKERLI_DPF_ABS := $(abspath $(ENKERLI_DPF))
DPF := $(ENKERLI_DPF)/dpf

ifeq ($(wildcard $(DPF)/Makefile.base.mk),)
$(error DPF not found in $(DPF): git submodule update --init --recursive)
endif

include $(DPF)/Makefile.base.mk

# DPF develop at the pin, with the fixes in patches/ (until they're upstream).
# A patch that already applies in reverse is in already, so this is idempotent.
patch:
	@for p in $(ENKERLI_DPF_ABS)/patches/*.patch; do \
	  if git -C $(DPF) apply --reverse --check "$$p" 2>/dev/null; then :; \
	  else echo "applying $$(basename $$p)"; git -C $(DPF) apply "$$p"; fi; \
	done

dgl: patch
	$(MAKE) -C $(DPF)/dgl USE_WEB_VIEW=true

ifneq ($(CROSS_COMPILING),true)
gen: plugins $(DPF)/utils/lv2_ttl_generator
	@cd $(CURDIR) && $(abspath $(DPF))/utils/generate-ttl.sh
$(DPF)/utils/lv2_ttl_generator:
	$(MAKE) -C $(DPF)/utils/lv2-ttl-generator
else
gen:
endif

dpf-clean:
	$(MAKE) clean -C $(DPF)/dgl

.PHONY: patch dgl gen dpf-clean
