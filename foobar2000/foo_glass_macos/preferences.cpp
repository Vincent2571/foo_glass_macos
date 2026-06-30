#include "stdafx.h"
#include "Mac/fooLastfmMacPreferences.h"
#include <SDK/menu.h>
namespace {
static const GUID command_guid = {0xf91cf214,0xb149,0x4d4f,{0x90,0x3d,0xf8,0x21,0x5b,0x5d,0x71,0xc4}};
class glass_menu : public mainmenu_commands {
public:
    t_uint32 get_command_count() override { return 1; }
    GUID get_command(t_uint32) override { return command_guid; }
    void get_name(t_uint32, pfc::string_base &out) override { out = "Full Window Glass"; }
    bool get_description(t_uint32, pfc::string_base &out) override { out = "Toggle the experimental full-window glass appearance"; return true; }
    GUID get_parent() override { return mainmenu_groups::view; }
    void execute(t_uint32, service_ptr_t<service_base>) override { glass_toggle(); }
    bool get_display(t_uint32 i, pfc::string_base &text, t_uint32 &flags) override {
        bool ok = mainmenu_commands::get_display(i, text, flags);
        if (ok && glass_is_enabled()) flags |= flag_checked;
        return ok;
    }
};
static mainmenu_commands_factory_t<glass_menu> factory;
}
