#include "helper.h"
#include "monitor.h"
#include "reg.h"
#include "trace.h"

extern uint32_t instr;
extern char assembly[80];

/* decode R-type instrucion */
static void decode_r_type(uint32_t instr) {

	op_src1->type = OP_TYPE_REG;
	op_src1->reg = (instr & RS_MASK) >> (RT_SIZE + IMM_SIZE);
	op_src1->val = reg_w(op_src1->reg);
	
	op_src2->type = OP_TYPE_REG;
	op_src2->imm = (instr & RT_MASK) >> (RD_SIZE + SHAMT_SIZE + FUNC_SIZE);
	op_src2->val = reg_w(op_src2->reg);

	op_dest->type = OP_TYPE_REG;
	op_dest->reg = (instr & RD_MASK) >> (SHAMT_SIZE + FUNC_SIZE);
}

make_helper(and) {
	uint32_t value;

	decode_r_type(instr);
	value = op_src1->val & op_src2->val;
	set_reg(op_dest->reg, value);
	trace_reg_write(cpu.pc, op_dest->reg, value);
	sprintf(assembly, "and   %s,   %s,   %s", REG_NAME(op_dest->reg), REG_NAME(op_src1->reg), REG_NAME(op_src2->reg));
}

make_helper(or) {
	uint32_t value;

	decode_r_type(instr);
	value = op_src1->val | op_src2->val;
	set_reg(op_dest->reg, value);
	trace_reg_write(cpu.pc, op_dest->reg, value);
	sprintf(assembly, "or    %s,   %s,   %s", REG_NAME(op_dest->reg), REG_NAME(op_src1->reg), REG_NAME(op_src2->reg));
}

make_helper(xor) {
	uint32_t value;

	decode_r_type(instr);
	value = op_src1->val ^ op_src2->val;
	set_reg(op_dest->reg, value);
	trace_reg_write(cpu.pc, op_dest->reg, value);
	sprintf(assembly, "xor   %s,   %s,   %s", REG_NAME(op_dest->reg), REG_NAME(op_src1->reg), REG_NAME(op_src2->reg));
}
make_helper(sll) {
	uint32_t value, sa;

	decode_r_type(instr);
	sa = (instr & SHAMT_MASK) >> FUNC_SIZE;
	value = op_src2->val << sa;
	set_reg(op_dest->reg, value);
	trace_reg_write(cpu.pc, op_dest->reg, value);
	sprintf(assembly, "sll   %s,   %s,   0x%02x", REG_NAME(op_dest->reg), REG_NAME(op_src2->reg), sa);
}

make_helper(srlv) {
	uint32_t value, sa;

	decode_r_type(instr);
	sa = op_src1->val & 0x1f; /* 移位量只取 rs 的低 5 位 */
	value = op_src2->val >> sa;
	set_reg(op_dest->reg, value);
	trace_reg_write(cpu.pc, op_dest->reg, value);
	sprintf(assembly, "srlv  %s,   %s,   %s", REG_NAME(op_dest->reg), REG_NAME(op_src2->reg), REG_NAME(op_src1->reg));
}
make_helper(addu) {
	uint32_t value;

	decode_r_type(instr);
	value = op_src1->val + op_src2->val;
	set_reg(op_dest->reg, value);
	trace_reg_write(cpu.pc, op_dest->reg, value);
	sprintf(assembly, "addu  %s,   %s,   %s", REG_NAME(op_dest->reg), REG_NAME(op_src1->reg), REG_NAME(op_src2->reg));
}

/* 规范 3.3.1 要求溢出时触发整型溢出例外；TEMU 无 CP0/例外机制，此处按回绕实现 */
make_helper(add) {
	uint32_t value;

	decode_r_type(instr);
	value = op_src1->val + op_src2->val;
	set_reg(op_dest->reg, value);
	trace_reg_write(cpu.pc, op_dest->reg, value);
	sprintf(assembly, "add   %s,   %s,   %s", REG_NAME(op_dest->reg), REG_NAME(op_src1->reg), REG_NAME(op_src2->reg));
}

