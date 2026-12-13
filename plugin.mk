# enkerli-dpf for a plugin's own Makefile (plugins/<Name>/Makefile): DPF's
# LV2, CLAP, VST3 and JACK standalone, with the piece's page (one HTML file)
# in each bundle's resources, where the web view finds it.
#
#   ENKERLI_DPF = ../../enkerli-dpf    # from plugins/<Name>/
#   NAME        = MyPiece
#   FILES_DSP   = MyPiecePlugin.cpp
#   FILES_UI    = MyPieceUI.cpp
#   PAGE        = ../../WebUI/index.html
#   ENKERLI_CXX_FLAGS = -std=gnu++17   # optional, added to DPF's flags
#   include $(ENKERLI_DPF)/plugin.mk
#
# The bundles go in the piece's bin/ and its objects in build/<NAME>, two
# folders up from the plugin's Makefile (DPF_TARGET_DIR, DPF_BUILD_DIR to
# change them), as when each piece had DPF at its own root.

ifeq ($(ENKERLI_DPF),)
$(error set ENKERLI_DPF to the enkerli-dpf checkout before including plugin.mk)
endif
ifeq ($(PAGE),)
$(error set PAGE to the plugin's page (one HTML file) before including plugin.mk)
endif

DPF_TARGET_DIR ?= ../../bin
DPF_BUILD_DIR  ?= ../../build/$(NAME)

CLAP_BUNDLE = true
UI_TYPE = webview
include $(ENKERLI_DPF)/dpf/Makefile.plugins.mk

BUILD_CXX_FLAGS += $(ENKERLI_CXX_FLAGS) -Wno-unused-parameter

TARGETS += jack
TARGETS += lv2
TARGETS += vst3
TARGETS += clap

clapfiles += $(TARGET_DIR)/$(NAME).clap/resources/index.html
jackfiles += $(TARGET_DIR)/resources/index.html
lv2files  += $(TARGET_DIR)/$(NAME).lv2/resources/index.html
vst3files += $(TARGET_DIR)/$(NAME).vst3/Contents/Resources/index.html

all: $(TARGETS) $(jackfiles) $(clapfiles) $(lv2files) $(vst3files)

%/index.html: $(PAGE)
	-@mkdir -p "$(dir $(abspath $@))"
	install -m 644 $< $(abspath $@)
