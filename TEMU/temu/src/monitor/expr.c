#include "temu.h"

/* We use the POSIX regex functions to process regular expressions.
 * Type 'man regex' for more information about POSIX regex functions.
 */
#include <regex.h>
#include <stdlib.h>

/* 表达式 token 的类型 */
typedef enum {
	TOKEN_WHITESPACE = 256,
	TOKEN_NUMBER,
	TOKEN_REGISTER,
	TOKEN_EQUAL,
	TOKEN_NOT_EQUAL,
	TOKEN_LOGICAL_AND,
	TOKEN_LOGICAL_OR,
	TOKEN_PLUS = '+',
	TOKEN_MINUS = '-',
	TOKEN_STAR = '*',
	TOKEN_SLASH = '/',
	TOKEN_NOT = '!',
	TOKEN_LEFT_PAREN = '(',
	TOKEN_RIGHT_PAREN = ')',
} TokenType;

/* 一条词法匹配规则 */
typedef struct {
	const char *pattern;
	TokenType type;
} TokenRule;

/* 按匹配顺序排列的词法规则 */
static TokenRule token_rules[] = {
	{"[ \t]+", TOKEN_WHITESPACE},
	{"0[xX][0-9a-fA-F]+", TOKEN_NUMBER},
	{"[0-9]+", TOKEN_NUMBER},
	{"\\$(zero|at|v[01]|a[0-3]|t[0-9]|s[0-7]|k[01]|gp|sp|fp|ra|pc|hi|lo)", TOKEN_REGISTER},
	{"==", TOKEN_EQUAL},
	{"!=", TOKEN_NOT_EQUAL},
	{"&&", TOKEN_LOGICAL_AND},
	{"\\|\\|", TOKEN_LOGICAL_OR},
	{"\\+", TOKEN_PLUS},
	{"-", TOKEN_MINUS},
	{"\\*", TOKEN_STAR},
	{"\\/", TOKEN_SLASH},
	{"!", TOKEN_NOT},
	{"\\(", TOKEN_LEFT_PAREN},
	{"\\)", TOKEN_RIGHT_PAREN},
};

#define TOKEN_RULE_COUNT (sizeof(token_rules) / sizeof(token_rules[0]))
#define EXPR_MAX_TOKENS 128
#define EXPR_TOKEN_TEXT_SIZE 32

/* Rules are used for many times.
 * Therefore we compile them only once before any usage.
 */
/* 编译后的正则表达式 */
static regex_t token_regexes[TOKEN_RULE_COUNT];

/* 编译词法规则，启动时调用一次 */
void expression_init(void) {
	int i;
	char error_msg[128];
	int ret;

	for(i = 0; i < TOKEN_RULE_COUNT; i ++) {
		ret = regcomp(&token_regexes[i], token_rules[i].pattern, REG_EXTENDED);
		if(ret != 0) {
			regerror(ret, &token_regexes[i], error_msg, 128);
			Assert(ret == 0, "regex compilation failed: %s\n%s",
					error_msg, token_rules[i].pattern);
		}
	}
}

/* 表达式中的一个 token */
typedef struct {
	TokenType type;
	char text[EXPR_TOKEN_TEXT_SIZE];
} ExprToken;

/* 递归下降解析器的状态 */
typedef struct {
	ExprToken tokens[EXPR_MAX_TOKENS];
	int count;
	int cursor;
	bool valid;
} ExprParser;

/* 上报第一个解析错误并终止后续解析 */
static void report_expression_error(ExprParser *parser, const char *message) {
	if(parser->valid) {
		printf("Expression error: %s\n", message);
	}
	parser->valid = false;
}

/* 将表达式字符串切分为 token */
static bool tokenize_expression(const char *expression, ExprParser *parser) {
	int offset = 0;
	int i;
	regmatch_t pmatch;

	while(expression[offset] != '\0') {
		/* Try all rules one by one. */
		for(i = 0; i < TOKEN_RULE_COUNT; i ++) {
			if(regexec(&token_regexes[i], expression + offset, 1, &pmatch, 0) == 0 &&
					pmatch.rm_so == 0) {
				int token_len = pmatch.rm_eo;
				offset += token_len;

				if(token_rules[i].type == TOKEN_WHITESPACE) {
					break;
				}
				if(parser->count == EXPR_MAX_TOKENS) {
					printf("Expression error: too many tokens\n");
					return false;
				}
				if(token_len >= EXPR_TOKEN_TEXT_SIZE) {
					printf("Expression error: token is too long\n");
					return false;
				}

				ExprToken *token = &parser->tokens[parser->count++];
				token->type = token_rules[i].type;
				memcpy(token->text, expression + offset - token_len, token_len);
				token->text[token_len] = '\0';
				break;
			}
		}

		if(i == TOKEN_RULE_COUNT) {
			printf("Expression error: invalid token at position %d\n%s\n%*.s^\n",
					offset, expression, offset, "");
			return false;
		}
	}

	return true;
}

static uint32_t parse_binary(ExprParser *, int);

/* 返回二元运算符的优先级 */
static int get_binary_precedence(TokenType token_type) {
	switch(token_type) {
		case TOKEN_LOGICAL_OR: return 1;
		case TOKEN_LOGICAL_AND: return 2;
		case TOKEN_EQUAL:
		case TOKEN_NOT_EQUAL: return 3;
		case TOKEN_PLUS:
		case TOKEN_MINUS: return 4;
		case TOKEN_STAR:
		case TOKEN_SLASH: return 5;
		default: return 0;
	}
}

