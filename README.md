# Minimal Preemptive Multitasking Kernel for 8051

A bare-metal preemptive multitasking kernel written from scratch in **8051 Assembly** (Keil µVision) and validated on a **P89V51RD2** microcontroller. Replaces blocking super-loops with a deterministic **10ms Timer 0 round-robin scheduler** and isolated per-task RAM stacks to execute three concurrent tasks without a commercial RTOS.

## Architecture & Key Features
* **Preemptive Round-Robin Scheduler:** Uses **Timer 0 (Mode 1, 16-bit)** at `11.0592 MHz` (`DC00H` reload) to generate a strict **10ms tick** (100 context switches/sec).
* **Stack-Based Context Switching & Context Forging:** Partitions internal RAM (`40H`, `50H`, `60H`) into independent task stacks, dynamically saving/restoring `ACC`, `B`, `PSW`, `DPTR`, and `SP` while isolating register banks (Banks 1–3).
* **Three Concurrent Tasks:**
  1. **Fault Monitor (Bank 1):** Polls an active-low push-button on `P3.2` with a **30ms (3-tick) software debounce** and updates a shared `FAULT_FLAG`.
  2. **7-Segment Display & Alert Driver (Bank 2):** Drives a common-anode 7-segment 0–9 counter on `Port 1` at 1-second intervals, immediately freezing at `0` and illuminating the `P3.7` alert LED on fault detection.
  3. **UART Telemetry Engine (Bank 3):** Uses **Timer 1 (Mode 2, `FDH` reload)** to stream real-time status (`C:<count> OK` / `C:0 FAULT`) at **9600 baud** via `P3.1 (TXD)`.

## Repository Contents
* `MI_SA.a51` — Complete 8051 Assembly source code (boot context forging, Timer 0 ISR scheduler, and Tasks 1–3).
* `Minimal_Preemptive_Multitasking_Kernel_Report.pdf` — Full technical report including timer/baud calculations, SimulIDE schematic, Keil µVision register/UART simulations, and physical hardware validation photos.
