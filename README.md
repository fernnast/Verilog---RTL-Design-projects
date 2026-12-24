# RTL Design & FPGA Systems | Verilog HDL (Intel Cyclone IV GX)

A comprehensive portfolio of synthesizable **Verilog HDL** modules, finite state machines (FSM/FSMD), and hardware-accelerated architectures targeted for the **Terasic DE2i-150 (Altera/Intel Cyclone IV GX `EP4CGX150DF31`)**.

This repository showcases an end-to-end FPGA design flow: from foundational combinational/sequential RTL design and functional verification in **QuestaSim** to **Hardware-in-the-Loop (HIL) co-simulation** with MATLAB/Simulink and CoppeliaSim.

---

## Tech Stack & EDA Tools
* **HDL:** Verilog-2001 / Synthesizable RTL
* **Hardware Target:** Terasic DE2i-150 (Cyclone IV GX `EP4CGX150DF31` — 149,760 LEs, 720 M9K blocks, 8 PLLs, 50 MHz oscillator)
* **Synthesis & Timing:** Intel Quartus Prime
* **Simulation & Verification:** QuestaSim (Altera Starter FPGA Edition 2025.2) + Tcl automation (`compile_and_launch.tcl`)
* **Co-Simulation & Plant:** MATLAB/Simulink R2025b (HDL Verifier, Shared Memory IPC) & CoppeliaSim

---

## Highlighted Architectures

### 1. FPGA-Based Dynamic Controller for a 3-DOF Robotic Arm (`Proyecto_Final`)
A deterministic, multi-cycle **IEEE-754 single-precision (FP32)** hardware implementation of a Computed Torque Dynamic Controller:
$$\tau = M(q)(\ddot{q}_d + K_p e + K_d \dot{e}) + C(q, \dot{q})\dot{q} + G(q)$$
* **Zero Hardware Divisions:** Eliminated `ALTFP_DIV` cores by absorbing constants into precomputed hex `localparam` values.
* **Resource Optimization:** Shared trigonometric unit (`Trig_Unit.v` / `SinCos_FP32.v`) computing composite joint angles once for `Vector_G.v`, `Matriz_M.v`, and `Matriz_C.v`, significantly reducing M9K memory and LE usage.
* **Zero-Cost Arithmetic:** Sign inversion via MSB flip (`~X[31]`) requiring 0 clock cycles and 0 DSP blocks.
* **Low-Latency HIL Bridge:** Migrated Simulink–QuestaSim communication from TCP/IP sockets to **Shared Memory** at a fixed `0.01 s` step size.

### 2. Arithmetic & FSM/FSMD Architectures
* **16-bit Sequential Adder (`16bit_adder_(FSM)`):** Multi-cycle FSM datapath utilizing a `start`/`sum_done` handshake protocol and internal bit-serial accumulation via a reusable `full_adder` instance.
* **4-bit Conditional Sum Adder (`CSA`):** Optimized parallel carry-select architecture instantiating `full_adder` and `conditional_adder` blocks for reduced propagation delay.
* **Parameterized UART Transmitter (`Practica4`):** Configurable serial transmitter (`DIV` and `LEN` parameters) driven by a 4-state FSM generating 10-bit frames (`start`, 8-bit ASCII payload, `stop`) over GPIO.

### 3. Foundational Combinational & Sequential RTL
* **Decoders & Multiplexers:** Hierarchical `MUX_4_1` (built from `MUX_2_1`), `dec_teclado` (4x3 matrix keypad to BCD decoder), encoders, and comparators.
* **Sequential Elements:** `Flip_Flop_D`, `Flip_Flop_J_K`, `Flip_Flop_S-R`, `Flip_Flop_T`, and edge-triggered Moore FSMs.

---

## Design & Verification Practices
* **Strict RTL Coding Guidelines:** Proper separation of combinational (`always @(*)`) and sequential (`always @(posedge clk)`) blocks, blocking (`=`) vs. non-blocking (`<=`) assignments, and default assignments to prevent unintended **latch inference**.
* **Automated Simulation:** QuestaSim `.tcl` compilation scripts linking custom RTL with Intel/Altera vendor libraries (`altera_mf_ver`, `lpm_ver`, and `fp_mult`).


