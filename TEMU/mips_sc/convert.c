#include <stdio.h>

int main(int argc, char *argv[]) {
	const char *inst_bin_path;
	const char *data_bin_path;
	const char *inst_coe_path = "inst_rom.coe";
	const char *data_coe_path = "data_ram.coe";
	FILE *in;
	FILE *out;
	unsigned char mem[32];
	size_t n;

	if(argc != 3 && argc != 5) {
		fprintf(stderr,
				"Usage: %s INST_BIN DATA_BIN [INST_COE DATA_COE]\n",
				argv[0]);
		return 1;
	}

	inst_bin_path = argv[1];
	data_bin_path = argv[2];
	if(argc == 5) {
		inst_coe_path = argv[3];
		data_coe_path = argv[4];
	}

	in = fopen(inst_bin_path, "rb");
	out = fopen(inst_coe_path, "w");
	if(in == NULL || out == NULL) {
		perror("convert");
		if(in != NULL) fclose(in);
		if(out != NULL) fclose(out);
		return 1;
	}

	fprintf(out, "memory_initialization_radix = 16;\n");
	fprintf(out, "memory_initialization_vector =\n");
	while((n = fread(mem, 1, 4, in)) == 4) {
		fprintf(out, "%02x%02x%02x%02x\n",
				mem[0], mem[1], mem[2], mem[3]);
	}
	fclose(in);
	fclose(out);

	in = fopen(data_bin_path, "rb");
	out = fopen(data_coe_path, "w");
	if(in == NULL || out == NULL) {
		perror("convert");
		if(in != NULL) fclose(in);
		if(out != NULL) fclose(out);
		return 1;
	}

	fprintf(out, "memory_initialization_radix = 16;\n");
	fprintf(out, "memory_initialization_vector =\n");
	
	int empty = 1;
	while((n = fread(mem, 1, 4, in)) != 0) {
		empty = 0;
		for(size_t i = n; i < 4; i++)
			mem[i] = 0;
		fprintf(out, "%02x%02x%02x%02x\n",
				mem[0], mem[1], mem[2], mem[3]);
	}
	if(empty)
		fprintf(out, "00000000\n");
	fclose(in);
	fclose(out);

	return 0;
}
