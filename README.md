# 9-Bit Processor Emulator

A MIPS assembly program that emulates a 9-bit processor: this program fetches instructions from a word-wide instruction memory, decodes a fixed 9-bit instruction format, executes an ALU/control-flow instruction set, and prints the final state of its register file.

The hardware-side companion (multiplexers, decoders, register file, ALU, flip-flops) is in a separate CircuitVerse model.

> "
> 
> Scope note: This is a software simulation/emulator, meaning, `not` a gate-level processor. Registers are held in 32-bit MIPS registers and every write is explicitly masked to 9 bits, the data path is like a 9-bit machine).
>
> "

## Instruction Set ##
Every instruction is a 9-bit word laid out as:

> ```[ opcode (3) | dr (2) | lr (2) | rr (2) ]```

`dr` - destination register (0–3)

`lr`, `rr` - source registers (0–3)

### Opcode | Mnemonic | Operation ###
`000`	AND	dr = lr & rr

`001`	OR	dr = lr | rr

`010`	ADD	dr = lr + rr

`110`	SUB	dr = lr - rr

`011`	JMP	PC = dr (lr, rr ignored)

`100`	NOP	no operation

`101`	NOP	no operation

`111`	NOP	no operation

All results are masked to 9 bits (0x1FF), so register values stay in 0x000–0x1FF.

## Architecture ##
### Component	| Implementation ### 
 
 `Register file`	| 4 × 9-bit registers (R0–R3), held in $s0–$s3
 
`Program counter` |	$t0, word-indexed
  
`Instruction memory` |	test_program array of instruction words
  
`ALU` |	do_and, do_or, do_add, do_sub routines
 
`Control flow` |	do_jmp writes the PC directly
 
### Fetch–Decode–Execute ##
 
Each pass of `fetch_loop` performs:


1. **Fetch** - compute the word address from the PC and load the instruction word.
2. **Decode** - extract the fields with shifts and masks:
   opcode: `(instr >> 6) & 0b111`
- `dr`: `(instr >> 4) & 0b11`
- `lr`: `(instr >> 2) & 0b11`
- `rr`: `instr & 0b11`

**Execute** - branch on the opcode, read the source registers, compute, mask to 9 bits, write the destination.
**Advance** - increment the PC (skipped on a taken jump).

Register reads and writes go through three helpers: `read_lr`, `read_rr`, `write_dr` -> these map a 2-bit register number to its storage register.

## Running This Program ##

1. Open MARS (MIPS Assembler and Runtime Simulator).
2. Load 9bitprocessor.asm.
3. Assemble and run.
The program ends by printing the four registers:
```
--- 9-bit processor finished ---
R0 = 5
R1 = 3
R2 = 7
R3 = 0
```
## Test Program ##

The demo program in `.data` is six instruction words:

Word address | Encoding | Binary (9-bit) | Decodes to

0. 	`0x1A4`	`110 10 01 00`	`SUB R2, R1, R0` → `R2 = 3 - 5` (wraps to `510`)

1. 	`0x0E4`	`011 10 01 00`	`JMP R2` → PC = 2

2. 	`0x264`	`100 10 01 00`	`OR R2, R1, R0` → R2 = 7

3. 	`0x16A`	`101 10 10 10`	NOP

4. 	`0x1C0`	`111 00 00 00`	NOP

5. 	`0x000`	`000 00 00 00`	`AND R0, R0, R0`

Starting state: `R0 = 5`, `R1 = 3`, `R2 = 0`, `R3 = 0`.

Two things to know about this test data:

- The inline comments in the `.asm` describe different mnemonics than the words actually decode to. The table above reflects what the decoder does.
- `0x264` is **10 bits, not 9.** The decoder only reads bits `[8:0]`, so the high bit is dropped and the word still decodes as `OR`. Worth fixing the literal to a true 9-bit encoding.

## Files ##

File | Description

`9bitprocessor.asm`	The emulator - the full program

`project processor.txt` Original assignment specification

`WC_processor.cv`	CircuitVerse export of the hardware model

`RAM.txt` Memory contents

## Notes & Limitations ##

- **Word-indexed PC**. The PC counts instruction words within `test_program` (0–5) rather than byte addresses in a unified memory map. The assignment's memory map (data 0x000–0x0FF, text `0x100`–`0x1FF`, PC starting at `0x100`) is modeled abstractly: the program array is the instruction memory and the PC is its index.
- **No carry or overflow flags.** Results are masked, not checked, so overflow and underflow wrap silently.
- **Fixed-length program.** The loop terminates when the PC reaches the word count of `test_program`.

## Possible Extensions ##

- Byte-addressed memory map with a unified instruction/data address space
- Carry and zero flags plus conditional branches
- An assembler for the 9-bit ISA so programs can be written in mnemonics
- A matching gate-level build of the ALU and register fileso the data path behaves like a 9-bit machine.
