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
	set_reg(op_dest->reg, value);
	trace_reg_write(cpu.pc, op_dest->reg, value);
	sprintf(assembly, "lui   %s,   0x%04x", REG_NAME(op_dest->reg), op_src2->imm);
}

make_helper(ori) {
	uint32_t value;

	decode_imm_type(instr);
	value = op_src1->val | op_src2->val;
	set_reg(op_dest->reg, value);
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
/* 虚拟地址转物理地址：最高 3 位清 0 */
static uint32_t vaddr_to_paddr(uint32_t vaddr) {
	return vaddr & 0x1fffffff;
}

make_helper(lb) {
	uint32_t addr, value;

	decode_imm_type(instr);
	addr = vaddr_to_paddr(op_src1->val + (int32_t)(int16_t)op_src2->imm);
	value = (uint32_t)(int32_t)(int8_t)mem_read(addr, 1);
	set_reg(op_dest->reg, value);
	trace_reg_write(cpu.pc, op_dest->reg, value);
	sprintf(assembly, "lb    %s,   0x%04x(%s)", REG_NAME(op_dest->reg), op_src2->imm, REG_NAME(op_src1->reg));
}

make_helper(sb) {
	uint32_t addr;

	decode_imm_type(instr);
	addr = vaddr_to_paddr(op_src1->val + (int32_t)(int16_t)op_src2->imm);
	mem_write(addr, 1, reg_w(op_dest->reg));
	sprintf(assembly, "sb    %s,   0x%04x(%s)", REG_NAME(op_dest->reg), op_src2->imm, REG_NAME(op_src1->reg));
}

make_helper(lw) {
	uint32_t addr, vaddr, value;

	decode_imm_type(instr);
	vaddr = op_src1->val + (int32_t)(int16_t)op_src2->imm;
	Assert((vaddr & 0x3) == 0, "lw: 地址未按字对齐, vaddr = 0x%08x", vaddr);
	addr = vaddr_to_paddr(vaddr);
	value = mem_read(addr, 4);
	set_reg(op_dest->reg, value);
	trace_reg_write(cpu.pc, op_dest->reg, value);
	sprintf(assembly, "lw    %s,   0x%04x(%s)", REG_NAME(op_dest->reg), op_src2->imm, REG_NAME(op_src1->reg));
}

make_helper(sw) {
	uint32_t addr, vaddr;

	decode_imm_type(instr);
	vaddr = op_src1->val + (int32_t)(int16_t)op_src2->imm;
	Assert((vaddr & 0x3) == 0, "sw: 地址未按字对齐, vaddr = 0x%08x", vaddr);
	addr = vaddr_to_paddr(vaddr);
	mem_write(addr, 4, reg_w(op_dest->reg));
	sprintf(assembly, "sw    %s,   0x%04x(%s)", REG_NAME(op_dest->reg), op_src2->imm, REG_NAME(op_src1->reg));
}
/*
 * 分支：本 TEMU 不建模分支延迟槽，条件成立时直接跳转。
 * 目标地址 = 当前指令 PC + 4 + (offset << 2)；由于 cpu_exec() 在指令执行后
 * 统一做 cpu.pc += 4，这里只需先把 cpu.pc 加上 (offset << 2)。
 * 测试程序在分支后保留 nop，与带延迟槽的 CPU 结果一致。
 */
make_helper(beq) {
	uint32_t rs, rt;
	int32_t offset;

	rs = (instr & RS_MASK) >> (RT_SIZE + IMM_SIZE);
	rt = (instr & RT_MASK) >> IMM_SIZE;
	offset = (int32_t)(int16_t)(instr & IMM_MASK);

	if(reg_w(rs) == reg_w(rt)) {
		cpu.pc += (uint32_t)(offset * 4);
	}
	sprintf(assembly, "beq   %s,   %s,   0x%04x", REG_NAME(rs), REG_NAME(rt), (uint32_t)(offset * 4));
}

make_helper(bne) {
	uint32_t rs, rt;
	int32_t offset;

	rs = (instr & RS_MASK) >> (RT_SIZE + IMM_SIZE);
	rt = (instr & RT_MASK) >> IMM_SIZE;
	offset = (int32_t)(int16_t)(instr & IMM_MASK);

	if(reg_w(rs) != reg_w(rt)) {
		cpu.pc += (uint32_t)(offset * 4);
	}
	sprintf(assembly, "bne   %s,   %s,   0x%04x", REG_NAME(rs), REG_NAME(rt), (uint32_t)(offset * 4));
}

