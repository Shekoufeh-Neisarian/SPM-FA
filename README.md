# SPM-FA: Scalable Polynomial Multipliers for Post-Quantum Cryptography with Fault Analysis

This repository contains the hardware implementations and functional verification resources associated with the SPM-FA manuscript.

## Implementations

Four polynomial multiplier architectures are provided:

- TILE
- TMVP
- COMBINED
- TMVP_FAST

The architectures are implemented in Verilog HDL using tiled and recursive Toeplitz matrix–vector product (TMVP) approaches.

## Repository Structure

| Directory | Description |
|---|---|
| `Resources/HDL/` | Verilog HDL implementations |
| `Resources/Constraint/` | FPGA constraints |
| `Resources/Memory/` | Memory initialization files |
| `Resources/Verification/` | MATLAB scripts, Verilog testbenches, and test vectors |

## Development Tools

- AMD Vivado 2025.2
- MATLAB

## Authors

- Shekoufeh Neisarian
- Elif Bilge Kavun

## Contact

Shekoufeh Neisarian

shekoufeh.neisarian@uni-passau.de
