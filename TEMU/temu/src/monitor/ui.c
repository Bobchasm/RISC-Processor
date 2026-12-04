#include "monitor.h"
#include "expr.h"
#include "temu.h"
#include "watchpoint.h"

#include <ctype.h>
#include <stdlib.h>
#include <readline/readline.h>
#include <readline/history.h>

void cpu_exec(uint32_t);
void display_reg(void);

/* We use the `readline' library to provide more flexibility to read from stdin. */
char* rl_gets() {
	static char *line_read = NULL;

	if (line_read) {
		free(line_read);
		line_read = NULL;
	}

	line_read = readline("(temu) ");

	if (line_read && *line_read) {
		add_history(line_read);
	}

	return line_read;
}

/* 继续执行直到暂停或结束 */
static int cmd_c(char *args) {
	cpu_exec(-1);
	return 0;
}

/* 退出 TEMU 命令行 */
static int cmd_q(char *args) {
	return -1;
}

/* 单步执行指定条数的指令 */
static int cmd_si(char *args) {
	uint32_t count = 1;

	if(args != NULL) {
		char *end;
		unsigned long value = strtoul(args, &end, 10);
		while(*end == ' ' || *end == '\t') {
			end++;
		}
		if(end == args || *end != '\0' || value == 0 ||
				value > UINT32_MAX) {
			printf("Usage: si [N], N must be a positive integer\n");
			return 0;
		}
		count = (uint32_t)value;
	}

	cpu_exec(count);
	return 0;
}

/* 打印寄存器或监视点信息 */
static int cmd_info(char *args) {
	if(args == NULL) {
		printf("Usage: info r|w\n");
	}
	else if((args[0] == 'r' || args[0] == 'w') &&
			(args[1] == '\0' || args[1] == ' ' || args[1] == '\t')) {
		if(args[0] == 'r') {
			display_reg();
		}
		else {
			watchpoint_display();
		}
	}
	else {
		printf("Usage: info r|w\n");
	}
	return 0;
}

/* 扫描并显示连续的内存字 */
static int cmd_x(char *args) {
	char *end;
	unsigned long count;
	char *expression;
	uint32_t address;
	uint32_t i;
	bool success;

	if(args == NULL) {
		printf("Usage: x N EXPR\n");
		return 0;
	}

	count = strtoul(args, &end, 10);
	if(end == args || count == 0 || count > UINT32_MAX) {
		printf("Usage: x N EXPR, N must be a positive integer\n");
		return 0;
	}
	while(*end == ' ' || *end == '\t') {
		end++;
	}
	expression = end;
	if(*expression == '\0') {
		printf("Usage: x N EXPR\n");
		return 0;
	}

	address = expression_eval(expression, &success);
	if(!success) {
		return 0;
	}

	for(i = 0; i < count; i++) {
		uint32_t current_address = address + i * 4;
		uint32_t physical_address = current_address & 0x1fffffff;

		if(physical_address >= HW_MEM_SIZE) {
			printf("Address 0x%08x is outside physical memory\n", current_address);
			break;
		}
		if(i % 4 == 0) {
			printf("0x%08x:", current_address);
		}
		printf(" 0x%08x", mem_read(physical_address, 4));
		if(i % 4 == 3 || i + 1 == count) {
			printf("\n");
		}
	}
	return 0;
}

/* 计算并打印表达式值 */
static int cmd_p(char *args) {
	uint32_t value;
	bool success;

	if(args == NULL) {
		printf("Usage: p EXPR\n");
		return 0;
	}

	value = expression_eval(args, &success);
	if(success) {
		printf("0x%08x (%d)\n", value, (int32_t)value);
	}
	return 0;
}

/* 设置表达式监视点 */
static int cmd_w(char *args) {
	if(args == NULL) {
		printf("Usage: w EXPR\n");
		return 0;
	}
	watchpoint_add(args);
	return 0;
}

/* 删除指定编号的监视点 */
static int cmd_d(char *args) {
	char *end;
	long id;

	if(args == NULL) {
		printf("Usage: dN\n");
		return 0;
	}

	id = strtol(args, &end, 10);
	while(*end == ' ' || *end == '\t') {
		end++;
	}
	if(end == args || *end != '\0' || id < 0 || id > INT32_MAX) {
		printf("Usage: dN\n");
		return 0;
	}
	watchpoint_remove((int)id);
	return 0;
}

static int cmd_help(char *args);

static struct {
	char *name;
	char *description;
	int (*handler) (char *);
} cmd_table [] = {
	{ "help", "Display informations about all supported commands", cmd_help },
	{ "c", "Continue the execution of the program", cmd_c },
	{ "q", "Exit TEMU", cmd_q },
	{ "si", "Execute N instructions (default 1)", cmd_si },
	{ "info", "Print registers (r) or watchpoints (w)", cmd_info },
	{ "x", "Examine N 4-byte words starting at EXPR", cmd_x },
	{ "p", "Evaluate and print EXPR", cmd_p },
	{ "w", "Set a watchpoint for EXPR", cmd_w },
	{ "d", "Delete watchpoint N with dN", cmd_d },
};

#define NR_CMD (sizeof(cmd_table) / sizeof(cmd_table[0]))

/* 打印命令帮助 */
static int cmd_help(char *args) {
	int i;

	if(args == NULL) {
		/* no argument given */
		for(i = 0; i < NR_CMD; i ++) {
			printf("%s - %s\n", cmd_table[i].name, cmd_table[i].description);
		}
	}
	else {
		for(i = 0; i < NR_CMD; i ++) {
			if(strcmp(args, cmd_table[i].name) == 0) {
				printf("%s - %s\n", cmd_table[i].name, cmd_table[i].description);
				return 0;
			}
		}
		printf("Unknown command '%s'\n", args);
	}
	return 0;
}

void ui_mainloop() {
	while(1) {
		char *str = rl_gets();
		if(str == NULL) {
			return;
		}
		char *str_end = str + strlen(str);
		while(str_end > str && (str_end[-1] == ' ' || str_end[-1] == '\t')) {
			*--str_end = '\0';
		}

		/* extract the first token as the command */
		char *cmd = strtok(str, " \t");
		if(cmd == NULL) { continue; }

		/* treat the remaining string as the arguments,
		 * which may need further parsing
		 */
		char *args = cmd + strlen(cmd) + 1;
		while(args < str_end && (*args == ' ' || *args == '\t')) {
			args++;
		}
		if(args >= str_end) { args = NULL; }

		char *command = cmd;
		if(cmd[0] == 'd' && isdigit((unsigned char)cmd[1])) {
			char *p = cmd + 1;
			while(isdigit((unsigned char)*p)) {
				p++;
			}
			if(*p == '\0') {
				command = "d";
				args = cmd + 1;
			}
		}

		int i;
		for(i = 0; i < NR_CMD; i ++) {
			if(strcmp(command, cmd_table[i].name) == 0) {
				if(cmd_table[i].handler(args) < 0) { return; }
				break;
			}
		}

		if(i == NR_CMD) { printf("Unknown command '%s'\n", cmd); }
	}
}
