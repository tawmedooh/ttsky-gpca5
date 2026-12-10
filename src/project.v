 /*
  * Copyright (c) 2026 Amar Zecevic
  * SPDX-License-Identifier: Apache-2.0
  *
  * ECE 5960 Final Project - GPCA5 adaptation by Tawfeek Alawy
  * 5-row generalized pipeline cellular array (GPCA) behind a serial wrapper.
  *
  * The raw 5-row array needs 30 input bits and 16 output bits (46 signals), but a
  * Tiny Tapeout tile only has 8 inputs and 8 outputs. The same serial wrapper used
  * for the Assignment 12/13 MOSIS chips loads the operands 3 bits per clock and
  * reads the result 4 bits per clock, so the whole array needs 4 inputs and 4 outputs.
  *
  * Load: hold shift (ui[0]) = 1; each rising clk shifts {sin0,sin1,sin2} = ui[1..3]
  *        into the input register, MSB first. Input word = {X, P[1:5], B[1:7], C[1:7],
  *        A[1:10]} = 30 bits = 10 clocks.
  * Read: drop shift to 0. The first clock captures {F[1:5], S[1:11]} = 16 bits; each
  *        later clock shifts the next nibble to sout0..sout3 = uo[0..3] (4 nibbles).
  */

 `default_nettype none
 `timescale 1ns / 1ps

 module tt_um_tawmedooh_gpca5 (
     input wire [7:0] ui_in,     // Dedicated inputs
     output wire [7:0] uo_out,   // Dedicated outputs
     input wire [7:0] uio_in,    // IOs: Input path
     output wire [7:0] uio_out, // IOs: Output path
     output wire [7:0] uio_oe,   // IOs: Enable path (active high: 0=input, 1=output)
     input wire        ena,      // always 1 when the design is powered, so you can ignore it
     input wire        clk,      // clock
     input wire        rst_n     // reset_n - low to reset
 );

   localparam integer N     = 5;
   localparam integer IN_W = 5*N + 5;               // 30 input bits
   localparam integer IN_P = ((IN_W + 2) / 3) * 3; // 30 (multiple of 3)
   localparam integer OUT_W = 3*N + 1;              // 16 output bits {F, S}
   localparam integer OUT_P = ((OUT_W + 3) / 4) * 4;// 16 (multiple of 4)

   wire shift = ui_in[0];

  wire sin0   = ui_in[1];
  wire sin1   = ui_in[2];
  wire sin2   = ui_in[3];

  reg   [IN_P-1:0] in_sr;
  reg   [OUT_P-1:0] out_sr;
  reg               shift_d;

  wire           X;
  wire [1:N]     P;
  wire [1:N+2]   B, C;
  wire [1:2*N]   A;
  wire [1:N]     F;
  wire [1:2*N+1] S;

  assign {X, P, B, C, A} = in_sr[IN_W-1:0];

  PipelineArray #(.N(N)) array (
      .X(X), .P(P), .B(B), .C(C), .A(A), .F(F), .S(S)
  );

  always @(posedge clk) begin
    if (!rst_n) begin
      in_sr   <= {IN_P{1'b0}};
      out_sr <= {OUT_P{1'b0}};
      shift_d <= 1'b0;
    end else begin
      shift_d <= shift;
      if (shift)
        in_sr <= {in_sr[IN_P-4:0], sin0, sin1, sin2};
      if (!shift && shift_d)
        out_sr <= {F, S};                       // capture the result
      else if (!shift)
        out_sr <= {out_sr[OUT_P-5:0], 4'b0000}; // next nibble
    end
  end

  assign uo_out[3:0] = {out_sr[OUT_P-4], out_sr[OUT_P-3], out_sr[OUT_P-2], out_sr[OUT_P-1]};
// uo[0]=sout0 (MSB of nibble)
  assign uo_out[7:4] = 4'b0000;
  assign uio_out = 0;
  assign uio_oe = 0;

  wire _unused = &{ena, ui_in[7:4], uio_in, 1'b0};

endmodule

`default_nettype wire
