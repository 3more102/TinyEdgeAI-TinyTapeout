// SPDX-License-Identifier: Apache-2.0
`timescale 1ns/1ps
module dot4_exhaustive_tb;
  reg clk = 0;
  reg rst_n = 0;
  reg ena = 1;
  reg [7:0] activation = 0, weight = 0;
  wire [7:0] result;
  wire [7:0] unused_out, unused_oe;

  tt_um_3more102_tinyedgeai dut (
    .clk(clk), .rst_n(rst_n), .ena(ena), .ui_in(activation),
    .uio_in(weight), .uo_out(result), .uio_out(unused_out), .uio_oe(unused_oe)
  );
  always #5 clk = ~clk;

  task send_pair(input integer a, input integer w);
    begin
      @(negedge clk);
      activation = a[7:0];
      weight = w[7:0];
      @(posedge clk);
      #1;
    end
  endtask

  integer a, w, product, quotient, remainder, target, previous, checked;
  initial begin
    repeat (2) @(posedge clk);
    #1 rst_n = 1;
    checked = 0;
    previous = 0;
    for (a = -128; a <= 127; a = a + 1) begin
      for (w = -128; w <= 127; w = w + 1) begin
        // Cancel the first product with independently chosen factors.
        // Reserve both saturation endpoints so even a one-count error
        // cannot be clipped to the expected result.
        product = a * w;
        quotient = product / 128;
        if (quotient == 128) quotient = 127;
        remainder = 128 * quotient - product;
        target = (checked % 254) - 127;
        if (remainder < -128 || remainder > 127)
          $fatal(1, "invalid cancellation for a=%0d w=%0d", a, w);

        send_pair(a, w);
        if ($signed(result) !== previous) $fatal(1, "result changed on term 1");
        send_pair(-128, quotient);
        if ($signed(result) !== previous) $fatal(1, "result changed on term 2");
        send_pair(remainder, 1);
        if ($signed(result) !== previous) $fatal(1, "result changed on term 3");
        send_pair(target, 1);
        if ($signed(result) !== target)
          $fatal(1, "a=%0d w=%0d got=%0d expected=%0d",
                 a, w, $signed(result), target);
        previous = target;
        checked = checked + 1;
      end
    end
    $display("PASS: %0d signed operand pairs and %0d accepted samples", checked, checked * 4);
    $finish;
  end
endmodule
