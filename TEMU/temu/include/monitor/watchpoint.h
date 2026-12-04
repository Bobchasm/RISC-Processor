#ifndef __WATCHPOINT_H__
#define __WATCHPOINT_H__

#include "common.h"

typedef struct watchpoint Watchpoint;

void watchpoint_init(void);
bool watchpoint_add(const char *expression);
bool watchpoint_remove(int id);
void watchpoint_display(void);

bool watchpoint_check(void);

#endif
