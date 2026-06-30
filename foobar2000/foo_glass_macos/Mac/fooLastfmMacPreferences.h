#pragma once
#ifdef __cplusplus
extern "C" {
#endif
void glass_initialize(void);
void glass_shutdown(void);
void glass_toggle(void);
bool glass_is_enabled(void);
#ifdef __cplusplus
}
#endif
