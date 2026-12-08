#include "helper.h"
#include "monitor.h"
#include "reg.h"
#include "trace.h"

extern uint32_t instr;
extern char assembly[80];

/* invalid opcode */
make_helper(inv) {

	uint32_t temp;
	temp = instr_fetch(pc, 4);

	uint8_t *p = (void *)&temp;
	printf("invalid opcode(pc = 0x%08x): %02x %02x %02x %02x ...\n\n", 
			pc, p[3], p[2], p[1], p[0]);

	printf("There are two cases which will trigger this unexpected exception:\n\
1. The instruction at pc = 0x%08x is not implemented.\n\
2. Something is implemented incorrectly.\n", pc);
	printf("Find this pc value(0x%08x) in the disassembling result to distinguish which case it is.\n\n", pc);

	assert(0);
}

/* stop temu */
make_helper(temu_trap) {

	printf("\33[1;31mtemu: HIT GOOD TRAP\33[0m at $pc = 0x%08x\n\n", cpu.pc);

	temu_state = END;

}
/* JALR rd, rs：跳转到 rs，返回地址 PC+8 写入 rd（rd 省略时隐含为 $31） */
make_helper(jalr) {
	uint32_t rs, rd, target;

	rs = (instr & RS_MASK) >> (RT_SIZE + IMM_SIZE);
	rd = (instr & RD_MASK) >> (SHAMT_SIZE + FUNC_SIZE);
	target = reg_w(rs);

	Assert((target & 0x3) == 0, "jalr: 目标地址未按字对齐, target = 0x%08x", target);

	set_reg(rd, cpu.pc + 8);
	trace_reg_write(cpu.pc, rd, cpu.pc + 8);
	cpu.pc = target - 4;
	sprintf(assembly, "jalr  %s,   %s", REG_NAME(rd), REG_NAME(rs));
}