/* 解析数字、寄存器或括号表达式 */
static uint32_t parse_primary(ExprParser *parser) {
	if(!parser->valid) {
		return 0;
	}
	if(parser->cursor == parser->count) {
		report_expression_error(parser, "missing operand");
		return 0;
	}

	ExprToken *token = &parser->tokens[parser->cursor];
	if(token->type == TOKEN_NUMBER) {
		int base = token->text[0] == '0' &&
				(token->text[1] == 'x' || token->text[1] == 'X') ? 16 : 10;
		char *end;
		uint32_t value = (uint32_t)strtoul(token->text, &end, base);
		if(*end != '\0') {
			report_expression_error(parser, "invalid number");
			return 0;
		}
		parser->cursor++;
		return value;
	}

	if(token->type == TOKEN_REGISTER) {
		int i;
		uint32_t value;
		if(strcmp(token->text, "$v1") == 0) {
			value = cpu.gpr[R_V1]._32;
		}
		else if(strcmp(token->text, "$pc") == 0) {
			value = cpu.pc;
		}
		else if(strcmp(token->text, "$hi") == 0) {
			value = cpu.hi;
		}
		else if(strcmp(token->text, "$lo") == 0) {
			value = cpu.lo;
		}
		else {
			value = 0;
			for(i = 0; i < 32; i++) {
				if(strcmp(token->text, regfile[i]) == 0) {
					value = cpu.gpr[i]._32;
					break;
				}
			}
			if(i == 32) {
				report_expression_error(parser, "unknown register");
				return 0;
			}
		}
		parser->cursor++;
		return value;
	}

	if(token->type == TOKEN_LEFT_PAREN) {
		uint32_t value;
		parser->cursor++;
		value = parse_binary(parser, 1);
		if(!parser->valid) {
			return 0;
		}
		if(parser->cursor == parser->count ||
				parser->tokens[parser->cursor].type != TOKEN_RIGHT_PAREN) {
			report_expression_error(parser, "missing ')'");
			return 0;
		}
		parser->cursor++;
		return value;
	}

	report_expression_error(parser, "expected a number, register or '('");
	return 0;
}

/* 解析一元运算符 */
static uint32_t parse_unary(ExprParser *parser) {
	uint32_t value;
	TokenType token_type;

	if(!parser->valid || parser->cursor == parser->count) {
		return parse_primary(parser);
	}

	token_type = parser->tokens[parser->cursor].type;
	if(token_type != TOKEN_PLUS && token_type != TOKEN_MINUS &&
			token_type != TOKEN_NOT && token_type != TOKEN_STAR) {
		return parse_primary(parser);
	}

	parser->cursor++;
	value = parse_unary(parser);
	if(!parser->valid) {
		return 0;
	}

	switch(token_type) {
		case TOKEN_PLUS: return value;
		case TOKEN_MINUS: return -value;
		case TOKEN_NOT: return value == 0;
		case TOKEN_STAR:
			value &= 0x1fffffff;
			if(value >= HW_MEM_SIZE) {
				report_expression_error(parser, "dereference address is outside physical memory");
				return 0;
			}
			return mem_read(value, 4);
		default: return 0;
	}
}

/* 按优先级解析二元表达式 */
static uint32_t parse_binary(ExprParser *parser, int min_precedence) {
	uint32_t left = parse_unary(parser);

	while(parser->valid && parser->cursor < parser->count) {
		TokenType token_type = parser->tokens[parser->cursor].type;
		int precedence = get_binary_precedence(token_type);
		uint32_t right;

		if(precedence < min_precedence) {
			break;
		}

		parser->cursor++;
		right = parse_binary(parser, precedence + 1);
		if(!parser->valid) {
			return 0;
		}

		switch(token_type) {
			case TOKEN_PLUS: left += right; break;
			case TOKEN_MINUS: left -= right; break;
			case TOKEN_STAR: left *= right; break;
			case TOKEN_SLASH:
				if(right == 0) {
					report_expression_error(parser, "division by zero");
					return 0;
				}
				left /= right;
				break;
			case TOKEN_EQUAL: left = left == right; break;
			case TOKEN_NOT_EQUAL: left = left != right; break;
			case TOKEN_LOGICAL_AND: left = left && right; break;
			case TOKEN_LOGICAL_OR: left = left || right; break;
			default: break;
		}
	}

	return left;
}

/* 解析并计算 uint32_t 表达式 */
uint32_t expression_eval(const char *expression, bool *success) {
	ExprParser parser;
	uint32_t value;

	memset(&parser, 0, sizeof(parser));
	*success = false;

	if(expression == NULL) {
		printf("Expression error: empty expression\n");
		return 0;
	}
	if(!tokenize_expression(expression, &parser)) {
		return 0;
	}
	if(parser.count == 0) {
		printf("Expression error: empty expression\n");
		return 0;
	}

	parser.valid = true;
	value = parse_binary(&parser, 1);
	if(parser.valid && parser.cursor != parser.count) {
		report_expression_error(&parser, "unexpected token");
	}

	*success = parser.valid;
	return value;
}

