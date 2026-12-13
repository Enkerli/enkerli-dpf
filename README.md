# enkerli-dpf

The shared DPF (DISTRHO Plugin Framework) build glue for the Enkerli music
suite's DPF pieces: Twirl, Consort and GloriArp. Each piece used to carry its
own copy of this; now they share one, as a git submodule, the way the JUCE
plugins share [enkerli-juce](https://github.com/Enkerli/enkerli-juce).

## What's here

| Piece | Purpose |
|---|---|
| `dpf/` | DPF (develop) at the suite's pin, as a submodule. |
| [`patches/`](patches) | The suite's fixes to DPF, until they're upstream: the CLAP bundle path on Linux, the web view's child exiting on SIGTERM, keyboard focus on click, CLAP idle while hidden. Applied in place, idempotently. |
| [`dpf.mk`](dpf.mk) | For a piece's top Makefile (Linux): `patch`, `dgl` (with the web view), `gen` (LV2 .ttl files). |
| [`plugin.mk`](plugin.mk) | For `plugins/<Name>/Makefile`: JACK, LV2, VST3 and CLAP, with the piece's page (one HTML file) in each bundle. |
| [`apple/EnkerliDpf.cmake`](apple/EnkerliDpf.cmake) | Mac and iPad through clap-wrapper: `enkerli_dpf_apple_plugin(...)` makes CLAP/VST3/AUv2 on macOS and the AUv3 plus its host app on iPadOS from DPF's CLAP. |
| [`apple/ClapGlue.hpp`](apple/ClapGlue.hpp) | The window glue: gives DPF's CLAP the page in a WKWebView on Apple platforms (CLAP's GUI extension around DPF's factory). A piece includes it once with its page interface, size and optional hooks (a state-load filter, a before-create hook). |
| [`apple/ClapEntry.cpp`](apple/ClapEntry.cpp), [`apple/SceneDelegate.m`](apple/SceneDelegate.m), [`apple/embed.cmake`](apple/embed.cmake) | The CLAP entry, the iPadOS scene delegate (iPadOS 27 needs one), the page embedded as a C array. Each is named per piece, because macOS merges same-named symbols and ObjC classes across loaded plugins. |
| [`apple/build.sh`](apple/build.sh) | The Mac/iPad build, driven by a few `EDPF_*` variables from the piece's own `apple/build.sh`. |

## Using it

Top Makefile:

```make
ENKERLI_DPF = enkerli-dpf
include $(ENKERLI_DPF)/dpf.mk

all: dgl plugins gen
plugins: dgl
	$(MAKE) all -C plugins/MyPiece
```

`plugins/MyPiece/Makefile`:

```make
ENKERLI_DPF = ../../enkerli-dpf
NAME = MyPiece
FILES_DSP = MyPiecePlugin.cpp
FILES_UI  = MyPieceUI.cpp
PAGE = ../../WebUI/index.html
ENKERLI_CXX_FLAGS = -std=gnu++17
include $(ENKERLI_DPF)/plugin.mk
```

`apple/MyPieceGlue.cpp`:

```cpp
#include "MyPiecePageApple.hpp"   // the piece's page interface
#define ENKERLI_GLUE_PAGE_ACCESS  MyPiecePageAccess
#define ENKERLI_GLUE_LAST_CREATED myPieceLastCreated   // MyPiecePageAccess*& ()
#define ENKERLI_GLUE_WIDTH  980
#define ENKERLI_GLUE_HEIGHT 760
#include "ClapGlue.hpp"
```

`apple/CMakeLists.txt`:

```cmake
cmake_minimum_required(VERSION 3.21)
include(${CMAKE_CURRENT_LIST_DIR}/../enkerli-dpf/apple/EnkerliDpf.cmake)
project(MyPiece LANGUAGES C CXX OBJC OBJCXX)
enkerli_dpf_use_clap_wrapper(BESIDE ${CMAKE_CURRENT_LIST_DIR}/..)
enkerli_dpf_apple_plugin(NAME MyPiece TARGET mypiece BUNDLE_ID org.enkerli.mypiece
  AU_TYPE aumi AU_SUBTYPE Mypc PAGE ... PLUGIN_DIR ...
  SOURCES MyPieceGlue.cpp ... ARC_SOURCES MyPiecePageApple.mm ...)
```

Consume as a git submodule; after cloning a piece:
`git submodule update --init --recursive`.

CC0-1.0.

## Suite handoff

This repo is part of the Enkerli music suite. For the whole-suite picture,
start at the suite handoff:
<https://github.com/Enkerli/music-suite/blob/main/HANDOFF.md>.
