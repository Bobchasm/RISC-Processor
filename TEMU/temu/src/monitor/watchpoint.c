#include "watchpoint.h"
#include "expr.h"

#define WATCHPOINT_POOL_SIZE 32            // 监视点池容量
#define WATCHPOINT_EXPRESSION_SIZE 128     // 监视表达式缓冲区长度

/* 单个监视点节点 */
struct watchpoint {
	int id;
	uint32_t value;
	char expression[WATCHPOINT_EXPRESSION_SIZE];
	struct watchpoint *next;
};

/* 固定监视点池 */
static Watchpoint watchpoint_pool[WATCHPOINT_POOL_SIZE];
/* 活跃监视点链表 */
static Watchpoint *active_head;
/* 空闲监视点链表 */
static Watchpoint *free_head;

/* 初始化监视点池和空闲链表 */
void watchpoint_init(void) {
	int i;
	for(i = 0; i < WATCHPOINT_POOL_SIZE; i ++) {
		watchpoint_pool[i].id = i;
		watchpoint_pool[i].value = 0;
		watchpoint_pool[i].expression[0] = '\0';
		watchpoint_pool[i].next = &watchpoint_pool[i + 1];
	}
	watchpoint_pool[WATCHPOINT_POOL_SIZE - 1].next = NULL;

	active_head = NULL;
	free_head = watchpoint_pool;
}

/* 创建监视点并记录表达式的初始值 */
bool watchpoint_add(const char *expression) {
	Watchpoint *watchpoint;
	uint32_t value;
	bool success;

	if(expression == NULL) {
		printf("Watchpoint expression is empty\n");
		return false;
	}
	if(strlen(expression) >= WATCHPOINT_EXPRESSION_SIZE) {
		printf("Watchpoint expression is too long\n");
		return false;
	}
	if(free_head == NULL) {
		printf("No free watchpoint is available\n");
		return false;
	}

	value = expression_eval(expression, &success);
	if(!success) {
		return false;
	}

	watchpoint = free_head;
	free_head = free_head->next;
	watchpoint->value = value;
	strcpy(watchpoint->expression, expression);
	watchpoint->next = active_head;
	active_head = watchpoint;

	printf("Watchpoint %d: %s, initial value = 0x%08x\n",
			watchpoint->id, watchpoint->expression, watchpoint->value);
	return true;
}

/* 删除指定编号的监视点并归还节点 */
bool watchpoint_remove(int id) {
	Watchpoint **link = &active_head;

	while(*link != NULL && (*link)->id != id) {
		link = &(*link)->next;
	}
	if(*link == NULL) {
		printf("Watchpoint %d does not exist\n", id);
		return false;
	}

	Watchpoint *watchpoint = *link;
	*link = watchpoint->next;
	watchpoint->next = free_head;
	free_head = watchpoint;
	printf("Watchpoint %d deleted\n", id);
	return true;
}

/* 打印当前所有活跃监视点 */
void watchpoint_display(void) {
	Watchpoint *watchpoint;
	if(active_head == NULL) {
		printf("No watchpoints\n");
		return;
	}

	printf("NO  EXPRESSION                           VALUE\n");
	for(watchpoint = active_head; watchpoint != NULL; watchpoint = watchpoint->next) {
		printf("%-3d %-35s 0x%08x\n",
				watchpoint->id, watchpoint->expression, watchpoint->value);
	}
}

/* 检查监视点表达式并返回是否发生变化 */
bool watchpoint_check(void) {
	Watchpoint *watchpoint;
	bool changed = false;

	for(watchpoint = active_head; watchpoint != NULL; watchpoint = watchpoint->next) {
		uint32_t value;
		bool success;

		value = expression_eval(watchpoint->expression, &success);
		if(!success) {
			printf("Watchpoint %d: expression can no longer be evaluated\n",
					watchpoint->id);
			continue;
		}
		if(value != watchpoint->value) {
			printf("Watchpoint %d triggered: %s\n",
					watchpoint->id, watchpoint->expression);
			printf("Old value = 0x%08x, new value = 0x%08x\n",
					watchpoint->value, value);
			watchpoint->value = value;
			changed = true;
		}
	}

	return changed;
}


