# SPM-FA: Scalable Polynomial Multipliers for Post-Quantum Cryptography with Fault Analysis

SPM-FA provides four scalable FPGA-based polynomial multiplier architectures based on tiled and recursive Toeplitz matrix–vector product (TMVP) decomposition. The repository contains the Verilog HDL implementations, FPGA constraints, MATLAB reference models, RTL testbenches, test vectors, and Python mathematical verification code.

## Architecture Overview

Cyclic polynomial multiplication modulo `x^n - 1` is represented as a Toeplitz matrix–vector product with coefficient arithmetic modulo `q = 8192` for the evaluated 13-bit datapath. Only the first row and first column of the Toeplitz matrix are stored; matrix elements are reconstructed on demand through address indexing. The operands are zero-padded to supported dimensions to enable hierarchical decomposition.

| Architecture | Description |
| ------------ | ----------- |
| TILE | Partitions the matrix into tiles, processed by a shared TMVP-2 module with local result accumulation. |
| TMVP | Recursively applies binary and ternary TMVP decomposition, depending on the supported dimension. |
| COMBINED | Combines recursive TMVP decomposition with a 2 × 2 tiled stage immediately above the final TMVP-2 stage. |
| TMVP_FAST | Uses a shorter recursive hierarchy and doubles the width of the schoolbook matrix–vector multiplication module. |

All four architectures terminate in an on-the-fly TMVP-2 stage around a pipelined schoolbook matrix–vector multiplication module.

## Hardware Modules

| Source file | Function |
| ----------- | -------- |
| `Top.v` | Defines `Top_TMVP`, the top-level wrapper responsible for input loading, zero-padding, architecture selection and output streaming. |
| `MatrixVectorMultiplier.v` | Pipelined schoolbook matrix–vector multiplication using shift registers and an adder tree. Produces one result coefficient per cycle once the pipeline is filled. |
| `TMVP2.v` | Final binary decomposition stage. Performs three matrix–vector multiplications with on-the-fly operand preprocessing and a single result RAM. |
| `TMVP2_main.v` | Recursive binary decomposition controller using row, column, vector and result BRAMs. |
| `TMVP3_main.v` | Recursive ternary decomposition controller scheduling six child multiplications using six BRAMs for operand preprocessing and result accumulation. |
| `TileMultiplier.v` | Tiled multiplication controller using block-diagonal address indexing and local result accumulation. |
| `dual_port_ram.v` | Reusable dual-port memory module. |

## Supported Configurations

| Polynomial length (`REAL_N`) | Padded dimension (`N`) | `TILE_SIZE` | Standard leaf width | TMVP_FAST leaf width |
| ----------------------------: | ---------------------: | ----------: | ------------------: | -------------------: |
| 509 | 512 | 16 | 16 | 32 |
| 677 | 720 | 10 | 10 | 20 |
| 701 | 720 | 10 | 10 | 20 |
| 761 | 768 | 16 | 16 | 32 |
| 821 | 864 | 12 | 12 | 24 |

The evaluated coefficient width (`DATA_WIDTH`) is 13 bits. The `METHOD` parameter selects `TILE`, `TMVP`, `COMBINED`, or `TMVP_FAST`. The RTL supports the specified parameter combinations rather than arbitrary dimensions.

## Repository Structure

```text
SPM-FA/
├── Resources/
│   ├── HDL/
│   │   ├── Top.v
│   │   ├── MatrixVectorMultiplier.v
│   │   ├── TMVP2.v
│   │   ├── TMVP2_main.v
│   │   ├── TMVP3_main.v
│   │   ├── TileMultiplier.v
│   │   └── Previoulsy_Developed/
│   │       └── dual_port_ram.v
│   ├── Constraint/
│   │   └── Top.xdc
│   ├── Memory/
│   └── Verification/
│       ├── Final_Verification/
│       ├── Main_Verification/
│       ├── Multiplier_Verification/
│       └── TMPV2_Verification/
├── Mathematical_Verification/
│   └── check_identities.py
├── LICENSE
└── README.md
```

## Mathematical Verification

The Python script [`check_identities.py`](Mathematical_Verification/check_identities.py) compares the TMVP-2 and TMVP-3 decompositions with direct Toeplitz matrix–vector multiplication across multiple block dimensions and coefficient moduli. It also checks negacyclic polynomial multiplication and the consistency of cyclic multiplication after zero-padding.

Run the script from the repository root using Python 3:

```bash
python Mathematical_Verification/check_identities.py
```

The script uses the Python standard library and a fixed random seed (1397771600). No additional packages are required.

| Verification | Test cases | Output coefficient positions | Mismatches |
| ------------ | ---------: | ---------------------------: | ---------: |
| TMVP-2 | 840 | 11,280 | 0 |
| TMVP-3 | 840 | 16,920 | 0 |
| Negacyclic multiplication | 64 | 16,384 | 0 |
| Zero-padding | 5 | 3,469 | 0 |

These are numerical arithmetic verification results. The negacyclic tests evaluate the mathematical decomposition, while the RTL implementation described in this repository uses cyclic polynomial multiplication.

## RTL Functional Verification and Usage

1. Create an RTL project in AMD Vivado and import the HDL files, including the dual-port RAM module.
2. Select `Top_TMVP` as the synthesis top and add `Top.xdc` for implementation.
3. Set `N`, `REAL_N`, `TILE_SIZE`, `DATA_WIDTH`, and `METHOD` to the desired supported configuration.
4. For full-multiplier simulation, use `Resources/Verification/Final_Verification/final__tb.v` as the simulation top and provide `f.mem` and `g.mem` as input memory files.
5. Use `final.m` and the accompanying MATLAB functions to generate operands and calculate reference outputs. Match the MATLAB configuration to the RTL configuration, including the appropriate block dimension.
6. Run behavioral simulation and compare the coefficients written to `final.dat` with the MATLAB reference results. Adjust relative file paths to match the local Vivado project layout if necessary.
7. Run synthesis and implementation for the selected FPGA device.

The remaining verification directories provide module-level MATLAB scripts, testbenches and test vectors.

## Analytical Fault Propagation

The accompanying manuscript develops an analytical model of single additive arithmetic error propagation through the four multiplier architectures. The analysis considers the recursive decomposition structure, output truncation, and the implications for arithmetic error detection. It complements the hardware resource and cycle-count evaluation. The RTL architectures do not implement dedicated fault-detection or fault-tolerance mechanisms.

## Development Tools and Target Devices

- AMD Vivado 2025.2
- MATLAB
- Python 3
- Artix-7: `xc7a200tffv1156-3`
- Zynq UltraScale+: `xczu7ev-ffvf1517-3-e`

## Authors

- Shekoufeh Neisarian
- Elif Bilge Kavun

## Contact

Shekoufeh Neisarian — shekoufeh.neisarian@uni-passau.de
