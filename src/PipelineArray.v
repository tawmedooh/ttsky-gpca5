`timescale 1ns / 1ps
`default_nettype none
// Mavi's generic pipeline cellular array (PipelineArray.v), used unchanged.
// Generic GPCA: N rows, 2*r+1 arithmetic cells in row r.
// N is an elaboration-time parameter, NOT a runtime configuration input.
module gpca_ac (
    input wire A, B, C, X, F, C1,
    output wire S, D, E, C0
);
    assign S = ((A ^ (B ^ X) ^ C1) & F) | (A & ~F);
    assign C0 = ((B ^ X) & (A | C1)) | (A & C1);
    assign D = C & (B | F);
    assign E = B | (C & F);
endmodule

module gpca_cc (
    input wire X, P, C0,

     output wire F
);
    assign F = (C0 & X) | (P & ~X);
endmodule

module PipelineArray #(
    parameter integer N = 9
)(
    input wire X,
    input wire [1:N] P,
    input wire [1:N+2] B, C,
    input wire [1:2*N] A,
    output wire [1:N] F,
    output wire [1:2*N+1] S
);
    // Uniform row storage; only columns 1 through 2*r+1 are used in row r.
    wire [1:2*N+1] sum_row   [1:N];
    wire [1:2*N+1] carry_row [1:N];
    wire [1:2*N+1] d_row     [1:N];
    wire [1:2*N+1] e_row     [1:N];
    wire [1:N] fi;

     genvar r, c;
     generate
         for (r = 1; r <= N; r = r + 1) begin : ROW
             gpca_cc control_cell (
                 .X(X), .P(P[r]), .C0(carry_row[r][1]), .F(fi[r])
             );
             assign F[r] = carry_row[r][1];

             for (c = 1; c <= 2*r+1; c = c + 1) begin : CELL
                 wire a_in, b_in, c_in, carry_in;

                if (r == 1) begin : FIRST_ROW
                    if (c == 1) begin : LEFT
                        assign a_in = 1'b0;
                    end else begin : OTHER
                        assign a_in = A[c-1];
                    end
                    assign b_in = B[c];
                    assign c_in = C[c];
                end else begin : LATER_ROWS
                    if (c <= 2*r-1) begin : FROM_PREV_SUM
                        assign a_in = sum_row[r-1][c];
                    end else begin : FROM_A
                        assign a_in = A[2*r-1 + (c-(2*r))];
                    end
                    if (c == 1) begin : LEFT
                        assign b_in = 1'b0;
                        assign c_in = 1'b0;
                    end else if (c == 2*r+1) begin : RIGHT
                        assign b_in = B[r+2];
                        assign c_in = C[r+2];
                    end else begin : FROM_PREV_DE
                        assign b_in = d_row[r-1][c-1];
                        assign c_in = e_row[r-1][c-1];
                    end
                end

                if (c == 2*r+1) begin : RIGHT_CARRY
                    assign carry_in = X;
                end else begin : FROM_RIGHT
                    assign carry_in = carry_row[r][c+1];
                end

                gpca_ac arithmetic_cell (
                    .A(a_in), .B(b_in), .C(c_in), .X(X),
                    .F(fi[r]), .C1(carry_in),

                       .S(sum_row[r][c]), .D(d_row[r][c]),
                       .E(e_row[r][c]), .C0(carry_row[r][c])
                  );
            end
        end
    endgenerate
    assign S = sum_row[N];
endmodule
`default_nettype wire
