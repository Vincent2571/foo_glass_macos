#include "stdafx.h"
#include "Mac/fooLastfmMacPreferences.h"
#include <SDK/initquit.h>
namespace {
class glass_lifecycle : public initquit {
public:
    void on_init() override { glass_initialize(); }
    void on_quit() override { glass_shutdown(); }
};
static service_factory_single_t<glass_lifecycle> factory;
}
