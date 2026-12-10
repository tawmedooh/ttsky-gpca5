# SPDX-FileCopyrightText: © 2026 Amar Zecevic
# SPDX-License-Identifier: Apache-2.0
# cocotb testbench for the 5-row pipeline cellular array behind the serial wrapper.
# Shifts each operation in through ui[1..3], reads {F, S} back through uo[0..3] and
# checks the four results of Assignment 13: 7 x 5 = 35, 5^2 = 25, sqrt(25) = 5, 25 / 5 = 5.

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, FallingEdge

N = 5


def bits(s):
    return [int(c) for c in s]


def word(X, P, B, C, A):
    """Input word {X, P[1:N], B[1:N+2], C[1:N+2], A[1:2N]}, MSB first."""
    w = [X] + bits(P) + bits(B) + bits(C) + bits(A)
    assert len(w) == 5 * N + 5
    return w


async def run_op(dut, name, w):
    # Load: shift = 1, three bits per clock, MSB first (sin0 is the first of the three)
    for k in range(0, len(w), 3):
        sin0, sin1, sin2 = w[k], w[k + 1], w[k + 2]
        dut.ui_in.value = 1 | (sin0 << 1) | (sin1 << 2) | (sin2 << 3)
        await FallingEdge(dut.clk)
    # Read: drop shift; the first clock captures {F, S}, then one nibble per clock
    dut.ui_in.value = 0
    await FallingEdge(dut.clk)
    out = []
    for _ in range(4):
        v = int(dut.uo_out.value)
        out += [v & 1, (v >> 1) & 1, (v >> 2) & 1, (v >> 3) & 1] # sout0..sout3
        await FallingEdge(dut.clk)
    F = "".join(map(str, out[:N]))
    S = "".join(map(str, out[N:]))
    dut._log.info(f"{name:16s} F[1:5] = {F}   S[1:11] = {S}")
    return F, S


@cocotb.test()
async def test_project(dut):
    dut._log.info("Start")

    # Set the clock period to 40 ns (25 MHz)
    clock = Clock(dut.clk, 40, unit="ns")
    cocotb.start_soon(clock.start())

    # Reset
    dut._log.info("Reset")

    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = 0
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 10)
    dut.rst_n.value = 1
    await FallingEdge(dut.clk)

    dut._log.info("Test project behavior: the four Assignment 13 operations")

    # 1) Multiply 7 x 5: P = 5, B = C = 111 -> S = 01000110000 (100011 = 35)
    F, S = await run_op(dut, "multiply 7 x 5", word(0, "00101", "1110000", "1110000", "0" * 10))
    assert S == "01000110000" and F == "00000", "7 x 5 should give 35"

    # 2) Square 5: P = 101 (left), B[3:5] = 1, C[2] = 1 -> S = 00110010000 (11001 = 25)
    F, S = await run_op(dut, "square 5", word(0, "10100", "0011100", "0100000", "0" * 10))
    assert S == "00110010000" and F == "00000", "5^2 should give 25"

    # 3) Square root 25: A = 011001 -> F = 10100 (101 = 5), remainder S = 0
    F, S = await run_op(dut, "sqrt 25", word(1, "00000", "0011100", "0100000", "0110010000"))
    assert F == "10100" and S == "0" * 11, "sqrt(25) should give 5"

    # 4) Divide 25 / 5: A = 110010, B = C = 101 -> F = 01010 (0101 = 5), remainder S = 0
    F, S = await run_op(dut, "divide 25 / 5", word(1, "00000", "1010000", "1010000", "1100100000"))
    assert F == "01010" and S == "0" * 11, "25 / 5 should give 5"

    dut._log.info("All 4 operations passed: 35, 25, 5, 5")
