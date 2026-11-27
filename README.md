# 16-Bit Single-Cycle CPU Project (VHDL)

16-bit single-cycle CPU (`CPU_3380`) in VHDL. Part 2 adds branch (`BNE`) and jump (`JMP`) onto the Part 1 datapath: ALU, register file, data memory, and the arithmetic, logical, load, and store instructions.

The project was built in Vivado 2016.3. The design top is `CPU_3380`. The simulation top is `CPU_3380_Test`. The target part is `xc7a100tcsg324-1` (Artix-7, Nexys A7-100T family). There is no XDC file, so this project is for behavioral simulation and is not pin-mapped to a board.

### Project Files

```
FinalProjectP2_G15/
  Instr2.txt                     instruction image the CPU loads
  Instr.txt                      name reserved for an instruction-memory dump
  FinalProject_G15/
    FinalProject_G15.xpr
    FinalProject_G15.srcs/sources_1/imports/Final src/
      CPU_33802.vhd              top-level datapath and control wiring
      Control1.vhd               opcode decoder
      ALU4.vhd                   1-bit ALU slice
      ALU_16Bit3.vhd             16-bit ALU
      full_adder2.vhd
      and_gate2.vhd
      or_gate2.vhd
      MUX312.vhd                 1-bit 3-to-1 mux inside the ALU
      mux2_11.vhd                generic 2-to-1 mux
      mux3_11.vhd                generic 3-to-1 mux
      Registers2.vhd             16 x 16 register file
      Memory.vhd                 byte-addressed memory, initialized from a file
      PC_REG.vhd                 program counter
      Signextend1.vhd            4-bit to 16-bit sign extend
    FinalProject_G15.srcs/sources_1/imports/FinalProjectP2_G15/
      JMP.vhd                    jump-target splice
    FinalProject_G15.srcs/sim_1/imports/Final src/
      CPU_3380_Test11.vhd        testbench
```

Entity names and filenames differ. `ALU_16Bit` is in `ALU_16Bit3.vhd`, `Control` is in `Control1.vhd`, `Registers` is in `Registers2.vhd`, and `CPU_3380` is in `CPU_33802.vhd`.

### Datapath

One instruction finishes every clock. `clear` is active-low.

| Stage | What happens |
| --- | --- |
| Fetch | `PC_REG` holds the address. Instruction memory is read with `read_en` tied high. The sequential next address is PC+2, because instructions are 16 bits and memory is byte-addressed. |
| Decode | `Control` decodes `instruction(15 downto 12)`. The register file reads `rs` and either `rt` or `rd`. A 4-bit immediate in the `rt` field is sign-extended to 16 bits. |
| Execute | The ALU combines `rs` with either `rt` or the sign-extended immediate. A second ALU adds that immediate to PC+2 to form the branch target. `JMP` builds the jump target. |
| Memory | Data memory uses the ALU result as a byte address. A store writes the selected register. A load returns a 16-bit halfword. |
| Write-back | A 3-to-1 mux chooses memory data, the ALU result, or the SLT bit, and writes `rd` when `reg_load` is 1. |
| Next PC | The default next PC is PC+2. A taken `BNE` selects PC+2+offset. A `JMP` selects the jump target and overrides the branch mux. |

`BNE` is taken when the `branch` control bit is 1 and the ALU difference is not zero.

### Instruction format

Every instruction is 16 bits, stored little-endian: the low byte sits at the even address, and the high byte sits at the next address.

```
15 12 11  8 7  4 3  0
+-----+-----+-----+-----+
| op  | rd  | rs  | rt  |
+-----+-----+-----+-----+
```

For register-register operations, `rt` names a register. For immediate operations, `rt` is a signed 4-bit immediate. For `JMP`, bits 11 down to 0 are a 12-bit target.

| Opcode | Mnemonic | Operation |
| --- | --- | --- |
| 0x0 | ADD rd, rs, rt | rd = rs + rt |
| 0x1 | SUB rd, rs, rt | rd = rs - rt |
| 0x2 | AND rd, rs, rt | rd = rs AND rt |
| 0x3 | OR rd, rs, rt | rd = rs OR rt |
| 0x4 | ADDI rd, rs, imm | rd = rs + sext(imm) |
| 0x5 | SUBI rd, rs, imm | rd = rs - sext(imm) |
| 0x7 | SLT rd, rs, rt | rd = 1 when bit 15 of (rs - rt) is 1, else 0 |
| 0x8 | LW rd, imm(rs) | rd = Mem[rs + sext(imm)] |
| 0x9 | BNE rd, rs, imm | if rs != rd, PC = PC+2 + sext(imm) |
| 0xB | JMP target | PC = PC_plus_2(15 downto 12) & instruction(11 downto 0) |
| 0xC | SW rd, imm(rs) | Mem[rs + sext(imm)] = rd |
| other | | no register write, no memory write, PC advances by 2 |

The ALU select is `00` for add, `01` for subtract, `10` for AND, and `11` for OR. Subtract is A + (not B) + 1, done in the 1-bit slice by inverting B and forcing carry-in to 1. The 1-bit mux inside the ALU sends both `00` and `01` to the adder, `10` to the AND gate, and `11` to the OR gate.

`SLT` writes bit 15 of the subtraction, zero-extended to 16 bits. That bit is the sign of `rs - rt`.

`JMP` attaches the 12-bit target to the top 4 bits of PC+2. Those 4 bits match the jump instruction's own PC for any target inside the same 4K region. They change if PC+2 crosses a 4K boundary.

