# Minimal Preemptive Multitasking Kernel for 8051

A bare-metal preemptive multitasking kernel written from scratch in **8051 Assembly** (Keil µVision) and validated on a **P89V51RD2** microcontroller. Replaces blocking super-loops with a deterministic **10ms Timer 0 round-robin scheduler** and isolated per-task RAM stacks to execute three concurrent tasks without a commercial RTOS.

## Key Features
* **10ms Preemptive Scheduler:** Timer 0 drives a round-robin scheduler (100 context switches/sec), replacing blocking delay loops.
* **Stack-Based Context Switching:** Uses isolated per-task RAM stacks and register banks to save and restore CPU context across 3 concurrent tasks.
* **Concurrent Tasks:**
  1. **Fault Monitor:** Polls an emergency push-button (`P3.2`) with a 30ms software debounce and sets a shared fault flag.
  2. **7-Segment Display & Alert:** Runs a 0–9 counter on `Port 1`, resetting to `0` and lighting an alert LED (`P3.7`) immediately on fault.
  3. **UART Telemetry:** Streams real-time system status (`OK` / `FAULT`) at 9600 baud via Timer 1.

## Repository Contents
* `assembly_code.a51` — Complete 8051 Assembly source code (boot context forging, Timer 0 ISR scheduler, and Tasks 1–3).
* `project_report.pdf` — Full technical report including timer/baud calculations, Keil µVision register/UART simulations, and physical hardware validation photos.
