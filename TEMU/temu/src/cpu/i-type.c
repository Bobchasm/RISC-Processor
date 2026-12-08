#include "helper.h"
#include "monitor.h"
#include "reg.h"
#include "trace.h"

extern uint32_t instr;
extern char assembly[80];

/* decode I-type instrucion with unsigned immediate */
static void decode_imm_type(uint32_t instr) {

	op_src1->type = OP_TYPE_REG;
	op_src1->reg = (instr & RS_MASK) >> (RT_SIZE + IMM_SIZE);
	op_src1->val = reg_w(op_src1->reg);
	
	op_src2->type = OP_TYPE_IMM;
	op_src2->imm = instr & IMM_MASK;
	op_src2->val = op_src2->imm;

	op_dest->type = OP_TYPE_REG;
	op_dest->reg = (instr & RT_MASK) >> (IMM_SIZE);
}

make_helper(lui) {
	uint32_t value;

	decode_imm_type(instr);
	value = op_src2->val << 16;
	reg_w(op_dest->reg) = value;
	trace_reg_write(cpu.pc, op_dest->reg, value);
	sprintf(assembly, "lui   %s,   0x%04x", REG_NAME(op_dest->reg), op_src2->imm);
}

make_helper(ori) {
	uint32_t value;

	decode_imm_type(instr);
	value = op_src1->val | op_src2->val;
	reg_w(op_dest->reg) = value;
	trace_reg_write(cpu.pc, op_dest->reg, value);
	sprintf(assembly, "ori   %s,   %s,   0x%04x", REG_NAME(op_dest->reg), REG_NAME(op_src1->reg), op_src2->imm);
}

make_helper(addiu) {
	uint32_t value;

	decode_imm_type(instr);
	value = op_src1->val + (int32_t)(int16_t)op_src2->imm;
	set_reg(op_dest->reg, value);
	trace_reg_write(cpu.pc, op_dest->reg, value);
	sprintf(assembly, "addiu %s,   %s,   0x%04x", REG_NAME(op_dest->reg), REG_NAME(op_src1->reg), op_src2->imm);
}

make_helper(andi) {
	uint32_t value;

	decode_imm_type(instr);
	value = op_src1->val & op_src2->val;
	set_reg(op_dest->reg, value);
	trace_reg_write(cpu.pc, op_dest->reg, value);
	sprintf(assembly, "andi  %s,   %s,   0x%04x", REG_NAME(op_dest->reg), REG_NAME(op_src1->reg), op_src2->imm);
}

