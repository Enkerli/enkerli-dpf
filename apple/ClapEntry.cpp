/*
 * The CLAP entry clap-wrapper links into each format (the piece's
 * apple/<Name>Glue.cpp, through ClapGlue.hpp, has the rest).
 * EnkerliDpf.cmake compiles it with the piece's ENKERLI_GLUE_NS.
 */

#include <clap/clap.h>

#ifndef ENKERLI_GLUE_NS
#error "ENKERLI_GLUE_NS comes from EnkerliDpf.cmake (or the test's flags)"
#endif

namespace ENKERLI_GLUE_NS {
bool entryInit(const char* path);
void entryDeinit();
const void* entryGetFactory(const char* id);
}

namespace {
bool CLAP_ABI entryInit(const char* const path) { return ENKERLI_GLUE_NS::entryInit(path); }
void CLAP_ABI entryDeinit() { ENKERLI_GLUE_NS::entryDeinit(); }
const void* CLAP_ABI entryGetFactory(const char* const id) { return ENKERLI_GLUE_NS::entryGetFactory(id); }
}

extern "C"
{
const CLAP_EXPORT clap_plugin_entry_t clap_entry = {
    CLAP_VERSION, entryInit, entryDeinit, entryGetFactory,
};
}
