include src/Makefile.testcase 

.PHONY: all convert test-all test-one clean-test clean

ifndef CROSS_COMPILE
CROSS_COMPILE := mips-sde-elf-
endif
ifndef TESTCASE_SRC_DIR
TESTCASE_SRC_DIR := src/
endif
ifndef TESTCASE_BUILD_DIR
TESTCASE_BUILD_DIR := build/
endif
ifndef TEST_OUTPUT_DIR
TEST_OUTPUT_DIR := test_output/
endif
TEST_TIMEOUT ?= 10s
DEBUG := false

CC :=  $(CROSS_COMPILE)gcc
AS := $(CROSS_COMPILE)as
LD := $(CROSS_COMPILE)ld
OBJCOPY := $(CROSS_COMPILE)objcopy
OBJDUMP := $(CROSS_COMPILE)objdump

CFLAGS := -mips1 -EL

ifeq ($(DEBUG), true)
CFLAGS += -g
endif

OBJECTS := $(TESTCASE_BUILD_DIR)$(USER_PROGRAM).o
CONVERT := $(TESTCASE_BUILD_DIR)convert
TEST_SOURCES := $(wildcard $(TESTCASE_SRC_DIR)*.S)
TEMU_BIN := $(abspath ../build/temu)
TEST_OUTPUT_PATH := $(abspath $(TEST_OUTPUT_DIR))

export	CROSS_COMPILE
export	TESTCASE_SRC_DIR
export	TESTCASE_BUILD_DIR

# ********************
# Rules of Compilation
# ********************

all: inst.bin data.bin $(CONVERT)
	@$(CONVERT) inst.bin data.bin
	@mv inst_rom.coe $(TESTCASE_BUILD_DIR)$(USER_PROGRAM)_inst.coe
	@mv data_ram.coe $(TESTCASE_BUILD_DIR)$(USER_PROGRAM)_data.coe
	@mv inst.bin ../
	@mv data.bin ../


$(TESTCASE_BUILD_DIR)$(USER_PROGRAM).o: $(TESTCASE_SRC_DIR)$(USER_PROGRAM).S
	@mkdir -p $(TESTCASE_BUILD_DIR)
	$(CC) $(CFLAGS) -c $< -o $@

$(TESTCASE_BUILD_DIR)$(USER_PROGRAM): default.ld $(OBJECTS)
	$(LD) -T default.ld $(CFLAGS) $(OBJECTS) -o $@
	$(OBJDUMP) -alD $@ > $@.asm

inst.bin: $(TESTCASE_BUILD_DIR)$(USER_PROGRAM)
	$(OBJCOPY) -O binary -j .text $<  $@

data.bin: $(TESTCASE_BUILD_DIR)$(USER_PROGRAM)
	$(OBJCOPY) -O binary -j .data $<  $@

convert: $(CONVERT)

$(CONVERT): convert.c
	@mkdir -p $(TESTCASE_BUILD_DIR)
	gcc $< -o $@

$(TEST_OUTPUT_DIR):
	@mkdir -p $@

test-one: $(CONVERT) $(TESTCASE_BUILD_DIR)$(USER_PROGRAM) | $(TEST_OUTPUT_DIR)
	@$(OBJCOPY) -O binary -j .text $(TESTCASE_BUILD_DIR)$(USER_PROGRAM) \
		$(TEST_OUTPUT_DIR)$(USER_PROGRAM)_inst.bin
	@$(OBJCOPY) -O binary -j .data $(TESTCASE_BUILD_DIR)$(USER_PROGRAM) \
		$(TEST_OUTPUT_DIR)$(USER_PROGRAM)_data.bin
	@$(CONVERT) $(TEST_OUTPUT_DIR)$(USER_PROGRAM)_inst.bin \
		$(TEST_OUTPUT_DIR)$(USER_PROGRAM)_data.bin \
		$(TEST_OUTPUT_DIR)$(USER_PROGRAM)_inst.coe \
		$(TEST_OUTPUT_DIR)$(USER_PROGRAM)_data.coe
	@run_dir=$$(mktemp -d "$(TEST_OUTPUT_DIR).run_$(USER_PROGRAM).XXXXXX"); \
	ln -s "$(TEST_OUTPUT_PATH)/$(USER_PROGRAM)_inst.bin" "$$run_dir/inst.bin"; \
	ln -s "$(TEST_OUTPUT_PATH)/$(USER_PROGRAM)_data.bin" "$$run_dir/data.bin"; \
	if (cd "$$run_dir" && printf 'c\nq\n' | \
			timeout $(TEST_TIMEOUT) "$(TEMU_BIN)" "$(USER_PROGRAM)" \
			> "$(TEST_OUTPUT_PATH)/$(USER_PROGRAM)_console.txt"); then \
		status=0; \
	else \
		status=$$?; \
	fi; \
	if [ -f "$$run_dir/golden_trace.txt" ]; then \
		mv "$$run_dir/golden_trace.txt" \
			"$(TEST_OUTPUT_PATH)/$(USER_PROGRAM)_golden_trace.txt"; \
	else \
		status=1; \
	fi; \
	if [ -f "$$run_dir/log.txt" ]; then \
		mv "$$run_dir/log.txt" "$(TEST_OUTPUT_PATH)/$(USER_PROGRAM)_log.txt"; \
	fi; \
	if ! grep -q "HIT GOOD TRAP" \
			"$(TEST_OUTPUT_PATH)/$(USER_PROGRAM)_console.txt"; then \
		status=1; \
	fi; \
	rm -f "$$run_dir/inst.bin" "$$run_dir/data.bin"; \
	rmdir "$$run_dir"; \
	exit $$status

test-all:
	@$(MAKE) --no-print-directory clean-test
	@mkdir -p $(TEST_OUTPUT_DIR)
	@$(MAKE) --no-print-directory -C .. clean-temu
	@$(MAKE) --no-print-directory -C .. build/temu
	@failed=0; total=0; \
	for source in $(TEST_SOURCES); do \
		name=$$(basename "$$source" .S); \
		total=$$((total + 1)); \
		printf "[%d] %-12s " "$$total" "$$name"; \
		if $(MAKE) --no-print-directory test-one USER_PROGRAM="$$name"; then \
			printf "PASS\n"; \
		else \
			printf "FAIL\n"; \
			failed=$$((failed + 1)); \
		fi; \
	done; \
	printf "\nTotal: %d, Failed: %d\n" "$$total" "$$failed"; \
	[ "$$failed" -eq 0 ]

clean-test:
	rm -f -r $(TEST_OUTPUT_DIR)

clean:
	rm -f -r $(TESTCASE_BUILD_DIR)
	rm -f -r $(TEST_OUTPUT_DIR)
