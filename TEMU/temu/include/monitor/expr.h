#ifndef __EXPR_H__
#define __EXPR_H__

#include "common.h"

void expression_init(void);

uint32_t expression_eval(const char *expression, bool *success);

#endif
