#include "trace.h"

#include <stdlib.h>

/* 当前正在执行的指令 */
extern uint32_t instr;

/* Golden Trace 输出文件 */
static FILE *trace_file;

/* 关闭 trace 文件 */
static void trace_close(void) {
	if(trace_file != NULL) {
		fclose(trace_file);
		trace_file = NULL;
	}
}

/* 创建 Golden Trace 输出文件 */
void trace_init(void) {
	trace_file = fopen("golden_trace.txt", "w");
	Assert(trace_file != NULL, "Can not open 'golden_trace.txt'");
	atexit(trace_close);
}

/* 按过滤规则记录寄存器写回 */
void trace_reg_write(uint32_t pc, uint32_t reg, uint32_t value) {
	uint32_t opcode = instr >> 26;
	uint32_t function = instr & 0x3f;
	/* 分支和跳转指令不进入 Golden Trace */
	bool control_flow = opcode == 0x01 || opcode == 0x02 ||
			opcode == 0x03 || opcode == 0x04 || opcode == 0x05 ||
			opcode == 0x06 || opcode == 0x07 ||
			(opcode == 0x00 && (function == 0x08 || function == 0x09));

	if(trace_file == NULL || reg == 0 || reg >= 32 || control_flow) {
		return;
	}

	fprintf(trace_file, "PC = 0x%08x, wb_rf_wnum = 0x%02x, wb_rf_wdata = 0x%08x\n",
			pc, reg, value);
	fflush(trace_file);
}
