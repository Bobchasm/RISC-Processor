#ifndef __TRACE_H__
#define __TRACE_H__

#include "common.h"

void trace_init(void);
void trace_reg_write(uint32_t pc, uint32_t reg, uint32_t value);

#endif