### Registers and memory

The register file holds 16 registers, R0 through R15, each 16 bits wide. `clear = 0` writes zero into every register. After that, every path through the register process assigns:

- R0 = 0x0000
- R1 = 0x0001

Those two assignments are last, so they win. R0 stays 0. R1 stays 1. A write to either register is overwritten on the same pass.

`Memory` is 34 bytes, addresses 0 through 33. A 16-bit access uses `mem[addr]` as bits 7 down to 0 and `mem[addr+1]` as bits 15 down to 8. `init_mem` reads exactly 34 lines from the text file. Each line is one 8-bit binary value. Extra lines in the file are never loaded.

The CPU instantiates `Memory` twice:

| Instance | INPUT file | OUTPUT name | Use |
| --- | --- | --- | --- |
| Instruction | Instr2.txt | Instr.txt | read only, address = PC |
| Data | in.txt | out_data.txt | read and write, address = ALU result |

`in.txt` is filled with `11111111`, so every loaded data byte starts as 0xFF. `mem_dump` is a port on both `CPU_3380` and `Memory`, and `OUTPUT` is a generic on `Memory`, but the architecture never reads `mem_dump` and never writes a dump file.

### Ports

```vhdl
entity CPU_3380 is
    port (
        clk      : in std_logic;
        clear    : in std_logic;          -- active-low; resets the PC and the register file
        mem_dump : in std_logic := '0'    -- wired through, unused by Memory
    );
end CPU_3380;
```

`PC_REG` samples `clear` on the rising edge. While `clear` is 0, the PC becomes 0. While `clear` is 1, the PC loads the next-PC mux output. The register file clears whenever `clear` is 0, then forces R0 to 0 and R1 to 1.

### Control outputs

`Control` is combinational on `op`.

| Signal | Meaning |
| --- | --- |
| alu_op | 00 add, 01 subtract, 10 AND, 11 OR |
| alu_src | 0 selects register rt as ALU input B; 1 selects the sign-extended immediate |
| reg_dest | 0 reads rt from the register file's second port; 1 reads rd (used by SW and BNE) |
| reg_load | 1 writes the write-back value into rd |
| reg_src | 00 memory data, 01 ALU result, 10 SLT bit; 11 also selects the SLT bit |
| mem_read | 1 enables a data-memory read (LW) |
| mem_write | 1 enables a data-memory write on the rising clock (SW) |
| branch | 1 marks BNE; the branch is taken only when the ALU result is also nonzero |
| jmp | 1 selects the jump target as the next PC |

The write address into the register file is always the `rd` field, `instruction(11 downto 8)`. The `reg_dest` mux chooses which register is read on the second read port. It does not choose the write address.

## How to Compile and Run

1. Open `FinalProject_G15/FinalProject_G15.xpr` in Vivado. A newer Vivado version will ask to upgrade the 2016.3 project.
2. Confirm the simulation top is `CPU_3380_Test` (source file `CPU_3380_Test11.vhd`).
3. Run a behavioral simulation in XSim. The testbench holds `clear` low for 10 ns, then high, and clocks the CPU with a 10 ns period.

`Memory` loads its images with `file_open` on the bare filenames `Instr2.txt` (instruction memory) and `in.txt` (data memory). Those two files have to be in the simulator working directory. Copies are at the project root and under `FinalProject_G15.srcs/sources_1/imports/`.

## Testing

The memory model keeps the first 34 bytes of `Instr2.txt`, which is 17 halfwords. Disassembly of that image:

| Address | Word | Instruction |
| --- | --- | --- |
| 0 | 5204 | SUBI R2, R0, 4 |
| 2 | 4317 | ADDI R3, R1, 7 |
| 4 | 0423 | ADD R4, R2, R3 |
| 6 | 3543 | OR R5, R4, R3 |
| 8 | C352 | SW R3, 2(R5) |
| 10 | B00E | JMP 14 |
| 12 | 2341 | AND R3, R4, R1 |
| 14 | 8236 | LW R2, 6(R3) |
| 16 | 0744 | ADD R7, R4, R4 |
| 18 | 1627 | SUB R6, R2, R7 |
| 20 | C460 | SW R4, 0(R6) |
| 22 | 1441 | SUB R4, R4, R1 |
| 24 | 0278 | ADD R2, R7, R8 |
| 26 | 1098 | SUB R0, R9, R8 |
| 28 | B010 | JMP 0x100 |
| 30 | 2571 | AND R5, R7, R1 |
| 32 | 0000 | all-zero word; opcode 0 is ADD, and the write to R0 is forced back to 0 |

The jump at address 10 sends the PC to address 14, so the `AND` at address 12 is skipped. The jump at address 28 sends the PC to 0x100, which is past the end of the 34-byte memory, so the `AND` at address 30 is skipped. The `SUB` at address 26 writes R0, and the register file then forces R0 back to 0.

The comment block at the top of `CPU_3380_Test11.vhd` lists a different program: a sequence of `ADDI`, `ADD`, `SUB`, `AND`, `OR`, `SLT`, `SW`, `LW`, `BNE`, and `JMP` that treats R1 as a writable register initialized to 5. Simulation fetches `Instr2.txt`, and R1 is held at 1, so that comment block describes a program that is not the image being run.

Data memory is initialized from `in.txt`. Every loaded byte in that file is `11111111`.
