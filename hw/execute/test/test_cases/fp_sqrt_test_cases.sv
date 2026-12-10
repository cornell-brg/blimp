//========================================================================
// fp_sqrt_test_cases.sv
//========================================================================
// Test cases for FSQRT.S, in the same style as fp_div_test_cases.sv.
//
// NOTE: each directed test case uses at most 8 transactions (seq_num
// 0..7) so it fits in the 3-bit seq_num suite (suite_3).
//
// Expected values are correctly rounded (nearest-even) float32 results
// and follow RISC-V: sqrt of a negative number (not -0) or any NaN input
// gives the canonical NaN 7fc00000. FSqrt only reads op1, so op2 is 0.
//========================================================================

`ifndef FSQRT_TEST_CASES_SV
`define FSQRT_TEST_CASES_SV

import "DPI-C" function int unsigned sf_fsqrt(input int unsigned a);

// There is no OP_FSQRT_S in defs/UArch.v yet and FSqrt ignores uop, so
// use a placeholder uop. Change it here if the real one is added.
localparam rv_uop p_sqrt_uop = OP_FSQRT_S;

//----------------------------------------------------------------------
// test_case_sqrt_basic
//----------------------------------------------------------------------

task test_case_sqrt_basic();
  t.test_case_begin("test_case_sqrt_basic");
  if (!t.run_test) return;

  fork
    begin
      //   pc  seq_num op1          op2          waddr uop
      send('0, 0, 32'h40800000, 32'h0, 5'h1, p_sqrt_uop); // sqrt(4.0)
      send('1, 1, 32'h41100000, 32'h0, 5'h2, p_sqrt_uop); // sqrt(9.0)
      send('0, 2, 32'h41800000, 32'h0, 5'h3, p_sqrt_uop); // sqrt(16.0)
      send('1, 3, 32'h42c80000, 32'h0, 5'h4, p_sqrt_uop); // sqrt(100.0)
    end

    begin
      //   pc  seq_num waddr wdata        wen
      recv('0, 0, 5'h1, 32'h40000000, 1); // 2.0
      recv('1, 1, 5'h2, 32'h40400000, 1); // 3.0
      recv('0, 2, 5'h3, 32'h40800000, 1); // 4.0
      recv('1, 3, 5'h4, 32'h41200000, 1); // 10.0
    end
  join

  t.test_case_end();
endtask

//----------------------------------------------------------------------
// test_case_sqrt_exact
//----------------------------------------------------------------------
// Perfect squares, including values below 1.
//----------------------------------------------------------------------

task test_case_sqrt_exact();
  t.test_case_begin("test_case_sqrt_exact");
  if (!t.run_test) return;

  fork
    begin
      send('0, 0, 32'h3f800000, 32'h0, 5'h1, p_sqrt_uop); // sqrt(1.0)
      send('1, 1, 32'h3e800000, 32'h0, 5'h2, p_sqrt_uop); // sqrt(0.25)
      send('0, 2, 32'h3d800000, 32'h0, 5'h3, p_sqrt_uop); // sqrt(0.0625)
      send('1, 3, 32'h40100000, 32'h0, 5'h4, p_sqrt_uop); // sqrt(2.25)
      send('0, 4, 32'h40800000, 32'h0, 5'h5, p_sqrt_uop); // sqrt(4.0)
      send('1, 5, 32'h42c80000, 32'h0, 5'h6, p_sqrt_uop); // sqrt(100.0)
      send('0, 6, 32'h5f800000, 32'h0, 5'h7, p_sqrt_uop); // sqrt(2^64)
      send('1, 7, 32'h1f800000, 32'h0, 5'h8, p_sqrt_uop); // sqrt(2^-64)
    end

    begin
      recv('0, 0, 5'h1, 32'h3f800000, 1); // 1.0
      recv('1, 1, 5'h2, 32'h3f000000, 1); // 0.5
      recv('0, 2, 5'h3, 32'h3e800000, 1); // 0.25
      recv('1, 3, 5'h4, 32'h3fc00000, 1); // 1.5
      recv('0, 4, 5'h5, 32'h40000000, 1); // 2.0
      recv('1, 5, 5'h6, 32'h41200000, 1); // 10.0
      recv('0, 6, 5'h7, 32'h4f800000, 1); // 2^32
      recv('1, 7, 5'h8, 32'h2f800000, 1); // 2^-32
    end
  join

  t.test_case_end();
endtask

//----------------------------------------------------------------------
// test_case_sqrt_inexact
//----------------------------------------------------------------------
// Results that must be rounded (nearest, ties to even).
//----------------------------------------------------------------------

task test_case_sqrt_inexact();
  t.test_case_begin("test_case_sqrt_inexact");
  if (!t.run_test) return;

  fork
    begin
      send('0, 0, 32'h40000000, 32'h0, 5'h1, p_sqrt_uop); // sqrt(2.0)
      send('1, 1, 32'h40400000, 32'h0, 5'h2, p_sqrt_uop); // sqrt(3.0)
      send('0, 2, 32'h3f000000, 32'h0, 5'h3, p_sqrt_uop); // sqrt(0.5)
      send('1, 3, 32'h41200000, 32'h0, 5'h4, p_sqrt_uop); // sqrt(10.0)
      send('0, 4, 32'h3fc00000, 32'h0, 5'h5, p_sqrt_uop); // sqrt(1.5)
      send('1, 5, 32'h40a00000, 32'h0, 5'h6, p_sqrt_uop); // sqrt(5.0)
      send('0, 6, 32'h3fa00000, 32'h0, 5'h7, p_sqrt_uop); // sqrt(1.25)
      //send('1, 7, 32'h3f400000, 32'h0, 5'h8, p_sqrt_uop); // sqrt(0.75)
    end

    begin
      recv('0, 0, 5'h1, 32'h3fb504f3, 1); // 1.4142135
      recv('1, 1, 5'h2, 32'h3fddb3d7, 1); // 1.7320508
      recv('0, 2, 5'h3, 32'h3f3504f3, 1); // 0.7071068
      recv('1, 3, 5'h4, 32'h404a62c2, 1); // 3.1622777
      recv('0, 4, 5'h5, 32'h3f9cc471, 1); // 1.2247449
      recv('1, 5, 5'h6, 32'h400f1bbd, 1); // 2.2360680
      recv('0, 6, 5'h7, 32'h3f8f1bbd, 1); // 1.1180340
      //recv('1, 7, 5'h8, 32'h3f5db3d7, 1); // 0.8660254
    end
  join

  t.test_case_end();
endtask

//----------------------------------------------------------------------
// test_case_sqrt_exponent
//----------------------------------------------------------------------
// Even and odd unbiased exponents take different paths in PREP.
//----------------------------------------------------------------------

task test_case_sqrt_exponent();
  t.test_case_begin("test_case_sqrt_exponent");
  if (!t.run_test) return;

  fork
    begin
      send('0, 0, 32'h40000000, 32'h0, 5'h1, p_sqrt_uop); // 2.0      (exp +1, odd)
      send('1, 1, 32'h40800000, 32'h0, 5'h2, p_sqrt_uop); // 4.0      (exp +2, even)
      send('0, 2, 32'h7f000000, 32'h0, 5'h3, p_sqrt_uop); // 2^127    (odd)
      send('1, 3, 32'h7e800000, 32'h0, 5'h4, p_sqrt_uop); // 2^126    (even)
      send('0, 4, 32'h34000000, 32'h0, 5'h5, p_sqrt_uop); // 2^-23    (odd)
      send('1, 5, 32'h5f800000, 32'h0, 5'h6, p_sqrt_uop); // 2^64     (even)
      send('0, 6, 32'h00800000, 32'h0, 5'h7, p_sqrt_uop); // 2^-126   (min normal, even)
      send('1, 7, 32'h01000000, 32'h0, 5'h8, p_sqrt_uop); // 2^-125   (odd)
    end

    begin
      recv('0, 0, 5'h1, 32'h3fb504f3, 1);
      recv('1, 1, 5'h2, 32'h40000000, 1);
      recv('0, 2, 5'h3, 32'h5f3504f3, 1);
      recv('1, 3, 5'h4, 32'h5f000000, 1);
      recv('0, 4, 5'h5, 32'h39b504f3, 1);
      recv('1, 5, 5'h6, 32'h4f800000, 1);
      recv('0, 6, 5'h7, 32'h20000000, 1); // 2^-63
      recv('1, 7, 5'h8, 32'h203504f3, 1);
    end
  join

  t.test_case_end();
endtask

//----------------------------------------------------------------------
// test_case_sqrt_rounding
//----------------------------------------------------------------------
// Inputs next to 1.0 and the largest/smallest normals, where the guard,
// round and sticky bits decide the result.
//----------------------------------------------------------------------

task test_case_sqrt_rounding();
  t.test_case_begin("test_case_sqrt_rounding");
  if (!t.run_test) return;

  fork
    begin
      send('0, 0, 32'h3f800001, 32'h0, 5'h1, p_sqrt_uop); // 1 + 2^-23
      send('1, 1, 32'h3f7fffff, 32'h0, 5'h2, p_sqrt_uop); // 1 - 2^-24
      send('0, 2, 32'h7f7fffff, 32'h0, 5'h3, p_sqrt_uop); // max float
      send('1, 3, 32'h00800001, 32'h0, 5'h4, p_sqrt_uop); // min normal + ulp
      send('0, 4, 32'h00ffffff, 32'h0, 5'h5, p_sqrt_uop); // just below 2^-125
    end

    begin
      recv('0, 0, 5'h1, 32'h3f800000, 1);
      recv('1, 1, 5'h2, 32'h3f7fffff, 1);
      recv('0, 2, 5'h3, 32'h5f7fffff, 1);
      recv('1, 3, 5'h4, 32'h20000000, 1);
      recv('0, 4, 5'h5, 32'h203504f3, 1);
    end
  join

  t.test_case_end();
endtask

//----------------------------------------------------------------------
// test_case_sqrt_denormal
//----------------------------------------------------------------------
// Subnormal INPUTS (the result of sqrt is always normal). Unlike FDiv,
// FSqrt does not flush subnormals; it normalizes them in PREP, so the
// expected values are the true square roots.
//----------------------------------------------------------------------

task test_case_sqrt_denormal();
  t.test_case_begin("test_case_sqrt_denormal");
  if (!t.run_test) return;

  fork
    begin
      send('0, 0, 32'h00000001, 32'h0, 5'h1, p_sqrt_uop); // smallest subnormal
      send('1, 1, 32'h00000002, 32'h0, 5'h2, p_sqrt_uop);
      send('0, 2, 32'h00000003, 32'h0, 5'h3, p_sqrt_uop);
      send('1, 3, 32'h00100000, 32'h0, 5'h4, p_sqrt_uop);
      send('0, 4, 32'h00200000, 32'h0, 5'h5, p_sqrt_uop);
      send('1, 5, 32'h00400000, 32'h0, 5'h6, p_sqrt_uop);
      send('0, 6, 32'h007fffff, 32'h0, 5'h7, p_sqrt_uop); // largest subnormal
    end

    begin
      recv('0, 0, 5'h1, 32'h1a3504f3, 1);
      recv('1, 1, 5'h2, 32'h1a800000, 1);
      recv('0, 2, 5'h3, 32'h1a9cc471, 1);
      recv('1, 3, 5'h4, 32'h1f3504f3, 1);
      recv('0, 4, 5'h5, 32'h1f800000, 1);
      recv('1, 5, 5'h6, 32'h1fb504f3, 1);
      recv('0, 6, 5'h7, 32'h1fffffff, 1);
    end
  join

  t.test_case_end();
endtask

//----------------------------------------------------------------------
// test_case_sqrt_special
//----------------------------------------------------------------------
// Zeros, infinities, and negative inputs.
//----------------------------------------------------------------------

task test_case_sqrt_special();
  t.test_case_begin("test_case_sqrt_special");
  if (!t.run_test) return;

  fork
    begin
      send('0, 0, 32'h00000000, 32'h0, 5'h1, p_sqrt_uop); // sqrt(+0)
      send('1, 1, 32'h80000000, 32'h0, 5'h2, p_sqrt_uop); // sqrt(-0)
      send('0, 2, 32'h7f800000, 32'h0, 5'h3, p_sqrt_uop); // sqrt(+Inf)
      send('1, 3, 32'hff800000, 32'h0, 5'h4, p_sqrt_uop); // sqrt(-Inf)
      send('0, 4, 32'hbf800000, 32'h0, 5'h5, p_sqrt_uop); // sqrt(-1.0)
      send('1, 5, 32'hc0800000, 32'h0, 5'h6, p_sqrt_uop); // sqrt(-4.0)
      send('0, 6, 32'h80000001, 32'h0, 5'h7, p_sqrt_uop); // sqrt(-subnormal)
      send('1, 7, 32'h7fc00000, 32'h0, 5'h8, p_sqrt_uop); // sqrt(qNaN)
    end

    begin
      recv('0, 0, 5'h1, 32'h00000000, 1); // +0
      recv('1, 1, 5'h2, 32'h80000000, 1); // -0
      recv('0, 2, 5'h3, 32'h7f800000, 1); // +Inf
      recv('1, 3, 5'h4, 32'h7fc00000, 1); // NaN
      recv('0, 4, 5'h5, 32'h7fc00000, 1); // NaN
      recv('1, 5, 5'h6, 32'h7fc00000, 1); // NaN
      recv('0, 6, 5'h7, 32'h7fc00000, 1); // NaN
      recv('1, 7, 5'h8, 32'h7fc00000, 1); // NaN
    end
  join

  t.test_case_end();
endtask

//----------------------------------------------------------------------
// test_case_sqrt_nan
//----------------------------------------------------------------------
// NaN inputs with payloads / signaling NaNs. RISC-V says the result is
// always the canonical NaN 7fc00000. The current RTL keeps the payload
// (qNaN: result = input; sNaN: payload kept with the quiet bit set), so
// the first three may fail. They are in their own case so that failures
// stay separate from the rest.
//----------------------------------------------------------------------

task test_case_sqrt_nan();
  t.test_case_begin("test_case_sqrt_nan");
  if (!t.run_test) return;

  fork
    begin
      send('0, 0, 32'h7fa00000, 32'h0, 5'h1, p_sqrt_uop); // sNaN
      send('1, 1, 32'h7f800001, 32'h0, 5'h2, p_sqrt_uop); // sNaN, minimal payload
      send('0, 2, 32'h7fc12345, 32'h0, 5'h3, p_sqrt_uop); // qNaN with payload
      send('1, 3, 32'hffc00000, 32'h0, 5'h4, p_sqrt_uop); // negative qNaN
    end

    begin
      recv('0, 0, 5'h1, 32'h7fc00000, 1);
      recv('1, 1, 5'h2, 32'h7fc00000, 1);
      recv('0, 2, 5'h3, 32'h7fc00000, 1);
      recv('1, 3, 5'h4, 32'h7fc00000, 1);
    end
  join

  t.test_case_end();
endtask

//----------------------------------------------------------------------
// test_case_sqrt_backpressure
//----------------------------------------------------------------------
// The receiver does not start until long after the first result is
// ready, so FSqrt must hold its result (and metadata) in DONE while the
// next op is waiting to be accepted. Each result must still match its
// own seq_num / waddr / pc.
//----------------------------------------------------------------------

task test_case_sqrt_backpressure();
  t.test_case_begin("test_case_sqrt_backpressure");
  if (!t.run_test) return;

  fork
    begin
      send('0, 0, 32'h40800000, 32'h0, 5'h1, p_sqrt_uop); // sqrt(4.0)
      send('1, 1, 32'h41100000, 32'h0, 5'h2, p_sqrt_uop); // sqrt(9.0)
      send('0, 2, 32'h41800000, 32'h0, 5'h3, p_sqrt_uop); // sqrt(16.0)
      send('1, 3, 32'h42c80000, 32'h0, 5'h4, p_sqrt_uop); // sqrt(100.0)
    end

    begin
      repeat (120) @(posedge clk);
      #1;
      recv('0, 0, 5'h1, 32'h40000000, 1); // 2.0
      recv('1, 1, 5'h2, 32'h40400000, 1); // 3.0
      recv('0, 2, 5'h3, 32'h40800000, 1); // 4.0
      recv('1, 3, 5'h4, 32'h41200000, 1); // 10.0
    end
  join

  t.test_case_end();
endtask

//----------------------------------------------------------------------
// test_case_sqrt_random
//----------------------------------------------------------------------
// Random positive normal inputs over the full exponent range, checked
// against SoftFloat's f32_sqrt. The result is always normal, so there is
// no flush-to-zero disagreement to worry about.
//----------------------------------------------------------------------

task test_case_sqrt_random();
  int          i;
  logic [31:0] x, expected;
  logic [7:0]  ex;
  logic [31:0] pc;
  logic [p_seq_num_bits-1:0] seq;

  t.test_case_begin("test_case_sqrt_random");
  if (!t.run_test) return;

  for (i = 0; i < 50; i = i + 1) begin
    ex = 8'($urandom_range(254, 1));
    x  = {1'b0, ex, 23'($urandom())};

    expected = sf_fsqrt(x);

    pc  = 32'h200 + 32'(i) * 4;
    seq = p_seq_num_bits'(i);   // wraps naturally for narrow seq widths

    // send and recv run together so a blocking send can never starve recv
    fork
      send(pc, seq, x, 32'h0, 5'h8, p_sqrt_uop);
      recv(pc, seq, 5'h8, expected, 1'b1);
    join
  end

  t.test_case_end();
endtask

//----------------------------------------------------------------------
// test_case_sqrt_random_denormal
//----------------------------------------------------------------------
// Random subnormal inputs (exponent 0, nonzero fraction).
//----------------------------------------------------------------------

task test_case_sqrt_random_denormal();
  int          i;
  logic [31:0] x, expected;
  logic [31:0] pc;
  logic [p_seq_num_bits-1:0] seq;

  t.test_case_begin("test_case_sqrt_random_denormal");
  if (!t.run_test) return;

  for (i = 0; i < 20; i = i + 1) begin
    x = {1'b0, 8'h00, 23'($urandom_range(32'h7fffff, 1))};

    expected = sf_fsqrt(x);

    pc  = 32'h400 + 32'(i) * 4;
    seq = p_seq_num_bits'(i);

    fork
      send(pc, seq, x, 32'h0, 5'h8, p_sqrt_uop);
      recv(pc, seq, 5'h8, expected, 1'b1);
    join
  end

  t.test_case_end();
endtask

//----------------------------------------------------------------------
// run_fp_sqrt_test_cases
//----------------------------------------------------------------------
// The cycle timeout (sqrt is ~30 cycles/op, default 10000 is too small)
// is raised for ALL suites up front in FSqrt_test.v. Do not set
// t.timeout here.
//----------------------------------------------------------------------

task run_fp_sqrt_test_cases();
  test_case_sqrt_basic();
  test_case_sqrt_exact();
  test_case_sqrt_inexact();
  test_case_sqrt_exponent();
  test_case_sqrt_rounding();
  test_case_sqrt_denormal();
  test_case_sqrt_special();
  test_case_sqrt_nan();
  test_case_sqrt_backpressure();
  test_case_sqrt_random();
  test_case_sqrt_random_denormal();
endtask

`endif // FSQRT_TEST_CASES_SV
